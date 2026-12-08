import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/gateway_activity.dart';
import 'package:hermes_android/core/models/gateway_insight.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/widgets/activity_row.dart';

import 'support/l10n_test_utils.dart';
import 'package:hermes_android/core/expressive/loading.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

GatewayToolActivity _tool(
  String name,
  GatewayToolActivityPhase phase, {
  String? summary,
}) => GatewayToolActivity(name: name, phase: phase, summary: summary);

Future<void> _pump(WidgetTester tester, List<Widget> rows) async {
  await tester.pumpWidget(
    testAppWithL10n(Scaffold(body: ListView(children: rows))),
  );
  // A running row spins, so it never settles.
  await tester.pump(const Duration(milliseconds: 300));
}

Text _label(WidgetTester tester) => tester.widget<Text>(
  find.descendant(of: find.byType(ActivityRow), matching: find.byType(Text)),
);

Finder _toolFade() => find.descendant(
  of: find.byType(ActivityRow),
  matching: find.byType(FadeTransition),
);

void main() {
  testWidgets('a running call fades its tool icon and keeps normal text', (
    tester,
  ) async {
    await _pump(tester, [
      ActivityRow.tool(
        activity: _tool(
          'terminal',
          GatewayToolActivityPhase.running,
          summary: 'running the test suite',
        ),
      ),
    ]);

    expect(find.text('Running the test suite'), findsOneWidget);
    expect(find.byType(ExpressiveLoadingIndicator), findsNothing);
    expect(find.byIcon(HermesIcons.terminal), findsOneWidget);
    final fade = _toolFade();
    expect(fade, findsOneWidget);
    double opacity() => tester.widget<FadeTransition>(fade).opacity.value;
    final start = opacity();
    await tester.pump(const Duration(milliseconds: 500));
    expect(opacity(), closeTo(0.45, 0.01));
    expect(opacity(), lessThan(start));
    await tester.pump(const Duration(milliseconds: 800));
    expect(opacity(), closeTo(1, 0.01));
    final context = tester.element(find.byType(ActivityRow));
    expect(
      _label(tester).style!.color,
      Theme.of(context).colorScheme.onSurface,
    );
  });

  for (final phase in [
    GatewayToolActivityPhase.generating,
    GatewayToolActivityPhase.progress,
  ]) {
    testWidgets('a ${phase.name} call counts as running', (tester) async {
      await _pump(tester, [
        ActivityRow.tool(activity: _tool('terminal', phase)),
      ]);
      expect(_toolFade(), findsOneWidget);
    });
  }

  testWidgets('reduced motion keeps the running tool icon steady', (
    tester,
  ) async {
    await tester.pumpWidget(
      testAppWithL10n(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Scaffold(
            body: ActivityRow.tool(
              activity: GatewayToolActivity(
                name: 'terminal',
                phase: GatewayToolActivityPhase.running,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byIcon(HermesIcons.terminal), findsOneWidget);
    expect(_toolFade(), findsNothing);
    expect(
      tester.getSemantics(find.byType(ActivityRow)).label,
      endsWith(', Running'),
    );
  });

  testWidgets('a completed call is muted and shows its kind icon', (
    tester,
  ) async {
    await _pump(tester, [
      ActivityRow.tool(
        activity: _tool(
          'read_file',
          GatewayToolActivityPhase.completed,
          summary: 'lib/core/theme/hermes_theme.dart',
        ),
      ),
    ]);

    expect(
      find.text('Read file: lib/core/theme/hermes_theme.dart'),
      findsOneWidget,
    );
    expect(find.byType(ExpressiveLoadingIndicator), findsNothing);
    expect(_toolFade(), findsNothing);
    expect(find.byIcon(HermesIcons.description), findsOneWidget);
    final context = tester.element(find.byType(ActivityRow));
    expect(_label(tester).style!.color, HermesTokens.of(context).muted);
  });

  testWidgets('a call the owner stopped says it was stopped, not that it '
      'failed', (tester) async {
    final running = _tool(
      'ui_ask',
      GatewayToolActivityPhase.running,
      summary: 'asking for a date',
    );
    // Stop ends the call without an answer; that is not a failure.
    final stopped = running.settled(failed: true, stopped: true);
    expect(stopped.isTerminal, isTrue);
    expect(stopped.isFailed, isFalse);
    expect(stopped.anchoredAt(3).stopped, isTrue);
    await _pump(tester, [ActivityRow.tool(activity: stopped)]);

    expect(find.textContaining('Failed'), findsNothing);
    expect(find.textContaining('Stopped: '), findsOneWidget);
    expect(find.byIcon(HermesIcons.error), findsNothing);
    expect(find.byType(ExpressiveLoadingIndicator), findsNothing);
    final context = tester.element(find.byType(ActivityRow));
    expect(_label(tester).style!.color, HermesTokens.of(context).muted);
    expect(
      tester.getSemantics(find.byType(ActivityRow)).label,
      endsWith(', Stopped'),
    );
    // A call that ended on its own with no answer still reads as failed.
    expect(running.settled(failed: true).isFailed, isTrue);
  });

  testWidgets('a failed call uses the error colour and says it failed', (
    tester,
  ) async {
    await _pump(tester, [
      ActivityRow.tool(
        activity: _tool(
          'terminal',
          GatewayToolActivityPhase.failed,
          summary: 'checking the current window state',
        ),
      ),
    ]);

    expect(
      find.text('Failed: Checking the current window state'),
      findsOneWidget,
    );
    expect(find.byIcon(HermesIcons.error), findsOneWidget);
    final context = tester.element(find.byType(ActivityRow));
    final danger = HermesTokens.of(context).danger;
    expect(_label(tester).style!.color, danger);
    expect(tester.widget<Icon>(find.byIcon(HermesIcons.error)).color, danger);
  });

  testWidgets('a call without a summary keeps the bare tool name', (
    tester,
  ) async {
    await _pump(tester, [
      ActivityRow.tool(
        activity: _tool('skills_list', GatewayToolActivityPhase.completed),
      ),
    ]);
    expect(find.text('Skills list'), findsOneWidget);
  });

  testWidgets('a long summary stays on one line', (tester) async {
    await _pump(tester, [
      ActivityRow.tool(
        activity: _tool(
          'terminal',
          GatewayToolActivityPhase.completed,
          summary: 'looking for a very long thing ' * 12,
        ),
      ),
    ]);
    final label = _label(tester);
    expect(label.maxLines, 1);
    expect(label.overflow, TextOverflow.ellipsis);
    expect(
      tester.getSize(find.byType(ActivityRow)).height,
      ActivityRow.toolMinHeight,
    );
  });

  testWidgets('every tool state is the same 40dp row, so a state change '
      'moves nothing; reasoning and notices keep 48dp', (tester) async {
    await _pump(tester, [
      for (final phase in GatewayToolActivityPhase.values)
        ActivityRow.tool(activity: _tool('terminal', phase)),
      ActivityRow.group(
        first: _tool('terminal', GatewayToolActivityPhase.completed),
        count: 3,
      ),
      const ActivityRow.reasoning(headline: 'Checking the service binding'),
      const ActivityRow(
        icon: HermesIcons.factCheck,
        label: 'Hermes review — saved a note',
        kindLabel: 'Notice',
      ),
    ]);
    final rows = find.byType(ActivityRow).evaluate().toList();
    final toolRows = GatewayToolActivityPhase.values.length + 1;
    for (final (index, element) in rows.indexed) {
      expect(element.size!.height, index < toolRows ? 40 : 48);
      expect(element.size!.width, 800);
    }
    // No card around a row.
    expect(find.byType(Card), findsNothing);
  });

  testWidgets('consecutive compact rows are separate full-width targets '
      'that open their own details', (tester) async {
    final opened = <String>[];
    await _pump(tester, [
      for (final name in ['read_file', 'terminal', 'patch'])
        ActivityRow.tool(
          activity: _tool(name, GatewayToolActivityPhase.completed),
          onTap: () => opened.add(name),
        ),
      ActivityRow.group(
        first: _tool('search_files', GatewayToolActivityPhase.completed),
        count: 2,
        onTap: () => opened.add('group'),
      ),
    ]);
    final rects = [
      for (final element in find.byType(InkWell).evaluate())
        tester.getRect(find.byWidget(element.widget)),
    ];
    expect(rects, hasLength(4));
    for (var i = 0; i < rects.length; i++) {
      expect(rects[i].height, 40);
      expect(rects[i].width, 800);
      if (i > 0) {
        // They abut exactly: no gap, no overlap.
        expect(rects[i].top, rects[i - 1].bottom);
        expect(rects[i].intersect(rects[i - 1]).height, lessThanOrEqualTo(0));
      }
    }
    // A tap just inside each edge lands on that row only.
    for (final (index, rect) in rects.indexed) {
      await tester.tapAt(Offset(rect.center.dx, rect.top + 1));
      await tester.tapAt(Offset(rect.center.dx, rect.bottom - 1));
      expect(opened.length, (index + 1) * 2);
    }
    expect(opened, [
      'read_file',
      'read_file',
      'terminal',
      'terminal',
      'patch',
      'patch',
      'group',
      'group',
    ]);
  });

  testWidgets('review notices use the tool-row height next to each other and '
      'to tool rows; background notices keep 48dp (hmy-xov)', (tester) async {
    const memory = GatewayNotice(
      kind: GatewayNoticeKind.review,
      text: '💾 Memory updated: prefers compact rows.',
    );
    const skill = GatewayNotice(
      kind: GatewayNoticeKind.review,
      text: "💾 Self-improvement review: Skill 'hermes-android' updated.",
    );
    const background = GatewayNotice(
      kind: GatewayNoticeKind.background,
      taskId: 'bg-7',
      text: 'Indexed the selected files.',
    );
    final opened = <String>[];
    await _pump(tester, [
      ActivityRow.tool(
        activity: _tool('terminal', GatewayToolActivityPhase.completed),
        onTap: () => opened.add('tool-1'),
      ),
      ActivityRow.notice(notice: memory, onTap: () => opened.add('memory')),
      ActivityRow.notice(notice: skill, onTap: () => opened.add('skill')),
      ActivityRow.tool(
        activity: _tool('read_file', GatewayToolActivityPhase.completed),
        onTap: () => opened.add('tool-2'),
      ),
      ActivityRow.notice(
        notice: background,
        onTap: () => opened.add('background'),
      ),
    ]);
    final rects = [
      for (final element in find.byType(InkWell).evaluate())
        tester.getRect(find.byWidget(element.widget)),
    ];
    expect([for (final rect in rects) rect.height], [40, 40, 40, 40, 48]);
    for (var i = 1; i < rects.length; i++) {
      expect(rects[i].top, rects[i - 1].bottom);
      expect(rects[i].width, 800);
    }
    // Same glyph slot, insets and text style as the tool rows.
    final toolIcon = tester.getRect(find.byIcon(HermesIcons.terminal));
    final reviewIcons = find.byIcon(HermesIcons.factCheck);
    expect(reviewIcons, findsNWidgets(2));
    expect(tester.getRect(reviewIcons.first).left, toolIcon.left);
    expect(tester.getRect(reviewIcons.first).size, toolIcon.size);
    for (final (index, rect) in rects.indexed) {
      await tester.tapAt(Offset(rect.center.dx, rect.top + 1));
      await tester.tapAt(Offset(rect.center.dx, rect.bottom - 1));
      expect(opened.length, (index + 1) * 2);
    }
    expect(opened, [
      for (final id in [
        'tool-1',
        'memory',
        'skill',
        'tool-2',
        'background',
      ]) ...[id, id],
    ]);
  });

  testWidgets('a review row grows with large text instead of clipping', (
    tester,
  ) async {
    await tester.pumpWidget(
      testAppWithL10n(
        Scaffold(
          body: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(3)),
              child: ListView(
                children: [
                  ActivityRow.notice(
                    notice: const GatewayNotice(
                      kind: GatewayNoticeKind.review,
                      text: '💾 Memory updated',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    final row = tester.getSize(find.byType(ActivityRow)).height;
    expect(row, greaterThan(40));
    expect(row, greaterThanOrEqualTo(tester.getSize(find.byType(Text)).height));
    expect(tester.takeException(), isNull);
  });

  testWidgets('compact rows grow with large text instead of clipping', (
    tester,
  ) async {
    await tester.pumpWidget(
      testAppWithL10n(
        Scaffold(
          body: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(3)),
              child: ListView(
                children: [
                  ActivityRow.tool(
                    activity: _tool(
                      'read_file',
                      GatewayToolActivityPhase.completed,
                      summary: 'lib/main.dart',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    final row = tester.getSize(find.byType(ActivityRow)).height;
    final text = tester.getSize(find.byType(Text)).height;
    expect(row, greaterThan(40));
    expect(row, greaterThanOrEqualTo(text));
    expect(tester.takeException(), isNull);
  });

  testWidgets('reasoning shows its headline, or Thinking without one', (
    tester,
  ) async {
    await _pump(tester, const [
      ActivityRow.reasoning(headline: 'Checking the service binding'),
      ActivityRow.reasoning(),
      ActivityRow.reasoning(running: true),
    ]);
    expect(find.text('Checking the service binding'), findsOneWidget);
    expect(find.text('Thinking'), findsNWidgets(2));
    expect(find.byIcon(HermesIcons.psychology), findsNWidgets(2));
    expect(find.byType(ExpressiveLoadingIndicator), findsOneWidget);
  });

  testWidgets('a group row states the kind and the count', (tester) async {
    await _pump(tester, [
      ActivityRow.group(
        first: _tool('terminal', GatewayToolActivityPhase.completed),
        count: 3,
      ),
      ActivityRow.group(
        first: _tool('read_file', GatewayToolActivityPhase.completed),
        count: 2,
      ),
      ActivityRow.group(
        first: _tool('patch', GatewayToolActivityPhase.completed),
        count: 2,
      ),
      ActivityRow.group(
        first: _tool('web_search', GatewayToolActivityPhase.completed),
        count: 4,
      ),
      ActivityRow.group(
        first: _tool('skill_view', GatewayToolActivityPhase.completed),
        count: 2,
      ),
    ]);
    expect(find.text('Ran 3 commands'), findsOneWidget);
    expect(find.text('Read 2 files'), findsOneWidget);
    expect(find.text('Edited 2 files'), findsOneWidget);
    expect(find.text('Ran 4 searches'), findsOneWidget);
    expect(find.text('Used Skill view 2 times'), findsOneWidget);
  });

  testWidgets('tapping a row calls onTap', (tester) async {
    var taps = 0;
    await _pump(tester, [
      ActivityRow.tool(
        activity: _tool('terminal', GatewayToolActivityPhase.completed),
        onTap: () => taps++,
      ),
    ]);
    await tester.tap(find.byType(ActivityRow));
    expect(taps, 1);
  });

  group('semantics', () {
    Future<SemanticsNode> node(WidgetTester tester, Widget row) async {
      await _pump(tester, [row]);
      return tester.getSemantics(find.byType(ActivityRow));
    }

    testWidgets('a running call announces kind, summary and state', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final semantics = await node(
        tester,
        ActivityRow.tool(
          activity: _tool(
            'terminal',
            GatewayToolActivityPhase.running,
            summary: 'running the test suite',
          ),
          onTap: () {},
        ),
      );
      expect(semantics.label, 'Terminal, Running the test suite, Running');
      expect(
        semantics,
        matchesSemantics(
          label: 'Terminal, Running the test suite, Running',
          isButton: true,
          hasTapAction: true,
          onTapHint: 'Show details',
        ),
      );
      handle.dispose();
    });

    testWidgets('a completed call says completed', (tester) async {
      final handle = tester.ensureSemantics();
      final semantics = await node(
        tester,
        ActivityRow.tool(
          activity: _tool(
            'read_file',
            GatewayToolActivityPhase.completed,
            summary: 'lib/main.dart',
          ),
          onTap: () {},
        ),
      );
      expect(semantics.label, 'Read file, Read file: lib/main.dart, Completed');
      handle.dispose();
    });

    testWidgets('a failed call says failed', (tester) async {
      final handle = tester.ensureSemantics();
      final semantics = await node(
        tester,
        ActivityRow.tool(
          activity: _tool(
            'terminal',
            GatewayToolActivityPhase.failed,
            summary: 'running the test suite',
          ),
          onTap: () {},
        ),
      );
      expect(semantics.label, 'Terminal, Running the test suite, Failed');
      handle.dispose();
    });

    testWidgets('reasoning and group rows are labelled too', (tester) async {
      final handle = tester.ensureSemantics();
      final reasoning = await node(
        tester,
        ActivityRow.reasoning(
          headline: 'Checking the service binding',
          onTap: () {},
        ),
      );
      expect(
        reasoning.label,
        'Reasoning, Checking the service binding, Completed',
      );
      final group = await node(
        tester,
        ActivityRow.group(
          first: _tool('terminal', GatewayToolActivityPhase.completed),
          count: 3,
          onTap: () {},
        ),
      );
      expect(group.label, 'Terminal, Ran 3 commands, Completed');
      handle.dispose();
    });
  });
}
