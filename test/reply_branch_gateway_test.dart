// Exact Branch from this reply over a real loopback gateway socket: the
// capability is negotiated before anything is sent, the wire carries the
// stored row id and retry key, and the reply must confirm the boundary.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/connection.dart';
import 'package:hermes_android/core/services/capability_registry.dart';
import 'package:hermes_android/core/services/desktop_gateway_client.dart';
import 'package:hermes_android/core/services/ws_client.dart';

const _capability = WsClient.branchThroughMessageCapability;
const _fixtureKey = 'fixture-key';

/// A secured gateway: a ticket endpoint and a JSON-RPC socket whose
/// `session.resume` reports [info] and whose `session.branch` answers with
/// [branchReply] (a result map or an `error` map).
class _BranchGateway {
  late final HttpServer server;
  final requests = <Map<String, dynamic>>[];
  Map<String, dynamic>? info;
  Map<String, dynamic> Function(Map<String, dynamic> params) branchReply =
      (params) => {
        'result': {
          'session_id': 'runtime-child',
          'stored_session_id': 'stored-child',
          'title': 'Child',
          'parent': 'stored-parent',
          'message_count': 2,
          'through_message_id': params['through_message_id'],
        },
      };

  Iterable<Map<String, dynamic>> get branches =>
      requests.where((r) => r['method'] == 'session.branch');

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
        socket.listen((raw) {
          final frame = jsonDecode(raw as String) as Map<String, dynamic>;
          requests.add(frame);
          final params = (frame['params'] as Map?)?.cast<String, dynamic>();
          final Map<String, dynamic> body = switch (frame['method']) {
            'session.resume' => {
              'result': {
                'session_id': 'runtime-parent',
                'running': false,
                'info': ?info,
              },
            },
            'session.branch' => branchReply(params ?? const {}),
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

  DesktopGatewayClient client() => DesktopGatewayClient.fromConnection(
    SavedConnection(
      id: 'branch-gateway',
      label: 'Branch gateway',
      host: '127.0.0.1',
      port: 8642,
      apiKey: _fixtureKey,
      dashboardPortOverride: server.port,
      dashboardProxied: true,
      desktopGatewayUrl: 'http://127.0.0.1:${server.port}',
    ),
  );
}

void main() {
  late _BranchGateway gateway;

  setUp(() async {
    CapabilityRegistry.debugForgetRemembered();
    gateway = _BranchGateway();
    await gateway.start();
  });

  tearDown(() => gateway.server.close(force: true));

  test('an advertised gateway gets the stored row id and retry key', () async {
    gateway.info = {
      'capabilities': ['threads.roster', _capability],
    };
    final client = gateway.client();
    addTearDown(client.close);

    final result = await client.branchSessionThroughReply(
      sessionId: 'stored-parent',
      throughMessageId: 41,
      idempotencyKey: 'reply-branch-1',
    );

    expect(result['stored_session_id'], 'stored-child');
    expect(gateway.branches.single['params'], {
      'session_id': 'runtime-parent',
      'through_message_id': 41,
      'idempotency_key': 'reply-branch-1',
    });
  });

  for (final entry in <String, Map<String, dynamic>?>{
    'an older gateway without the key': {
      'capabilities': ['threads.roster'],
    },
    'a stock gateway with no capability list': {'model': 'm'},
    'a gateway that sends no session.info': null,
  }.entries) {
    test('${entry.key} is never asked to branch', () async {
      gateway.info = entry.value;
      final client = gateway.client();
      addTearDown(client.close);

      await expectLater(
        client.branchSessionThroughReply(
          sessionId: 'stored-parent',
          throughMessageId: 41,
          idempotencyKey: 'reply-branch-1',
        ),
        throwsA(isA<BranchThroughReplyUnsupported>()),
      );
      expect(
        gateway.requests.map((r) => r['method']),
        isNot(contains('session.branch')),
      );
    });
  }

  test('a reply that does not confirm the boundary is not accepted', () async {
    gateway.info = {
      'capabilities': [_capability],
    };
    gateway.branchReply = (_) => {
      'result': {'session_id': 'r', 'stored_session_id': 'whole-copy'},
    };
    final client = gateway.client();
    addTearDown(client.close);

    await expectLater(
      client.branchSessionThroughReply(
        sessionId: 'stored-parent',
        throughMessageId: 41,
        idempotencyKey: 'k',
      ),
      throwsA(
        isA<JsonRpcError>().having(
          (e) => e.message,
          'message',
          contains('did not confirm'),
        ),
      ),
    );
  });

  test('a gateway refusal surfaces its code', () async {
    gateway.info = {
      'capabilities': [_capability],
    };
    gateway.branchReply = (_) => {
      'error': {
        'code': 4008,
        'message': 'branch boundary is not an assistant reply',
      },
    };
    final client = gateway.client();
    addTearDown(client.close);

    await expectLater(
      client.branchSessionThroughReply(
        sessionId: 'stored-parent',
        throughMessageId: 7,
        idempotencyKey: 'k',
      ),
      throwsA(isA<JsonRpcError>().having((e) => e.code, 'code', 4008)),
    );
  });

  test('a capability remembered from an earlier connection does not count', () {
    final earlier = CapabilityRegistry(memoryKey: 'gw');
    earlier.ingestSessionInfo({
      'capabilities': [_capability],
    });
    final later = CapabilityRegistry(memoryKey: 'gw');

    expect(later.advertisesSessionCapability(_capability), isTrue);
    expect(later.advertisesSessionCapabilityOnConnection(_capability), isFalse);
    later.ingestSessionInfo({
      'capabilities': ['threads.roster'],
    });
    expect(later.advertisesSessionCapabilityOnConnection(_capability), isFalse);
  });

  test('the whole-chat branch frame is unchanged', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final seen = Completer<Map<String, dynamic>>();
    final sub = server.transform(WebSocketTransformer()).listen((socket) {
      socket.listen((raw) {
        final frame = jsonDecode(raw as String) as Map<String, dynamic>;
        if (!seen.isCompleted) seen.complete(frame);
        socket.add(
          jsonEncode({
            'jsonrpc': '2.0',
            'id': frame['id'],
            'result': {'session_id': 'b'},
          }),
        );
      });
    });
    final client = WsClient('http://127.0.0.1:${server.port}');
    try {
      await client.connect();
      await client.branchSession('runtime-1', name: 'Copy');
      expect((await seen.future)['params'], {
        'session_id': 'runtime-1',
        'name': 'Copy',
      });
    } finally {
      client.close();
      await sub.cancel();
      await server.close(force: true);
    }
  });
}
