import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/screens/chat_screen.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/l10n/app_localizations.dart';

import 'support/app_notice_host.dart';

/// Opens a message's actions the way a user does now: a long press on its
/// prose selects a word in place, and the selection toolbar's "Message
/// actions" entry opens the sheet.
/// Opens the message actions from the selection toolbar. On your own
/// bubbles a long press opens the Copy pill, so a double tap selects there.
Future<void> _openMessageActions(
  WidgetTester tester,
  String prose, {
  bool doubleTap = false,
}) async {
  final at = tester.getRect(find.text(prose)).topLeft + const Offset(6, 8);
  if (doubleTap) {
    await tester.tapAt(at);
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tapAt(at);
  } else {
    await tester.longPressAt(at);
  }
  await tester.pumpAndSettle();
  // A narrow toolbar at large text sizes moves the entry into its overflow.
  if (find.text('Message actions').evaluate().isEmpty) {
    await tester.tap(find.byTooltip('More'));
    await tester.pumpAndSettle();
  }
  await tester.tap(find.text('Message actions'));
  await tester.pumpAndSettle();
}

void main() {
  test('bubbles use scheme roles and pass WCAG AA for every seed', () {
    for (final brightness in Brightness.values) {
      for (final seed in [HermesSeeds.hermesGold, ...HermesSeeds.presets]) {
        final scheme = hermesColorScheme(brightness, seed: seed);
        expect(
          hermesUserMessageBubbleBackground(scheme),
          scheme.primaryContainer,
        );
        expect(hermesUserMessageForeground(scheme), scheme.onPrimaryContainer);
        expect(
          hermesAssistantMessageBubbleBackground(scheme),
          scheme.surfaceContainerHigh,
        );
        expect(
          _contrastRatio(
            hermesUserMessageForeground(scheme),
            hermesUserMessageBubbleBackground(scheme),
          ),
          greaterThanOrEqualTo(4.5),
          reason: '$brightness $seed user bubble',
        );
        expect(
          _contrastRatio(
            scheme.onSurface,
            hermesAssistantMessageBubbleBackground(scheme),
          ),
          greaterThanOrEqualTo(4.5),
          reason: '$brightness $seed assistant bubble',
        );
      }
    }
  });

  testWidgets('message bubble copies its original Markdown content', (
    WidgetTester tester,
  ) async {
    const message = 'Use `Hermes` from a **remote gateway**.';
    String? clipboardText;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      switch (call.method) {
        case 'Clipboard.setData':
          clipboardText =
              (call.arguments as Map<Object?, Object?>)['text'] as String?;
          return null;
        case 'Clipboard.getData':
          return {'text': clipboardText};
        default:
          return null;
      }
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: withAppNoticeHost,
        home: Scaffold(body: MessageBubble(content: message, isUser: false)),
      ),
    );

    expect(find.byTooltip('Copy message'), findsNothing);
    expect(find.byKey(const Key('message-bubble')), findsOneWidget);

    await _openMessageActions(tester, 'Use Hermes from a remote gateway.');
    expect(find.text('Message actions'), findsOneWidget);
    await tester.tap(find.byTooltip('Copy message'));
    await tester.pump();

    final clipboard = await Clipboard.getData(Clipboard.kTextPlain);
    expect(clipboard?.text, message);
    // The in-app notice is off (kShowCopyConfirmationSnackBar).
    await tester.pumpAndSettle();
    expect(find.text('Message copied'), findsNothing);
  });

  testWidgets('assistant message exposes a read aloud action', (
    WidgetTester tester,
  ) async {
    var readAloudCalls = 0;

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: MessageBubble(
            content: 'Răspuns Hermes.',
            isUser: false,
            onReadAloud: () async {
              readAloudCalls++;
            },
          ),
        ),
      ),
    );

    expect(find.byTooltip('Read aloud'), findsNothing);
    await _openMessageActions(tester, 'Răspuns Hermes.');
    expect(find.byTooltip('Read aloud'), findsOneWidget);
    await tester.tap(find.byTooltip('Read aloud'));
    await tester.pump();
    expect(readAloudCalls, 1);
  });

  testWidgets('user message does not expose read aloud', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: MessageBubble(content: 'Mesaj utilizator.', isUser: true),
        ),
      ),
    );

    expect(find.byTooltip('Copy message'), findsNothing);
    expect(find.byTooltip('Read aloud'), findsNothing);
    await _openMessageActions(tester, 'Mesaj utilizator.', doubleTap: true);
    expect(find.byTooltip('Copy message'), findsOneWidget);
    expect(find.byTooltip('Read aloud'), findsNothing);
  });

  testWidgets('message actions wrap and retain semantics at font scale 200%', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final semantics = tester.ensureSemantics();

    for (final width in [320.0, 360.0]) {
      tester.view.physicalSize = Size(width, 640);
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(2)),
            child: child!,
          ),
          home: Scaffold(
            body: MessageBubble(
              content: 'A compact action layout.',
              isUser: false,
              onReadAloud: () async {},
              onEdit: () {},
              onRetry: () async {},
            ),
          ),
        ),
      );

      await _openMessageActions(tester, 'A compact action layout.');
      for (final label in const [
        'Copy message',
        'Read aloud',
        'Edit and resend',
        'Regenerate response',
      ]) {
        final action = find.bySemanticsLabel(label);
        expect(action, findsOneWidget);
        expect(tester.getRect(action).height, greaterThanOrEqualTo(48));
      }
      expect(tester.takeException(), isNull);

      // Dismiss through the barrier so the next width starts from a closed
      // sheet: a modal route outlives pumpWidget and would obscure the bubble.
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
    }
    semantics.dispose();
  });

  testWidgets('message hierarchy labels user and assistant prose', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Column(
            children: [
              MessageBubble(content: 'Question', isUser: true),
              MessageBubble(content: 'Answer', isUser: false),
            ],
          ),
        ),
      ),
    );

    expect(find.text('You'), findsOneWidget);
    expect(find.text('Hermes'), findsOneWidget);
  });

  testWidgets('message bubble stays within a tablet chat column', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1704, 1136);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    for (final isUser in [false, true]) {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Center(
              child: ConstrainedBox(
                key: const Key('chat-column'),
                constraints: const BoxConstraints(maxWidth: 800),
                child: MessageBubble(
                  // Enough to wrap many lines, short enough to fit the
                  // screen height at the bodyLarge message size.
                  content: List.filled(
                    20,
                    'Long tablet message content must wrap inside the chat column.',
                  ).join(' '),
                  isUser: isUser,
                ),
              ),
            ),
          ),
        ),
      );

      final columnRect = tester.getRect(find.byKey(const Key('chat-column')));
      final bubbleRect = tester.getRect(
        find.byKey(const Key('message-bubble')),
      );
      expect(bubbleRect.width, lessThanOrEqualTo(columnRect.width));
      expect(bubbleRect.left, greaterThanOrEqualTo(columnRect.left));
      expect(bubbleRect.right, lessThanOrEqualTo(columnRect.right));
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('fenced code has its language and a copy glyph', (tester) async {
    String? clipboardText;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        clipboardText =
            (call.arguments as Map<Object?, Object?>)['text'] as String?;
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: MessageBubble(
            content: '```dart\nvoid main() => print("Hermes");\n```',
            isUser: false,
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('markdown-code-block')), findsOneWidget);
    expect(find.text('dart'), findsOneWidget);
    expect(find.byTooltip('Copy code'), findsOneWidget);
    // Chat keeps long lines on one row and scrolls them sideways; the
    // wrap toggle is kept for tool output and A2UI blocks only.
    expect(find.byTooltip('Wrap lines'), findsNothing);

    await tester.tap(find.byTooltip('Copy code'));
    await tester.pump();
    expect(clipboardText, 'void main() => print("Hermes");\n');
    await tester.pump(const Duration(seconds: 3));
  });
}

double _contrastRatio(Color first, Color second) {
  final light = _relativeLuminance(first);
  final dark = _relativeLuminance(second);
  final lighter = light > dark ? light : dark;
  final darker = light > dark ? dark : light;
  return (lighter + 0.05) / (darker + 0.05);
}

double _relativeLuminance(Color color) {
  double linearize(double channel) {
    final value = channel;
    return value <= 0.04045
        ? value / 12.92
        : math.pow((value + 0.055) / 1.055, 2.4).toDouble();
  }

  return 0.2126 * linearize(color.r) +
      0.7152 * linearize(color.g) +
      0.0722 * linearize(color.b);
}
