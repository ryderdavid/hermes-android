import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/gateway_activity.dart';
import 'package:hermes_android/core/screens/chat_screen.dart';
import 'package:hermes_android/core/screens/thread_screen.dart';
import 'package:hermes_android/core/services/agent_threads_controller.dart';
import 'package:hermes_android/core/services/thread_wire.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/widgets/activity_row.dart';
import 'package:hermes_android/l10n/app_localizations.dart';

import 'support/fake_threads_gateway.dart';
import 'support/thread_chat_harness.dart';

/// Message text is bodyLarge on the chat prose line (16/22, +0.25
/// tracking) and activity rows bodyMedium (14/20): chat-header-redesign D12.
Widget _app(Widget home) => MaterialApp(
  theme: hermesTheme(Brightness.light),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: home,
);

/// The resolved style of the span whose text is [text], inside the rich
/// text under [of]: each ancestor span's style merged down to it.
TextStyle _resolved(WidgetTester tester, Finder of, String text) {
  TextStyle? found;
  void walk(InlineSpan span, TextStyle inherited) {
    final style = span.style == null ? inherited : inherited.merge(span.style);
    if (span is TextSpan) {
      if (span.text == text) {
        found ??= style;
        return;
      }
      for (final child in span.children ?? const <InlineSpan>[]) {
        walk(child, style);
      }
    }
  }

  for (final rich in tester.widgetList<RichText>(
    find.descendant(of: of, matching: find.byType(RichText)),
  )) {
    walk(rich.text, const TextStyle());
  }
  expect(found, isNotNull, reason: 'no span "$text"');
  return found!;
}

const _markdown =
    'Plain words then **bold** and *italic* and `code` here.\n\n'
    '## A heading';

void main() {
  for (final isUser in [false, true]) {
    final who = isUser ? 'user' : 'assistant';
    testWidgets('$who paragraphs, bold and italic resolve to bodyLarge', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          Scaffold(
            body: SingleChildScrollView(
              child: MessageBubble(content: _markdown, isUser: isUser),
            ),
          ),
        ),
      );
      await tester.pump();
      final bubble = find.byType(MessageBubble);

      // Chat prose: Google Sans Flex 16, 22 nominal line, +0.25 tracking.
      void expectProse(TextStyle style) {
        expect(style.fontFamily, HermesTypography.uiFamily);
        expect(style.fontSize, 16);
        expect(style.height, 22 / 16);
        expect(style.letterSpacing, 0.25);
      }

      final paragraph = _resolved(tester, bubble, 'Plain words then ');
      expectProse(paragraph);
      expect(paragraph.fontSize! * paragraph.height!, closeTo(22, 0.001));
      final bold = _resolved(tester, bubble, 'bold');
      expectProse(bold);
      expect(bold.fontWeight, FontWeight.bold);
      final italic = _resolved(tester, bubble, 'italic');
      expectProse(italic);
      expect(italic.fontStyle, FontStyle.italic);
      // Unchanged roles: the heading stays titleLarge (22/28, tracking 0)
      // and inline code keeps the style it resolved to before
      // (flutter_markdown's theme code style: 0.85 × bodyMedium with
      // bodyMedium's own line height and tracking), not the paragraph's.
      final theme = Theme.of(tester.element(bubble));
      final heading = _resolved(tester, bubble, 'A heading');
      expect(heading.fontSize, 22);
      expect(heading.height, theme.textTheme.titleLarge!.height);
      expect(heading.letterSpacing, theme.textTheme.titleLarge!.letterSpacing);
      final code = _resolved(tester, bubble, 'code');
      expect(code.fontSize, closeTo(14 * 0.85, 0.01));
      expect(code.fontFamily, 'monospace');
      expect(code.height, theme.textTheme.bodyMedium!.height);
      expect(code.letterSpacing, theme.textTheme.bodyMedium!.letterSpacing);
    });
  }

  testWidgets('chat prose keeps its ratio and tracking at 1.3× text', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
          child: Scaffold(
            body: SingleChildScrollView(
              child: MessageBubble(content: _markdown, isUser: false),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    final bubble = find.byType(MessageBubble);
    final paragraph = _resolved(tester, bubble, 'Plain words then ');
    expect(paragraph.height, 22 / 16);
    expect(paragraph.letterSpacing, 0.25);
    final rich = tester
        .widgetList<RichText>(
          find.descendant(of: bubble, matching: find.byType(RichText)),
        )
        .firstWhere((r) => r.text.toPlainText().startsWith('Plain words'));
    // The scaler reaches the paragraph, so 16 renders at 20.8 with a
    // 28.6 line (22 × 1.3): the line height scales with the text.
    expect(rich.textScaler.scale(paragraph.fontSize!), closeTo(20.8, 0.001));
    final box = tester.renderObject<RenderParagraph>(find.byWidget(rich));
    final line = box.getBoxesForSelection(
      const TextSelection(baseOffset: 0, extentOffset: 5),
      boxHeightStyle: ui.BoxHeightStyle.max,
    );
    expect(line.single.bottom - line.single.top, closeTo(22 * 1.3, 0.5));
  });

  testWidgets('a thread view bubble paragraph resolves to 16', (tester) async {
    final now = DateTime.utc(2026, 11, 11, 14, 34);
    final gateway = FakeThreadsGateway(support: ThreadSupport.full)
      ..tailSnapshot = const ThreadTailSnapshot(
        available: true,
        text: '14:32:20 assistant| 41 of 48 runtime packages are permissive.\n',
      )
      ..roster = ThreadRosterSnapshot(
        threads: [rosterRow('a', goal: 'Audit dependency licences')],
      );
    final threads = AgentThreadsController(gateway: gateway, clock: () => now);
    addTearDown(threads.dispose);
    await threads.seed();
    await tester.pumpWidget(
      _app(
        ThreadScreen(
          threads: threads,
          threadId: 'a',
          chatTitle: 'Release 3.2 planning',
          loadHistory: null,
        ),
      ),
    );
    await threadFrames(tester);

    final style = _resolved(
      tester,
      find.byType(MessageBubble),
      '41 of 48 runtime packages are permissive.',
    );
    expect(style.fontSize, 16);
    expect(style.height, 22 / 16);
    expect(style.letterSpacing, 0.25);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a tool activity row label is bodyMedium in a 40dp row', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        Scaffold(
          body: ListView(
            children: [
              ActivityRow.tool(
                activity: GatewayToolActivity(
                  name: 'read_file',
                  phase: GatewayToolActivityPhase.completed,
                  summary: 'lib/main.dart',
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();

    final label = tester.widget<Text>(
      find.descendant(
        of: find.byType(ActivityRow),
        matching: find.byType(Text),
      ),
    );
    final theme = Theme.of(tester.element(find.byType(ActivityRow)));
    final style = theme.textTheme.bodyMedium!.merge(label.style);
    expect(style.fontSize, 14);
    expect(style.height, closeTo(20 / 14, 0.01));
    expect(tester.getSize(find.byType(ActivityRow)).height, 40);
  });
}
