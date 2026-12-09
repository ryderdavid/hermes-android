// Where the transcript sits when a chat has cards: it stays at its end
// across the history re-read that follows a card action, across the
// keyboard opening, and when it is opened; scrolled up by hand, it stays
// exactly where the owner left it.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/l10n/l10n.dart';
import 'package:hermes_android/core/screens/chat_screen.dart';
import 'package:hermes_android/core/services/chat_density_preference.dart';
import 'package:hermes_android/core/services/connection_manager.dart';
import 'package:hermes_android/core/services/ws_client.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';
import 'package:hermes_android/core/surfaces/surfaces_preference.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/a2ui_payloads.dart';
import 'support/fake_surfaces.dart';
import 'support/fake_thread_gateway.dart';
import 'support/fake_voice_composer_adapter.dart';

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

/// Enough ordinary messages that the transcript is several screens long.
List<Map<String, dynamic>> _filler() => [
  for (var i = 0; i < 14; i++)
    {
      'id': i + 1,
      'role': i.isEven ? 'user' : 'assistant',
      'content': 'message $i\n${List.filled(6, 'filler').join('\n')}',
    },
];

List<Map<String, dynamic>> _cardRows({
  required int firstId,
  required String name,
  required String title,
  String surfaceId = a2uiSurfaceId,
}) => [
  {
    'id': firstId,
    'role': 'assistant',
    'content': '',
    'tool_calls': [
      {
        'id': 'call_$firstId',
        'type': 'function',
        'function': {'name': 'ui_render', 'arguments': '{}'},
      },
    ],
  },
  {
    'id': firstId + 1,
    'role': 'tool',
    'tool_call_id': 'call_$firstId',
    'tool_name': 'ui_render',
    'content': 'Surface $name shown.',
    'display_kind': 'ui_surface',
    'display_metadata': {
      'surface_id': surfaceId,
      'name': name,
      'renderer': 'a2ui',
      'revision': 1,
      'title': title,
      'status': 'ready',
      'fallback_text': title,
    },
  },
];

final _before = <Map<String, dynamic>>[
  ..._filler(),
  {'id': 20, 'role': 'user', 'content': 'Offer me a drink'},
  ..._cardRows(firstId: 21, name: 'pick_one', title: 'Pick one'),
  {'id': 23, 'role': 'assistant', 'content': 'Take your time.'},
];

final _after = <Map<String, dynamic>>[
  ..._before,
  {'id': 24, 'role': 'user', 'content': _hiddenText, 'display_kind': 'hidden'},
  {'id': 25, 'role': 'assistant', 'content': 'Tea it is. Good choice.'},
];

const _session = Session(
  id: 'surface-session',
  title: 'Surface chat',
  model: 'fixture-model',
  source: 'api_server',
  messageCount: 4,
  isActive: true,
  preview: '',
  startedAt: 1,
);

/// Serves the history. A read after the first takes [laterDelay], as a
/// real gateway does: the screen draws frames while it waits.
http.Client _historyClient(
  List<Map<String, dynamic>> Function() rows, {
  Duration laterDelay = Duration.zero,
}) {
  var reads = 0;
  return MockClient((request) async {
    final isHistory = request.url.path.endsWith('/messages');
    if (isHistory && reads++ > 0 && laterDelay > Duration.zero) {
      await Future<void>.delayed(laterDelay);
    }
    return http.Response(
      jsonEncode(isHistory ? {'data': rows()} : <String, dynamic>{}),
      200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  });
}

void _mockImagePicker() {
  const picker = MethodChannel('plugins.flutter.io/image_picker');
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(picker, (_) async => null);
  addTearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(picker, null),
  );
}

