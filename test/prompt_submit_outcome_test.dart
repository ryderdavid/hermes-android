// hmy-mf90: WsClient.submitPrompt reports three distinct outcomes for a
// legacy `prompt.submit` — an explicit refusal, a written request with no
// acknowledgement, and an accepted turn whose final event is missing — and
// never writes the request twice. Also covers the diagnostic id param and
// its capability gate.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/services/capability_registry.dart';
import 'package:hermes_android/core/services/ws_client.dart';
import 'package:hermes_android/core/utils/prompt_send_outcome.dart';

typedef _OnSubmit =
    void Function(WebSocket socket, Map<String, dynamic> request);

Future<(HttpServer, List<Map<String, dynamic>>)> _gateway(
  _OnSubmit onSubmit,
) async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  final submits = <Map<String, dynamic>>[];
  server.transform(WebSocketTransformer()).listen((socket) {
    socket.listen((raw) {
      final request = jsonDecode(raw as String) as Map<String, dynamic>;
      if (request['method'] != 'prompt.submit') {
        socket.add(
          jsonEncode({
            'jsonrpc': '2.0',
            'id': request['id'],
            'result': <String, dynamic>{},
          }),
        );
        return;
      }
      submits.add(request);
      onSubmit(socket, request);
    });
  });
  return (server, submits);
}

void _ack(WebSocket socket, Map<String, dynamic> request) => socket.add(
  jsonEncode({
    'jsonrpc': '2.0',
    'id': request['id'],
    'result': {'status': 'streaming'},
  }),
);

void _event(WebSocket socket, String type, {Map<String, dynamic>? payload}) =>
    socket.add(
      jsonEncode({
        'jsonrpc': '2.0',
        'method': 'event',
        'params': {
          'type': type,
          'session_id': 'outcome-session',
          'payload': payload ?? <String, dynamic>{},
        },
      }),
    );

