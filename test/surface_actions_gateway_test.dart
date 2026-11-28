// Follow-up actions against a fake gateway over a real loopback socket:
// what ui.surface.action carries, that a retry reuses its request id, and
// that a stale revision refreshes the surface. No widget binding: real WS
// traffic cannot share a suite with it.
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/services/desktop_gateway_client.dart';
import 'package:hermes_android/core/surfaces/chat_surfaces_binding.dart';
import 'package:hermes_android/core/surfaces/surface_follow_up.dart';
import 'package:hermes_android/core/surfaces/surface_local_state_store.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';
import 'package:hermes_android/core/surfaces/surfaces_preference.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_thread_gateway.dart';

const _mobileId = 'mobile-1';
const _surfaceId = 's_9f2c41a07b3e';

Map<String, dynamic> _envelope({int revision = 3, String status = 'ready'}) => {
  'schema': 1,
  'surface_id': _surfaceId,
  'name': 'option_compare',
  'renderer': 'a2ui',
  'renderer_version': '1.0',
  'catalog_id': hermesCatalogId,
  'revision': revision,
  'title': 'Option comparison',
  'fallback_text': 'Three options; B is cheapest.',
  'status': status,
  'actions': ['pick_option'],
  'payload': {'messages': <Object>[]},
};

FakeRpcReply _refusal(String reason, [Map<String, dynamic> extra = const {}]) =>
    {
      'error': {
        'code': 4030,
        'message': 'refused',
        'data': {'reason': reason, ...extra},
      },
    };

class _Chat {
  _Chat(this.gateway, this.client, this.binding);
  final FakeThreadGateway gateway;
  final DesktopGatewayClient client;
  final ChatSurfacesBinding binding;

  List<Map<String, dynamic>> get actionCalls => [
    for (final request in gateway.requestsFor(SurfaceRpc.action))
      Map<String, dynamic>.from(request['params'] as Map),
  ];

  SurfaceActionOutcome? get outcome => binding.actionState(_surfaceId)?.outcome;

  Future<void> pick() =>
      binding.sendAction(_surfaceId, 'pick_option', {'option': 'B'});
}

Future<_Chat> _chat() async {
  SharedPreferences.setMockInitialValues({});
  surfacesEnabled.value = true;
  final gateway = await FakeThreadGateway.start();
  addTearDown(gateway.stop);
  gateway.sessionInfo = {
    'capabilities': [SurfaceCapabilityKey.surfaces, SurfaceCapabilityKey.a2ui],
  };
  gateway.handlers[SurfaceRpc.get] = (_) => rpcResult({'surface': _envelope()});
  final client = DesktopGatewayClient.fromConnection(gateway.connection());
  addTearDown(client.close);
  var ids = 0;
  final binding = ChatSurfacesBinding(
    gateway: DesktopSurfacesGateway(client, sessionId: _mobileId),
    localState: SurfaceLocalStateStore(
      scope: 'actions-test',
      preferences: SharedPreferences.getInstance(),
    ),
    newRequestId: () => 'req-${++ids}',
  );
  addTearDown(binding.dispose);
  client.setAsyncEventListener(
    (_, event) => binding.applyEvent(event.type, event.data),
  );
  await client.ensureSession(_mobileId);
  await waitFor(() => binding.active);
  gateway.sendEvent(SurfaceEventType.snapshot, {'surface': _envelope()});
  await waitFor(() => binding.store.envelope(_surfaceId) != null);
  return _Chat(gateway, client, binding);
}

