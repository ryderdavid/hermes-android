import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/screens/chat_screen.dart';
import 'package:hermes_android/core/screens/workspace_screen.dart';
import 'package:hermes_android/core/services/connection_manager.dart';
import 'package:hermes_android/core/widgets/chat_composer.dart';
import 'package:hermes_android/core/widgets/hermes_shell.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fake_voice_composer_adapter.dart';
import '../support/fixture_gateway.dart';
import 'golden_harness.dart';

SavedConnection _connection(String id) => SavedConnection(
  id: id,
  label: 'Miniserver',
  host: 'fixture.example',
  port: 8642,
  apiKey: 'fixture-key',
);

ChatScreen _chat(http.Client client) => ChatScreen(
  connection: _connection('golden-chat'),
  session: const Session(
    id: 'chat-0',
    title: 'Nightly backup',
    model: 'gpt-oss-20b',
    source: 'gateway',
    messageCount: 3,
    isActive: false,
    preview: '',
    startedAt: 1,
  ),
  testApiClient: ApiClient(
    baseUrl: 'http://fixture.example',
    apiKey: 'fixture-key',
    httpClient: client,
  ),
  testVoiceComposerAdapter: FakeVoiceComposerAdapter(),
);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    // ChatScreen asks image_picker for a lost capture on start.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/image_picker'),
          (_) async => null,
        );
  });

  for (final variant in goldenMatrix.take(2)) {
    for (final keyboardOpen in [false, true]) {
      final state = keyboardOpen ? 'keyboard_open' : 'keyboard_closed';
      testWidgets('transcript behind composer ${variant.name} $state', (
        tester,
      ) async {
        const boundaryKey = Key('scrolled-chat-boundary');
        const firstLine = 'Parking the transcript behind the composer.';
        final longMessage = [
          firstLine,
          for (var i = 1; i <= 52; i++) 'Backup snapshot $i is ready.',
        ].join('\n');
        final client = MockClient(
          (request) async => http.Response(
            jsonEncode({
              'data': [
                {'role': 'user', 'content': longMessage},
              ],
            }),
            200,
            headers: {'content-type': 'application/json'},
          ),
        );
        await pumpGolden(
          tester,
          RepaintBoundary(key: boundaryKey, child: _chat(client)),
          variant: variant,
        );
        try {
          if (keyboardOpen) {
            await tester.showKeyboard(find.byType(TextField));
            tester.view.viewInsets = const FakeViewPadding(bottom: 320);
            await tester.pumpAndSettle();
          }
          final list = tester.widget<ListView>(find.byType(ListView).first);
          final position = list.controller!.position;
          final card = tester.getRect(find.byKey(ChatComposer.cardKey));
          final bubble = find.byKey(const Key('message-bubble')).first;
          expect(position.pixels, position.maxScrollExtent);
          expect(tester.getRect(bubble).bottom, lessThanOrEqualTo(card.top));

          // Scroll a solid, contrasting message surface under the top edge
          // so a transcript fade is visible, not painted over empty space.
          list.controller!.jumpTo(position.maxScrollExtent - 80);
          await tester.pumpAndSettle();
          expect(tester.getRect(bubble).top, lessThan(card.top - 64));
          expect(tester.getRect(bubble).bottom, greaterThan(card.top));
          final boundary = tester.renderObject<RenderRepaintBoundary>(
            find.byKey(boundaryKey),
          );
          final layer = boundary.debugLayer! as OffsetLayer;
          // Crop away unrelated screen chrome so a thin band above the
          // composer cannot get lost in the global golden diff tolerance.
          await expectLater(
            layer.toImage(
              Rect.fromLTRB(
                0,
                card.top - 64,
                boundary.size.width,
                card.bottom + ChatComposer.bottomMargin,
              ),
            ),
            matchesGoldenFile(
              'screens/chat_overlay_${variant.name}_$state.png',
            ),
          );
        } finally {
          debugDisableShadows = true;
        }
      });
    }
  }

  for (final variant in goldenMatrix) {
    for (final pane in [HermesDestination.home, HermesDestination.chats]) {
      testWidgets('${pane.name} ${variant.name}', (tester) async {
        final repository = await fixtureProjects('golden-${pane.name}');
        await pumpGolden(
          tester,
          WorkspaceScreen(
            connection: _connection('golden-${pane.name}'),
            repositoryFactory: (_) => repository,
            testSessionsHttpClient: FixtureGateway(),
          ),
          variant: variant,
          settle: false,
        );
        if (pane != HermesDestination.home) {
          await tester.tap(find.byIcon(Icons.chat_bubble_outline).last);
        }
        for (var i = 0; i < 8; i++) {
          await tester.pump(const Duration(milliseconds: 250));
        }
        await matchGolden(tester, 'screens/${pane.name}_${variant.name}.png');
      });
    }

    testWidgets('chat ${variant.name}', (tester) async {
      await pumpGolden(
        tester,
        _chat(FixtureGateway()),
        variant: variant,
        settle: false,
      );
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 250));
      }
      await matchGolden(tester, 'screens/chat_${variant.name}.png');
    });
  }
}