void main() {
  group('submitPrompt outcomes', () {
    test(
      'delayed acknowledgement is unconfirmed, not failed, and never resent',
      () async {
        late WebSocket gatewaySocket;
        late Map<String, dynamic> pending;
        final (server, submits) = await _gateway((socket, request) {
          gatewaySocket = socket;
          pending = request; // answered late, after the client gave up
        });
        final client = WsClient('http://127.0.0.1:${server.port}');
        try {
          await client.connect();
          var sent = 0;
          Object? error;
          try {
            await client.submitPrompt(
              'delayed ack',
              sessionId: 'outcome-session',
              onEvent: (_) {},
              onSent: () => sent += 1,
              ackTimeout: const Duration(milliseconds: 150),
              clientSendId: 'send-delayed',
            );
          } catch (caught) {
            error = caught;
          }
          expect(sent, 1);
          expect(
            error,
            isA<PromptSubmitOutcomeUnknown>()
                .having(
                  (e) => e.phase,
                  'phase',
                  PromptSubmitOutcomePhase.acknowledgment,
                )
                .having((e) => e.accepted, 'accepted', isFalse)
                .having((e) => e.clientSendId, 'id', 'send-delayed')
                .having((e) => e.message, 'message', 'Timeout'),
          );
          expect(
            classifyPromptSendFailure(error!, written: true),
            PromptSendOutcome.unconfirmed,
          );
          // The late acknowledgement lands on nobody and changes nothing.
          _ack(gatewaySocket, pending);
          await Future<void>.delayed(const Duration(milliseconds: 100));
          expect(submits, hasLength(1));
          expect(submits.single['params']['client_send_id'], 'send-delayed');
        } finally {
          client.close();
          await server.close(force: true);
        }
      },
    );

    test('socket close before the acknowledgement is unconfirmed', () async {
      final (server, submits) = await _gateway((socket, request) {
        unawaited(socket.close());
      });
      final client = WsClient('http://127.0.0.1:${server.port}');
      try {
        await client.connect();
        await expectLater(
          client.submitPrompt(
            'closed before ack',
            sessionId: 'outcome-session',
            onEvent: (_) {},
          ),
          throwsA(
            isA<PromptSubmitOutcomeUnknown>()
                .having(
                  (e) => e.phase,
                  'phase',
                  PromptSubmitOutcomePhase.acknowledgment,
                )
                .having((e) => e.reason, 'reason', 'connection_closed'),
          ),
        );
        expect(submits, hasLength(1));
      } finally {
        client.close();
        await server.close(force: true);
      }
    });

    test('missing completion after acceptance is accepted-pending', () async {
      final (server, submits) = await _gateway(_ack);
      final client = WsClient('http://127.0.0.1:${server.port}');
      try {
        await client.connect();
        Object? error;
        try {
          await client.submitPrompt(
            'no final event',
            sessionId: 'outcome-session',
            onEvent: (_) {},
            timeout: const Duration(milliseconds: 150),
          );
        } catch (caught) {
          error = caught;
        }
        expect(
          error,
          isA<PromptSubmitOutcomeUnknown>()
              .having(
                (e) => e.phase,
                'phase',
                PromptSubmitOutcomePhase.completion,
              )
              .having((e) => e.accepted, 'accepted', isTrue),
        );
        expect(
          classifyPromptSendFailure(error!, written: true),
          PromptSendOutcome.acceptedPending,
        );
        expect(submits, hasLength(1));
        // No diagnostic id unless the caller passes one.
        expect(
          (submits.single['params'] as Map).containsKey('client_send_id'),
          isFalse,
        );
      } finally {
        client.close();
        await server.close(force: true);
      }
    });

    test(
      'explicit refusal is a plain JsonRpcError and reads as failed',
      () async {
        final (server, submits) = await _gateway((socket, request) {
          socket.add(
            jsonEncode({
              'jsonrpc': '2.0',
              'id': request['id'],
              'error': {
                'code': 4090,
                'message': 'Nothing was sent.',
                'data': {'reason': 'SESSION_OWNER_BUSY'},
              },
            }),
          );
        });
        final client = WsClient('http://127.0.0.1:${server.port}');
        try {
          await client.connect();
          Object? error;
          try {
            await client.submitPrompt(
              'refused',
              sessionId: 'outcome-session',
              onEvent: (_) {},
            );
          } catch (caught) {
            error = caught;
          }
          expect(error, isA<JsonRpcError>());
          expect(error, isNot(isA<PromptSubmitOutcomeUnknown>()));
          expect((error! as JsonRpcError).code, 4090);
          expect(
            classifyPromptSendFailure(error, written: true),
            PromptSendOutcome.failed,
          );
          expect(submits, hasLength(1));
        } finally {
          client.close();
          await server.close(force: true);
        }
      },
    );

    test(
      'a long-running accepted turn that keeps reporting never times out',
      () async {
        final (server, submits) = await _gateway((socket, request) {
          _ack(socket, request);
          // Progress every 60 ms for well past the 200 ms silence bound.
          var ticks = 0;
          Timer.periodic(const Duration(milliseconds: 60), (timer) {
            ticks += 1;
            if (ticks < 12) {
              _event(socket, 'tool.progress', payload: {'n': ticks});
            } else {
              timer.cancel();
              _event(socket, 'turn.end', payload: {'status': 'complete'});
            }
          });
        });
        final client = WsClient('http://127.0.0.1:${server.port}');
        try {
          await client.connect();
          final types = <String>[];
          final started = DateTime.now();
          await client.submitPrompt(
            'long turn',
            sessionId: 'outcome-session',
            onEvent: (event) => types.add(event.type),
            timeout: const Duration(milliseconds: 200),
          );
          expect(
            DateTime.now().difference(started),
            greaterThan(const Duration(milliseconds: 400)),
          );
          expect(types.last, 'turn.end');
          expect(submits, hasLength(1));
        } finally {
          client.close();
          await server.close(force: true);
        }
      },
    );
  });

  group('classifyPromptSendFailure', () {
    test('anything before the write is a failed send', () {
      expect(
        classifyPromptSendFailure(Exception('Not connected'), written: false),
        PromptSendOutcome.failed,
      );
      expect(
        classifyPromptSendFailure(
          JsonRpcError('prompt.submit', 'Timeout'),
          written: false,
        ),
        PromptSendOutcome.failed,
      );
    });

    test('ambiguous or unknown errors after the write are unconfirmed', () {
      expect(
        classifyPromptSendFailure(
          JsonRpcError(
            'prompt.submit',
            'Desktop gateway connection closed',
            reason: 'connection_closed',
          ),
          written: true,
        ),
        PromptSendOutcome.unconfirmed,
      );
      expect(
        classifyPromptSendFailure(StateError('socket closed'), written: true),
        PromptSendOutcome.unconfirmed,
      );
    });
  });

  group('client_send_id capability', () {
    test('is used only once this connection advertised it', () {
      final registry = CapabilityRegistry();
      expect(registry.promptClientSendId, isFalse);
      registry.ingestSessionInfo({
        'capabilities': ['threads.roster'],
      });
      expect(registry.promptClientSendId, isFalse);
      registry.ingestSessionInfo({
        'capabilities': [PromptCapabilityKey.clientSendId],
      });
      expect(registry.promptClientSendId, isTrue);
      registry.reset();
      expect(registry.promptClientSendId, isFalse);
    });

    test('ids are fresh opaque tokens the gateway accepts', () {
      final first = newPromptClientSendId();
      final second = newPromptClientSendId();
      expect(first, isNot(second));
      expect(RegExp(r'^[A-Za-z0-9._:-]{1,64}$').hasMatch(first), isTrue);
    });
  });
}