void main() {
  tearDown(() => surfacesEnabled.value = false);

  test(
    'an action is sent with the surface, revision and a request id',
    () async {
      final chat = await _chat();
      chat.gateway.handlers[SurfaceRpc.action] = (_) =>
          rpcResult({'kind': 'follow_up', 'revision': 3});

      await chat.pick();

      expect(chat.actionCalls, [
        {
          'session_id': chat.gateway.lastRuntimeSessionId,
          'surface_id': _surfaceId,
          'revision': 3,
          'action': 'pick_option',
          'request_id': 'req-1',
          'context': {'option': 'B'},
        },
      ]);
      expect(chat.outcome, SurfaceActionOutcome.sent);
      expect(chat.binding.actionState(_surfaceId)!.busy, isFalse);
      // The revision in the result is the one held: nothing to refresh.
      expect(chat.gateway.requestsFor(SurfaceRpc.get), isEmpty);
    },
  );

  test('each new action gets a fresh request id', () async {
    final chat = await _chat();
    chat.gateway.handlers[SurfaceRpc.action] = (_) =>
        rpcResult({'kind': 'follow_up', 'revision': 3});

    await chat.pick();
    await chat.pick();

    expect(chat.actionCalls.map((call) => call['request_id']), [
      'req-1',
      'req-2',
    ]);
  });

  test('a retry after no answer reuses the request id', () async {
    final chat = await _chat();
    var calls = 0;
    chat.gateway.handlers[SurfaceRpc.action] = (_) {
      calls++;
      if (calls == 1) {
        // The gateway goes away before answering.
        chat.gateway.dropSockets();
      }
      return rpcResult({'kind': 'follow_up', 'revision': 3});
    };

    await chat.pick();
    expect(chat.outcome, SurfaceActionOutcome.failed);

    // The owner taps the same button again; the client reconnects for it.
    await chat.pick();
    await waitFor(() => chat.actionCalls.length == 2);

    expect(chat.actionCalls.map((call) => call['request_id']), [
      'req-1',
      'req-1',
    ]);
    expect(chat.outcome, SurfaceActionOutcome.sent);

    // The answered request is done: the next tap is a new request.
    await chat.pick();
    expect(chat.actionCalls.last['request_id'], 'req-2');
  });

  test('a different action after no answer is a new request', () async {
    final chat = await _chat();
    var calls = 0;
    chat.gateway.handlers[SurfaceRpc.action] = (_) {
      if (++calls == 1) chat.gateway.dropSockets();
      return rpcResult({'kind': 'follow_up', 'revision': 3});
    };

    await chat.pick();
    await chat.binding.sendAction(_surfaceId, 'pick_option', {'option': 'C'});

    expect(chat.actionCalls.map((call) => call['request_id']), [
      'req-1',
      'req-2',
    ]);
  });

  test('a stale revision refreshes the surface', () async {
    final chat = await _chat();
    chat.gateway.handlers[SurfaceRpc.action] = (_) =>
        _refusal('stale_revision', {'revision': 5});
    chat.gateway.handlers[SurfaceRpc.get] = (_) =>
        rpcResult({'surface': _envelope(revision: 5)});

    await chat.pick();
    await waitFor(() => chat.binding.store.envelope(_surfaceId)?.revision == 5);

    expect(chat.outcome, SurfaceActionOutcome.stale);
    expect(chat.gateway.requestsFor(SurfaceRpc.get), hasLength(1));
    // Nothing was sent again on the owner's behalf.
    expect(chat.actionCalls, hasLength(1));

    // The next tap names the new revision, as a new request.
    chat.gateway.handlers[SurfaceRpc.action] = (_) =>
        rpcResult({'kind': 'follow_up', 'revision': 5});
    await chat.pick();
    expect(chat.actionCalls.last['revision'], 5);
    expect(chat.actionCalls.last['request_id'], 'req-2');
    expect(chat.outcome, SurfaceActionOutcome.sent);
  });

  test(
    'a busy session leaves a message and a new id for the next try',
    () async {
      final chat = await _chat();
      chat.gateway.handlers[SurfaceRpc.action] = (_) => _refusal('busy');

      await chat.pick();
      expect(chat.outcome, SurfaceActionOutcome.busy);

      // The gateway answered: repeating the id would only repeat its answer.
      await chat.pick();
      expect(chat.actionCalls.map((call) => call['request_id']), [
        'req-1',
        'req-2',
      ]);
    },
  );

  test('a closed surface is refreshed and says it takes no actions', () async {
    final chat = await _chat();
    chat.gateway.handlers[SurfaceRpc.action] = (_) =>
        _refusal('not_actionable', {'status': 'removed'});
    chat.gateway.handlers[SurfaceRpc.get] = (_) =>
        rpcResult({'surface': _envelope(revision: 4, status: 'removed')});

    await chat.pick();
    await waitFor(
      () =>
          chat.binding.store.envelope(_surfaceId)?.status ==
          SurfaceStatus.removed,
    );
    expect(chat.outcome, SurfaceActionOutcome.closed);
  });

  test('other refusals leave a brief message', () async {
    for (final reason in ['unknown_action', 'too_large', 'something_new']) {
      final chat = await _chat();
      chat.gateway.handlers[SurfaceRpc.action] = (_) => _refusal(reason);
      await chat.pick();
      expect(chat.outcome, SurfaceActionOutcome.failed, reason: reason);
      expect(chat.gateway.requestsFor(SurfaceRpc.get), isEmpty);
    }
  });

  test('a context over the limit is not sent', () async {
    final chat = await _chat();
    await chat.binding.sendAction(_surfaceId, 'pick_option', {
      'blob': 'x' * (SurfaceActionWire.maxContextBytes + 1),
    });
    expect(chat.actionCalls, isEmpty);
    expect(chat.outcome, SurfaceActionOutcome.failed);
  });

  test('the log names the action and outcome, never the context', () async {
    final chat = await _chat();
    chat.gateway.handlers[SurfaceRpc.action] = (_) =>
        _refusal('stale_revision', {'revision': 5});
    await chat.binding.sendAction(_surfaceId, 'pick_option', {
      'secret': 'hunter2',
    });

    final lines = chat.binding.store.diagnostics
        .map((line) => line.toString())
        .join('\n');
    expect(lines, contains('action_refused $_surfaceId (stale_revision)'));
    expect(lines.contains('hunter2'), isFalse);
  });

  test('the reply to an accepted action arrives from a turn the gateway '
      'started, with no prompt.submit of the chat', () async {
    final chat = await _chat();
    chat.gateway.handlers[SurfaceRpc.action] = (_) =>
        rpcResult({'kind': 'follow_up', 'revision': 3});
    final messages = <Map<String, dynamic>>[
      {'role': 'assistant', 'content': 'Pick one.'},
    ];
    final seen = <String>[];
    chat.client.setAsyncEventListener((_, event) {
      seen.add(event.type);
      chat.binding.applyFollowUpEvent(
        event.type,
        event.data,
        messages,
        ownTurn: false,
      );
    });

    // Before any action a stray turn is not drawn.
    chat.gateway.sendEvent('message.delta', {'text': 'stray'});
    await waitFor(() => seen.contains('message.delta'));
    expect(messages, hasLength(1));
    seen.clear();

    await chat.pick();
    expect(chat.binding.actionState(_surfaceId)!.awaitingReply, isTrue);
    // The gateway runs the hidden turn; this client never submitted it.
    expect(chat.gateway.requestsFor('prompt.submit'), isEmpty);
    chat.gateway
      ..sendEvent('message.start', {})
      ..sendEvent('message.delta', {'text': 'B it '})
      ..sendEvent('message.delta', {'text': 'is.'})
      ..sendEvent('message.complete', {'text': 'B it is.'});
    await waitFor(() => seen.contains('message.complete'));

    expect(seen, [
      'message.start',
      'message.delta',
      'message.delta',
      'message.complete',
    ]);
    expect(messages, hasLength(3));
    // A turn boundary that draws nothing, then the reply. No user text.
    expect(messages[1]['display_kind'], 'hidden');
    expect(messages[2], containsPair('role', 'assistant'));
    expect(messages[2]['content'], 'B it is.');
    expect(chat.binding.actionState(_surfaceId)!.awaitingReply, isFalse);
  });

  // Review finding M3.
  group('the reply is matched by turn', () {
    Future<(_Chat, List<Map<String, dynamic>>)> picked({
      Map<String, dynamic> result = const {'kind': 'follow_up', 'revision': 3},
    }) async {
      final chat = await _chat();
      chat.gateway.handlers[SurfaceRpc.action] = (_) => rpcResult(result);
      await chat.pick();
      expect(chat.binding.followUpExpected, isTrue);
      return (chat, <Map<String, dynamic>>[]);
    }

    SurfaceFollowUpChange send(
      _Chat chat,
      List<Map<String, dynamic>> messages,
      String type, [
      Map<String, dynamic> data = const {},
      bool ownTurn = false,
    ]) =>
        chat.binding.applyFollowUpEvent(type, data, messages, ownTurn: ownTurn);

    test('a thread report inside the window is not taken; the reply still '
        'renders', () async {
      final (chat, messages) = await picked();
      send(chat, messages, 'subagent.complete', {'subagent_id': 'sa-1'});
      expect(send(chat, messages, 'message.start'), SurfaceFollowUpChange.none);
      send(chat, messages, 'message.delta', {'text': 'The thread found 3.'});
      expect(messages, isEmpty);
      expect(
        send(chat, messages, 'message.complete', {
          'text': 'The thread found 3.',
          'persisted_turn': {
            'user_row_id': 4,
            'user_row_ids': [4],
          },
        }),
        // The history has the report; the card still waits.
        SurfaceFollowUpChange.refresh,
      );
      expect(messages, isEmpty);
      expect(chat.binding.actionState(_surfaceId)!.awaitingReply, isTrue);

      send(chat, messages, 'message.start');
      send(chat, messages, 'message.delta', {'text': 'B it is.'});
      expect(
        send(chat, messages, 'message.complete', {
          'text': 'B it is.',
          'persisted_turn': {'user_row_id': 6},
        }),
        SurfaceFollowUpChange.finished,
      );
      expect(messages.last['content'], 'B it is.');
      expect(chat.binding.followUpExpected, isFalse);
      expect(chat.binding.actionState(_surfaceId)!.awaitingReply, isFalse);
    });

    test('the gateway names the turn: only that turn is the reply', () async {
      final (chat, messages) = await picked(
        result: {'kind': 'follow_up', 'revision': 3, 'turn_id': 't-77'},
      );
      send(chat, messages, 'message.start', {'turn_id': 't-70'});
      send(chat, messages, 'message.delta', {'text': 'not this'});
      send(chat, messages, 'message.complete', {'text': 'not this'});
      expect(messages, isEmpty);
      send(chat, messages, 'message.start', {'turn_id': 't-77'});
      send(chat, messages, 'message.delta', {'text': 'B it is.'});
      expect(messages.last['content'], 'B it is.');
    });

    test('an action steered into the chat\'s own turn resets the state when '
        'that turn ends', () async {
      final (chat, messages) = await picked();
      // The chat's own turn is running: its events are never the reply.
      send(chat, messages, 'message.start', const {}, true);
      send(chat, messages, 'message.delta', {'text': 'own'}, true);
      expect(messages, isEmpty);
      send(chat, messages, 'message.complete', {'text': 'own'}, true);
      expect(chat.binding.followUpExpected, isFalse);
      expect(chat.binding.actionState(_surfaceId)!.awaitingReply, isFalse);
      // A turn that starts afterwards is nobody's reply…
      expect(send(chat, messages, 'message.start'), SurfaceFollowUpChange.none);
      send(chat, messages, 'message.delta', {'text': 'queued reply'});
      expect(messages, isEmpty);
      // …but its end has the history read, which shows it.
      expect(
        send(chat, messages, 'message.complete', {'text': 'queued reply'}),
        SurfaceFollowUpChange.refresh,
      );
      // Once.
      expect(
        send(chat, messages, 'message.complete', {'text': 'another'}),
        SurfaceFollowUpChange.none,
      );
    });

    test('the gateway says the chat\'s own running turn answers: the state '
        'is reset at once', () async {
      final (chat, messages) = await picked(
        result: {
          'kind': 'follow_up',
          'revision': 3,
          'turn_id': 't-own',
          'queued': false,
        },
      );
      send(chat, messages, 'message.delta', {
        'text': 'own',
        'turn_id': 't-own',
      }, true);
      expect(chat.binding.followUpExpected, isFalse);
      expect(chat.binding.actionState(_surfaceId)!.awaitingReply, isFalse);
      expect(messages, isEmpty);
    });

    test('queued behind the chat\'s own turn: the named reply is still '
        'taken after that turn ends', () async {
      final (chat, messages) = await picked(
        result: {
          'kind': 'follow_up',
          'revision': 3,
          'turn_id': 't-q',
          'queued': true,
        },
      );
      send(chat, messages, 'message.delta', {
        'text': 'own',
        'turn_id': 't-own',
      }, true);
      send(chat, messages, 'message.complete', {'text': 'own'}, true);
      expect(chat.binding.followUpExpected, isTrue);
      // An unmarked turn in between is left alone.
      send(chat, messages, 'message.start', {'turn_id': 't-x'});
      send(chat, messages, 'message.complete', {'text': 'x'});
      expect(messages, isEmpty);
      send(chat, messages, 'message.start', {
        'turn_id': 't-q',
        'origin': {'kind': 'surface_action', 'request_id': 'r'},
      });
      send(chat, messages, 'message.delta', {
        'text': 'B it is.',
        'turn_id': 't-q',
      });
      expect(messages.last['content'], 'B it is.');
    });

    test('an error and a new session binding reset the state', () async {
      var (chat, messages) = await picked();
      send(chat, messages, 'error', {'message': 'boom'});
      expect(chat.binding.followUpExpected, isFalse);
      expect(chat.binding.actionState(_surfaceId)!.awaitingReply, isFalse);

      (chat, messages) = await picked();
      send(chat, messages, 'message.start');
      send(chat, messages, 'message.delta', {'text': 'half a rep'});
      chat.binding.onSessionBound();
      expect(chat.binding.followUpExpected, isFalse);
      expect(chat.binding.actionState(_surfaceId)!.awaitingReply, isFalse);
      // The old socket's reply is not continued.
      expect(
        send(chat, messages, 'message.delta', {'text': 'ly'}),
        SurfaceFollowUpChange.none,
      );
    });
  });

  test('with the setting off nothing is sent', () async {
    final chat = await _chat();
    surfacesEnabled.value = false;
    await chat.pick();
    expect(chat.actionCalls, isEmpty);
  });
}
