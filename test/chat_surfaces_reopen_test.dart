// A chat opened a second time in one app run: its own gateway client must
// connect, learn the surfaces capability and draw the chat's cards, without
// a message being sent first.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/l10n/l10n.dart';
import 'package:hermes_android/core/models/chat_connection_status.dart';
import 'package:hermes_android/core/screens/chat_screen.dart';
import 'package:hermes_android/core/services/connection_manager.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';
import 'package:hermes_android/core/surfaces/surfaces_preference.dart';
import 'package:hermes_android/core/widgets/chat_context_header.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/a2ui_payloads.dart';
import 'support/fake_thread_gateway.dart';
import 'support/fake_voice_composer_adapter.dart';

const _sessionId = 'stored-reopen';
const _cardKey = Key('surface-card-$a2uiSurfaceId');

Map<String, dynamic> _wireEnvelope() => {
  'schema': 1,
  'surface_id': a2uiSurfaceId,
  'name': 'calculator',
  'renderer': 'a2ui',
  'renderer_version': '1.0',
  'catalog_id': hermesCatalogId,
  'revision': 1,
  'title': 'Calculator',
  'fallback_text': '2 + 3 = 5',
  'status': 'ready',
  'actions': <String>[],
  'payload': {'messages': a2uiCalculator()},
};

final _history = <Map<String, dynamic>>[
  {'id': 1, 'role': 'user', 'content': 'Draw a calculator'},
  {
    'id': 2,
    'role': 'assistant',
    'content': '',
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
    'content': 'Surface calculator shown.',
    'display_kind': 'ui_surface',
    'display_metadata': {
      'surface_id': a2uiSurfaceId,
      'name': 'calculator',
      'renderer': 'a2ui',
      'revision': 1,
      'title': 'Calculator',
      'status': 'ready',
      'fallback_text': '2 + 3 = 5',
    },
  },
  {'id': 4, 'role': 'assistant', 'content': 'Calculator drawn.'},
];

http.Client _fixtureClient() => MockClient((request) async {
  if (request.url.path.endsWith('/messages')) {
    return http.Response(
      jsonEncode({'data': _history}),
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

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'verbose_mode': false});
    surfacesEnabled.value = true;
  });
  tearDown(() => surfacesEnabled.value = false);

  testWidgets('a chat opened again connects and draws its cards', (
    tester,
  ) async {
    final previousOverrides = HttpOverrides.current;
    HttpOverrides.global = null;
    addTearDown(() => HttpOverrides.global = previousOverrides);
    const picker = MethodChannel('plugins.flutter.io/image_picker');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(picker, (_) async => null);
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(picker, null),
    );

    late FakeThreadGateway gateway;
    await tester.runAsync(() async {
      gateway = await FakeThreadGateway.start();
      gateway.sessionInfo = {
        'capabilities': [
          SurfaceCapabilityKey.surfaces,
          SurfaceCapabilityKey.a2ui,
        ],
      };
      gateway.handlers[SurfaceRpc.get] = (_) =>
          rpcResult({'surface': _wireEnvelope()});
      gateway.handlers[SurfaceRpc.list] = (_) =>
          rpcResult({'surfaces': <Object>[], 'open_asks': <Object>[]});
    });
    addTearDown(() => tester.runAsync(gateway.stop));

    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigator,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: preferredSupportedLocales(),
        localeListResolutionCallback: resolvePreferredLocale,
        home: const Scaffold(body: Text('home')),
      ),
    );

    Future<void> settle(bool Function() done) async {
      for (var i = 0; i < 150 && !done(); i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump(const Duration(milliseconds: 20));
      }
    }

    Future<void> openChat() async {
      navigator.currentState!.push(
        MaterialPageRoute<void>(
          builder: (_) => ChatScreen(
            connection: gateway.connection(),
            session: const Session(
              id: _sessionId,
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
              httpClient: _fixtureClient(),
            ),
            testVoiceComposerAdapter: FakeVoiceComposerAdapter(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
    }

    ChatConnectionStatus status() => tester
        .widget<ChatContextHeader>(find.byType(ChatContextHeader))
        .connectionStatus;

    for (final visit in ['first', 'second']) {
      final resumesBefore = gateway.requestsFor('session.resume').length;
      await openChat();
      await settle(() => find.textContaining('Sum:').evaluate().isNotEmpty);
      expect(tester.takeException(), isNull, reason: visit);
      expect(
        gateway.requestsFor('session.resume').length,
        greaterThan(resumesBefore),
        reason: '$visit open binds the session',
      );
      expect(status(), ChatConnectionStatus.connected, reason: visit);
      expect(find.byKey(_cardKey), findsOneWidget, reason: visit);
      if (visit == 'first') {
        expect(find.text('Sum: 5'), findsOneWidget);
        await tester.enterText(find.byType(TextField).at(0), '10');
        await tester.pump();
        expect(find.text('Sum: 13'), findsOneWidget);
        // Past the store's debounce, so the edit is written.
        await tester.pump(const Duration(seconds: 1));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
      } else {
        // What was typed is still there when the chat is opened again.
        await settle(() => find.text('Sum: 13').evaluate().isNotEmpty);
        expect(find.text('Sum: 13'), findsOneWidget);
      }
      navigator.currentState!.pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(ChatScreen), findsNothing);
    }
    // Timers the closed clients left in the test's clock.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(minutes: 11));
  });
}
