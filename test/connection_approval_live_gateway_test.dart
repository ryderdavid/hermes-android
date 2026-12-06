// The Android connection-approval path against a REAL tui_gateway (hmy-bvh).
//
// Start the disposable gateway first (isolated HERMES_HOME, disposable MCP
// catalog entry `open-design-fixture`, an installer that only records calls):
//
//   ~/.hermes/hermes-agent/venv/bin/python scripts/connection_approval_gateway.py --port 18765
//   HERMES_CONNECTION_HARNESS_URL=http://127.0.0.1:18765 flutter test \
//     test/connection_approval_live_gateway_test.dart
//
// Without HERMES_CONNECTION_HARNESS_URL every test here is skipped. If the
// agent venv lacks a module the tool result needs (seen: snowballstemmer),
// install it into a scratch --target dir and pass it via PYTHONPATH rather
// than changing the agent's own venv.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/connection.dart';
import 'package:hermes_android/core/models/connection_card_record.dart';
import 'package:hermes_android/core/models/gateway_connection_request.dart';
import 'package:hermes_android/core/services/desktop_gateway_client.dart';
import 'package:hermes_android/core/services/ws_client.dart';

final _harness = Platform.environment['HERMES_CONNECTION_HARNESS_URL'];
const _fixture = 'open-design-fixture';

DesktopGatewayClient _client(String id) {
  final uri = Uri.parse(_harness!);
  return DesktopGatewayClient.fromConnection(
    SavedConnection(
      id: id,
      label: 'Connection harness',
      host: uri.host,
      port: 8642,
      apiKey: 'unused',
      dashboardPortOverride: uri.port,
      dashboardProxied: true,
      desktopGatewayUrl: _harness,
    ),
  );
}

Future<Map<String, dynamic>> _harnessCall(
  String method,
  String path, [
  Map<String, String>? query,
]) async {
  final http = HttpClient();
  try {
    final uri = Uri.parse('$_harness$path').replace(queryParameters: query);
    final request = method == 'POST'
        ? await http.postUrl(uri)
        : await http.getUrl(uri);
    final response = await request.close();
    final body = await response.transform(utf8.decoder).join();
    expect(response.statusCode, 200, reason: body);
    return jsonDecode(body) as Map<String, dynamic>;
  } finally {
    http.close(force: true);
  }
}

/// Collects the async events one client delivers for one mobile session.
class _Events {
  _Events(DesktopGatewayClient client, this.mobileSessionId) {
    client.setAsyncEventListener((mobile, event) {
      if (mobile != mobileSessionId) return;
      events.add(event);
      _changed.add(null);
    });
  }

  final String mobileSessionId;
  final events = <StreamEvent>[];
  final _changed = StreamController<void>.broadcast();

  Future<StreamEvent> next(
    String type, {
    bool Function(Map<String, dynamic>)? where,
  }) async {
    final deadline = DateTime.now().add(const Duration(seconds: 15));
    var seen = 0;
    while (DateTime.now().isBefore(deadline)) {
      for (; seen < events.length; seen++) {
        final event = events[seen];
        if (event.type == type && (where == null || where(event.data))) {
          return event;
        }
      }
      await _changed.stream.first.timeout(
        const Duration(seconds: 1),
        onTimeout: () {},
      );
    }
    throw TimeoutException('no $type for $mobileSessionId');
  }
}

GatewayConnectionRequest _parse(StreamEvent event) =>
    GatewayConnectionRequest.fromPayload(
      event.data,
      gatewaySessionId: event.sessionId ?? '',
    )!;

/// The harness state once the tool call has returned: the tool records its
/// result just after the settlement frame goes out, so read until it lands.
Future<Map<String, dynamic>> _settledHarnessState() async {
  final deadline = DateTime.now().add(const Duration(seconds: 10));
  while (true) {
    final state = await _harnessCall('GET', '/harness/state');
    if (state['result'] != null || DateTime.now().isAfter(deadline)) {
      return state;
    }
    await Future<void>.delayed(const Duration(milliseconds: 100));
  }
}

