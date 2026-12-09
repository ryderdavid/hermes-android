// UI surfaces in the real ChatScreen: a history row drawn as a card in its
// place, a live surface, and the chat left untouched when the setting is off
// or the gateway does not serve surfaces.
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/l10n/l10n.dart';
import 'package:hermes_android/core/screens/chat_screen.dart';
import 'package:hermes_android/core/services/connection_manager.dart';
import 'package:hermes_android/core/services/ws_client.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';
import 'package:hermes_android/core/surfaces/surfaces_preference.dart';
import 'package:hermes_android/core/widgets/turn_fold.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_surfaces.dart';
import 'support/fake_voice_composer_adapter.dart';

const _cardKey = Key('surface-card-$fakeSurfaceId');

final _history = <Map<String, dynamic>>[
  {'id': 1, 'role': 'user', 'content': 'Compare the three options'},
  {
    'id': 2,
    'role': 'assistant',
    'content': 'Looking at them now.',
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
    'content': 'Surface option_compare shown.',
    'display_kind': 'ui_surface',
    'display_metadata': {
      'surface_id': fakeSurfaceId,
      'name': 'option_compare',
      'renderer': 'fake',
      'revision': 3,
      'title': 'Option comparison',
      'status': 'ready',
      'fallback_text': 'Three options; B is cheapest.',
    },
  },
  {'id': 4, 'role': 'assistant', 'content': 'B is the one to pick.'},
];

http.Client _fixtureClient(List<Map<String, dynamic>> rows) {
  return MockClient((request) async {
    if (request.url.path.endsWith('/messages')) {
      return http.Response(
        jsonEncode({'data': rows}),
        200,
        headers: {'content-type': 'application/json'},
      );
    }
    return http.Response(
      '{}',
      200,
      headers: {'content-type': 'application/json'},
    );
  });
}

Future<void> _pumpChat(
  WidgetTester tester, {
  required FakeSurfacesGateway gateway,
  List<Map<String, dynamic>>? rows,
  TestDesktopAsyncEventHook? asyncHook,
}) async {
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
          httpClient: _fixtureClient(rows ?? _history),
        ),
        testVoiceComposerAdapter: FakeVoiceComposerAdapter(),
        testSurfacesGateway: gateway,
        testDesktopAsyncEventHook: asyncHook,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

