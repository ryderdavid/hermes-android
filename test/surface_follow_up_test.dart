// The reply to a follow-up action. The gateway runs it as a hidden turn the
// chat did not submit; it must still stream into the transcript, with no user
// bubble and none of the action's labelled text.
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/l10n/l10n.dart';
import 'package:hermes_android/core/screens/chat_screen.dart';
import 'package:hermes_android/core/services/connection_manager.dart';
import 'package:hermes_android/core/services/ws_client.dart';
import 'package:hermes_android/core/surfaces/surface_follow_up.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';
import 'package:hermes_android/core/surfaces/surfaces_preference.dart';
import 'package:hermes_android/core/utils/chat_display_items.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/a2ui_payloads.dart';
import 'support/fake_surfaces.dart';
import 'support/fake_voice_composer_adapter.dart';
import 'support/either_material.dart';

const _cardKey = Key('surface-card-$a2uiSurfaceId');
const _hiddenText =
    '[surface action]\nsurface: pick_one (s_9f2c41a07b3e, revision 1)\n'
    'action: pick\ncontext: {"option":"tea"}';

SurfaceEnvelope _pickCard() => a2uiEnvelope(
  a2uiMessages([
    a2uiCard('root', 'col'),
    a2uiColumn('col', ['question', 'tea', 'coffee']),
    a2uiText('question', 'Tea or coffee?'),
    a2uiButton('tea', 'tea_label', {
      'event': {
        'name': 'pick',
        'context': {'option': 'tea'},
      },
    }),
    a2uiText('tea_label', 'Tea'),
    a2uiButton('coffee', 'coffee_label', {
      'event': {
        'name': 'pick',
        'context': {'option': 'coffee'},
      },
    }),
    a2uiText('coffee_label', 'Coffee'),
  ]),
  title: 'Pick one',
  fallbackText: 'Tea or coffee?',
  actions: ['pick'],
);

final _before = <Map<String, dynamic>>[
  {'id': 1, 'role': 'user', 'content': 'Offer me a drink'},
  {
    'id': 2,
    'role': 'assistant',
    'content': 'Pick one.',
    'tool_calls': [
      {
        'id': 'call_1',
        'type': 'function',
        'function': {'name': 'ui_render', 'arguments': '{}'},
      },
    ],
  },
  {
    'id': 3,
    'role': 'tool',
    'tool_call_id': 'call_1',
    'tool_name': 'ui_render',
    'content': 'Surface pick_one shown.',
    'display_kind': 'ui_surface',
    'display_metadata': {
      'surface_id': a2uiSurfaceId,
      'name': 'pick_one',
      'renderer': 'a2ui',
      'revision': 1,
      'title': 'Pick one',
      'status': 'ready',
      'fallback_text': 'Tea or coffee?',
    },
  },
  {'id': 4, 'role': 'assistant', 'content': 'Take your time.'},
];

final _after = <Map<String, dynamic>>[
  ..._before,
  {'id': 5, 'role': 'user', 'content': _hiddenText, 'display_kind': 'hidden'},
  {'id': 6, 'role': 'assistant', 'content': 'Tea it is. Good choice.'},
];

