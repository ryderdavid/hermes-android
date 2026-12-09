// "New canvas" from the chat menu, through the real title dialog: the canvas
// is created and opened without an error, with the chat in a drawer over it
// (bottom on a phone, trailing when unfolded: openspec
// android-canvas-chat-drawer).
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/expressive/menu.dart';
import 'package:hermes_android/core/l10n/l10n.dart';
import 'package:hermes_android/core/screens/chat_screen.dart';
import 'package:hermes_android/core/services/connection_manager.dart';
import 'package:hermes_android/core/surfaces/canvas/canvas_wire.dart';
import 'package:hermes_android/core/surfaces/surfaces_preference.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_canvas.dart';
import 'support/fake_voice_composer_adapter.dart';

http.Client _history() => MockClient((request) async {
  final rows = [
    {'id': 1, 'role': 'user', 'content': 'Hello'},
    {'id': 2, 'role': 'assistant', 'content': 'Hi.'},
  ];
  return http.Response(
    request.url.path.endsWith('/messages') ? jsonEncode({'data': rows}) : '{}',
    200,
    headers: {'content-type': 'application/json'},
  );
});

Future<FakeCanvasGateway> _pumpChat(WidgetTester tester, Size size) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  const picker = MethodChannel('plugins.flutter.io/image_picker');
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(picker, (_) async => null);
  addTearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(picker, null),
  );
  final gateway = FakeCanvasGateway(document: pageSampleDocument())
    ..canCreateCanvas = true;
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: preferredSupportedLocales(),
      localeListResolutionCallback: resolvePreferredLocale,
      home: ChatScreen(
        connection: SavedConnection(
          id: 'canvas-fixture',
          label: 'Canvas fixture',
          host: 'canvas-fixture.invalid',
          port: 8642,
          apiKey: 'fixture-key',
        ),
        session: const Session(
          id: 'canvas-session',
          title: 'Canvas chat',
          model: 'fixture-model',
          source: 'api_server',
          messageCount: 2,
          isActive: true,
          preview: '',
          startedAt: 1,
        ),
        testApiClient: ApiClient(
          baseUrl: 'https://canvas-fixture.invalid',
          apiKey: 'fixture-key',
          httpClient: _history(),
        ),
        testVoiceComposerAdapter: FakeVoiceComposerAdapter(),
        testSurfacesGateway: gateway,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return gateway;
}

Future<void> _createFromMenu(WidgetTester tester, String title) async {
  await tester.tap(find.byType(ExpressiveMenuButton<String>));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('chat-menu-new-canvas')));
  await tester.pumpAndSettle();
  expect(find.byKey(const Key('canvas-new-dialog')), findsOneWidget);
  await tester.enterText(find.byKey(const Key('canvas-new-title')), title);
  await tester.pump();
  await tester.tap(find.byKey(const Key('canvas-new-create')));
  // Frame by frame through the dialog's exit, as a device draws it.
  for (var i = 0; i < 40; i++) {
    await tester.pump(const Duration(milliseconds: 16));
    expect(tester.takeException(), isNull, reason: 'frame $i');
  }
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'verbose_mode': false});
    surfacesEnabled.value = true;
  });
  tearDown(() => surfacesEnabled.value = false);

  for (final (name, size) in [
    ('over the chat', const Size(412, 892)),
    ('beside the chat', const Size(1200, 900)),
  ]) {
    testWidgets('New canvas through the dialog opens it $name', (tester) async {
      final gateway = await _pumpChat(tester, size);
      await _createFromMenu(tester, 'Release plan');

      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('canvas-new-dialog')), findsNothing);
      expect(gateway.paramsOf(CanvasRpc.create), hasLength(1));
      expect(
        gateway.paramsOf(CanvasRpc.create).single['title'],
        'Release plan',
      );
      expect(find.byKey(const Key('workspace-fullscreen')), findsOneWidget);
      expect(find.byKey(const Key('canvas-chat-drawer')), findsOneWidget);
      expect(find.text('Release plan'), findsWidgets);
    });
  }

  testWidgets('the keyboard is closed once the new canvas is created', (
    tester,
  ) async {
    await _pumpChat(tester, const Size(1200, 900));
    // The owner was typing: the composer has the keyboard.
    await tester.showKeyboard(find.byType(TextField).last);
    await tester.pump();
    expect(tester.testTextInput.isVisible, isTrue);

    await _createFromMenu(tester, 'Release plan');
    expect(find.byKey(const Key('canvas-chat-drawer')), findsOneWidget);
    expect(tester.testTextInput.isVisible, isFalse);
    final focus = FocusManager.instance.primaryFocus?.context;
    expect(focus?.findAncestorWidgetOfExactType<EditableText>(), isNull);
    expect(tester.takeException(), isNull);
  });
}
