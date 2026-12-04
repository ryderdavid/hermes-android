import 'dart:convert';

import 'package:flutter/gestures.dart' show kDoubleTapTimeout;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hermes_android/core/l10n/l10n.dart';
import 'package:hermes_android/core/screens/chat_screen.dart';
import 'package:hermes_android/core/services/app_notices.dart';
import 'package:hermes_android/core/services/chat_density_preference.dart';
import 'package:hermes_android/core/services/connection_manager.dart';
import 'package:hermes_android/core/widgets/message_selection_area.dart';

import 'support/fake_voice_composer_adapter.dart';

const _png =
    'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';

/// Records what the app writes to the system clipboard.
class _Clipboard {
  String? text;
}

_Clipboard _mockClipboard() {
  final clipboard = _Clipboard();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    switch (call.method) {
      case 'Clipboard.setData':
        clipboard.text =
            (call.arguments as Map<Object?, Object?>)['text'] as String?;
        return null;
      case 'Clipboard.getData':
        return {'text': clipboard.text};
      case 'Clipboard.hasStrings':
        return {'value': clipboard.text != null};
      default:
        return null;
    }
  });
  addTearDown(
    () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
  );
  return clipboard;
}

Widget _app(Widget body) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: body),
);

/// A real touch long press on the first word of the visible [text].
Future<void> _longPressFirstWord(WidgetTester tester, Finder text) async {
  // Inside the first line, even when the paragraph wraps.
  await tester.longPressAt(tester.getRect(text).topLeft + const Offset(6, 8));
  await tester.pumpAndSettle();
}

Finder get _actionsSheet => find.byType(BottomSheet);

