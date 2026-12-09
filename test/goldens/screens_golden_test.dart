import 'dart:convert';

import 'package:hermes_android/core/widgets/hermes_page_header.dart';
import 'package:hermes_android/core/widgets/home_pane.dart';
import 'package:hermes_android/core/widgets/hermes_components.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/screens/chat_screen.dart';
import 'package:hermes_android/core/screens/workspace_screen.dart';
import 'package:hermes_android/core/services/app_notices.dart';
import 'package:hermes_android/core/services/connection_manager.dart';
import 'package:hermes_android/core/widgets/approval_notice.dart';
import 'package:hermes_android/core/widgets/chat_composer.dart';
import 'package:hermes_android/core/widgets/floating_composer.dart';
import 'package:hermes_android/core/widgets/hermes_shell.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fake_voice_composer_adapter.dart';
import '../support/fixture_gateway.dart';
import 'golden_harness.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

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
    // keyboard_closed and keyboard_open are the expanded composer (field
    // focused), unchanged by the fold; folded is the idle one-row composer
    // (chat-review-and-compose D7).
    for (final state in ['keyboard_closed', 'keyboard_open', 'folded']) {
      final keyboardOpen = state == 'keyboard_open';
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
          if (state != 'folded') {
            await tester.showKeyboard(find.byType(TextField));
            await tester.pumpAndSettle();
            expect(
              find.byKey(ComposerTextField.foldedPreviewKey),
              findsNothing,
            );
          } else {
            expect(
              find.byKey(ComposerTextField.foldedPreviewKey),
              findsOneWidget,
            );
          }
          if (keyboardOpen) {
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
          await tester.tap(find.byIcon(HermesIcons.chatBubble).last);
        }
        for (var i = 0; i < 8; i++) {
          await tester.pump(const Duration(milliseconds: 250));
        }
        await matchGolden(tester, 'screens/${pane.name}_${variant.name}.png');
      });
    }

    // Scrolled: the header lifts to surfaceContainer, and rows fade out
    // above the dock instead of peeking between it and the bar.
    if (variant.name == 'dark_blue' || variant.name == 'light_blue') {
      testWidgets('home scrolled ${variant.name}', (tester) async {
        final repository = await fixtureProjects('golden-home-scrolled');
        await pumpGolden(
          tester,
          WorkspaceScreen(
            connection: _connection('golden-home-scrolled'),
            repositoryFactory: (_) => repository,
            // Recent finished chats, relative to now: rows show status, not
            // times, so the image stays stable.
            sessionsLoader: () async {
              final now = DateTime.now().millisecondsSinceEpoch / 1000;
              return [
                for (var i = 0; i < 14; i++)
                  Session(
                    id: 'recent-$i',
                    title: const [
                      'Irrigation schedule',
                      'Quarterly budget note',
                      'Rename the media folders',
                      'Plan the garden beds',
                      'Print queue is stuck',
                      'Photo backup job',
                      'Summarise the build logs',
                    ][i % 7],
                    model: 'gpt-oss-20b',
                    source: 'gateway',
                    messageCount: 6,
                    isActive: false,
                    preview: '',
                    startedAt: now - 3600 * (i + 1) - 600,
                    lastActive: now - 3600 * (i + 1),
                    endedAt: now - 3600 * (i + 1),
                  ),
              ];
            },
          ),
          variant: variant,
          settle: false,
        );
        for (var i = 0; i < 8; i++) {
          await tester.pump(const Duration(milliseconds: 250));
        }
        await tester.drag(find.byType(HomePane), const Offset(0, -120));
        for (var i = 0; i < 4; i++) {
          await tester.pump(const Duration(milliseconds: 250));
        }
        await matchGolden(tester, 'screens/home_scrolled_${variant.name}.png');
      });
    }

    // The server menu: the app's Expressive menu (one surface, servers and
    // Settings as sections), the current server a filled tertiary pill,
    // anchored under the avatar over Home-like rows.
    if (variant.name == 'dark_blue' || variant.name == 'light_blue') {
      testWidgets('server menu ${variant.name}', (tester) async {
        SavedConnection server(String id, String label) => SavedConnection(
          id: id,
          label: label,
          host: 'fixture.example',
          port: 8642,
          apiKey: 'fixture-key',
        );
        final green = server('green', 'Green');
        final blue = server('blue', 'Blue');
        await pumpGolden(
          tester,
          Scaffold(
            appBar: HermesPageHeader(
              title: 'Home',
              avatar: HermesServerAvatar(
                connection: blue,
                servers: [green, blue],
                onSwitch: (_) {},
                onAllServers: () {},
                onSettings: () {},
              ),
            ),
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (final title in [
                  'Irrigation schedule',
                  'Quarterly budget note',
                  'Rename the media folders',
                  'Plan the garden beds',
                  'Print queue is stuck',
                ])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: HermesCard(
                      padding: const EdgeInsets.all(20),
                      child: Text(title),
                    ),
                  ),
              ],
            ),
          ),
          variant: variant,
        );
        await tester.tap(find.byKey(kHermesServerAvatarKey));
        await tester.pumpAndSettle();
        await matchGolden(tester, 'screens/server_menu_${variant.name}.png');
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
      // The expanded composer (field focused) is unchanged by the fold.
      await tester.showKeyboard(find.byType(TextField));
      for (var i = 0; i < 2; i++) {
        await tester.pump(const Duration(milliseconds: 250));
      }
      expect(find.byKey(ComposerTextField.foldedPreviewKey), findsNothing);
      await matchGolden(tester, 'screens/chat_${variant.name}.png');
    });

    // Every toast is the pill under the header (hmy-r4d6): the transcript
    // slides down below it, and the composer is not covered.
    testWidgets('chat with toast ${variant.name}', (tester) async {
      await pumpGolden(
        tester,
        _chat(FixtureGateway()),
        variant: variant,
        settle: false,
      );
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 250));
      }
      appNotices.success('Message copied');
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 250));
      }
      final pill = tester.getRect(find.byKey(ApprovalNoticeHost.toastKey));
      expect(pill.top, tester.getRect(find.byType(AppBar)).bottom + 12);
      expect(
        pill.bottom,
        lessThan(
          tester.getRect(find.byKey(const Key('chat-composer-overlay'))).top,
        ),
      );
      await matchGolden(tester, 'screens/chat_toast_${variant.name}.png');
    });

    testWidgets('chat folded ${variant.name}', (tester) async {
      await pumpGolden(
        tester,
        _chat(FixtureGateway()),
        variant: variant,
        settle: false,
      );
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 250));
      }
      // Reading the chat (D7): the idle one-row composer.
      expect(find.byKey(ComposerTextField.foldedPreviewKey), findsOneWidget);
      await matchGolden(tester, 'screens/chat_folded_${variant.name}.png');
    });
  }
}
