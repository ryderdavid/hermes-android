import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/gateway_insight.dart';
import 'package:hermes_android/core/utils/chat_display_items.dart';
import 'package:hermes_android/core/widgets/activity_detail_sheet.dart';
import 'package:hermes_android/core/widgets/activity_row.dart';
import 'package:hermes_android/core/widgets/gateway_insight_card.dart';
import 'package:hermes_android/l10n/app_localizations.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

void main() {
  group('GatewayReasoningUpdate', () {
    test('appends deltas and replaces them with reasoning.available', () {
      final first = GatewayReasoningUpdate.fromGatewayEvent('reasoning.delta', {
        'text': 'Check the ',
      })!;
      final second = GatewayReasoningUpdate.fromGatewayEvent(
        'reasoning.delta',
        {'text': 'gateway contract.'},
      )!;
      final available = GatewayReasoningUpdate.fromGatewayEvent(
        'reasoning.available',
        {'text': 'Verified the complete gateway contract.', 'verbose': true},
      )!;

      final streamed = second.applyTo(first.applyTo(''));
      expect(streamed, 'Check the gateway contract.');
      expect(
        available.applyTo(streamed),
        'Verified the complete gateway contract.',
      );
      expect(available.verbose, isTrue);
    });

    test('ignores unrelated, empty, and NUL-only events', () {
      expect(
        GatewayReasoningUpdate.fromGatewayEvent('thinking.delta', {
          'text': 'not reasoning',
        }),
        isNull,
      );
      expect(
        GatewayReasoningUpdate.fromGatewayEvent('reasoning.delta', {
          'text': '\u0000',
        }),
        isNull,
      );
    });
  });

  group('GatewayNotice', () {
    test('parses background completion and review summary', () {
      final background = GatewayNotice.fromGatewayEvent('background.complete', {
        'task_id': 'bg-7',
        'text': 'Indexed the selected files.',
      })!;
      final review = GatewayNotice.fromGatewayEvent('review.summary', {
        'text': 'Two changes require review.',
      })!;

      expect(background.kind, GatewayNoticeKind.background);
      expect(background.title, 'Background task bg-7 completed');
      expect(review.kind, GatewayNoticeKind.review);
      expect(review.title, 'Hermes review');
    });

    // The agent's `display.review.summary_callback` is
    // "💾 <localized label>: {summary}" in every locale.
    test('review display text drops only the generated 💾 marker', () {
      final review = GatewayNotice.fromGatewayEvent('review.summary', {
        'text': "💾 Self-improvement review: Skill 'hermes-android' updated.",
      })!;
      expect(
        review.displayText,
        "Self-improvement review: Skill 'hermes-android' updated.",
      );
      // The raw text, and so the dedupe identity, is untouched.
      expect(
        review.text,
        "💾 Self-improvement review: Skill 'hermes-android' updated.",
      );
      expect(
        review.identity,
        "review||💾 Self-improvement review: Skill 'hermes-android' updated.",
      );

      GatewayNotice reviewOf(String text) =>
          GatewayNotice(kind: GatewayNoticeKind.review, text: text);
      // Localized producer strings and an emoji-presentation selector.
      expect(reviewOf('💾 自己改善レビュー: x').displayText, '自己改善レビュー: x');
      expect(
        reviewOf('💾\u{FE0F} Memory updated').displayText,
        'Memory updated',
      );
      // Anything else is kept verbatim: other leading emoji, a 💾 that is
      // not the leading marker, and a bare marker with nothing after it.
      expect(
        reviewOf('🚀 Shipped 💾 notes').displayText,
        '🚀 Shipped 💾 notes',
      );
      expect(reviewOf('Saved 💾 twice').displayText, 'Saved 💾 twice');
      expect(reviewOf('💾Tight').displayText, '💾Tight');
      expect(reviewOf('💾').displayText, '💾');
      // Other notice kinds never lose text.
      expect(
        const GatewayNotice(
          kind: GatewayNoticeKind.background,
          text: '💾 Backup written',
        ).displayText,
        '💾 Backup written',
      );
    });
  });

  group('Gateway Desktop activity events', () {
    test('parses notification level, stable key, and TTL', () {
      final notification = GatewayNotification.fromEventData({
        'key': 'usage',
        'level': 'warn',
        'text': 'Context usage is high.',
        'ttl_ms': 2500,
      })!;

      expect(notification.key, 'usage');
      expect(notification.level, GatewayNotificationLevel.warning);
      expect(notification.ttl, const Duration(milliseconds: 2500));
    });

    test('merges subagent progress into its stable activity', () {
      final started =
          GatewaySubagentActivity.fromGatewayEvent('subagent.start', {
            'subagent_id': 'child-1',
            'goal': 'Inspect Android transport',
            'task_index': 1,
            'task_count': 2,
          })!;
      final completed =
          GatewaySubagentActivity.fromGatewayEvent('subagent.complete', {
            'subagent_id': 'child-1',
            'goal': 'Inspect Android transport',
            'summary': 'Transport inspected.',
          })!;

      final merged = started.merge(completed);
      expect(merged.id, 'child-1');
      expect(merged.isComplete, isTrue);
      expect(merged.detail, 'Transport inspected.');
      expect(merged.taskIndex, 1);
    });
  });

  group('GatewayInterimTransition', () {
    test('does not duplicate text that was already streamed', () {
      final result = GatewayInterimTransition.resolve(
        currentText: 'Interim result.',
        interimText: 'Interim result.',
        alreadyStreamed: true,
      );

      expect(result.sealedText, 'Interim result.');
      expect(result.startsNewMessage, isTrue);
    });

    test('repairs a partially streamed interim from authoritative text', () {
      final result = GatewayInterimTransition.resolve(
        currentText: 'Interim ',
        interimText: 'Interim result.',
        alreadyStreamed: true,
      );

      expect(result.sealedText, 'Interim result.');
    });

    test('adds an interim that was not previously streamed', () {
      final result = GatewayInterimTransition.resolve(
        currentText: '',
        interimText: 'Fresh interim.',
        alreadyStreamed: false,
      );

      expect(result.sealedText, 'Fresh interim.');
      expect(result.startsNewMessage, isTrue);
    });
  });

  testWidgets('reasoning and notices expose selectable content', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => ListView(
              children: [
                ActivityRow.reasoning(
                  headline: reasoningHeadlineOf(
                    'Verified the complete gateway contract.\nThen the rest.',
                  ),
                  onTap: () => showActivityDetailSheet(
                    context,
                    step: const ChatActivityStep.reasoning(
                      id: 'reasoning:1',
                      reasoning:
                          'Verified the complete gateway contract.\nThen the rest.',
                    ),
                    messages: const [],
                  ),
                ),
                ActivityRow.notice(
                  notice: const GatewayNotice(
                    kind: GatewayNoticeKind.background,
                    taskId: 'bg-7',
                    text: 'Indexed the selected files.',
                  ),
                  onTap: () => showActivityDetailSheet(
                    context,
                    notice: const GatewayNotice(
                      kind: GatewayNoticeKind.background,
                      taskId: 'bg-7',
                      text: 'Indexed the selected files.',
                    ),
                    messages: const [],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));

    // The reasoning row shows its first line; the notice is a single-line
    // row (title + text), not a card.
    expect(
      find.text('Verified the complete gateway contract.'),
      findsOneWidget,
    );
    expect(
      find.text('Background task bg-7 completed — Indexed the selected files.'),
      findsOneWidget,
    );
    expect(find.byType(Card), findsNothing);

    // Tapping the notice row opens the bottom drawer with the full text.
    await tester.tap(find.byType(ActivityRow).last);
    await tester.pumpAndSettle();
    expect(find.text('Background task bg-7 completed'), findsOneWidget);
    expect(find.text('Indexed the selected files.'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(ActivityDetailSheet),
        matching: find.byType(SelectionArea),
      ),
      findsOneWidget,
    );
  });

  testWidgets('review notice shows one fact-check icon instead of the 💾', (
    tester,
  ) async {
    const review = GatewayNotice(
      kind: GatewayNoticeKind.review,
      text: "💾 Self-improvement review: Skill 'hermes-android' updated.",
    );
    const background = GatewayNotice(
      kind: GatewayNoticeKind.background,
      taskId: 'bg-7',
      text: '💾 Backup written.',
    );
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => ListView(
              children: [
                ActivityRow.notice(
                  key: const ValueKey('review-row'),
                  notice: review,
                  onTap: () => showActivityDetailSheet(
                    context,
                    notice: review,
                    messages: const [],
                  ),
                ),
                ActivityRow.notice(
                  key: const ValueKey('background-row'),
                  notice: background,
                ),
              ],
            ),
          ),
        ),
      ),
    );

    const rowText =
        "Hermes review — Self-improvement review: Skill 'hermes-android' updated.";
    final reviewRow = find.byKey(const ValueKey('review-row'));
    expect(
      find.descendant(of: reviewRow, matching: find.text(rowText)),
      findsOneWidget,
    );
    expect(find.textContaining('Hermes review — 💾'), findsNothing);
    // Exactly one leading icon: Material's rounded fact_check glyph.
    final reviewIcons = tester.widgetList<Icon>(
      find.descendant(of: reviewRow, matching: find.byType(Icon)),
    );
    expect(reviewIcons.map((icon) => icon.icon), [HermesIcons.factCheck]);
    expect(gatewayNoticeIcon(GatewayNoticeKind.review), HermesIcons.factCheck);

    // Accessibility: one button node read without the emoji. A review sits
    // among a turn's tool rows, so it is the same compact 40dp target as a
    // tool row (hmy-xov); a background notice keeps 48dp.
    expect(tester.getSize(reviewRow).height, ActivityRow.toolMinHeight);
    expect(
      tester.getSize(find.byKey(const ValueKey('background-row'))).height,
      ActivityRow.minHeight,
    );
    expect(
      tester.getSemantics(reviewRow),
      isSemantics(
        label: '$rowText, Completed',
        isButton: true,
        hasTapAction: true,
        onTapHint: 'Show details',
      ),
    );

    // A background notice keeps its icon and its text verbatim.
    final backgroundRow = find.byKey(const ValueKey('background-row'));
    expect(
      find.descendant(
        of: backgroundRow,
        matching: find.text(
          'Background task bg-7 completed — 💾 Backup written.',
        ),
      ),
      findsOneWidget,
    );
    expect(
      tester
          .widgetList<Icon>(
            find.descendant(of: backgroundRow, matching: find.byType(Icon)),
          )
          .map((icon) => icon.icon),
      [HermesIcons.taskAlt],
    );

    // The detail sheet uses the same icon and the same display text.
    await tester.tap(reviewRow);
    await tester.pumpAndSettle();
    final sheet = find.byType(ActivityDetailSheet);
    expect(
      find.descendant(of: sheet, matching: find.text('Hermes review')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: sheet,
        matching: find.text(
          "Self-improvement review: Skill 'hermes-android' updated.",
        ),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: sheet, matching: find.textContaining('💾')),
      findsNothing,
    );
    expect(
      tester
          .widgetList<Icon>(
            find.descendant(of: sheet, matching: find.byType(Icon)),
          )
          .map((icon) => icon.icon),
      [HermesIcons.factCheck],
    );
    expect(
      find.descendant(of: sheet, matching: find.byType(SelectionArea)),
      findsOneWidget,
    );
    handle.dispose();
  });

  testWidgets('subagent card exposes delegated progress', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: GatewaySubagentCard(
            activities: [
              GatewaySubagentActivity(
                id: 'child-1',
                goal: 'Inspect Android transport',
                phase: GatewaySubagentPhase.running,
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('1 delegated task(s) active'), findsOneWidget);
    expect(find.text('Inspect Android transport'), findsOneWidget);
  });
}