double _top(WidgetTester tester, Finder finder) => tester.getTopLeft(finder).dy;

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'verbose_mode': false});
    surfacesEnabled.value = true;
  });
  tearDown(() => surfacesEnabled.value = false);

  testWidgets('a history row is drawn as a card in its place', (tester) async {
    final gateway = FakeSurfacesGateway()
      ..surfaces[fakeSurfaceId] = fakeEnvelope(revision: 3);
    await _pumpChat(tester, gateway: gateway);

    expect(tester.takeException(), isNull);
    expect(find.byKey(_cardKey), findsOneWidget);
    expect(find.text('Option comparison'), findsOneWidget);
    // No renderer for it in this build: the fallback text is shown.
    expect(find.text('Three options; B is cheapest. (as of 14:02)'), findsOne);
    expect(gateway.reads, [fakeSurfaceId]);

    // The surface was the turn's only tool row, so nothing is folded and
    // the card sits between the two texts.
    expect(find.byType(TurnFoldLine), findsNothing);
    final card = _top(tester, find.byKey(_cardKey));
    expect(_top(tester, find.text('Looking at them now.')), lessThan(card));
    expect(card, lessThan(_top(tester, find.text('B is the one to pick.'))));
  });

  testWidgets('a turn a local model answered in text only says so once', (
    tester,
  ) async {
    // surface-guardrails-and-baseline 2.3: the refused call's tool row is
    // marked `text_only` (contract section 6); no card, one line under the
    // reply.
    final rows = [
      _history[0],
      _history[1],
      {
        'id': 3,
        'role': 'tool',
        'tool_call_id': 'call_1',
        'tool_name': 'ui_render',
        'content': '{"ok": false, "reason": "local_model"}',
        'display_metadata': {'text_only': true},
      },
      _history[3],
    ];
    await _pumpChat(tester, gateway: FakeSurfacesGateway(), rows: rows);

    expect(tester.takeException(), isNull);
    expect(find.byKey(_cardKey), findsNothing);
    final mark = find.text('Answered by a local model, text only');
    expect(mark, findsOneWidget);
    expect(
      _top(tester, find.text('B is the one to pick.')),
      lessThan(_top(tester, mark)),
    );
    final text = tester.widget<Text>(mark);
    final theme = Theme.of(tester.element(mark));
    expect(text.style?.color, theme.colorScheme.onSurfaceVariant);
    expect(text.style?.fontSize, theme.textTheme.bodySmall?.fontSize);
  });

  testWidgets('a cloud turn with a card shows no text-only mark', (
    tester,
  ) async {
    final gateway = FakeSurfacesGateway()
      ..surfaces[fakeSurfaceId] = fakeEnvelope(revision: 3);
    await _pumpChat(tester, gateway: gateway);
    expect(find.byKey(_cardKey), findsOneWidget);
    expect(find.text('Answered by a local model, text only'), findsNothing);
  });

  testWidgets('with the setting off the row is an ordinary tool row', (
    tester,
  ) async {
    surfacesEnabled.value = false;
    final gateway = FakeSurfacesGateway()
      ..surfaces[fakeSurfaceId] = fakeEnvelope(revision: 3);
    await _pumpChat(tester, gateway: gateway);

    expect(find.byKey(_cardKey), findsNothing);
    expect(find.text('Option comparison'), findsNothing);
    expect(gateway.reads, isEmpty);
    expect(find.byType(TurnFoldLine), findsOneWidget);
    expect(find.text('B is the one to pick.'), findsOneWidget);
  });

  testWidgets('on a gateway without ui.surfaces nothing changes', (
    tester,
  ) async {
    final gateway = FakeSurfacesGateway(supported: false);
    final hook = TestDesktopAsyncEventHook();
    await _pumpChat(tester, gateway: gateway, asyncHook: hook);

    expect(find.byKey(_cardKey), findsNothing);
    expect(find.byType(TurnFoldLine), findsOneWidget);

    // A stray surface event is dropped without effect.
    hook.handler!(
      StreamEvent(
        type: SurfaceEventType.snapshot,
        data: {'surface': _wire(fakeEnvelope())},
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(_cardKey), findsNothing);
    expect(gateway.reads, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the card appears once the gateway advertises surfaces', (
    tester,
  ) async {
    final gateway = FakeSurfacesGateway(supported: false)
      ..surfaces[fakeSurfaceId] = fakeEnvelope(revision: 3);
    await _pumpChat(tester, gateway: gateway);
    expect(find.byKey(_cardKey), findsNothing);

    gateway.supported = true;
    await tester.pumpAndSettle();
    expect(find.byKey(_cardKey), findsOneWidget);
  });

  testWidgets('a card that arrives while the transcript is at its end is '
      'scrolled into view; one that arrives while scrolled up is not', (
    tester,
  ) async {
    final gateway = FakeSurfacesGateway();
    final hook = TestDesktopAsyncEventHook();
    await _pumpChat(
      tester,
      gateway: gateway,
      asyncHook: hook,
      rows: [
        for (var i = 0; i < 12; i++)
          {
            'id': i + 1,
            'role': i.isEven ? 'user' : 'assistant',
            'content': 'message $i\n${List.filled(6, 'filler').join('\n')}',
          },
      ],
    );
    final position = tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position;
    expect(position.maxScrollExtent, greaterThan(400));
    expect(position.pixels, position.maxScrollExtent);

    void arrive(String id) => hook.handler!(
      StreamEvent(
        type: SurfaceEventType.snapshot,
        data: {
          'surface': {..._wire(fakeEnvelope()), 'surface_id': id},
        },
      ),
    );

    final before = position.maxScrollExtent;
    arrive(fakeSurfaceId);
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(position.maxScrollExtent, greaterThan(before));
    expect(position.pixels, position.maxScrollExtent);
    final card = tester.getRect(find.byKey(_cardKey));
    final viewport = tester.getRect(find.byType(Scrollable).first);
    expect(card.bottom, lessThanOrEqualTo(viewport.bottom));

    // Scrolled up by hand: the next card moves nothing.
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 500));
    await tester.pump();
    final held = position.pixels;
    expect(held, lessThan(position.maxScrollExtent - 300));
    arrive('s_00000000beef');
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(position.pixels, held);
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('a live surface is shown and follows its updates', (
    tester,
  ) async {
    final gateway = FakeSurfacesGateway();
    final hook = TestDesktopAsyncEventHook();
    await _pumpChat(
      tester,
      gateway: gateway,
      asyncHook: hook,
      rows: [
        {'id': 1, 'role': 'user', 'content': 'Compare the three options'},
        {'id': 2, 'role': 'assistant', 'content': 'Here they are.'},
      ],
    );
    expect(find.byKey(_cardKey), findsNothing);

    hook.handler!(
      StreamEvent(
        type: SurfaceEventType.snapshot,
        data: {'surface': _wire(fakeEnvelope(status: SurfaceStatus.streaming))},
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.byKey(_cardKey), findsOneWidget);
    expect(find.text('Option comparison'), findsOneWidget);
    expect(
      _top(tester, find.text('Here they are.')),
      lessThan(_top(tester, find.byKey(_cardKey))),
    );

    hook.handler!(
      StreamEvent(
        type: SurfaceEventType.removed,
        data: {'surface_id': fakeSurfaceId, 'revision': 2},
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text('This card was removed.'), findsOneWidget);
    // Its title and text are still in the transcript.
    expect(find.text('Option comparison'), findsOneWidget);
    expect(find.text('Three options; B is cheapest. (as of 14:02)'), findsOne);
    expect(gateway.reads, isEmpty);
    expect(tester.takeException(), isNull);
  });
}

Map<String, dynamic> _wire(SurfaceEnvelope surface) => {
  'schema': 1,
  'surface_id': surface.surfaceId,
  'name': surface.name,
  'renderer': surface.renderer,
  'renderer_version': surface.rendererVersion,
  'revision': surface.revision,
  'title': surface.title,
  'fallback_text': surface.fallbackText,
  'status': surface.status.wire,
  'actions': surface.actions,
  'payload': surface.payload,
};