Future<void> _pumpChat(
  WidgetTester tester, {
  required FakeSurfacesGateway gateway,
  required TestDesktopAsyncEventHook hook,
  required List<Map<String, dynamic>> Function() rows,
}) async {
  // Tall enough that the whole transcript is built.
  await tester.binding.setSurfaceSize(const Size(800, 1600));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  const picker = MethodChannel('plugins.flutter.io/image_picker');
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(picker, (_) async => null);
  addTearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(picker, null),
  );
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: preferredSupportedLocales(),
      localeListResolutionCallback: resolvePreferredLocale,
      home: ChatScreen(
        connection: SavedConnection(
          id: 'surface-fixture',
          label: 'Surface fixture',
          host: 'surface-fixture.invalid',
          port: 8642,
          apiKey: 'fixture-key',
        ),
        session: const Session(
          id: 'surface-session',
          title: 'Surface chat',
          model: 'fixture-model',
          source: 'api_server',
          messageCount: 4,
          isActive: true,
          preview: '',
          startedAt: 1,
        ),
        testApiClient: ApiClient(
          baseUrl: 'https://surface-fixture.invalid',
          apiKey: 'fixture-key',
          httpClient: MockClient(
            (request) async => http.Response(
              jsonEncode(
                request.url.path.endsWith('/messages')
                    ? {'data': rows()}
                    : <String, dynamic>{},
              ),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            ),
          ),
        ),
        testVoiceComposerAdapter: FakeVoiceComposerAdapter(),
        testSurfacesGateway: gateway,
        testDesktopAsyncEventHook: hook,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

bool _enabled(WidgetTester tester, String label) => tester
    .widget<Widget>(
      find.ancestor(of: find.text(label), matching: anyButtonStyleButton),
    )
    .eitherEnabled;

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'verbose_mode': false});
    surfacesEnabled.value = true;
  });
  tearDown(() => surfacesEnabled.value = false);

  testWidgets(
    'an accepted action shows what was chosen, then the reply of the hidden '
    'turn, with no user bubble',
    (tester) async {
      final gateway = FakeSurfacesGateway()
        ..surfaces[a2uiSurfaceId] = _pickCard();
      final hook = TestDesktopAsyncEventHook();
      var rows = _before;
      await _pumpChat(tester, gateway: gateway, hook: hook, rows: () => rows);
      expect(find.byKey(_cardKey), findsOneWidget);
      expect(_enabled(tester, 'Tea'), isTrue);

      await tester.tap(find.text('Tea'));
      await tester.pumpAndSettle();
      expect(gateway.actions.single['action'], 'pick');
      expect(gateway.actions.single['context'], {'option': 'tea'});
      // Which button was pressed, not a generic caption.
      expect(find.text('You chose: Tea'), findsOneWidget);
      expect(find.text('Sent to Hermes'), findsNothing);
      // A one-shot choice cannot be pressed again while Hermes replies.
      expect(_enabled(tester, 'Tea'), isFalse);
      expect(_enabled(tester, 'Coffee'), isFalse);
      await tester.tap(find.text('Coffee'), warnIfMissed: false);
      await tester.pump();
      expect(gateway.actions, hasLength(1));

      // The gateway runs the hidden turn itself: its events reach the chat
      // only as async events.
      void send(String type, [Map<String, dynamic> data = const {}]) =>
          hook.handler!(StreamEvent(type: type, data: {...data}));
      // Shapes as a live gateway sends them, with the unrelated events that
      // come in between.
      send('message.start', {'turn_id': 't-9'});
      send('thinking.delta', {'text': 'hm'});
      send('sessions.changed');
      send('message.delta', {
        'offset': 0,
        'segment': 0,
        'text': 'Tea it is. ',
        'turn_id': 't-9',
      });
      await tester.pump();
      expect(find.textContaining('Tea it is.'), findsOneWidget);
      send('message.delta', {'text': 'Good choice.'});
      await tester.pump();
      expect(find.textContaining('Tea it is. Good choice.'), findsOneWidget);
      expect(find.textContaining('[surface action]'), findsNothing);
      // The reply is below the earlier answer, which is still shown.
      expect(
        tester.getTopLeft(find.text('Take your time.')).dy,
        lessThan(tester.getTopLeft(find.textContaining('Tea it is. Good')).dy),
      );

      rows = _after;
      // No user_row_ids: the gateway started this turn.
      send('message.complete', {
        'persisted_turn': {
          'complete': true,
          'final_assistant_row_id': 6,
          'row_ids': [5, 6],
          'user_row_id': 5,
        },
        'status': 'complete',
        'text': 'Tea it is. Good choice.',
        'usage': <String, dynamic>{},
      });
      send('session.info', {'capabilities': <String>[]});
      await tester.pump();
      expect(_enabled(tester, 'Tea'), isTrue);
      expect(find.text('You chose: Tea'), findsOneWidget);

      // The stored history is read once the turn is over. Its hidden user
      // row draws nothing; the reply is there once.
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(find.textContaining('Tea it is. Good choice.'), findsOneWidget);
      expect(find.textContaining('[surface action]'), findsNothing);
      expect(find.textContaining('surface: pick_one'), findsNothing);
      expect(find.text('Offer me a drink'), findsOneWidget);
      expect(find.text('Take your time.'), findsOneWidget);
      expect(find.byKey(_cardKey), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('a stray turn nobody asked for is not drawn', (tester) async {
    final gateway = FakeSurfacesGateway()
      ..surfaces[a2uiSurfaceId] = _pickCard();
    final hook = TestDesktopAsyncEventHook();
    await _pumpChat(tester, gateway: gateway, hook: hook, rows: () => _before);

    hook.handler!(StreamEvent(type: 'message.start', data: {}));
    hook.handler!(
      StreamEvent(type: 'message.delta', data: {'text': 'Unasked.'}),
    );
    await tester.pump();
    expect(find.textContaining('Unasked.'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  group('the transcript', () {
    test('a hidden surface-action row starts a turn and draws nothing', () {
      final items = buildChatDisplayItems(messages: _after, surfaces: true);
      final texts = [
        for (final item in items)
          if (item is Map) item['_display_content'],
      ];
      expect(texts, [
        'Offer me a drink',
        'Pick one.',
        'Take your time.',
        'Tea it is. Good choice.',
      ]);
      // The same row without its annotation is recognised by the gateway's
      // own header.
      final bare = [
        for (final row in _after) {...row}..remove('display_kind'),
      ];
      expect(
        buildChatDisplayItems(
          messages: bare,
          surfaces: true,
        ).whereType<Map>().map((item) => item['_display_content']),
        isNot(contains(startsWith('[surface action]'))),
      );
      // A person quoting the header mid-message is left alone.
      expect(
        SurfaceFollowUpText.isHiddenRow({
          'role': 'user',
        }, 'look: [surface action]\nsurface: x'),
        isFalse,
      );
    });

    // Review finding M2: a hidden row is hidden whatever the setting or the
    // gateway's capabilities say.
    test('a hidden row draws nothing with surfaces off, and is never the '
        'retry text', () {
      for (final surfaces in [false, true]) {
        for (final rows in [
          _after,
          // The annotation dropped by a history endpoint.
          [
            for (final row in _after) {...row}..remove('display_kind'),
          ],
        ]) {
          final items = buildChatDisplayItems(
            messages: rows,
            surfaces: surfaces,
          );
          final maps = items.whereType<Map>().toList();
          expect(
            maps.map((item) => '${item['_display_content']}'),
            isNot(contains(contains('[surface action]'))),
            reason: 'surfaces: $surfaces',
          );
          expect(
            maps.map((item) => item['_retry_prompt']),
            isNot(contains(contains('[surface action]'))),
          );
          // The reply to the hidden turn has no prompt to retry.
          final reply = maps.firstWhere(
            (item) => item['_display_content'] == 'Tea it is. Good choice.',
          );
          expect(reply['_retry_prompt'], isNull);
          // What the user did type is still shown and still retried.
          expect(
            maps.map((item) => item['_display_content']),
            contains('Offer me a drink'),
          );
        }
      }
    });

    test('any row annotated hidden is hidden, not only a surface action', () {
      final items = buildChatDisplayItems(
        messages: [
          {
            'id': 1,
            'role': 'user',
            'content': 'scaffolding the gateway wrote',
            'display_kind': 'hidden',
          },
          {'id': 2, 'role': 'assistant', 'content': 'Welcome.'},
          {'id': 3, 'role': 'user', 'content': 'thanks'},
        ],
      );
      expect(items.whereType<Map>().map((item) => item['_display_content']), [
        'Welcome.',
        'thanks',
      ]);
    });
  });

  group('SurfaceFollowUpReply', () {
    test('does nothing until a reply is expected', () {
      final reply = SurfaceFollowUpReply();
      final messages = <Map<String, dynamic>>[];
      expect(
        reply.apply('message.delta', {'text': 'x'}, messages),
        SurfaceFollowUpChange.none,
      );
      expect(messages, isEmpty);
    });

    test('streams the reply after a hidden turn boundary', () {
      final reply = SurfaceFollowUpReply()..expect();
      final messages = <Map<String, dynamic>>[
        {'role': 'assistant', 'content': 'before'},
      ];
      // The end of the turn the action was queued behind is not the reply.
      expect(reply.apply('turn.end', {}, messages), SurfaceFollowUpChange.none);
      reply
        ..apply('message.start', {}, messages)
        ..apply('message.delta', {'text': 'Hel'}, messages)
        ..apply('message.delta', {'text': 'lo'}, messages);
      expect(messages, hasLength(3));
      expect(messages[1]['display_kind'], 'hidden');
      expect(messages[2]['content'], 'Hello');
      expect(messages[2]['_gateway_pending_response'], isTrue);
      expect(
        reply.apply('message.complete', {'text': 'Hello.'}, messages),
        SurfaceFollowUpChange.finished,
      );
      expect(messages[2]['content'], 'Hello.');
      expect(messages[2]['_gateway_pending_response'], isFalse);
      expect(reply.expected, isFalse);
    });

    test('a turn that ends with no text leaves nothing behind', () {
      final reply = SurfaceFollowUpReply()..expect();
      final messages = <Map<String, dynamic>>[];
      reply.apply('message.start', {}, messages);
      expect(messages, hasLength(2));
      expect(
        reply.apply('turn.error', {}, messages),
        SurfaceFollowUpChange.finished,
      );
      expect(messages, isEmpty);
    });
  });

  // Review finding M3: the reply is matched by turn, not by time.
  group('which turn is the reply', () {
    late DateTime clock;
    late SurfaceFollowUpReply reply;
    late List<Map<String, dynamic>> messages;

    setUp(() {
      clock = DateTime(2026, 11, 28, 9);
      reply = SurfaceFollowUpReply(now: () => clock);
      messages = [];
    });

    List<String> shown() => [
      for (final message in messages)
        if (message['role'] == 'assistant') '${message['content']}',
    ];

    test('text of a turn already running when the action was accepted is '
        'not the reply', () {
      reply.expect();
      // No message.start was seen for it.
      expect(
        reply.apply('message.delta', {'text': 'thread report…'}, messages),
        SurfaceFollowUpChange.none,
      );
      expect(messages, isEmpty);
      reply.apply('message.complete', {'text': 'thread report.'}, messages);
      expect(messages, isEmpty);
      expect(reply.expected, isTrue);

      // The queued follow-up starts next and is shown.
      reply
        ..apply('message.start', {}, messages)
        ..apply('message.delta', {'text': 'Tea it is.'}, messages);
      expect(shown(), ['Tea it is.']);
      expect(
        reply.apply('message.complete', {
          'text': 'Tea it is.',
          'persisted_turn': {
            'user_row_id': 7,
            'row_ids': [7, 8],
          },
        }, messages),
        SurfaceFollowUpChange.finished,
      );
      expect(shown(), ['Tea it is.']);
      expect(reply.expected, isFalse);
    });

    test('the coordinator turn after a thread completes is not the reply; '
        'the real reply still renders', () {
      reply
        ..expect()
        ..noteThreadReport();
      expect(
        reply.apply('message.start', {}, messages),
        SurfaceFollowUpChange.none,
      );
      reply.apply('message.delta', {'text': 'The thread found…'}, messages);
      expect(messages, isEmpty);
      // Its end says the history has something new, and the wait goes on.
      expect(
        reply.apply('message.complete', {
          'text': 'The thread found three.',
        }, messages),
        SurfaceFollowUpChange.refresh,
      );
      expect(messages, isEmpty);
      expect(reply.expected, isTrue);

      reply
        ..apply('message.start', {}, messages)
        ..apply('message.delta', {'text': 'Tea it is.'}, messages)
        ..apply('message.complete', {'text': 'Tea it is.'}, messages);
      expect(shown(), ['Tea it is.']);
      expect(reply.expected, isFalse);
    });

    test('a turn with a rendered user row is removed again at its end', () {
      reply
        ..expect()
        ..apply('message.start', {}, messages)
        ..apply('message.delta', {'text': 'Typed on the desktop'}, messages);
      expect(messages, hasLength(2));
      expect(
        reply.apply('message.complete', {
          'text': 'An answer to the desktop.',
          'persisted_turn': {
            'user_row_id': 11,
            'user_row_ids': [11],
            'row_ids': [11, 12],
          },
        }, messages),
        SurfaceFollowUpChange.refresh,
      );
      expect(messages, isEmpty);
      // Still waiting for the real one.
      expect(reply.expected, isTrue);
      reply
        ..apply('message.start', {}, messages)
        ..apply('message.complete', {'text': 'Tea it is.'}, messages);
      expect(shown(), ['Tea it is.']);
    });

    test('with a turn_id only that turn is taken', () {
      reply.expect(turnId: 't-9');
      expect(reply.named, isTrue);
      expect(
        reply.apply('message.start', {'turn_id': 't-1'}, messages),
        SurfaceFollowUpChange.none,
      );
      reply
        ..apply('message.delta', {'text': 'other'}, messages)
        ..apply('message.complete', {'text': 'other'}, messages);
      expect(messages, isEmpty);
      // Well past the unnamed window.
      clock = clock.add(const Duration(minutes: 5));
      expect(reply.expected, isTrue);
      reply
        ..apply('message.start', {'turn_id': 't-9'}, messages)
        ..apply('message.delta', {'text': 'Tea it is.'}, messages)
        ..apply('message.complete', {
          'text': 'Tea it is.',
          'turn_id': 't-9',
        }, messages);
      expect(shown(), ['Tea it is.']);
    });

    test('an origin on message.start decides', () {
      reply.expect();
      for (final origin in <Object>[
        'thread_report',
        'async_delegation_complete',
        {'kind': 'loop_wakeup'},
        {'unknown_shape': true},
      ]) {
        expect(
          reply.apply('message.start', {'origin': origin}, messages),
          SurfaceFollowUpChange.none,
          reason: '$origin',
        );
        reply.apply('message.complete', {'text': 'x'}, messages);
        expect(messages, isEmpty);
      }
      expect(
        reply.apply('message.start', {
          'origin': {'kind': 'surface_action'},
        }, messages),
        SurfaceFollowUpChange.changed,
      );
      // An origin outranks the thread hint.
      final second = SurfaceFollowUpReply()
        ..expect()
        ..noteThreadReport();
      expect(
        second.apply('message.start', {'origin': 'surface_action'}, messages),
        SurfaceFollowUpChange.changed,
      );
    });

    test('an unnamed reply is waited for 45 seconds, from the end of the '
        'turn it was queued behind', () {
      reply.expect();
      clock = clock.add(const Duration(seconds: 44));
      expect(reply.expected, isTrue);
      clock = clock.add(const Duration(seconds: 2));
      expect(reply.expected, isFalse);
      expect(
        reply.apply('message.start', {}, messages),
        SurfaceFollowUpChange.none,
      );
      expect(messages, isEmpty);

      reply.expect();
      clock = clock.add(const Duration(seconds: 30));
      reply.apply('turn.end', {}, messages); // the turn before it
      clock = clock.add(const Duration(seconds: 30));
      expect(reply.expected, isTrue);
      expect(
        reply.apply('message.start', {}, messages),
        SurfaceFollowUpChange.changed,
      );
      // A reply that has begun does not time out.
      clock = clock.add(const Duration(minutes: 20));
      expect(reply.expected, isTrue);
    });

    // The contract's table (section 5, "The follow-up turn on the wire").
    test('idle session: the turn may start before the result is back', () {
      reply
        ..sending()
        // Another turn's tail, then the follow-up's own start and text.
        ..apply('message.delta', {'text': 'stray', 'turn_id': 't-0'}, messages)
        ..apply('message.start', {
          'turn_id': 't-9',
          'origin': {
            'kind': 'surface_action',
            'surface_id': 's_9f2c41a07b3e',
            'request_id': 'req-1',
            'action': 'pick',
          },
        }, messages)
        ..apply('message.delta', {'text': 'Tea ', 'turn_id': 't-9'}, messages);
      expect(messages, isEmpty);
      reply.expect(turnId: 't-9', marked: true, requestId: 'req-1');
      expect(reply.streaming, isTrue);
      reply.apply('message.delta', {
        'text': 'it is.',
        'turn_id': 't-9',
      }, messages);
      expect(shown(), ['Tea it is.']);
      expect(
        reply.apply('message.complete', {'text': 'Tea it is.'}, messages),
        SurfaceFollowUpChange.finished,
      );
      expect(shown(), ['Tea it is.']);
    });

    test('a start seen while sending that is not the named turn is not '
        'taken', () {
      reply
        ..sending()
        ..apply('message.start', {'turn_id': 't-1'}, messages)
        ..apply('message.delta', {'text': 'report', 'turn_id': 't-1'}, messages)
        ..expect(turnId: 't-9', marked: true, requestId: 'req-1');
      expect(reply.streaming, isFalse);
      reply.apply('message.delta', {
        'text': 'more',
        'turn_id': 't-1',
      }, messages);
      expect(messages, isEmpty);
    });

    test('a refused action forgets what was seen while sending', () {
      reply
        ..sending()
        ..apply('message.start', {}, messages)
        ..notSent();
      expect(
        reply.apply('message.delta', {'text': 'x'}, messages),
        SurfaceFollowUpChange.none,
      );
      expect(messages, isEmpty);
    });

    test('queued: nothing is taken until the named turn starts', () {
      reply.expect(turnId: 't-9', marked: true, requestId: 'req-1');
      // The running turn (a thread report) goes on and ends; no hint given.
      reply
        ..apply('message.delta', {'text': 'report', 'turn_id': 't-1'}, messages)
        ..apply('message.complete', {'text': 'report'}, messages)
        // Another unmarked turn starts inside the window.
        ..apply('message.start', {'turn_id': 't-2'}, messages)
        ..apply('message.delta', {'text': 'typed', 'turn_id': 't-2'}, messages)
        ..apply('message.complete', {'text': 'typed'}, messages);
      expect(messages, isEmpty);
      reply
        ..apply('message.start', {'turn_id': 't-9'}, messages)
        ..apply('message.delta', {'text': 'Tea.', 'turn_id': 't-9'}, messages);
      expect(shown(), ['Tea.']);
    });

    test('folded into a running turn: that turn\'s remaining text is the '
        'answer', () {
      // The result names the turn that was already running.
      reply.expect(turnId: 't-run', marked: true, requestId: 'req-1');
      reply.apply('message.delta', {
        'text': '…and tea it is.',
        'turn_id': 't-run',
      }, messages);
      expect(shown(), ['…and tea it is.']);
      expect(
        reply.apply('message.complete', {
          'text': 'Looking. …and tea it is.',
          // Typed by the user: a marked gateway is not second-guessed.
          'persisted_turn': {
            'user_row_ids': [3],
          },
        }, messages),
        SurfaceFollowUpChange.finished,
      );
      expect(shown(), ['Looking. …and tea it is.']);
    });

    test('turn_id null: the origin with this request id decides', () {
      reply.expect(marked: true, requestId: 'req-1');
      expect(reply.named, isFalse);
      // An unmarked turn, then another device's action, are not the reply.
      expect(
        reply.apply('message.start', {'turn_id': 't-1'}, messages),
        SurfaceFollowUpChange.none,
      );
      reply.apply('message.complete', {'text': 'x'}, messages);
      expect(
        reply.apply('message.start', {
          'turn_id': 't-2',
          'origin': {'kind': 'surface_action', 'request_id': 'req-other'},
        }, messages),
        SurfaceFollowUpChange.none,
      );
      reply.apply('message.complete', {'text': 'y'}, messages);
      expect(messages, isEmpty);
      expect(
        reply.apply('message.start', {
          'turn_id': 't-3',
          'origin': {'kind': 'surface_action', 'request_id': 'req-1'},
        }, messages),
        SurfaceFollowUpChange.changed,
      );
    });

    test('reset forgets everything', () {
      reply
        ..expect(turnId: 't-1')
        ..noteThreadReport()
        ..apply('message.start', {'turn_id': 't-1'}, messages)
        ..reset();
      expect(reply.expected, isFalse);
      expect(reply.named, isFalse);
      expect(reply.streaming, isFalse);
      expect(
        reply.apply('message.delta', {'text': 'late'}, messages),
        SurfaceFollowUpChange.none,
      );
    });
  });

  group('surfaceActionLabel', () {
    test('finds the pressed button by its event and context', () {
      final surface = _pickCard();
      expect(surfaceActionLabel(surface, 'pick', {'option': 'tea'}), 'Tea');
      expect(
        surfaceActionLabel(surface, 'pick', {'option': 'coffee'}),
        'Coffee',
      );
      // Two buttons share the name and neither context matches: the name.
      expect(surfaceActionLabel(surface, 'pick', {'option': '?'}), 'pick');
      // Not an action of any button on the surface.
      expect(surfaceActionLabel(surface, 'other', {}), isNull);
    });
  });
}
