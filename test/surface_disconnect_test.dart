// A card the app has drawn stays drawn, with what the owner typed, when the
// socket drops, when the history is read again (with or without the row's
// display_metadata) and when the chat reconnects. It is replaced only by a
// newer revision or a removal.
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/l10n/l10n.dart';
import 'package:hermes_android/core/screens/chat_screen.dart';
import 'package:hermes_android/core/services/connection_manager.dart';
import 'package:hermes_android/core/services/ws_client.dart';
import 'package:hermes_android/core/surfaces/chat_surfaces_binding.dart';
import 'package:hermes_android/core/surfaces/surface_local_state_store.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';
import 'package:hermes_android/core/surfaces/surfaces_preference.dart';
import 'package:hermes_android/core/utils/chat_display_items.dart';
import 'package:hermes_android/core/widgets/turn_fold.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/a2ui_payloads.dart';
import 'support/fake_surfaces.dart';
import 'support/fake_voice_composer_adapter.dart';
import 'support/l10n_test_utils.dart';
import 'support/either_material.dart';

const _cardKey = Key('surface-card-$a2uiSurfaceId');

SurfaceEnvelope _calculator({int revision = 1}) => a2uiEnvelope(
  a2uiCalculator(),
  revision: revision,
  title: 'Calculator',
  fallbackText: '2 + 3 = 5',
);

Map<String, dynamic> _wire(SurfaceEnvelope surface) => {
  'schema': 1,
  'surface_id': surface.surfaceId,
  'name': surface.name,
  'renderer': surface.renderer,
  'renderer_version': surface.rendererVersion,
  'catalog_id': surface.catalogId,
  'revision': surface.revision,
  'title': surface.title,
  'fallback_text': surface.fallbackText,
  'status': surface.status.wire,
  'actions': surface.actions,
  'payload': surface.payload,
};

const _user = {'id': 1, 'role': 'user', 'content': 'Add two numbers'};
const _callingAssistant = {
  'id': 2,
  'role': 'assistant',
  'content': 'Here is a calculator.',
  'tool_calls': [
    {
      'id': 'call_1',
      'type': 'function',
      'function': {'name': 'ui_render', 'arguments': '{}'},
    },
  ],
};
const _closingAssistant = {
  'id': 4,
  'role': 'assistant',
  'content': 'Change the numbers as you like.',
};

Map<String, dynamic> _toolRow({required bool metadata}) => {
  'id': 3,
  'role': 'tool',
  'tool_call_id': 'call_1',
  'tool_name': 'ui_render',
  'content': 'Surface calculator shown.',
  'display_kind': 'ui_surface',
  if (metadata)
    'display_metadata': {
      'surface_id': a2uiSurfaceId,
      'name': 'calculator',
      'renderer': 'a2ui',
      'revision': 1,
      'title': 'Calculator',
      'status': 'ready',
      'fallback_text': '2 + 3 = 5',
    },
};

/// The transcript as the chat builds it, over a row list a test replaces to
/// stand for a history read.
class _Transcript extends StatelessWidget {
  const _Transcript({required this.binding, required this.rows});