http.Client _chatFixtureClient() {
  return MockClient((request) async {
    if (request.url.path.endsWith('/messages')) {
      return http.Response(
        jsonEncode({
          'data': [
            {'role': 'user', 'content': 'Question about **styled** prose'},
            {'role': 'assistant', 'content': 'Answer with _selectable_ prose'},
          ],
        }),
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

Future<void> _pumpChat(WidgetTester tester) async {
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
          id: 'selection-fixture',
          label: 'Selection fixture',
          host: 'selection-fixture.invalid',
          port: 8642,
          apiKey: 'test-key',
        ),
        session: const Session(
          id: 'selection-session',
          title: 'Selection chat',
          model: 'fixture-model',
          source: 'api_server',
          messageCount: 2,
          isActive: true,
          preview: '',
          startedAt: 1,
        ),
        testApiClient: ApiClient(
          baseUrl: 'https://selection-fixture.invalid',
          apiKey: 'test-key',
          httpClient: _chatFixtureClient(),
        ),
        testVoiceComposerAdapter: FakeVoiceComposerAdapter(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('a long press on message prose selects it in place', () {
    testWidgets('assistant markdown: word selected, toolbar copies it', (
      tester,
    ) async {
      final clipboard = _mockClipboard();
      await tester.pumpWidget(
        _app(
          const MessageBubble(
            content: '**Bold** words in a reply.',
            isUser: false,
          ),
        ),
      );

      await _longPressFirstWord(tester, find.text('Bold words in a reply.'));

      // The standard selection toolbar, not the actions sheet or a dialog.
      expect(_actionsSheet, findsNothing);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Copy'), findsOneWidget);
      expect(find.text('Select all'), findsOneWidget);
      expect(find.text('Message actions'), findsOneWidget);

      await tester.tap(find.text('Copy'));
      await tester.pumpAndSettle();
      // The styled run selects as text, with no markdown markers.
      expect(clipboard.text, 'Bold');
    });

    testWidgets('user bubble: whole message selected, compact Copy pops up', (
      tester,
    ) async {
      final clipboard = _mockClipboard();
      appNotices.dismiss();
      const markdown = 'Hello **there**, `Hermes`';
      await tester.pumpWidget(
        _app(const MessageBubble(content: markdown, isUser: true)),
      );

      await _longPressFirstWord(tester, find.text('Hello there, Hermes'));

      // Selected in place, no sheet: just Copy and the actions entry.
      expect(_actionsSheet, findsNothing);
      final region = tester.state<SelectableRegionState>(
        find.byType(SelectableRegion),
      );
      expect(
        region.contextMenuButtonItems.map((item) => item.type),
        [
          ContextMenuButtonType.copy,
          ContextMenuButtonType.share,
          ContextMenuButtonType.selectAll,
        ],
        reason: 'the whole run is selected, not one word',
      );
      expect(find.byKey(MessageSelectionArea.copyMessageKey), findsOneWidget);
      expect(find.text('Copy'), findsOneWidget);
      expect(find.text('Message actions'), findsOneWidget);
      expect(find.text('Select all'), findsNothing);
      expect(find.text('Share'), findsNothing);

      await tester.tap(find.byKey(MessageSelectionArea.copyMessageKey));
      await tester.pumpAndSettle();
      // The exact message, markdown and all, not the rendered selection.
      expect(clipboard.text, markdown);
      expect(appNotices.toast?.message, 'Message copied');
      expect(find.byKey(MessageSelectionArea.copyMessageKey), findsNothing);
      appNotices.dismiss();
    });

    testWidgets('user bubble: a double tap still selects one word', (
      tester,
    ) async {
      final clipboard = _mockClipboard();
      await tester.pumpWidget(
        _app(const MessageBubble(content: 'Hello there, Hermes', isUser: true)),
      );

      final at =
          tester.getRect(find.text('Hello there, Hermes')).topLeft +
          const Offset(6, 8);
      await tester.tapAt(at);
      await tester.pump(const Duration(milliseconds: 80));
      await tester.tapAt(at);
      await tester.pumpAndSettle();

      expect(find.byKey(MessageSelectionArea.copyMessageKey), findsOneWidget);
      // A narrowed selection gets the standard entries back.
      expect(find.text('Select all'), findsOneWidget);
      await tester.tap(find.byKey(MessageSelectionArea.copyMessageKey));
      await tester.pumpAndSettle();
      expect(clipboard.text, 'Hello');
    });

    testWidgets('user bubble: a long-press drag keeps the dragged words', (
      tester,
    ) async {
      final clipboard = _mockClipboard();
      await tester.pumpWidget(
        _app(
          const MessageBubble(
            content: 'Hello there, dear Hermes',
            isUser: true,
          ),
        ),
      );

      final start =
          tester.getRect(find.text('Hello there, dear Hermes')).topLeft +
          const Offset(6, 8);
      final gesture = await tester.startGesture(start);
      await tester.pump(const Duration(milliseconds: 600));
      await gesture.moveBy(const Offset(100, 0));
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(MessageSelectionArea.copyMessageKey));
      await tester.pumpAndSettle();
      expect(clipboard.text, startsWith('Hello there'));
      expect(clipboard.text, isNot(contains('Hermes')));
    });

    testWidgets('assistant reply keeps word selection, no whole-message copy', (
      tester,
    ) async {
      final clipboard = _mockClipboard();
      await tester.pumpWidget(
        _app(const MessageBubble(content: 'Reply with words', isUser: false)),
      );

      await _longPressFirstWord(tester, find.text('Reply with words'));
      expect(find.byKey(MessageSelectionArea.copyMessageKey), findsNothing);
      expect(find.text('Select all'), findsOneWidget);
      await tester.tap(find.text('Copy'));
      await tester.pumpAndSettle();
      expect(clipboard.text, 'Reply');
    });

    testWidgets('Select all extends the selection across paragraphs', (
      tester,
    ) async {
      final clipboard = _mockClipboard();
      await tester.pumpWidget(
        _app(
          const MessageBubble(
            content: 'First paragraph.\n\nSecond *paragraph*.',
            isUser: false,
          ),
        ),
      );

      await _longPressFirstWord(tester, find.text('First paragraph.'));
      await tester.tap(find.text('Select all'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Copy'));
      await tester.pumpAndSettle();

      expect(clipboard.text, contains('First paragraph.'));
      expect(clipboard.text, contains('Second paragraph.'));
    });
  });

  group('message actions stay reachable', () {
    testWidgets('the selection toolbar opens the remaining actions', (
      tester,
    ) async {
      final clipboard = _mockClipboard();
      var readAloud = 0;
      var retried = 0;
      const markdown = 'Use `Hermes` from a **remote gateway**.';
      await tester.pumpWidget(
        _app(
          MessageBubble(
            content: markdown,
            isUser: false,
            onReadAloud: () async => readAloud++,
            onRetry: () async => retried++,
          ),
        ),
      );

      await _longPressFirstWord(
        tester,
        find.text('Use Hermes from a remote gateway.'),
      );
      await tester.tap(find.text('Message actions'));
      await tester.pumpAndSettle();

      expect(_actionsSheet, findsOneWidget);
      expect(find.byTooltip('Copy message'), findsOneWidget);
      expect(find.byTooltip('Read aloud'), findsOneWidget);
      expect(find.byTooltip('Regenerate response'), findsOneWidget);
      // Selection is direct now: the sheet no longer offers a second step.
      expect(find.byTooltip('Select text'), findsNothing);

      await tester.tap(find.byTooltip('Copy message'));
      await tester.pumpAndSettle();
      expect(clipboard.text, markdown);
      expect(readAloud, 0);
      expect(retried, 0);
    });

    testWidgets('user actions include Edit and resend', (tester) async {
      var edits = 0;
      await tester.pumpWidget(
        _app(
          MessageBubble(
            content: 'Edit me later',
            isUser: true,
            onEdit: () => edits++,
          ),
        ),
      );

      await _longPressFirstWord(tester, find.text('Edit me later'));
      expect(_actionsSheet, findsNothing);
      expect(find.text('Copy'), findsOneWidget);
      await tester.tap(find.text('Message actions'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Edit and resend'));
      await tester.pumpAndSettle();

      expect(edits, 1);
      expect(_actionsSheet, findsNothing);
    });

    testWidgets('screen readers get each action without selecting text', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final clipboard = _mockClipboard();
      var readAloud = 0;
      await tester.pumpWidget(
        _app(
          MessageBubble(
            content: 'Spoken reply',
            isUser: false,
            onReadAloud: () async => readAloud++,
            onRetry: () async {},
          ),
        ),
      );

      final node = tester.getSemantics(find.byKey(const Key('message-bubble')));
      final actions = {
        for (final id in node.getSemanticsData().customSemanticsActionIds ?? [])
          CustomSemanticsAction.getAction(id)!.label: id,
      };
      expect(
        actions.keys,
        containsAll(['Copy message', 'Read aloud', 'Regenerate response']),
      );

      final owner = node.owner!;
      owner.performAction(
        node.id,
        SemanticsAction.customAction,
        actions['Copy message'],
      );
      await tester.pump();
      expect(clipboard.text, 'Spoken reply');

      owner.performAction(
        node.id,
        SemanticsAction.customAction,
        actions['Read aloud'],
      );
      await tester.pump();
      expect(readAloud, 1);
      semantics.dispose();
    });

    testWidgets('a bubble with no prose keeps its long-press actions', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          const SizedBox(
            width: 320,
            child: MessageBubble(
              content: '[Image]',
              isUser: true,
              metadata: {
                'role': 'user',
                'content': [
                  {
                    'type': 'image_url',
                    'image_url': {'url': _png},
                  },
                ],
              },
            ),
          ),
        ),
      );

      expect(find.byType(MessageSelectionArea), findsNothing);
      await tester.longPress(find.text('You'));
      await tester.pumpAndSettle();
      expect(_actionsSheet, findsOneWidget);
      expect(find.byTooltip('Copy message'), findsOneWidget);
    });
  });

  group('the selection region stays scoped', () {
    testWidgets('code blocks and the sender label sit outside it', (
      tester,
    ) async {
      final clipboard = _mockClipboard();
      await tester.pumpWidget(
        _app(
          const MessageBubble(
            content: 'Intro line.\n\n```dart\nvoid main() {}\n```\n\nOutro.',
            isUser: false,
          ),
        ),
      );

      Finder inSelectionArea(Finder finder) =>
          find.ancestor(of: finder, matching: find.byType(SelectionArea));
      expect(inSelectionArea(find.text('Intro line.')), findsOneWidget);
      expect(inSelectionArea(find.text('Outro.')), findsOneWidget);
      expect(
        inSelectionArea(find.byKey(const Key('markdown-code-block'))),
        findsNothing,
      );
      expect(inSelectionArea(find.text('Hermes')), findsNothing);

      // The code block's own copy control still works.
      await tester.tap(find.byTooltip('Copy code'));
      await tester.pump();
      expect(clipboard.text, 'void main() {}\n');
    });

    testWidgets('links inside selectable prose still open on tap', (
      tester,
    ) async {
      final tapped = <String?>[];
      await tester.pumpWidget(
        _app(
          MessageSelectionArea(
            onMessageActions: () {},
            messageActionsLabel: 'Message actions',
            child: MarkdownBody(
              data: '[report](https://example.invalid/r) is ready',
              onTapLink: (text, href, title) => tapped.add(href),
            ),
          ),
        ),
      );

      final rect = tester.getRect(find.text('report is ready'));
      await tester.tapAt(rect.centerLeft + const Offset(6, 0));
      await tester.pumpAndSettle();

      expect(tapped, ['https://example.invalid/r']);
    });

    testWidgets('a tap keeps the composer focused; a long press selects', (
      tester,
    ) async {
      final field = FocusNode();
      addTearDown(field.dispose);
      await tester.pumpWidget(
        _app(
          Column(
            children: [
              TextField(focusNode: field),
              const MessageBubble(content: 'Tap this reply', isUser: false),
            ],
          ),
        ),
      );
      await tester.showKeyboard(find.byType(TextField));
      expect(field.hasFocus, isTrue);

      final prose = find.text('Tap this reply');
      await tester.tapAt(tester.getRect(prose).centerLeft + const Offset(6, 0));
      await tester.pumpAndSettle();
      expect(
        field.hasFocus,
        isTrue,
        reason:
            'tapping prose must not close '
            'the keyboard',
      );
      // Past the double-tap window, so the press is a fresh long press.
      await tester.pump(kDoubleTapTimeout * 2);

      await _longPressFirstWord(tester, prose);
      expect(find.text('Copy'), findsOneWidget);
      expect(
        field.hasFocus,
        isFalse,
        reason:
            'the selection owns focus so '
            'it clears when focus moves on',
      );
    });
  });

  group('a double tap selection owns focus', () {
    Future<FocusNode> pumpComposerAndReply(WidgetTester tester) async {
      // A selection clears on focus loss only while the app is resumed.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final field = FocusNode();
      addTearDown(field.dispose);
      await tester.pumpWidget(
        _app(
          Column(
            children: [
              TextField(focusNode: field),
              // Room for the selection toolbar, so it never covers the field.
              const SizedBox(height: 160),
              const MessageBubble(content: 'Double tap reply', isUser: false),
            ],
          ),
        ),
      );
      await tester.showKeyboard(find.byType(TextField));
      expect(field.hasFocus, isTrue);
      return field;
    }

    Future<void> doubleTapFirstWord(WidgetTester tester) async {
      final at =
          tester.getRect(find.text('Double tap reply')).topLeft +
          const Offset(6, 8);
      await tester.tapAt(at);
      await tester.pump(const Duration(milliseconds: 80));
      await tester.tapAt(at);
      await tester.pumpAndSettle();
    }

    testWidgets('the selection takes focus, then clears when focus moves', (
      tester,
    ) async {
      final clipboard = _mockClipboard();
      final field = await pumpComposerAndReply(tester);

      await doubleTapFirstWord(tester);
      expect(find.text('Copy'), findsOneWidget);
      expect(
        field.hasFocus,
        isFalse,
        reason: 'a completed double tap selection owns focus',
      );
      await tester.tap(find.text('Copy'));
      await tester.pumpAndSettle();
      expect(clipboard.text, 'Double');

      // Select again, then move focus back to the composer.
      await tester.pump(kDoubleTapTimeout * 2);
      await doubleTapFirstWord(tester);
      expect(find.text('Copy'), findsOneWidget);
      await tester.tap(find.byType(TextField));
      await tester.pumpAndSettle();
      expect(field.hasFocus, isTrue);
      expect(
        find.text('Copy'),
        findsNothing,
        reason: 'the previous selection clears when focus moves on',
      );
      final region = tester.state<SelectableRegionState>(
        find.byType(SelectableRegion),
      );
      expect(
        region.contextMenuButtonItems.map((item) => item.type),
        [ContextMenuButtonType.selectAll],
        reason: 'nothing left selected to copy',
      );
      // Teardown of the selection does not steal focus back.
      await tester.pump(const Duration(seconds: 1));
      expect(field.hasFocus, isTrue);
    });

    testWidgets('one tap still leaves the composer focused', (tester) async {
      final field = await pumpComposerAndReply(tester);
      final at =
          tester.getRect(find.text('Double tap reply')).topLeft +
          const Offset(6, 8);
      await tester.tapAt(at);
      await tester.pumpAndSettle();
      await tester.pump(kDoubleTapTimeout * 2);
      expect(field.hasFocus, isTrue);
      expect(find.text('Copy'), findsNothing);
    });
  });

  testWidgets('main chat: user and assistant prose select in the transcript', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'verbose_mode': false});
    chatDensitySelection.value = ChatDensity.comfortable;
    await _pumpChat(tester);
    final clipboard = _mockClipboard();

    await _longPressFirstWord(
      tester,
      find.text('Answer with selectable prose'),
    );
    expect(_actionsSheet, findsNothing);
    await tester.tap(find.text('Copy'));
    await tester.pumpAndSettle();
    expect(clipboard.text, 'Answer');

    // Your own message: the long press pops a compact Copy of all of it.
    await _longPressFirstWord(tester, find.text('Question about styled prose'));
    expect(_actionsSheet, findsNothing);
    await tester.tap(find.byKey(MessageSelectionArea.copyMessageKey));
    await tester.pumpAndSettle();
    expect(clipboard.text, 'Question about **styled** prose');
    appNotices.dismiss();

    // The user's actions stay one tap away from the toolbar.
    await _longPressFirstWord(tester, find.text('Question about styled prose'));
    await tester.tap(find.text('Message actions'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Edit and resend'), findsOneWidget);
  });
}
