import 'package:flutter/material.dart';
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

/// Message text is bodyLarge (16/24) and activity rows bodyMedium (14/20):
/// chat-header-redesign D12.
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

      final paragraph = _resolved(tester, bubble, 'Plain words then ');
      expect(paragraph.fontSize, 16);
      expect(paragraph.height, closeTo(24 / 16, 0.01));
      expect(_resolved(tester, bubble, 'bold').fontSize, 16);
      expect(_resolved(tester, bubble, 'italic').fontSize, 16);
      // Unchanged roles: the heading stays titleLarge (22) and inline code
      // keeps the size it resolved to before (flutter_markdown's theme code
      // style, 0.85 × bodyMedium), not the paragraph's.
      expect(_resolved(tester, bubble, 'A heading').fontSize, 22);
      expect(
        _resolved(tester, bubble, 'code').fontSize,
        closeTo(14 * 0.85, 0.01),
      );
    });
  }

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
