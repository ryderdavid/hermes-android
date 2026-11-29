// Exact Branch from this reply over a real loopback gateway socket: the
// capability is negotiated before anything is sent, the wire carries the
// stored row id and retry key, and the reply must confirm the boundary. A
// real WsClient timeout, a dropped socket, a pending answer or an unusable
// reply keeps the retry key; only a proven outcome settles it. A parent the
// gateway does not know is never created to branch from.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/connection.dart';
import 'package:hermes_android/core/services/capability_registry.dart';
import 'package:hermes_android/core/services/desktop_gateway_client.dart';
import 'package:hermes_android/core/services/reply_branch.dart';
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
  var sockets = 0;

  /// Answers `session.resume`; null keeps the default resumed parent.
  Map<String, dynamic>? Function(int attempt)? resumeReply;
  var _resumes = 0;

  /// What happens to the n-th `session.branch` (0-based) instead of an
  /// answer: [_BranchFate.silent] never answers, [_BranchFate.drop] closes
  /// the socket without one.
  _BranchFate Function(int attempt) branchFate = (_) => _BranchFate.answer;
  var _branchAttempts = 0;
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
        sockets++;
        socket.listen((raw) {
          final frame = jsonDecode(raw as String) as Map<String, dynamic>;
          requests.add(frame);
          final params = (frame['params'] as Map?)?.cast<String, dynamic>();
          if (frame['method'] == 'session.branch') {
            switch (branchFate(_branchAttempts++)) {
              case _BranchFate.silent:
                return;
              case _BranchFate.drop:
                unawaited(socket.close());
                return;
              case _BranchFate.answer:
                break;
            }
          }
          final Map<String, dynamic> body = switch (frame['method']) {
            'session.resume' =>
              resumeReply?.call(_resumes++) ??
                  {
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

enum _BranchFate { answer, silent, drop }

const _advertised = {
  'capabilities': [_capability],
};

/// The idempotency keys of every `session.branch` the gateway received.
List<Object?> _sentKeys(_BranchGateway gateway) => [
  for (final frame in gateway.branches)
    (frame['params'] as Map)['idempotency_key'],
];

ReplyBranchRequest _requestOver(DesktopGatewayClient client) =>
    ({required int throughMessageId, required String idempotencyKey}) =>
        client.branchSessionThroughReply(
          sessionId: 'stored-parent',
          throughMessageId: throughMessageId,
          idempotencyKey: idempotencyKey,
        );

ReplyBranchController _countingController() {
  var n = 0;
  return ReplyBranchController(newIdempotencyKey: () => 'k${n++}');
}

Matcher _failsWith(ReplyBranchFailure failure) => throwsA(
  isA<ReplyBranchException>().having((e) => e.failure, 'failure', failure),
);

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

  group('retry key over a real socket', () {
    const reply = {'role': 'assistant', 'id': 41};

    test('a real WsClient timeout keeps the key for the retry', () async {
      gateway.branchFate = (n) =>
          n == 0 ? _BranchFate.silent : _BranchFate.answer;
      final ws = WsClient('http://127.0.0.1:${gateway.server.port}');
      addTearDown(ws.close);
      await ws.connect();
      final controller = _countingController();
      Future<Map<String, dynamic>> request({
        required int throughMessageId,
        required String idempotencyKey,
      }) => ws.branchSession(
        'runtime-parent',
        throughMessageId: throughMessageId,
        idempotencyKey: idempotencyKey,
        timeout: const Duration(milliseconds: 200),
      );

      final lost = await controller
          .branch(reply, request)
          .then<Object?>((_) => null, onError: (Object e) => e);
      expect(
        lost,
        isA<ReplyBranchException>()
            .having((e) => e.failure, 'failure', ReplyBranchFailure.uncertain)
            .having(
              (e) => e.cause,
              'cause',
              isA<JsonRpcError>()
                  .having((e) => e.message, 'message', 'Timeout')
                  .having((e) => e.code, 'code', isNull),
            ),
      );
      final result = await controller.branch(reply, request);

      expect(result?.storedSessionId, 'stored-child');
      expect(_sentKeys(gateway), ['k0', 'k0']);
      expect(controller.unsettledKey(41), isNull);
    });

    test('a dropped socket keeps the key and the reconnect retry gets the '
        'same child', () async {
      gateway
        ..info = _advertised
        ..branchFate = (n) => n == 0 ? _BranchFate.drop : _BranchFate.answer;
      final client = gateway.client();
      addTearDown(client.close);
      final controller = _countingController();

      final lost = await controller
          .branch(reply, _requestOver(client))
          .then<Object?>((_) => null, onError: (Object e) => e);
      expect(
        lost,
        isA<ReplyBranchException>()
            .having((e) => e.failure, 'failure', ReplyBranchFailure.uncertain)
            .having(
              (e) => e.cause,
              'cause',
              isA<JsonRpcError>().having(
                (e) => e.reason,
                'reason',
                'connection_closed',
              ),
            ),
      );
      expect(controller.unsettledKey(41), 'k0');

      final result = await controller.branch(reply, _requestOver(client));

      expect(result?.storedSessionId, 'stored-child');
      expect(gateway.sockets, greaterThanOrEqualTo(2));
      expect(_sentKeys(gateway), ['k0', 'k0']);
    });

    for (final entry in <String, Map<String, dynamic>>{
      'a pending answer': {
        'error': {
          'code': branchPendingErrorCode,
          'message': 'this branch is still being created',
          'data': {'reason': branchPendingReason, 'retryable': true},
        },
      },
      'a failure after the write began': {
        'error': {'code': 5000, 'message': 'agent init failed'},
      },
      'a reply that names no child': {
        'result': {'session_id': 'r', 'through_message_id': 41},
      },
      'a reply that does not confirm the boundary': {
        'result': {'session_id': 'r', 'stored_session_id': 'whole-copy'},
      },
    }.entries) {
      test('${entry.key} keeps the key', () async {
        var attempts = 0;
        final first = gateway.branchReply;
        gateway
          ..info = _advertised
          ..branchReply = (params) =>
              attempts++ == 0 ? entry.value : first(params);
        final client = gateway.client();
        addTearDown(client.close);
        final controller = _countingController();

        await expectLater(
          controller.branch(reply, _requestOver(client)),
          _failsWith(ReplyBranchFailure.uncertain),
        );
        final result = await controller.branch(reply, _requestOver(client));

        expect(result?.storedSessionId, 'stored-child');
        expect(_sentKeys(gateway), ['k0', 'k0']);
      });
    }

    for (final (code, failure) in [
      (4008, ReplyBranchFailure.refused),
      (-32601, ReplyBranchFailure.unsupported),
      (4000, ReplyBranchFailure.failed),
      (-32602, ReplyBranchFailure.failed),
    ]) {
      test('a gateway refusal $code settles the key', () async {
        gateway
          ..info = _advertised
          ..branchReply = (_) => {
            'error': {'code': code, 'message': 'refused'},
          };
        final client = gateway.client();
        addTearDown(client.close);
        final controller = _countingController();

        await expectLater(
          controller.branch(reply, _requestOver(client)),
          _failsWith(failure),
        );
        await expectLater(
          controller.branch(reply, _requestOver(client)),
          _failsWith(failure),
        );

        expect(_sentKeys(gateway), ['k0', 'k1']);
      });
    }

    test('keys are held per parent and gateway', () async {
      final controller = _countingController();
      final calls = <String>[];
      Future<Map<String, dynamic>> lost({
        required int throughMessageId,
        required String idempotencyKey,
      }) async {
        calls.add(idempotencyKey);
        throw JsonRpcError('session.branch', 'Timeout');
      }

      for (final scope in [
        'gw-a\u0000chat-1',
        'gw-b\u0000chat-1',
        'gw-a\u0000chat-2',
      ]) {
        await expectLater(
          controller.branch(reply, lost, scope: scope),
          _failsWith(ReplyBranchFailure.uncertain),
        );
      }
      await expectLater(
        controller.branch(reply, lost, scope: 'gw-a\u0000chat-1'),
        _failsWith(ReplyBranchFailure.uncertain),
      );

      expect(calls, ['k0', 'k1', 'k2', 'k0']);
    });
  });

  group('never creates a parent to branch from', () {
    test('a parent the gateway does not know is unsupported', () async {
      gateway
        ..info = _advertised
        ..resumeReply = (_) => {
          'error': {'code': 4007, 'message': 'session not found'},
        };
      final client = gateway.client();
      addTearDown(client.close);

      await expectLater(
        client.branchSessionThroughReply(
          sessionId: 'local-draft',
          throughMessageId: 41,
          idempotencyKey: 'k',
        ),
        throwsA(isA<BranchThroughReplyUnsupported>()),
      );
      final methods = gateway.requests.map((r) => r['method']);
      expect(methods, isNot(contains('session.create')));
      expect(methods, isNot(contains('session.branch')));
    });

    test('a stale runtime is resumed again but never created', () async {
      var branches = 0;
      Map<String, dynamic>? resume(int n) => n == 0
          ? null
          : {
              'error': {'code': 4007, 'message': 'session not found'},
            };
      Map<String, dynamic> branch(Map<String, dynamic> _) => branches++ == 0
          ? {
              'error': {'code': 4001, 'message': 'session not found'},
            }
          : {'result': <String, dynamic>{}};
      gateway
        ..info = _advertised
        ..resumeReply = resume
        ..branchReply = branch;
      final client = gateway.client();
      addTearDown(client.close);

      await expectLater(
        client.branchSessionThroughReply(
          sessionId: 'stored-parent',
          throughMessageId: 41,
          idempotencyKey: 'k',
        ),
        throwsA(isA<BranchThroughReplyUnsupported>()),
      );
      final methods = gateway.requests.map((r) => r['method']).toList();
      expect(methods.where((m) => m == 'session.resume'), hasLength(2));
      expect(methods, isNot(contains('session.create')));
      expect(gateway.branches, hasLength(1));
    });
  });
}