  final ChatSurfacesBinding binding;
  final ValueNotifier<List<Map<String, dynamic>>> rows;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([binding, rows]),
    builder: (context, _) {
      final items = buildChatDisplayItems(
        messages: rows.value,
        surfaces: binding.active,
        liveSurfaces: binding.liveSurfaces,
        surfaceToolCalls: binding.surfaceToolCalls,
      );
      return ListView(
        children: [
          for (final item in items)
            binding.buildItem(context, item) ??
                Text(
                  item is Map ? '${item['_display_content']}' : 'row:$item',
                  key: ValueKey<Object>(item),
                ),
        ],
      );
    },
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'verbose_mode': false});
    surfacesEnabled.value = true;
  });
  tearDown(() => surfacesEnabled.value = false);

  testWidgets(
    'a drawn card survives a drop, history reads and a reconnect, with its '
    'local values',
    (tester) async {
      final gateway = FakeSurfacesGateway()
        ..surfaces[a2uiSurfaceId] = _calculator();
      final binding = ChatSurfacesBinding(
        gateway: gateway,
        localState: SurfaceLocalStateStore(
          scope: 'disconnect-test',
          preferences: SharedPreferences.getInstance(),
          debounce: const Duration(milliseconds: 10),
        ),
      );
      addTearDown(binding.dispose);
      final rows = ValueNotifier<List<Map<String, dynamic>>>([
        _user,
        {..._callingAssistant}..remove('tool_calls'),
      ]);
      addTearDown(rows.dispose);
      await tester.pumpWidget(
        testAppWithL10n(
          Scaffold(
            body: _Transcript(binding: binding, rows: rows),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(_cardKey), findsNothing);

      // The card arrives live, tied to its tool call.
      binding
        ..applyEvent(SurfaceEventType.snapshot, {
          'surface': _wire(_calculator()),
        }, anchor: () => 1)
        ..noteToolEvent('tool.complete', {
          'name': 'ui_render',
          'tool_id': 'call_1',
          'result': {'surface_id': a2uiSurfaceId},
        }, anchor: () => 1);
      await tester.pumpAndSettle();
      expect(find.byKey(_cardKey), findsOneWidget);
      expect(find.text('Sum: 5'), findsOneWidget);

      await tester.enterText(anyTextField.at(0), '10');
      await tester.pump();
      expect(find.text('Sum: 13'), findsOneWidget);

      // The socket drops: the gateway's advertisement is forgotten.
      gateway.supported = false;
      await tester.pumpAndSettle();
      expect(binding.active, isTrue);
      expect(find.byKey(_cardKey), findsOneWidget);
      expect(find.text('Sum: 13'), findsOneWidget);

      // It still computes on the device, and asks the gateway for nothing.
      final readsBefore = gateway.reads.length;
      await tester.enterText(anyTextField.at(1), '2.5');
      await tester.pump();
      expect(find.text('Sum: 12.5'), findsOneWidget);
      expect(gateway.reads.length, readsBefore);
      expect(gateway.actions, isEmpty);

      // The history is read again. First the row arrives without its
      // display_metadata (an endpoint that drops it), then with it, then
      // without it again: the surface held for that tool call stays.
      for (final metadata in [false, true, false]) {
        rows.value = [
          _user,
          _callingAssistant,
          _toolRow(metadata: metadata),
          _closingAssistant,
        ];
        await tester.pumpAndSettle();
        expect(find.byKey(_cardKey), findsOneWidget, reason: '$metadata');
        expect(find.text('Sum: 12.5'), findsOneWidget, reason: '$metadata');
        // Once, in the row's place: between the two assistant texts.
        final card = tester.getTopLeft(find.byKey(_cardKey)).dy;
        expect(
          tester.getTopLeft(find.text('Here is a calculator.')).dy,
          lessThan(card),
        );
        expect(
          card,
          lessThan(
            tester.getTopLeft(find.text('Change the numbers as you like.')).dy,
          ),
        );
      }

      // Reconnect: the surface is read again and is the same revision.
      gateway.supported = true;
      binding.onSessionBound();
      await tester.pumpAndSettle();
      expect(gateway.reads, contains(a2uiSurfaceId));
      expect(find.text('Sum: 12.5'), findsOneWidget);

      // Only a newer revision with other content replaces what is drawn.
      binding.applyEvent(SurfaceEventType.snapshot, {
        'surface': _wire(
          a2uiEnvelope(
            a2uiCalculator(a: 4),
            revision: 2,
            title: 'Calculator',
            fallbackText: '4 + 3 = 7',
          ),
        ),
      });
      await tester.pumpAndSettle();
      expect(find.text('Sum: 7'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'a row first seen with metadata keeps its card when a later read drops '
    'the metadata',
    (tester) async {
      final gateway = FakeSurfacesGateway()
        ..surfaces[a2uiSurfaceId] = _calculator();
      final binding = ChatSurfacesBinding(
        gateway: gateway,
        localState: SurfaceLocalStateStore(
          scope: 'disconnect-test-2',
          preferences: SharedPreferences.getInstance(),
          debounce: const Duration(milliseconds: 10),
        ),
      );
      addTearDown(binding.dispose);
      final rows = ValueNotifier<List<Map<String, dynamic>>>([
        _user,
        _callingAssistant,
        _toolRow(metadata: true),
        _closingAssistant,
      ]);
      addTearDown(rows.dispose);
      await tester.pumpWidget(
        testAppWithL10n(
          Scaffold(
            body: _Transcript(binding: binding, rows: rows),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Sum: 5'), findsOneWidget);
      await tester.enterText(anyTextField.at(0), '7');
      await tester.pump();
      expect(find.text('Sum: 10'), findsOneWidget);

      gateway.supported = false;
      rows.value = [
        _user,
        _callingAssistant,
        _toolRow(metadata: false),
        _closingAssistant,
      ];
      await tester.pumpAndSettle();
      expect(find.byKey(_cardKey), findsOneWidget);
      expect(find.text('Sum: 10'), findsOneWidget);
    },
  );

  testWidgets('in the chat screen a live card stays when the socket drops', (
    tester,
  ) async {
    const picker = MethodChannel('plugins.flutter.io/image_picker');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(picker, (_) async => null);
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(picker, null),
    );
    final gateway = FakeSurfacesGateway()
      ..surfaces[a2uiSurfaceId] = _calculator();
    final hook = TestDesktopAsyncEventHook();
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
            messageCount: 2,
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
                      ? {
                          'data': [
                            _user,
                            {'id': 2, 'role': 'assistant', 'content': 'Here.'},
                          ],
                        }
                      : <String, dynamic>{},
                ),
                200,
                headers: {'content-type': 'application/json'},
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

    hook.handler!(
      StreamEvent(
        type: SurfaceEventType.snapshot,
        data: {'surface': _wire(_calculator())},
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(_cardKey), findsOneWidget);
    expect(find.text('Sum: 5'), findsOneWidget);

    gateway.supported = false;
    await tester.pumpAndSettle();
    expect(find.byKey(_cardKey), findsOneWidget);
    expect(find.byType(TurnFoldLine), findsNothing);
    await tester.enterText(anyTextField.first, '40');
    await tester.pump();
    expect(find.text('Sum: 43'), findsOneWidget);
    expect(gateway.actions, isEmpty);
    expect(tester.takeException(), isNull);
  });
}