/// Folds every connection frame the client delivered into the card record
/// the chat keeps (hmy-7ps), the way ChatScreen does.
ConnectionCardRecord _cardFrom(
  List<StreamEvent> events,
  GatewayConnectionRequest opened,
) {
  var record = ConnectionCardRecord.open(opened, createdAt: DateTime.now());
  for (final event in events) {
    if (event.type != 'connection.update') continue;
    if (event.data["op_id"] != opened.opId) continue;
    record = record.applyFrame(_parse(event), change: event.data);
  }
  return record;
}

void main() {
  final skip = _harness == null
      ? 'set HERMES_CONNECTION_HARNESS_URL to a running '
            'scripts/connection_approval_gateway.py'
      : null;

  test('approve: the real gateway installs only after an explicit approval, '
      'and a stale answer is refused', () async {
    final client = _client('live-approve');
    addTearDown(client.close);
    const mobile = 'mobile-approve';
    final events = _Events(client, mobile);
    await client.ensureSession(mobile);

    await _harnessCall('POST', '/harness/open', {'scenario': 'install'});
    final opened = _parse(await events.next('connection.request'));
    final target = opened.targets.single;
    expect(target.name, _fixture);
    expect(target.kind, 'mcp');
    expect(target.action, 'install');
    expect(target.state, 'pending');
    expect(target.canApprove, isTrue);
    expect(opened.isOpen(DateTime.now()), isTrue);
    expect(opened.gatewaySessionId, isNotEmpty);

    // Nothing was installed while the card waited for the user.
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect((await _harnessCall('GET', '/harness/state'))['installs'], []);

    await client.respondToConnection(
      sessionId: mobile,
      opId: opened.opId,
      result: GatewayConnectionRequest.answerFor(_fixture, approve: true),
      gatewaySessionId: opened.gatewaySessionId,
    );
    final settled = _parse(
      await events.next(
        'connection.update',
        where: (data) => data['settled'] == true,
      ),
    );
    final (folded, change) = GatewayConnectionRequest.fold(opened, settled);
    expect(change, GatewayConnectionFrame.updated);
    expect(folded!.settled, isTrue);
    expect(folded.targets.single.state, 'connected');

    // The card's record: the acknowledged approval and the backend's
    // result are separate facts. The gateway moves an approved row as
    // `backend_watcher`, so frames never claim the approval; only the
    // acknowledged answer records it.
    final learned = _cardFrom(events.events, opened);
    expect(learned.rows.single.decision, isNull);
    expect(learned.rows.single.state, 'connected');
    expect(learned.settled, isTrue);
    final card = learned.withDecision(_fixture, ConnectionDecision.approved);
    expect(card.rows.single.decision, ConnectionDecision.approved);
    expect(
      events.events
          .where((event) => event.type == 'connection.update')
          .map((event) => event.data['to'])
          .whereType<String>()
          .first,
      isNot('connected'),
      reason: 'approval is acknowledged before the install finishes',
    );

    final state = await _settledHarnessState();
    expect(state['installs'], [
      {'name': _fixture, 'env_names': <String>[]},
    ]);
    expect((state['result'] as Map)['status'], 'settled');

    // Stale: the operation settled; a late tap is refused, never re-run.
    await expectLater(
      client.respondToConnection(
        sessionId: mobile,
        opId: opened.opId,
        result: GatewayConnectionRequest.answerFor(_fixture, approve: true),
        gatewaySessionId: opened.gatewaySessionId,
      ),
      throwsA(
        isA<GatewayConnectionRespondError>().having(
          (error) => error.operationClosed,
          'operationClosed',
          isTrue,
        ),
      ),
    );
    expect(
      (await _harnessCall('GET', '/harness/state'))['installs'],
      hasLength(1),
    );
  }, skip: skip);

  test('decline: the row is skipped and nothing is installed', () async {
    final client = _client('live-decline');
    addTearDown(client.close);
    const mobile = 'mobile-decline';
    final events = _Events(client, mobile);
    await client.ensureSession(mobile);

    await _harnessCall('POST', '/harness/open', {'scenario': 'install'});
    final opened = _parse(await events.next('connection.request'));
    final settledNow = await client.respondToConnection(
      sessionId: mobile,
      opId: opened.opId,
      result: GatewayConnectionRequest.answerFor(_fixture, approve: false),
      gatewaySessionId: opened.gatewaySessionId,
    );
    expect(settledNow, isTrue);
    final settled = _parse(
      await events.next(
        'connection.update',
        where: (data) => data['settled'] == true,
      ),
    );
    expect(settled.targets.single.state, 'skipped');
    expect(
      _cardFrom(events.events, opened).rows.single.decision,
      ConnectionDecision.declined,
    );
    final state = await _settledHarnessState();
    expect(state['installs'], isEmpty);
    expect((state['result'] as Map)['status'], 'settled');
  }, skip: skip);

  test('fail closed: a row that asks for credentials cannot be approved on '
      'Android and is declined without any value sent', () async {
    final client = _client('live-credentials');
    addTearDown(client.close);
    const mobile = 'mobile-credentials';
    final events = _Events(client, mobile);
    await client.ensureSession(mobile);

    await _harnessCall('POST', '/harness/open', {'scenario': 'credentials'});
    final opened = _parse(await events.next('connection.request'));
    final target = opened.targets.single;
    expect(target.needsCredentials, isTrue);
    expect(target.canApprove, isFalse);
    expect(target.unsupported, GatewayConnectionUnsupported.needsCredentials);
    expect(target.canDecline, isTrue);

    await client.respondToConnection(
      sessionId: mobile,
      opId: opened.opId,
      result: GatewayConnectionRequest.answerFor(_fixture, approve: false),
      gatewaySessionId: opened.gatewaySessionId,
    );
    final settled = _parse(
      await events.next(
        'connection.update',
        where: (data) => data['settled'] == true,
      ),
    );
    expect(settled.targets.single.state, 'skipped');
    expect((await _harnessCall('GET', '/harness/state'))['installs'], []);
  }, skip: skip);

  test(
    'reconnect: after the phone comes back on a fresh socket, the card it '
    'kept answers the same operation and the updates follow the new socket',
    () async {
      final first = _client('live-reconnect-a');
      const mobile = 'mobile-reconnect';
      String? stored;
      first.setSessionBoundListener((_, storedId) => stored = storedId);
      final firstEvents = _Events(first, mobile);
      await first.ensureSession(mobile);
      expect(stored, isNotNull);

      await _harnessCall('POST', '/harness/open', {'scenario': 'install'});
      final opened = _parse(await firstEvents.next('connection.request'));
      // The first socket goes away (app killed / network change).
      first.close();

      final second = _client('live-reconnect-b');
      addTearDown(second.close);
      final secondEvents = _Events(second, stored!);
      await second.ensureSession(stored!);
      // This gateway's live-session resume carries no pending_connection
      // (see release notes); a restored snapshot, when sent, is honoured.
      final restored = secondEvents.events
          .where((event) => event.type == 'connection.request')
          .map(_parse)
          .toList();
      for (final card in restored) {
        expect(card.opId, opened.opId);
      }

      // The card the chat kept answers on the new socket, with its own op.
      expect(second.ownsConnectionOperation(opened.opId), restored.isNotEmpty);
      await second.respondToConnection(
        sessionId: stored!,
        opId: opened.opId,
        result: GatewayConnectionRequest.answerFor(_fixture, approve: true),
        gatewaySessionId: opened.gatewaySessionId,
      );
      final settled = _parse(
        await secondEvents.next(
          'connection.update',
          where: (data) => data['settled'] == true,
        ),
      );
      expect(settled.opId, opened.opId);
      expect(settled.targets.single.state, 'connected');
      expect(
        (await _harnessCall('GET', '/harness/state'))['installs'],
        hasLength(1),
      );
    },
    skip: skip,
  );
}