Future<void> _pumpChat(
  WidgetTester tester, {
  required FakeSurfacesGateway gateway,
  required TestDesktopAsyncEventHook hook,
  required List<Map<String, dynamic>> Function() rows,
}) async {
  _mockImagePicker();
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
        session: _session,
        testApiClient: ApiClient(
          baseUrl: 'https://surface-fixture.invalid',
          apiKey: 'fixture-key',
          httpClient: _historyClient(
            rows,
            laterDelay: const Duration(milliseconds: 300),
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

Finder _message(int i) =>
    find.textContaining(RegExp('message $i\\b'), findRichText: true);

/// A filler message that is wholly in view: which one, and where it is.
(int, double) _messageInView(WidgetTester tester) {
  final viewport = tester.getRect(find.byType(Scrollable).first);
  for (var i = 0; i < 14; i++) {
    final finder = _message(i);
    if (finder.evaluate().isEmpty) continue;
    final rect = tester.getRect(finder.first);
    if (rect.top >= viewport.top && rect.bottom <= viewport.bottom) {
      return (i, rect.top);
    }
  }
  fail('no filler message is in view');
}

ScrollPosition _position(WidgetTester tester) =>
    tester.state<ScrollableState>(find.byType(Scrollable).first).position;

/// The hidden turn of an accepted action, as the gateway sends it.
Future<void> _replyToAction(
  WidgetTester tester,
  TestDesktopAsyncEventHook hook,
) async {
  void send(String type, [Map<String, dynamic> data = const {}]) =>
      hook.handler!(StreamEvent(type: type, data: {...data}));
  send('message.start', {'turn_id': 't-9'});
  send('message.delta', {
    'offset': 0,
    'segment': 0,
    'text': 'Tea it is. Good choice.',
    'turn_id': 't-9',
  });
  await tester.pump();
  send('message.complete', {
    'persisted_turn': {
      'complete': true,
      'final_assistant_row_id': 25,
      'row_ids': [24, 25],
      'user_row_id': 24,
    },
    'status': 'complete',
    'text': 'Tea it is. Good choice.',
    'usage': <String, dynamic>{},
  });
  await tester.pump();
}

/// A card that is read from the gateway only when [gate] completes, as a
/// slow gateway or a card read again long after its turn.
class _GatedSurfacesGateway extends FakeSurfacesGateway {
  final gate = Completer<void>();

  @override
  Future<SurfaceEnvelope> getSurface(String surfaceId) async {
    await gate.future;
    return super.getSurface(surfaceId);
  }
}

/// The streaming briefing card at [stage]: 0 a title only, 1 a header,
/// 2..6 rows 1..5, 7 a chart as well.
List<Map<String, dynamic>> _briefing(int stage) {
  final children = [
    'title',
    if (stage >= 1) 'header',
    for (var row = 1; row <= 5 && stage > row; row++) 'row$row',
    if (stage >= 7) 'chart',
  ];
  return a2uiMessages([
    a2uiCard('root', 'col'),
    a2uiColumn('col', children),
    a2uiText('title', 'Briefing'),
    if (stage >= 1) a2uiText('header', 'Where the week went'),
    for (var row = 1; row <= 5 && stage > row; row++)
      a2uiText('row$row', 'Line item $row'),
    if (stage >= 7)
      {
        'id': 'chart',
        'component': 'Chart',
        'kind': 'bar',
        'series': [
          {
            'name': 'Hours',
            'points': [
              {'x': 'Mon', 'y': 3},
              {'x': 'Tue', 'y': 5},
              {'x': 'Wed', 'y': 4},
            ],
          },
        ],
        'summary': 'Hours by day: 3, 5 and 4.',
      },
  ]);
}

Map<String, dynamic> _snapshotWire(SurfaceEnvelope envelope) => {
  'schema': 1,
  'surface_id': envelope.surfaceId,
  'name': envelope.name,
  'renderer': envelope.renderer,
  'renderer_version': envelope.rendererVersion,
  'catalog_id': envelope.catalogId,
  'revision': envelope.revision,
  'title': envelope.title,
  'fallback_text': envelope.fallbackText,
  'status': envelope.status.wire,
  'actions': envelope.actions,
  'payload': envelope.payload,
};

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'verbose_mode': false});
    surfacesEnabled.value = true;
  });
  tearDown(() => surfacesEnabled.value = false);

  testWidgets('at its end, the transcript is still at its end after a card '
      'action, its reply and the history re-read', (tester) async {
    final gateway = FakeSurfacesGateway()
      ..surfaces[a2uiSurfaceId] = _pickCard();
    final hook = TestDesktopAsyncEventHook();
    var rows = _before;
    var reads = 0;
    await _pumpChat(
      tester,
      gateway: gateway,
      hook: hook,
      rows: () {
        reads++;
        return rows;
      },
    );
    final position = _position(tester);
    expect(position.maxScrollExtent, greaterThan(600));
    expect(position.pixels, position.maxScrollExtent);

    await tester.tap(find.text('Tea'));
    await tester.pumpAndSettle();
    expect(gateway.actions, hasLength(1));

    rows = _after;
    final readsBefore = reads;
    await _replyToAction(tester, hook);
    expect(find.textContaining('Tea it is.'), findsOneWidget);
    // The history is read again once the hidden turn is over.
    await tester.pump(const Duration(milliseconds: 1900));
    // Frames are drawn while the read is under way.
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpAndSettle();
    expect(reads, greaterThan(readsBefore));

    final after = _position(tester);
    expect(after.pixels, greaterThan(600));
    expect(after.pixels, after.maxScrollExtent);
    expect(find.textContaining('Tea it is. Good choice.'), findsOneWidget);
    expect(find.text('Go to end'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('scrolled up by hand, the transcript does not move when the '
      'reply arrives or the history is read again', (tester) async {
    final gateway = FakeSurfacesGateway()
      ..surfaces[a2uiSurfaceId] = _pickCard();
    final hook = TestDesktopAsyncEventHook();
    var rows = _before;
    var reads = 0;
    await _pumpChat(
      tester,
      gateway: gateway,
      hook: hook,
      rows: () {
        reads++;
        return rows;
      },
    );
    await tester.tap(find.text('Tea'));
    await tester.pumpAndSettle();

    await tester.drag(find.byType(Scrollable).first, const Offset(0, 700));
    await tester.pumpAndSettle();
    final position = _position(tester);
    final held = position.pixels;
    expect(held, lessThan(position.maxScrollExtent - 500));
    expect(held, greaterThan(0));
    // A message in view, and where it is drawn.
    final (index, top) = _messageInView(tester);

    rows = _after;
    final readsBefore = reads;
    await _replyToAction(tester, hook);
    await tester.pump(const Duration(milliseconds: 1900));
    // Frames are drawn while the read is under way.
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpAndSettle();
    expect(reads, greaterThan(readsBefore));

    expect(_position(tester).pixels, held);
    expect(tester.getRect(_message(index).first).top, top);
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('scrolled up by hand, what is in view stays where it is when the '
      're-read brings rows above it', (tester) async {
    final gateway = FakeSurfacesGateway()
      ..surfaces[a2uiSurfaceId] = _pickCard();
    final hook = TestDesktopAsyncEventHook();
    var rows = _before;
    await _pumpChat(tester, gateway: gateway, hook: hook, rows: () => rows);
    await tester.tap(find.text('Tea'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 700));
    await tester.pumpAndSettle();
    final held = _position(tester).pixels;
    final (index, top) = _messageInView(tester);

    rows = [
      {
        'id': 0,
        'role': 'user',
        'content': 'An earlier row\n${List.filled(9, 'above').join('\n')}',
      },
      ..._after,
    ];
    await _replyToAction(tester, hook);
    await tester.pump(const Duration(milliseconds: 1900));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpAndSettle();

    // The offset changed by the height of what was added above; the
    // message the owner was reading did not move.
    expect(_position(tester).pixels, greaterThan(held + 50));
    expect(
      tester.getRect(_message(index).first).top,
      moreOrLessEquals(top, epsilon: 0.5),
    );
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('at its end, the transcript stays at its end when the keyboard '
      'opens, and a card that arrives then is in view', (tester) async {
    final gateway = FakeSurfacesGateway()
      ..surfaces[a2uiSurfaceId] = _pickCard();
    final hook = TestDesktopAsyncEventHook();
    await _pumpChat(tester, gateway: gateway, hook: hook, rows: () => _before);
    final position = _position(tester);
    expect(position.pixels, position.maxScrollExtent);
    final extentBefore = position.maxScrollExtent;

    // The keyboard takes 300 logical pixels from the bottom.
    addTearDown(tester.view.resetViewInsets);
    tester.view.viewInsets = FakeViewPadding(
      bottom: 300 * tester.view.devicePixelRatio,
    );
    await tester.pump();
    await tester.pump();
    await tester.pumpAndSettle();
    expect(position.maxScrollExtent, greaterThan(extentBefore + 200));
    expect(position.pixels, position.maxScrollExtent);
    expect(find.text('Go to end'), findsNothing);
    expect(find.text('Take your time.').hitTestable(), findsOneWidget);

    // A new card arrives while the keyboard is open.
    const newId = 's_00000000beef';
    final envelope = _pickCard();
    hook.handler!(
      StreamEvent(
        type: SurfaceEventType.snapshot,
        data: {
          'surface': {
            'schema': 1,
            'surface_id': newId,
            'name': envelope.name,
            'renderer': envelope.renderer,
            'renderer_version': envelope.rendererVersion,
            'catalog_id': hermesCatalogV1Id,
            'revision': 1,
            'title': 'A second card',
            'fallback_text': envelope.fallbackText,
            'status': 'ready',
            'actions': envelope.actions,
            'payload': envelope.payload,
          },
        },
      ),
    );
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(position.pixels, position.maxScrollExtent);
    final card = tester.getRect(find.byKey(const Key('surface-card-$newId')));
    final viewport = tester.getRect(find.byType(Scrollable).first);
    expect(card.bottom, lessThanOrEqualTo(viewport.bottom));
    expect(find.text('Go to end'), findsNothing);
    expect(find.textContaining('new'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('a chat whose history ends with cards opens at its end once '
      'the cards have been read', (tester) async {
    final previousOverrides = HttpOverrides.current;
    HttpOverrides.global = null;
    addTearDown(() => HttpOverrides.global = previousOverrides);
    _mockImagePicker();

    const secondId = 's_00000000beef';
    Map<String, dynamic> wire(String id, String title) => {
      'schema': 1,
      'surface_id': id,
      'name': 'calculator',
      'renderer': 'a2ui',
      'renderer_version': '1.0',
      'catalog_id': hermesCatalogV1Id,
      'revision': 1,
      'title': title,
      'fallback_text': '2 + 3 = 5',
      'status': 'ready',
      'actions': <String>[],
      'payload': {'messages': a2uiCalculator()},
    };
    final history = <Map<String, dynamic>>[
      ..._filler(),
      {'id': 20, 'role': 'user', 'content': 'Draw two calculators'},
      ..._cardRows(firstId: 21, name: 'calculator', title: 'Calculator'),
      ..._cardRows(
        firstId: 23,
        name: 'calculator',
        title: 'Second calculator',
        surfaceId: secondId,
      ),
    ];

    late FakeThreadGateway gateway;
    await tester.runAsync(() async {
      gateway = await FakeThreadGateway.start();
      gateway.sessionInfo = {
        'capabilities': [
          SurfaceCapabilityKey.surfaces,
          SurfaceCapabilityKey.a2ui,
        ],
      };
      gateway.handlers[SurfaceRpc.get] = (params) {
        final id = (params as Map)['surface_id'] as String?;
        return rpcResult({
          'surface': wire(
            id ?? a2uiSurfaceId,
            id == secondId ? 'Second calculator' : 'Calculator',
          ),
        });
      };
      gateway.handlers[SurfaceRpc.list] = (_) =>
          rpcResult({'surfaces': <Object>[], 'open_asks': <Object>[]});
    });
    addTearDown(() => tester.runAsync(gateway.stop));

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: preferredSupportedLocales(),
        localeListResolutionCallback: resolvePreferredLocale,
        home: ChatScreen(
          connection: gateway.connection(),
          session: const Session(
            id: 'stored-scroll',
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
            httpClient: _historyClient(() => history),
          ),
          testVoiceComposerAdapter: FakeVoiceComposerAdapter(),
        ),
      ),
    );
    Future<void> step() async {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 20));
    }

    // Both cards are read from the gateway after the first frames.
    for (
      var i = 0;
      i < 200 && gateway.requestsFor(SurfaceRpc.get).length < 2;
      i++
    ) {
      await step();
    }
    expect(gateway.requestsFor(SurfaceRpc.get).length, greaterThanOrEqualTo(2));
    for (var i = 0; i < 20; i++) {
      await step();
    }
    expect(find.textContaining('Sum:'), findsWidgets);

    final position = _position(tester);
    expect(position.maxScrollExtent, greaterThan(600));
    expect(position.pixels, position.maxScrollExtent);
    expect(find.text('Go to end'), findsNothing);
    final lastCard = tester.getRect(
      find.byKey(const Key('surface-card-$secondId')),
    );
    final viewport = tester.getRect(find.byType(Scrollable).first);
    expect(lastCard.bottom, lessThanOrEqualTo(viewport.bottom));
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(minutes: 11));
  });
  testWidgets('scrolled up, a card above the read paragraph streams a '
      'header, five rows and a chart, and the paragraph moves 0px (task 5.1)', (
    tester,
  ) async {
    final gateway = FakeSurfacesGateway()
      ..surfaces[a2uiSurfaceId] = a2uiEnvelope(_briefing(0), title: 'Briefing');
    final hook = TestDesktopAsyncEventHook();
    final rows = <Map<String, dynamic>>[
      ..._filler(),
      {'id': 20, 'role': 'user', 'content': 'Brief me on the week'},
      ..._cardRows(firstId: 21, name: 'briefing', title: 'Briefing'),
      {
        'id': 23,
        'role': 'assistant',
        'content':
            'The paragraph being read\n${List.filled(4, 'and its lines').join('\n')}',
      },
      for (var i = 0; i < 8; i++)
        {
          'id': 30 + i,
          'role': i.isEven ? 'user' : 'assistant',
          'content': 'later $i\n${List.filled(6, 'filler').join('\n')}',
        },
    ];
    await _pumpChat(tester, gateway: gateway, hook: hook, rows: () => rows);

    // Scroll up until the card's top is just above the view and the
    // paragraph below it is in view.
    final card = find.byKey(const Key('surface-card-$a2uiSurfaceId'));
    final paragraph = find.textContaining(
      'The paragraph being read',
      findRichText: true,
    );
    final viewport = tester.getRect(find.byType(Scrollable).first);
    for (var i = 0; i < 40 && card.evaluate().isEmpty; i++) {
      await tester.drag(find.byType(Scrollable).first, const Offset(0, 300));
      await tester.pumpAndSettle();
    }
    expect(card, findsOneWidget);
    final position = _position(tester);
    position.jumpTo(
      position.pixels + tester.getRect(card).top - viewport.top + 40,
    );
    await tester.pumpAndSettle();
    expect(tester.getRect(card).top, lessThan(viewport.top));
    final before = tester.getRect(paragraph.first).top;
    expect(before, inInclusiveRange(viewport.top, viewport.bottom - 100));
    final cardBefore = tester.getRect(card).height;

    for (var stage = 1; stage <= 7; stage++) {
      hook.handler!(
        StreamEvent(
          type: SurfaceEventType.snapshot,
          data: {
            'surface': _snapshotWire(
              a2uiEnvelope(
                _briefing(stage),
                title: 'Briefing',
                revision: stage + 1,
              ),
            ),
          },
        ),
      );
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(
        tester.getRect(paragraph.first).top,
        moreOrLessEquals(before, epsilon: 0.01),
        reason: 'stage $stage',
      );
    }
    await tester.pumpAndSettle();
    expect(
      tester.getRect(paragraph.first).top,
      moreOrLessEquals(before, epsilon: 0.01),
    );
    // The card grew by its header, rows and chart, and the way back to the
    // end is still there.
    expect(tester.getRect(card).height, greaterThan(cardBefore + 150));
    expect(find.text('Line item 5'), findsOneWidget);
    expect(find.bySemanticsLabel('Go to end'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('at its end after a card turn, a card that settles its height '
      '14 s later is followed: no drift off the end (hmy-lt7.20)', (
    tester,
  ) async {
    final gateway = _GatedSurfacesGateway()
      ..surfaces[a2uiSurfaceId] = a2uiEnvelope(
        a2uiCalculator(),
        title: 'Calculator',
      );
    final hook = TestDesktopAsyncEventHook();
    final rows = <Map<String, dynamic>>[
      ..._filler(),
      {'id': 20, 'role': 'user', 'content': 'Draw a calculator'},
      ..._cardRows(firstId: 21, name: 'calculator', title: 'Calculator'),
      {'id': 23, 'role': 'assistant', 'content': 'There it is.'},
    ];
    await _pumpChat(tester, gateway: gateway, hook: hook, rows: () => rows);
    final position = _position(tester);
    expect(position.pixels, position.maxScrollExtent);
    final extentBefore = position.maxScrollExtent;

    // Long after the turn and every end alignment, the card is read and
    // laid out, taller than what stood in for it.
    await tester.pump(const Duration(seconds: 14));
    gateway.gate.complete();
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpAndSettle();
    expect(find.textContaining('Sum:'), findsWidgets);
    expect(position.maxScrollExtent, greaterThan(extentBefore + 50));
    expect(position.pixels, position.maxScrollExtent);
    expect(find.text('There it is.').hitTestable(), findsOneWidget);
    expect(find.bySemanticsLabel('Go to end'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('at its end after a card turn, rows that grow 14 s later with '
      'no stream or card event are followed: no drift off the end '
      '(hmy-lt7.20)', (tester) async {
    SharedPreferences.setMockInitialValues({
      'verbose_mode': false,
      ChatDensity.preferenceKey: ChatDensity.compact.storageValue,
    });
    chatDensitySelection.value = ChatDensity.compact;
    addTearDown(() => chatDensitySelection.value = ChatDensity.comfortable);
    final gateway = FakeSurfacesGateway()
      ..surfaces[a2uiSurfaceId] = a2uiEnvelope(
        a2uiCalculator(),
        title: 'Calculator',
      );
    final hook = TestDesktopAsyncEventHook();
    final rows = <Map<String, dynamic>>[
      ..._filler(),
      {'id': 20, 'role': 'user', 'content': 'Draw a calculator'},
      ..._cardRows(firstId: 21, name: 'calculator', title: 'Calculator'),
      {'id': 23, 'role': 'assistant', 'content': 'There it is.'},
    ];
    await _pumpChat(tester, gateway: gateway, hook: hook, rows: () => rows);
    final position = _position(tester);
    expect(position.pixels, position.maxScrollExtent);
    final extentBefore = position.maxScrollExtent;

    // Long after the turn and every end alignment, the rows get taller in
    // a late layout change of their own (here the bubbles' geometry; on the
    // device, whatever settled ~14 s after the turn).
    await tester.pump(const Duration(seconds: 14));
    chatDensitySelection.value = ChatDensity.comfortable;
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpAndSettle();
    expect(position.maxScrollExtent, greaterThan(extentBefore + 20));
    expect(position.pixels, position.maxScrollExtent);
    expect(find.text('There it is.').hitTestable(), findsOneWidget);
    expect(find.bySemanticsLabel('Go to end'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(seconds: 5));
  });
}
