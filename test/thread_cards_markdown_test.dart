import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/l10n/l10n.dart';
import 'package:hermes_android/core/services/agent_threads_controller.dart';
import 'package:hermes_android/core/services/thread_wire.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/widgets/thread_cards.dart';
import 'package:hermes_android/core/widgets/thread_tray.dart';
import 'package:hermes_android/core/widgets/thread_markdown.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

/// The finished worker report from the bug screenshot: a paragraph, a bold
/// lead-in with inline code, and a bulleted list with bold labels.
const _screenshotReport =
    'The local hmy-p9q fix handles the repeat report: in tests and code, a '
    'row stored as `role=user` with `display_kind=process_complete` (like row '
    '35119) shows as a neutral one-line status row, not a "You" bubble with '
    'the raw output. It hasn\'t been released or installed, so the phone will '
    'keep showing the bubble until it ships.\n'
    '\n'
    '**Checks run** (worktree `hermes-android-hmy-p9q`, branch '
    '`fix/hmy-p9q-process-complete-bubble`, base 1d7632a, still '
    'uncommitted):\n'
    '- **Focused tests:** `chat_display_items_test`, '
    '`chat_process_complete_test`, `thread_screen_test` and '
    '`connection_manager_test`, 229 tests, all passed.\n'
    '- **`flutter analyze`:** no issues.\n'
    '- **`openspec validate background-process-rows --strict`:** passes. '
    'Tasks 1.1–4.2 are ticked; 4.3 (commit, release, install, check on the '
    'phone) is left.';

const _goal = 'Verify existing hmy-p9q local Android fix';

ThreadReportEntry _entry({String? summary, String? subagentId = 'w1'}) =>
    ThreadReportEntry(
      subagentId: subagentId,
      goal: _goal,
      status: 'completed',
      toolCount: 17,
      durationSeconds: 87,
      summary: summary,
    );

Future<void> _pump(
  WidgetTester tester,
  Widget card, {
  double width = 412,
  double textScale = 1,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 1600);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: hermesTheme(Brightness.light),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('en'),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: Scaffold(body: ListView(children: [card])),
    ),
  );
  await tester.pump();
}

/// Everything the card paints as text, one string per text widget.
List<String> _texts(WidgetTester tester, Finder card) => [
  for (final text in tester.widgetList<Text>(
    find.descendant(of: card, matching: find.byType(Text)),
  ))
    text.data ?? text.textSpan?.toPlainText() ?? '',
];

/// The rendered paragraphs of [card] (not the icons, which are RichText too).
List<RichText> _paragraphs(WidgetTester tester, Finder card) => [
  for (final rich in tester.widgetList<RichText>(
    find.descendant(of: card, matching: find.byType(RichText)),
  ))
    if (rich.text.toPlainText().trim().length > 1) rich,
];

/// The effective style of the first leaf span whose text contains [needle].
TextStyle? _styleOf(WidgetTester tester, Finder card, String needle) {
  TextStyle? found;
  void visit(InlineSpan span, TextStyle? inherited) {
    if (found != null || span is! TextSpan) return;
    final style = inherited?.merge(span.style) ?? span.style;
    if ((span.text ?? '').contains(needle)) {
      found = style;
      return;
    }
    for (final child in span.children ?? const <InlineSpan>[]) {
      visit(child, style);
    }
  }

  for (final rich in _paragraphs(tester, card)) {
    visit(rich.text, null);
  }
  return found;
}

void _expectNoRawMarkdown(List<String> texts) {
  final all = texts.join('\n');
  expect(all, isNot(contains('**')), reason: all);
  expect(all, isNot(contains('`')), reason: all);
  for (final line in all.split('\n')) {
    expect(line.trimLeft().startsWith('- '), isFalse, reason: line);
  }
}

