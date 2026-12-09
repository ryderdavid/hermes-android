// The menu of a chat with no message yet: it uses what the gateway said on
// an earlier connection in this app run, claims nothing when the gateway has
// not been heard from, and "New canvas" creates the session it needs.
import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/expressive/menu.dart';
import 'package:hermes_android/core/l10n/l10n.dart';
import 'package:hermes_android/core/screens/chat_screen.dart';
import 'package:hermes_android/core/services/capability_registry.dart';
import 'package:hermes_android/core/services/connection_manager.dart';
import 'package:hermes_android/core/services/desktop_gateway_client.dart';
import 'package:hermes_android/core/services/thread_wire.dart';
import 'package:hermes_android/core/surfaces/canvas/canvas_wire.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';
import 'package:hermes_android/core/surfaces/surfaces_preference.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_thread_gateway.dart';
import 'support/fake_voice_composer_adapter.dart';

const _mustUpdate = 'The gateway must be updated';

Map<String, dynamic> _canvasEnvelope(String title) => {
  'schema': 1,
  'surface_id': 's_00000000000a',
  'name': 'canvas_1',
  'renderer': 'canvas',
  'renderer_version': '1',
  'revision': 1,
  'title': title,
  'fallback_text': 'Empty canvas.',
  'status': 'ready',
  'actions': <String>[],
  'payload': {
    'document': {'schema': 1, 'elements': <Object>[]},
    'facts': <String, dynamic>{},
  },
  'created_at': '2026-11-28T10:00:00Z',
};

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'verbose_mode': false});
    surfacesEnabled.value = true;
    CapabilityRegistry.debugForgetRemembered();
  });
  tearDown(() => surfacesEnabled.value = false);

  testWidgets('a new chat offers what the gateway is known to serve', (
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
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(1200, 900);
    addTearDown(tester.view.reset);

    late FakeThreadGateway gateway;
    await tester.runAsync(() async {
      gateway = await FakeThreadGateway.start();
      gateway.sessionInfo = {
        'capabilities': [
          ThreadCapabilityKey.coordinatorMode,
          SurfaceCapabilityKey.surfaces,
          CanvasCapabilityKey.canvas,
          CanvasCapabilityKey.create,
        ],
      };
      gateway.handlers[SurfaceRpc.list] = (_) =>
          rpcResult({'surfaces': <Object>[], 'open_asks': <Object>[]});
      gateway.handlers[CanvasRpc.create] = (params) =>
          rpcResult({'surface': _canvasEnvelope(params['title'] as String)});
    });
    addTearDown(() => tester.runAsync(gateway.stop));

    Future<void> settle(bool Function() done) async {
      for (var i = 0; i < 150 && !done(); i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump(const Duration(milliseconds: 20));
      }
    }

    Widget chat(Key key) => MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: preferredSupportedLocales(),
      localeListResolutionCallback: resolvePreferredLocale,
      home: ChatScreen(
        key: key,
        connection: gateway.connection(),
        session: const Session(
          id: 'draft-1',
          title: 'New chat',
          model: 'fixture-model',
          source: 'api_server',
          messageCount: 0,
          isActive: true,
          preview: '',
          startedAt: 1,
          isLocalDraft: true,
        ),
        testApiClient: ApiClient(
          baseUrl: 'https://fresh-fixture.invalid',
          apiKey: 'fixture-key',
          httpClient: MockClient(
            (request) async => http.Response(
              request.url.path.endsWith('/messages')
                  ? jsonEncode({'data': <Object>[]})
                  : '{}',
              200,
              headers: {'content-type': 'application/json'},
            ),
          ),
        ),
        testVoiceComposerAdapter: FakeVoiceComposerAdapter(),
      ),
    );

    Future<void> openMenu() async {
      await tester.tap(find.byType(ExpressiveMenuButton<String>));
      await tester.pumpAndSettle();
    }

    // The gateway has not been heard from: nothing is claimed about it.
    await tester.pumpWidget(chat(const Key('first')));
    await tester.pumpAndSettle();
    await openMenu();
    expect(find.byKey(const Key('chat-menu-coordinator')), findsOneWidget);
    expect(find.text(_mustUpdate), findsNothing);
    expect(find.byKey(const Key('chat-menu-new-canvas')), findsNothing);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();

    // Another chat of this run binds a session and learns what it serves.
    await tester.runAsync(() async {
      final other = DesktopGatewayClient.fromConnection(gateway.connection());
      await other.ensureSession('stored-other');
      other.close();
    });
    expect(gateway.requestsFor('session.create'), isEmpty);

    // A new chat, before its first message.
    await tester.pumpWidget(chat(const Key('second')));
    await tester.pumpAndSettle();
    await openMenu();
    expect(find.text(_mustUpdate), findsNothing);
    expect(find.byKey(const Key('chat-menu-new-canvas')), findsOneWidget);

    await tester.tap(find.byKey(const Key('chat-menu-new-canvas')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('canvas-new-title')), 'Plan');
    await tester.tap(find.byKey(const Key('canvas-new-create')));
    await tester.pump();
    await settle(() => gateway.requestsFor(CanvasRpc.create).isNotEmpty);
    // A canvas opens with the chat in a drawer over it, at every width
    // (openspec android-canvas-chat-drawer).
    await settle(
      () => find.byKey(const Key('canvas-chat-drawer')).evaluate().isNotEmpty,
    );
    expect(tester.takeException(), isNull);
    // The session the canvas belongs to was made first.
    final methods = [for (final r in gateway.requests) r['method']];
    expect(
      methods.indexOf('session.create'),
      lessThan(methods.indexOf(CanvasRpc.create)),
    );
    expect(methods.where((m) => m == 'session.create'), hasLength(1));
    expect(find.byKey(const Key('canvas-chat-drawer')), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(minutes: 11));
  });
}
