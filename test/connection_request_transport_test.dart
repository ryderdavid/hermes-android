// The connection-approval transport over a loopback gateway socket (hmy-bvh):
// connection.request / connection.update events reach the chat that owns the
// runtime session instead of being dropped; account-owned updates do not;
// connection.respond goes back on the socket the operation arrived on, with
// the operation's own id and session; a refusal surfaces with its code.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/connection.dart';
import 'package:hermes_android/core/services/desktop_gateway_client.dart';
import 'package:hermes_android/core/services/ws_client.dart';

class _Gateway {
  late final HttpServer server;
  final requests = <Map<String, dynamic>>[];
  final sockets = <WebSocket>[];
  Map<String, dynamic>? pendingConnection;
  Map<String, dynamic> Function(Map<String, dynamic> params) respondReply =
      (_) => {
        'result': {'status': 'ok', 'settled': false},
      };

  Future<void> start() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      if (request.uri.path == '/api/auth/ws-ticket') {
        request.response
          ..statusCode = 200
          ..headers.contentType = ContentType.json
          ..write(jsonEncode({'ticket': 'TICKET'}));
        await request.response.close();
      } else if (WebSocketTransformer.isUpgradeRequest(request)) {
        final socket = await WebSocketTransformer.upgrade(request);
        sockets.add(socket);
        socket.listen((raw) {
          final frame = jsonDecode(raw as String) as Map<String, dynamic>;
          requests.add({...frame, '_socket': sockets.indexOf(socket)});
          final params = (frame['params'] as Map?)?.cast<String, dynamic>();
          final Map<String, dynamic> body = switch (frame['method']) {
            'session.resume' => {
              'result': {
                'session_id': 'runtime-1',
                'running': false,
                'pending_connection': ?pendingConnection,
              },
            },
            'connection.respond' => respondReply(params ?? const {}),
            _ => {
              'result': {'ok': true},
            },
          };
          socket.add(
            jsonEncode({'jsonrpc': '2.0', 'id': frame['id'], ...body}),
          );
        });
      } else {
        request.response.statusCode = 404;
        await request.response.close();
      }
    });
  }

  void emit(String type, Map<String, dynamic> payload, {int socket = 0}) {
    sockets[socket].add(
      jsonEncode({
        'jsonrpc': '2.0',
        'method': 'event',
        'params': {'type': type, 'session_id': 'runtime-1', 'payload': payload},
      }),
    );
  }

  DesktopGatewayClient client() => DesktopGatewayClient.fromConnection(
    SavedConnection(
      id: 'connection-gateway',
      label: 'Connection gateway',
      host: '127.0.0.1',
      port: 8642,
      apiKey: 'unused',
      dashboardPortOverride: server.port,
      dashboardProxied: true,
      desktopGatewayUrl: 'http://127.0.0.1:${server.port}',
    ),
  );
}

Map<String, dynamic> _request({int seq = 0}) => {
  'op_id': 'op-1',
  'seq': seq,
  'deadline_at': 2000000000.0,
  'timeout_seconds': 600.0,
  'targets': [
    {
      'name': 'open-design',
      'kind': 'mcp',
      'action': 'install',
      'state': 'pending',
      'resolved': false,
    },
  ],
};

Future<void> _until(bool Function() condition) async {
  final deadline = DateTime.now().add(const Duration(seconds: 5));
  while (!condition()) {
    if (DateTime.now().isAfter(deadline)) throw TimeoutException('condition');
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}

void main() {
  late _Gateway gateway;

  setUp(() async {
    gateway = _Gateway();
    await gateway.start();
  });

  tearDown(() => gateway.server.close(force: true));

  test('request and update frames reach the owning chat; account updates '
      'do not', () async {
    final client = gateway.client();
    addTearDown(client.close);
    final events = <(String, StreamEvent)>[];
    client.setAsyncEventListener(
      (mobile, event) => events.add((mobile, event)),
    );
    await client.ensureSession('mobile-1');

    gateway.emit('connection.request', _request());
    await _until(() => events.isNotEmpty);
    expect(events.single.$1, 'mobile-1');
    expect(events.single.$2.type, 'connection.request');
    expect(events.single.$2.data['op_id'], 'op-1');
    expect(client.ownsConnectionOperation('op-1'), isTrue);

    gateway.emit('connection.update', {
      ..._request(seq: 1),
      'settled': false,
      'owner': {'type': 'account'},
    });
    gateway.emit('connection.update', {
      ..._request(seq: 2),
      'settled': false,
      'owner': {'type': 'session', 'session_id': 'runtime-1'},
    });
    await _until(() => events.length == 2);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(events.map((e) => e.$2.data['seq']), [0, 2]);
  });

  test(
    'respond carries the op id and owning session on the same socket',
    () async {
      final client = gateway.client();
      addTearDown(client.close);
      client.setAsyncEventListener((_, _) {});
      await client.ensureSession('mobile-1');
      gateway.emit('connection.request', _request());
      await _until(() => client.ownsConnectionOperation('op-1'));

      final settled = await client.respondToConnection(
        sessionId: 'mobile-1',
        opId: 'op-1',
        result: {
          'targets': [
            {'name': 'open-design', 'status': 'approved'},
          ],
        },
        gatewaySessionId: 'runtime-1',
      );
      expect(settled, isFalse);
      final respond = gateway.requests.singleWhere(
        (frame) => frame['method'] == 'connection.respond',
      );
      final params = respond['params'] as Map;
      expect(params['op_id'], 'op-1');
      expect(params['owner'], {'type': 'session', 'session_id': 'runtime-1'});
      expect(params['result'], {
        'targets': [
          {'name': 'open-design', 'status': 'approved'},
        ],
      });
      expect(params.containsKey('env'), isFalse);
    },
  );

  test(
    'a refused answer surfaces its code; 4004 means the card is stale',
    () async {
      final client = gateway.client();
      addTearDown(client.close);
      client.setAsyncEventListener((_, _) {});
      await client.ensureSession('mobile-1');
      gateway.emit('connection.request', _request());
      await _until(() => client.ownsConnectionOperation('op-1'));
      gateway.respondReply = (_) => {
        'error': {
          'code': 4004,
          'message': 'No open operation with that op_id.',
          'data': {'reason': 'UNKNOWN_OPERATION'},
        },
      };
      await expectLater(
        client.respondToConnection(
          sessionId: 'mobile-1',
          opId: 'op-1',
          result: {'settled_by': 'continue'},
        ),
        throwsA(
          isA<GatewayConnectionRespondError>()
              .having((e) => e.code, 'code', 4004)
              .having((e) => e.operationClosed, 'operationClosed', isTrue),
        ),
      );
      expect(client.ownsConnectionOperation('op-1'), isFalse);
    },
  );

  test('a resume snapshot with pending_connection restores the card', () async {
    gateway.pendingConnection = _request(seq: 4);
    final client = gateway.client();
    addTearDown(client.close);
    final events = <(String, StreamEvent)>[];
    client.setAsyncEventListener(
      (mobile, event) => events.add((mobile, event)),
    );
    await client.ensureSession('mobile-1');
    await _until(() => events.isNotEmpty);
    expect(events.single.$1, 'mobile-1');
    expect(events.single.$2.type, 'connection.request');
    expect(events.single.$2.data['seq'], 4);
    expect(client.ownsConnectionOperation('op-1'), isTrue);

    // A remounted chat gets the newest frame back.
    events.clear();
    client.replayServerRequestsForSession('mobile-1');
    expect(events.single.$2.data['op_id'], 'op-1');
  });
}