void main() {
  final reportCard = find.byType(ThreadReportCard);

  group('ThreadReportCard summary renders Markdown', () {
    testWidgets(
      'truncation does not expose a valid reference link as raw markup',
      (tester) async {
        final report =
            'See [the audit log][audit] for details.\n\n'
            '${List.filled(256, 'One more finding from the audit.').join('\n\n')}'
            '\n\n[audit]: https://example.invalid/audit';
        await _pump(
          tester,
          ThreadReportCard(
            initiallyOpen: true,
            report: ThreadReportAnnotation(entries: [_entry(summary: report)]),
          ),
        );
        final preview = _texts(tester, reportCard).join(' ');
        expect(preview, contains('the audit log'));
        expect(preview, isNot(contains('[the audit log][audit]')));
      },
    );

    testWidgets('the screenshot report shows styled text, not raw syntax', (
      tester,
    ) async {
      await _pump(
        tester,
        ThreadReportCard(
          initiallyOpen: true,
          report: ThreadReportAnnotation(
            entries: [_entry(summary: _screenshotReport)],
          ),
          onOpenThread: (_) {},
          onContinue: (_, _) {},
        ),
      );

      final texts = _texts(tester, reportCard);
      _expectNoRawMarkdown(texts);
      // Title, metadata and actions keep their wording.
      expect(find.text(_goal), findsOneWidget);
      expect(find.text('17\u00a0tools · 1m\u00a027s'), findsOneWidget);
      expect(find.text('Open thread'), findsOneWidget);
      expect(find.text('Continue'), findsOneWidget);

      // Bold, inline code and list bullets are styled, not printed.
      final context = tester.element(reportCard);
      final theme = Theme.of(context);
      expect(
        _styleOf(tester, reportCard, 'Checks run')?.fontWeight,
        FontWeight.bold,
      );
      expect(
        _styleOf(tester, reportCard, 'Focused tests:')?.fontWeight,
        FontWeight.bold,
      );
      final code = _styleOf(tester, reportCard, 'chat_display_items_test');
      expect(code?.fontFamily, 'monospace');
      expect(code?.backgroundColor, theme.colorScheme.surfaceContainerHighest);
      expect(
        find.descendant(of: reportCard, matching: find.text('•')),
        findsNWidgets(3),
      );
      // The prose keeps the card's body size and colour.
      final prose = _styleOf(tester, reportCard, 'The local hmy-p9q fix');
      expect(prose?.fontSize, theme.textTheme.bodyMedium?.fontSize);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the summary stays selectable', (tester) async {
      await _pump(
        tester,
        ThreadReportCard(
          initiallyOpen: true,
          report: ThreadReportAnnotation(
            entries: [_entry(summary: _screenshotReport)],
          ),
        ),
      );

      final paragraphs = _paragraphs(tester, find.byType(ThreadMarkdown));
      expect(
        paragraphs.where((p) => p.text.toPlainText().contains('Checks run')),
        isNotEmpty,
      );
      for (final paragraph in paragraphs) {
        expect(
          paragraph.selectionRegistrar,
          isNotNull,
          reason: paragraph.text.toPlainText(),
        );
      }
      expect(
        find.ancestor(
          of: find.byType(ThreadMarkdown),
          matching: find.byType(SelectionArea),
        ),
        findsOneWidget,
      );
    });

    testWidgets('remote images are not fetched; links do nothing on tap', (
      tester,
    ) async {
      await _pump(
        tester,
        ThreadReportCard(
          initiallyOpen: true,
          report: ThreadReportAnnotation(
            entries: [
              _entry(
                summary:
                    '![build badge](https://example.com/pixel.png)\n\n'
                    'See [the log](https://example.com/log) for details.',
              ),
            ],
          ),
        ),
      );

      expect(
        find.descendant(of: reportCard, matching: find.byType(Image)),
        findsNothing,
      );
      expect(find.textContaining('build badge'), findsOneWidget);
      final texts = _texts(tester, reportCard).join('\n');
      expect(texts, contains('See the log for details.'));
      expect(texts, isNot(contains('](')));
      final link = _styleOf(tester, reportCard, 'the log');
      final theme = Theme.of(tester.element(reportCard));
      expect(link?.color, theme.colorScheme.primary);

      await tester.tap(find.textContaining('See the log'));
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.byType(ThreadReportCard), findsOneWidget);
    });

    testWidgets('an empty summary keeps the muted fallback', (tester) async {
      await _pump(
        tester,
        ThreadReportCard(
          initiallyOpen: true,
          report: ThreadReportAnnotation(entries: [_entry()]),
          onOpenThread: (_) {},
        ),
      );

      final l10n = AppLocalizations.of(tester.element(reportCard))!;
      final fallback = tester.widget<Text>(
        find.text(l10n.thread_report_no_summary),
      );
      expect(
        fallback.style?.color,
        HermesTokens.of(tester.element(reportCard)).muted,
      );
      expect(find.text(_goal), findsOneWidget);
      expect(find.text('Open thread'), findsOneWidget);
    });

    final long = [
      _screenshotReport,
      '',
      for (var i = 1; i <= 40; i++)
        '- **Step $i:** ran `check_$i` and it **passed** with no issues.',
    ].join('\n');

    for (final (name, width, scale) in [
      ('normal', 412.0, 1.0),
      ('narrow', 320.0, 1.0),
      ('large text', 412.0, 2.0),
      ('narrow large text', 320.0, 2.0),
    ]) {
      testWidgets('a long report is bounded and still clean at $name', (
        tester,
      ) async {
        await _pump(
          tester,
          ThreadReportCard(
            initiallyOpen: true,
            report: ThreadReportAnnotation(entries: [_entry(summary: long)]),
            onOpenThread: (_) {},
            onContinue: (_, _) {},
          ),
          width: width,
          textScale: scale,
        );
        expect(tester.takeException(), isNull);

        final summary = find.byKey(const Key('thread-report-summary'));
        expect(summary, findsOneWidget);
        final context = tester.element(summary);
        final body = Theme.of(context).textTheme.bodyMedium!;
        final line =
            TextScaler.linear(scale).scale(body.fontSize!) * body.height!;
        final height = tester.getSize(summary).height;
        // Five lines (artboard 30).
        expect(height, lessThanOrEqualTo(5 * line + 0.5));
        expect(height, greaterThan(3 * line));
        final box = tester.renderObject<RenderThreadMarkdownBound>(summary);
        expect(box.overflows, isTrue);

        // Parsing happens before the bound, so nothing raw leaks at the cut.
        _expectNoRawMarkdown(_texts(tester, reportCard));
        // The actions sit below the bounded summary, inside the card.
        final cardRect = tester.getRect(reportCard);
        final summaryRect = tester.getRect(summary);
        for (final label in ['Open thread', 'Continue']) {
          final rect = tester.getRect(find.text(label));
          expect(rect.top, greaterThanOrEqualTo(summaryRect.bottom));
          expect(rect.bottom, lessThanOrEqualTo(cardRect.bottom));
        }
      });
    }

    testWidgets('a short summary is not faded or clipped', (tester) async {
      await _pump(
        tester,
        ThreadReportCard(
          initiallyOpen: true,
          report: ThreadReportAnnotation(
            entries: [_entry(summary: 'Done: **2** files, `ok`.')],
          ),
        ),
      );
      final summary = find.byKey(const Key('thread-report-summary'));
      final box = tester.renderObject<RenderThreadMarkdownBound>(summary);
      expect(box.overflows, isFalse);
      expect(_texts(tester, reportCard), contains('Done: 2 files, ok.'));
    });
  });

  group('ThreadReportCard starts folded (artboard 30)', () {
    final header = find.byKey(ThreadReportCard.headerKey);
    final batch = ThreadReportAnnotation(
      entries: [
        _entry(summary: _screenshotReport),
        const ThreadReportEntry(
          subagentId: 'w2',
          goal: 'Draft release notes',
          status: 'completed',
          toolCount: 4,
          durationSeconds: 233,
          summary: 'Drafted the notes with **two** sections.',
        ),
        const ThreadReportEntry(
          subagentId: 'w3',
          goal: 'Check CI matrix',
          status: 'completed',
          toolCount: 3,
          durationSeconds: 61,
          summary: 'All green.',
        ),
      ],
    );

    setUp(ThreadReportCard.resetFoldChoices);

    testWidgets('a batch arrives as one line with its state bar; tap lists '
        'the threads, tap a thread for its summary', (tester) async {
      final opened = <String?>[];
      await _pump(
        tester,
        ThreadReportCard(
          id: 'report-1',
          report: batch,
          onOpenThread: (entry) => opened.add(entry.subagentId),
          onContinue: (_, _) {},
        ),
      );
      expect(find.text('3 thread reports · all done'), findsOneWidget);
      expect(find.byKey(ThreadStateBar.barKey), findsOneWidget);
      // The longest run.
      expect(find.text('3m 53s'), findsOneWidget);
      expect(find.text('Draft release notes'), findsNothing);
      expect(find.byKey(const Key('thread-report-summary')), findsNothing);
      expect(tester.getSize(header).height, greaterThanOrEqualTo(56));

      await tester.tap(header);
      await tester.pumpAndSettle();
      expect(find.text('Draft release notes'), findsOneWidget);
      expect(find.text(_goal), findsOneWidget);
      expect(find.byKey(const Key('thread-report-summary')), findsNothing);

      await tester.tap(find.text('Draft release notes'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('thread-report-summary')), findsOneWidget);
      expect(find.text('Open thread'), findsOneWidget);
      expect(find.text('Continue'), findsOneWidget);
      await tester.tap(find.byKey(const Key('thread-report-open')));
      expect(opened, ['w2']);
      _expectNoRawMarkdown(_texts(tester, reportCard));

      // Another thread's summary replaces it.
      await tester.tap(find.text('Check CI matrix'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('thread-report-summary')), findsOneWidget);
      expect(find.text('All green.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('what was opened stays open when the card is rebuilt (the '
        'chat scrolled it away and back)', (tester) async {
      Widget card() => ThreadReportCard(id: 'report-1', report: batch);
      await _pump(tester, card());
      await tester.tap(header);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Draft release notes'));
      await tester.pumpAndSettle();

      await _pump(tester, const SizedBox.shrink());
      await _pump(tester, card());
      expect(find.text('Draft release notes'), findsOneWidget);
      expect(find.byKey(const Key('thread-report-summary')), findsOneWidget);
    });

    testWidgets('a mixed batch names its outcomes and is tinted', (
      tester,
    ) async {
      await _pump(
        tester,
        ThreadReportCard(
          report: ThreadReportAnnotation(
            entries: [
              _entry(summary: 'Done.'),
              const ThreadReportEntry(
                subagentId: 'w2',
                goal: 'Check CI matrix',
                status: 'error',
                summary: '`gh` is not installed on the runner.',
              ),
            ],
          ),
        ),
      );
      expect(find.text('2 thread reports · 1 done, 1 failed'), findsOneWidget);
      final scheme = Theme.of(tester.element(reportCard)).colorScheme;
      expect(find.byIcon(HermesIcons.error), findsOneWidget);
      final fill = tester
          .widget<Material>(
            find.descendant(of: reportCard, matching: find.byType(Material)),
          )
          .color;
      expect(fill, isNot(scheme.surfaceContainerLow));
    });

    testWidgets('one report is one line: its goal, opening to the summary', (
      tester,
    ) async {
      await _pump(
        tester,
        ThreadReportCard(
          report: ThreadReportAnnotation(
            entries: [_entry(summary: _screenshotReport)],
          ),
          onOpenThread: (_) {},
          onContinue: (_, _) {},
        ),
      );
      expect(find.byKey(const Key('thread-report-title')), findsOneWidget);
      expect(find.text(_goal), findsOneWidget);
      expect(find.byKey(const Key('thread-report-summary')), findsNothing);
      await tester.tap(header);
      await tester.pumpAndSettle();
      final title = tester.getRect(
        find.byKey(const Key('thread-report-title')),
      );
      final meta = tester.getRect(find.byKey(const Key('thread-report-meta')));
      final summary = tester.getRect(
        find.byKey(const Key('thread-report-summary')),
      );
      final open = tester.getRect(find.byKey(const Key('thread-report-open')));
      final card = tester.getRect(reportCard);
      expect(meta.top, greaterThanOrEqualTo(title.bottom));
      expect(summary.top, greaterThan(meta.bottom));
      expect(open.top, greaterThanOrEqualTo(summary.bottom));
      expect(card.contains(open.center), isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the header reads as one sentence to a screen reader', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _pump(
        tester,
        ThreadReportCard(
          report: ThreadReportAnnotation(entries: [_entry(summary: 'Done.')]),
        ),
      );
      expect(
        find.bySemanticsLabel('$_goal · finished, 17 tools · 1m 27s'),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('Open thread and Continue are 48dp targets that address the '
        'entry', (tester) async {
      final handle = tester.ensureSemantics();
      final opened = <String?>[];
      final continued = <String?>[];
      await _pump(
        tester,
        ThreadReportCard(
          initiallyOpen: true,
          report: ThreadReportAnnotation(
            entries: [_entry(summary: _screenshotReport)],
          ),
          onOpenThread: (entry) => opened.add(entry.subagentId),
          onContinue: (entry, _) => continued.add(entry.subagentId),
        ),
      );

      await tester.tap(find.byKey(const Key('thread-report-open')));
      // Continue opens the follow-up field inside the card; nothing is sent
      // until the owner types and sends.
      await tester.tap(find.byKey(const Key('thread-report-continue')));
      await tester.pump();
      expect(continued, isEmpty);
      expect(find.byType(AlertDialog), findsNothing);
      await tester.enterText(
        find.byKey(const Key('thread-text-field')),
        'Shorter',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('thread-text-send')));
      await tester.pump();
      expect(opened, ['w1']);
      expect(continued, ['w1']);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      handle.dispose();
    });

    testWidgets('a thread without an id offers no actions', (tester) async {
      await _pump(
        tester,
        ThreadReportCard(
          initiallyOpen: true,
          report: ThreadReportAnnotation(
            entries: [_entry(summary: 'Done.', subagentId: null)],
          ),
          onOpenThread: (_) {},
          onContinue: (_, _) {},
        ),
      );
      expect(find.byType(TextButton), findsNothing);
      expect(find.text('Done.'), findsOneWidget);
    });
  });

  group('ThreadReportCard expands a clipped report in place', () {
    final summary = find.byKey(const Key('thread-report-summary'));
    final disclosure = find.byKey(const Key('thread-report-expand'));
    const sentinel = 'END-OF-REPORT-SENTINEL';

    // Over the source budget, so the preview is cut before parsing; the
    // last lines carry an inert image, an inert link and the sentinel.
    final sourceCapped = [
      _screenshotReport,
      '',
      for (var i = 1; i <= 120; i++)
        '- **Step $i:** ran `check_$i` and it **passed** with no issues.',
      '',
      '![build badge](https://example.com/pixel.png)',
      '',
      'See [the log](https://example.com/log) for details.',
      '',
      '**$sentinel**',
    ].join('\n');

    String rendered(WidgetTester tester) => [
      for (final rich in tester.widgetList<RichText>(
        find.descendant(of: summary, matching: find.byType(RichText)),
      ))
        rich.text.toPlainText(),
    ].join('\n');

    RenderThreadMarkdownBound? bound(WidgetTester tester) {
      final found = find.descendant(
        of: summary,
        matching: find.byType(ThreadMarkdownBound),
        matchRoot: true,
      );
      return found.evaluate().isEmpty
          ? null
          : tester.renderObject<RenderThreadMarkdownBound>(found);
    }

    testWidgets('a cut report without a thread id expands to the whole, '
        'selectable, unfaded report and folds back', (tester) async {
      final handle = tester.ensureSemantics();
      await _pump(
        tester,
        ThreadReportCard(
          initiallyOpen: true,
          report: ThreadReportAnnotation(
            entries: [_entry(summary: sourceCapped, subagentId: null)],
          ),
          onOpenThread: (_) {},
          onContinue: (_, _) {},
        ),
      );
      expect(tester.takeException(), isNull);
      // No thread: no Open/Continue, but the report is still reachable.
      expect(find.byKey(const Key('thread-report-open')), findsNothing);
      expect(find.byKey(const Key('thread-report-continue')), findsNothing);
      expect(bound(tester)!.truncated, isTrue);
      expect(bound(tester)!.fades, isTrue);
      expect(rendered(tester), isNot(contains(sentinel)));
      expect(disclosure, findsOneWidget);
      expect(find.text('Show full report'), findsOneWidget);
      expect(
        tester.getSemantics(disclosure),
        matchesSemantics(
          label: 'Show full report',
          isButton: true,
          hasTapAction: true,
          hasFocusAction: true,
          isFocusable: true,
          hasEnabledState: true,
          isEnabled: true,
          hasExpandedState: true,
          isExpanded: false,
        ),
      );
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

      await tester.tap(disclosure);
      await tester.pump();
      await tester.pump();
      expect(tester.takeException(), isNull);

      // Whole report, no bound and no fade, sentinel at the very bottom.
      expect(bound(tester), isNull);
      final text = rendered(tester);
      expect(text, contains('Step 120:'));
      expect(text.trimRight(), endsWith(sentinel));
      _expectNoRawMarkdown(_texts(tester, reportCard));
      expect(
        tester.getRect(find.text(sentinel)).bottom,
        lessThanOrEqualTo(tester.getRect(summary).bottom + 0.5),
      );
      expect(
        tester.getRect(disclosure).top,
        greaterThanOrEqualTo(tester.getRect(summary).bottom),
      );
      // Still selectable inline, still inert.
      final paragraphs = _paragraphs(tester, summary);
      expect(paragraphs, isNotEmpty);
      for (final paragraph in paragraphs) {
        expect(paragraph.selectionRegistrar, isNotNull);
      }
      expect(
        find.descendant(of: reportCard, matching: find.byType(Image)),
        findsNothing,
      );
      expect(find.textContaining('build badge'), findsOneWidget);
      final link = _styleOf(tester, reportCard, 'the log');
      expect(
        link?.color,
        Theme.of(tester.element(reportCard)).colorScheme.primary,
      );
      await tester.ensureVisible(find.textContaining('See the log'));
      await tester.pump();
      await tester.tap(find.textContaining('See the log'));
      await tester.pump();
      expect(tester.takeException(), isNull);

      expect(find.text('Show less'), findsOneWidget);
      expect(
        tester.getSemantics(disclosure),
        matchesSemantics(
          label: 'Show less',
          isButton: true,
          hasTapAction: true,
          hasFocusAction: true,
          isFocusable: true,
          hasEnabledState: true,
          isEnabled: true,
          hasExpandedState: true,
          isExpanded: true,
        ),
      );

      await tester.ensureVisible(disclosure);
      await tester.pump();
      await tester.tap(disclosure);
      await tester.pump();
      await tester.pump();
      expect(bound(tester)!.fades, isTrue);
      expect(rendered(tester), isNot(contains(sentinel)));
      expect(find.text('Show full report'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('folding a long expanded report scrolls its start back', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(412, 800);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: hermesTheme(Brightness.light),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          home: Scaffold(
            body: ListView(
              children: [
                ThreadReportCard(
                  initiallyOpen: true,
                  report: ThreadReportAnnotation(
                    entries: [_entry(summary: sourceCapped)],
                  ),
                ),
                const SizedBox(height: 2000),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.tap(disclosure);
      await tester.pump();
      await tester.ensureVisible(disclosure);
      await tester.pumpAndSettle();
      expect(tester.getRect(summary).top, lessThan(0));

      await tester.tap(disclosure);
      await tester.pumpAndSettle();
      expect(tester.getRect(summary).top, greaterThanOrEqualTo(0));
      expect(tester.takeException(), isNull);
    });

    // Under the source budget, so only wrapping at a narrow width clips it.
    final wrapping = [
      for (var i = 1; i <= 2; i++) 'Finding $i: checked a module and it is ok.',
      sentinel,
    ].join('\n\n');

    testWidgets('a report that only wraps past the bound at a narrow width '
        'gets the disclosure; the same report fits wide', (tester) async {
      expect(wrapping.length, lessThan(512));
      for (final (width, clipped) in [(1200.0, false), (240.0, true)]) {
        await _pump(
          tester,
          ThreadReportCard(
            initiallyOpen: true,
            report: ThreadReportAnnotation(
              entries: [_entry(summary: wrapping)],
            ),
          ),
          width: width,
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
        final box = bound(tester)!;
        expect(box.truncated, isFalse, reason: 'width $width');
        expect(box.overflows, clipped, reason: 'width $width');
        expect(box.fades, clipped, reason: 'width $width');
        expect(disclosure, clipped ? findsOneWidget : findsNothing);
      }

      // Narrow: expanding drops the bound and shows the bottom line.
      await tester.tap(disclosure);
      await tester.pump();
      expect(bound(tester), isNull);
      expect(rendered(tester).trimRight(), endsWith(sentinel));
      final sentinelRect = tester.getRect(find.text(sentinel));
      expect(
        sentinelRect.bottom,
        lessThanOrEqualTo(tester.getRect(summary).bottom + 0.5),
      );
      expect(
        tester.getRect(disclosure).top,
        greaterThanOrEqualTo(sentinelRect.bottom),
      );
    });

    testWidgets('a short report has neither a fade nor a disclosure', (
      tester,
    ) async {
      await _pump(
        tester,
        ThreadReportCard(
          initiallyOpen: true,
          report: ThreadReportAnnotation(
            entries: [_entry(summary: 'Done: **2** files, `ok`.')],
          ),
          onOpenThread: (_) {},
        ),
      );
      await tester.pump();
      expect(bound(tester)!.fades, isFalse);
      expect(disclosure, findsNothing);
      expect(find.text('Show full report'), findsNothing);
    });

    testWidgets('only the opened entry shows its summary; Open and Continue '
        'still address it after expanding', (tester) async {
      final opened = <String?>[];
      final continued = <String?>[];
      await _pump(
        tester,
        ThreadReportCard(
          initiallyOpen: true,
          report: ThreadReportAnnotation(
            entries: [
              _entry(summary: sourceCapped),
              const ThreadReportEntry(
                subagentId: 'w2',
                goal: 'Second',
                status: 'completed',
                summary: 'Short.',
              ),
              ThreadReportEntry(
                subagentId: 'w3',
                goal: 'Third',
                status: 'completed',
                summary: sourceCapped,
              ),
            ],
          ),
          onOpenThread: (entry) => opened.add(entry.subagentId),
          onContinue: (entry, _) => continued.add(entry.subagentId),
        ),
      );
      // Listed: one line per thread, no summary yet.
      expect(find.byType(ThreadMarkdownBound), findsNothing);
      await tester.tap(find.text(_goal));
      await tester.pumpAndSettle();
      expect(find.byType(ThreadMarkdownBound), findsOneWidget);
      expect(disclosure, findsOneWidget);

      await tester.tap(disclosure);
      await tester.pump();
      expect(find.text('Show less'), findsOneWidget);
      expect(find.text(sentinel), findsOneWidget);

      final first = find.byKey(const ValueKey<String>('thread-report-entry-0'));
      for (final key in ['thread-report-open', 'thread-report-continue']) {
        final button = find.descendant(
          of: first,
          matching: find.byKey(Key(key)),
        );
        await tester.ensureVisible(button);
        await tester.pump();
        await tester.tap(button);
      }
      await tester.pump();
      final field = find.descendant(
        of: first,
        matching: find.byKey(const Key('thread-text-field')),
      );
      await tester.ensureVisible(field);
      await tester.enterText(field, 'Again');
      await tester.pump();
      await tester.tap(
        find.descendant(
          of: first,
          matching: find.byKey(const Key('thread-text-send')),
        ),
      );
      await tester.pump();
      expect(opened, ['w1']);
      expect(continued, ['w1']);
    });
  });

  group('ThreadMessageCard stays outside report Markdown styling', () {
    final messageCard = find.byType(ThreadMessageCard);

    testWidgets('an update stays selectable plain text', (tester) async {
      await _pump(
        tester,
        ThreadMessageCard(
          message: const ThreadMessageAnnotation(
            messageId: 'm1',
            kind: ThreadMessageKind.update,
            subagentId: 'ci',
            goal: 'Fix CI',
            text: '2 of 5 jobs **fail** on `API 35`:\n- golden drift\n- lint',
          ),
          onOpenThread: () {},
        ),
      );

      expect(find.textContaining('**fail**'), findsOneWidget);
      expect(find.byType(ThreadMarkdown), findsNothing);
      expect(find.text('Open thread'), findsOneWidget);
    });

    testWidgets('an open question keeps its container foreground', (
      tester,
    ) async {
      await _pump(
        tester,
        ThreadMessageCard(
          message: const ThreadMessageAnnotation(
            messageId: 'm2',
            kind: ThreadMessageKind.question,
            subagentId: 'lic',
            goal: 'Check licences',
            questionId: 'q1',
            text: 'Drop **pdfx_core** from the release?',
          ),
          question: const ThreadQuestionRecord(
            subagentId: 'lic',
            state: ThreadQuestionState.pending,
          ),
          onReply: (_) {},
        ),
      );

      final scheme = Theme.of(tester.element(messageCard)).colorScheme;
      expect(
        tester
            .widget<Text>(find.text('Drop **pdfx_core** from the release?'))
            .style
            ?.color,
        scheme.onTertiaryContainer,
      );
    });
  });
}
