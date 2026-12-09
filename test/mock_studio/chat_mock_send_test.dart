// hmy-b9hc.4.8: the owner's comments on a mock go out through the real
// ChatScreen (_sendMockComments): one prompt.submit with the numbered text
// and its surface_context, and back to the tray when the gateway refuses
// the written prompt.
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/l10n/l10n.dart';
import 'package:hermes_android/core/screens/chat_screen.dart';
import 'package:hermes_android/core/services/connection_manager.dart';
import 'package:hermes_android/core/services/ws_client.dart';
import 'package:hermes_android/core/surfaces/mock/mock_binding.dart';
import 'package:hermes_android/core/surfaces/mock/mock_wire.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';
import 'package:hermes_android/core/surfaces/surfaces_preference.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fake_surfaces.dart';
import '../support/fake_voice_composer_adapter.dart';
import 'fake_mock_gateway.dart';
import 'fake_studio_page.dart';

const _mockId = 's_m0c4d1e5f6a7';

/// One test gateway for both surfaces and mocks, as the desktop gateway is.
class _Gateways extends FakeSurfacesGateway implements MockGateway {
  final mocks = FakeMockGateway();

  @override
  bool get mockSupported => mocks.mockSupported;

  @override
  Future<Uint8List> getPoster(String surfaceId, String posterId) =>
      mocks.getPoster(surfaceId, posterId);

  @override
  Future<List<MockFinding>> waive({
    required String surfaceId,
    required String rule,
    required String reason,
  }) => mocks.waive(surfaceId: surfaceId, rule: rule, reason: reason);

  @override
  Future<({List<MockFinding> failures, String? surfaceId})> waiveFirstRender({
    required String name,
    required String rule,
    required String reason,
  }) => mocks.waiveFirstRender(name: name, rule: rule, reason: reason);

  @override
  Future<void> unwaive({required String surfaceId, required String rule}) =>
      mocks.unwaive(surfaceId: surfaceId, rule: rule);

  @override
  Future<void> setTargets({
    required String surfaceId,
    required List<String> targets,
  }) => mocks.setTargets(surfaceId: surfaceId, targets: targets);
}

class _Submit {
  final texts = <String>[];
  final contexts = <Map<String, dynamic>?>[];

  /// Throws this after the prompt was written, as a gateway refusal does.
  Object? refuseWith;

  Future<void> call({
    required String sessionId,
    required String text,
    required StreamCallback onEvent,
    required void Function() onSent,
  }) async {
    texts.add(text);
    onSent();
    final error = refuseWith;
    if (error != null) throw error;
  }
}

Future<ChatMockBinding> _pumpChat(WidgetTester tester, _Submit submit) async {
  const picker = MethodChannel('plugins.flutter.io/image_picker');
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(picker, (_) async => null);
  addTearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(picker, null),
  );
  final hook = TestDesktopAsyncEventHook();
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: preferredSupportedLocales(),
      localeListResolutionCallback: resolvePreferredLocale,
      home: ChatScreen(
        connection: SavedConnection(
          id: 'mock-send',
          label: 'Mock send',
          host: 'mock-send.invalid',
          port: 8642,
          apiKey: 'fixture-key',
        ),
        session: const Session(
          id: 'mock-session',
          title: 'Mock chat',
          model: 'fixture-model',
          source: 'api_server',
          messageCount: 2,
          isActive: true,
          preview: '',
          startedAt: 1,
        ),
        testApiClient: ApiClient(
          baseUrl: 'https://mock-send.invalid',
          apiKey: 'fixture-key',
          httpClient: MockClient((request) async {
            final rows = request.url.path.endsWith('/messages')
                ? [
                    {'id': 1, 'role': 'user', 'content': 'Mock it'},
                    {'id': 2, 'role': 'assistant', 'content': 'Here it is.'},
                  ]
                : null;
            return http.Response(
              jsonEncode(rows == null ? {} : {'data': rows}),
              200,
              headers: {'content-type': 'application/json'},
            );
          }),
        ),
        testVoiceComposerAdapter: FakeVoiceComposerAdapter(),
        testSurfacesGateway: _Gateways(),
        testDesktopAsyncEventHook: hook,
        testRemotePromptSubmit: submit.call,
        testRemotePromptSurfaceContext: submit.contexts.add,
      ),
    ),
  );
  await tester.pumpAndSettle();
  // The mock arrives live; its card gives the chat's mock binding.
  hook.handler!(
    StreamEvent(
      type: SurfaceEventType.snapshot,
      data: {'surface': mockEnvelopeJson()},
    ),
  );
  await tester.pumpAndSettle();
  return tester.widget<MockScope>(find.byType(MockScope).first).binding;
}

String _composerText(WidgetTester tester) =>
    tester.widget<TextField>(find.byType(TextField).first).controller!.text;

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'verbose_mode': false});
    surfacesEnabled.value = true;
  });
  tearDown(() => surfacesEnabled.value = false);

  testWidgets('comments go out as one prompt.submit with surface_context', (
    tester,
  ) async {
    final submit = _Submit();
    final binding = await _pumpChat(tester, submit);
    expect(binding.canSend, isTrue);
    final comments = binding.commentsFor(_mockId);
    await tester.runAsync(() async {
      while (!comments.loaded) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
    });
    comments
      ..add(mid: 'row_2', label: 'Rotate the key', text: 'Make it red')
      ..add(mid: 'row_3', label: 'Ship the build', text: 'Shorter label');
    final send = comments.buildSend(revision: 2)!;

    final sent = binding.sendComments(comments, send);
    await tester.pumpAndSettle();
    expect(await sent, isTrue);

    expect(submit.texts.single, '1. Make it red\n2. Shorter label');
    expect(submit.contexts.single, {
      'surface_id': _mockId,
      'revision': 2,
      'comments': [
        {'n': 1, 'element_id': 'row_2', 'label': 'Rotate the key'},
        {'n': 2, 'element_id': 'row_3', 'label': 'Ship the build'},
      ],
    });
    expect(comments.drafts, isEmpty);
    expect(comments.open.map((c) => c.n), [1, 2]);
    // The user's bubble shows the numbered text.
    expect(
      find.textContaining('Make it red', findRichText: true),
      findsWidgets,
    );
  });

  testWidgets('a gateway refusal after the prompt was written puts the '
      'comments back in the tray, not the composer', (tester) async {
    final submit = _Submit()
      ..refuseWith = JsonRpcError('prompt.submit', 'session busy', code: 4009);
    final binding = await _pumpChat(tester, submit);
    final comments = binding.commentsFor(_mockId);
    await tester.runAsync(() async {
      while (!comments.loaded) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
    });
    comments
      ..add(mid: 'row_2', label: 'Rotate the key', text: 'Make it red')
      ..add(mid: 'row_3', label: 'Ship the build', text: 'Shorter label');
    final send = comments.buildSend(revision: 2)!;

    final sent = binding.sendComments(comments, send);
    await tester.pumpAndSettle();
    // The prompt was written, so the send first counted as sent.
    expect(await sent, isTrue);
    expect(submit.texts, hasLength(1));

    expect(comments.drafts.map((d) => d.text), [
      'Make it red',
      'Shorter label',
    ]);
    expect(comments.open, isEmpty);
    // Sent again, they keep their numbers.
    expect(comments.draftNumber(comments.drafts.first), 1);
    expect(_composerText(tester), isEmpty);
    // The local turn is taken back: no bubble of the refused text.
    expect(
      find.textContaining('Make it red', findRichText: true),
      findsNothing,
    );
    await tester.pump(const Duration(seconds: 10));
  });
}
