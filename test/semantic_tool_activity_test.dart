import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/gateway_activity.dart';
import 'package:hermes_android/core/models/gateway_insight.dart';
import 'package:hermes_android/core/services/gateway_notice_store.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/utils/chat_display_items.dart';
import 'package:hermes_android/core/utils/thread_transcript.dart';
import 'package:hermes_android/core/widgets/activity_detail_sheet.dart';
import 'package:hermes_android/core/widgets/activity_row.dart';
import 'package:hermes_android/core/widgets/improvement_bubble.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/l10n_test_utils.dart';

import 'package:hermes_android/core/theme/hermes_icons.dart';

/// Purpose-first tool rows, action icons and described improvement cards
/// (OpenSpec `semantic-tool-activity`, tasks 3.1 and 3.2), against the
/// gateway's additive flat fields: `purpose` / `action_category` on tool
/// payloads and history, and `review_id` / `headline` / `explanation` on
/// `review.summary`.
void main() {
  GatewayToolActivity live(String type, Map<String, dynamic> data) =>
      GatewayToolActivity.fromGatewayEvent(type, data)!;

  Map<String, dynamic> terminal(String id, {Map<String, dynamic>? extra}) => {
    'tool_id': id,
    'name': 'terminal',
    'args': {'command': 'bd list --status open'},
    ...?extra,
  };

  group('tool display fields', () {
    test('the action category is an allowlist; anything else is absent', () {
      expect(
        ToolActionCategory.parse('read_skill'),
        ToolActionCategory.readSkill,
      );
      expect(
        ToolActionCategory.parse(' Inspect_Image '),
        ToolActionCategory.inspectImage,
      );
      for (final wire in [
        'search',
        'file_bug',
        'command',
        'read',
        'edit',
        'web',
        'browser',
        'code',
        'other',
      ]) {
        expect(ToolActionCategory.parse(wire)?.wire, wire);
      }
      for (final bad in [null, '', 'delete_everything', 42, true, {}]) {
        expect(ToolActionCategory.parse(bad), isNull, reason: '$bad');
      }
    });

    test('a live event carries the purpose and category; a missing or '
        'malformed pair leaves the legacy row', () {
      final call = live(
        'tool.start',
        terminal(
          'call-1',
          extra: {
            'purpose': '  checking for an\nexisting bug report ',
            'action_category': 'search',
          },
        ),
      );
      expect(call.purpose, 'checking for an existing bug report');
      expect(call.actionCategory, ToolActionCategory.search);

      final legacy = live('tool.start', terminal('call-2'));
      expect(legacy.purpose, isNull);
      expect(legacy.actionCategory, isNull);

      final bad = live(
        'tool.start',
        terminal(
          'call-3',
          extra: {'purpose': 7, 'action_category': 'wipe_disk'},
        ),
      );
      expect(bad.purpose, isNull);
      expect(bad.actionCategory, isNull);
    });

    test('a purpose is one bounded line', () {
      final long = 'a' * 400;
      final clean = ToolCallDisplay.cleanPurpose('x\u0000y\u0007 $long')!;
      expect(clean.startsWith('x y '), isTrue);
      expect(clean.length, ToolCallDisplay.maxPurposeLength);
      expect(clean.endsWith('…'), isTrue);
      expect(ToolCallDisplay.cleanPurpose(' \n\t'), isNull);
    });

    test('skill_view and vision_analyze establish their action without a '
        'gateway category; a valid gateway category wins', () {
      final skill = GatewayToolActivity(
        name: 'skill_view',
        phase: GatewayToolActivityPhase.completed,
      );
      expect(skill.effectiveActionCategory, ToolActionCategory.readSkill);
      final image = GatewayToolActivity(
        name: 'vision_analyze',
        phase: GatewayToolActivityPhase.completed,
      );
      expect(image.effectiveActionCategory, ToolActionCategory.inspectImage);
      final shell = GatewayToolActivity(
        name: 'terminal',
        phase: GatewayToolActivityPhase.completed,
      );
      expect(shell.effectiveActionCategory, isNull);
      final classified = GatewayToolActivity(
        name: 'terminal',
        phase: GatewayToolActivityPhase.completed,
        actionCategory: ToolActionCategory.fileBug,
      );
      expect(classified.effectiveActionCategory, ToolActionCategory.fileBug);
    });

    test('a later frame keeps the chosen purpose; a newer purpose replaces '
        'it; a display-only frame never changes the state', () {
      final start = live(
        'tool.start',
        terminal('call-1', extra: {'purpose': 'checking for a bug report'}),
      );
      final progressed = start.merge(
        live('tool.progress', {'tool_id': 'call-1', 'preview': '3 open'}),
      );
      expect(progressed.purpose, 'checking for a bug report');

      final done = progressed.merge(
        live('tool.complete', {
          ...terminal('call-1'),
          'summary': 'ok',
          'action_category': 'search',
        }),
      );
      expect(done.phase, GatewayToolActivityPhase.completed);
      expect(done.purpose, 'checking for a bug report');
      expect(done.actionCategory, ToolActionCategory.search);

      // A display-only frame (enrichment that arrives after the call).
      const type = 'tool.purpose';
      final enrichment = {
        'tool_id': 'call-1',
        'name': 'terminal',
        'purpose': 'checking for an existing bug report',
      };
      expect(GatewayToolActivity.isPhaseEvent(type, enrichment), isFalse);
      expect(
        GatewayToolActivity.isPhaseEvent('tool.complete', enrichment),
        isTrue,
      );
      final enriched = done.merge(live(type, enrichment), phaseChange: false);
      expect(enriched.phase, GatewayToolActivityPhase.completed);
      expect(enriched.identity, done.identity);
      expect(enriched.detail, done.detail);
      expect(enriched.purpose, 'checking for an existing bug report');
      expect(enriched.actionCategory, ToolActionCategory.search);

      // Settling and re-anchoring keep the display fields.
      final settled = live(
        'tool.start',
        terminal('call-9', extra: {'purpose': 'p', 'action_category': 'edit'}),
      ).settled(failed: true).anchoredAt(3);
      expect(settled.purpose, 'p');
      expect(settled.actionCategory, ToolActionCategory.edit);
    });

    test('stored history: fields on the result row or the assistant '
        'tool_calls entry, joined by call id; the result row wins', () {
      final messages = <Map<String, dynamic>>[
        {
          'id': 1,
          'role': 'assistant',
          'content': '',
          'tool_calls': [
            {
              'id': 'call-1',
              'purpose': 'checking for an existing bug report',
              'action_category': 'search',
              'function': {
                'name': 'terminal',
                'arguments': jsonEncode({'command': 'bd list'}),
              },
            },
            {
              'id': 'call-2',
              'purpose': 'filing a bug report',
              'action_category': 'command',
              'function': {'name': 'terminal', 'arguments': '{}'},
            },
          ],
        },
        {
          'id': 2,
          'role': 'tool',
          'name': 'terminal',
          'tool_call_id': 'call-1',
          'content': 'no matches',
        },
        {
          'id': 3,
          'role': 'tool',
          'name': 'terminal',
          'tool_call_id': 'call-2',
          'content': 'created hmy-1',
          'action_category': 'file_bug',
        },
      ];
      final byId = toolCallDisplayById(messages);
      expect(byId['call-1']!.purpose, 'checking for an existing bug report');
      expect(byId['call-1']!.category, ToolActionCategory.search);
      expect(byId['call-2']!.purpose, 'filing a bug report');
      expect(byId['call-2']!.category, ToolActionCategory.fileBug);

      final rows = toolActivitiesFromStoredMessages(messages);
      expect(rows.map((row) => row.purpose), [
        'checking for an existing bug report',
        'filing a bug report',
      ]);
      expect(rows.map((row) => row.actionCategory), [
        ToolActionCategory.search,
        ToolActionCategory.fileBug,
      ]);
      // An older gateway's history has none of it.
      final legacy = toolActivitiesFromStoredMessages([
        {
          'id': 4,
          'role': 'tool',
          'name': 'terminal',
          'tool_call_id': 'call-9',
          'content': 'ok',
        },
      ]);
      expect(legacy.single.purpose, isNull);
      expect(legacy.single.actionCategory, isNull);
    });
  });

  group('tool rows', () {
    Future<void> pump(
      WidgetTester tester,
      List<Widget> rows, {
      double width = 400,
      double textScale = 1,
    }) async {
      await tester.pumpWidget(
        testAppWithL10n(
          MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
            child: Scaffold(
              body: Center(
                child: SizedBox(
                  width: width,
                  child: ListView(children: rows),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
    }

    GatewayToolActivity call(
      String name, {
      GatewayToolActivityPhase phase = GatewayToolActivityPhase.completed,
      String? purpose,
      ToolActionCategory? category,
      String? summary,
      String? id,
    }) => GatewayToolActivity(
      name: name,
      toolId: id,
      phase: phase,
      purpose: purpose,
      actionCategory: category,
      summary: summary,
    );

    Finder rowIcon(Finder row) =>
        find.descendant(of: row, matching: find.byType(Icon));

    testWidgets('purpose first, then the friendly tool in muted parentheses; '
        'the row keeps its height, insets and tap target', (tester) async {
      await pump(tester, [
        ActivityRow.tool(
          key: const ValueKey('legacy'),
          activity: call('terminal', summary: 'running the test suite'),
          onTap: () {},
        ),
        ActivityRow.tool(
          key: const ValueKey('purpose'),
          activity: call(
            'terminal',
            purpose: 'checking for an existing bug report',
            category: ToolActionCategory.search,
            summary: 'bd list --status open',
          ),
          onTap: () {},
        ),
      ]);
      final legacy = find.byKey(const ValueKey('legacy'));
      final purpose = find.byKey(const ValueKey('purpose'));
      expect(
        find.text(
          'Checking for an existing bug report (Terminal)',
          findRichText: true,
        ),
        findsOneWidget,
      );
      // Same geometry as the row without a purpose.
      expect(tester.getSize(purpose), tester.getSize(legacy));
      expect(tester.getSize(purpose).height, ActivityRow.toolMinHeight);
      expect(
        tester.getRect(rowIcon(purpose)).left,
        tester.getRect(rowIcon(legacy)).left,
      );
      final legacyText = tester.getRect(
        find.descendant(of: legacy, matching: find.byType(RichText)).last,
      );
      final purposeText = tester.getRect(
        find.descendant(of: purpose, matching: find.byType(RichText)).last,
      );
      expect(purposeText.left, legacyText.left);
      expect(purposeText.height, legacyText.height);

      // The suffix is muted; the purpose keeps the row's colour.
      final rich = tester.widget<RichText>(
        find.descendant(of: purpose, matching: find.byType(RichText)).last,
      );
      final spans = <TextSpan>[];
      rich.text.visitChildren((span) {
        if (span is TextSpan && span.text != null) spans.add(span);
        return true;
      });
      final context = tester.element(purpose);
      final muted = HermesTokens.of(context).muted;
      expect(spans.first.text, 'Checking for an existing bug report');
      expect(spans.last.text, ' (Terminal)');
      expect(spans.last.style!.color, muted);

      // Search icon from the category; the exact tool and state for a
      // screen reader, purpose first.
      expect(
        find.descendant(
          of: purpose,
          matching: find.byIcon(HermesIcons.manageSearch),
        ),
        findsOneWidget,
      );
      final semantics = tester.ensureSemantics();
      expect(
        tester.getSemantics(purpose),
        matchesSemantics(
          label: 'Checking for an existing bug report, Terminal, Completed',
          isButton: true,
          hasTapAction: true,
          onTapHint: 'Show details',
        ),
      );
      semantics.dispose();
    });

    testWidgets('a lookup reads as a search and a filing as a filing; the '
        'state stays authoritative', (tester) async {
      await pump(tester, [
        ActivityRow.tool(
          key: const ValueKey('lookup'),
          activity: call(
            'terminal',
            purpose: 'checking for an existing bug report',
            category: ToolActionCategory.search,
          ),
        ),
        ActivityRow.tool(
          key: const ValueKey('filing'),
          activity: call(
            'terminal',
            phase: GatewayToolActivityPhase.running,
            purpose: 'filing a bug report',
            category: ToolActionCategory.fileBug,
          ),
        ),
        ActivityRow.tool(
          key: const ValueKey('failed'),
          activity: call(
            'terminal',
            phase: GatewayToolActivityPhase.failed,
            purpose: 'filing a bug report',
            category: ToolActionCategory.fileBug,
          ),
        ),
      ]);
      final semantics = tester.ensureSemantics();
      String label(String key) =>
          tester.getSemantics(find.byKey(ValueKey(key))).label;
      expect(label('lookup'), contains('Checking for an existing bug report'));
      expect(label('lookup'), endsWith('Completed'));
      // Filing is an attempt until the call completes.
      expect(label('filing'), 'Filing a bug report, Terminal, Running');
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('filing')),
          matching: find.byIcon(HermesIcons.bugReport),
        ),
        findsOneWidget,
      );
      // A failed filing says so and never claims the report exists.
      expect(
        find.text('Failed: Filing a bug report (Terminal)', findRichText: true),
        findsOneWidget,
      );
      expect(label('failed'), endsWith('Failed'));
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('failed')),
          matching: find.byIcon(HermesIcons.error),
        ),
        findsOneWidget,
      );
      semantics.dispose();
    });

    testWidgets('reading a saved skill uses the open book and examining a '
        'screenshot the image magnifier, with or without gateway fields', (
      tester,
    ) async {
      await pump(tester, [
        ActivityRow.tool(
          key: const ValueKey('skill-legacy'),
          activity: call(
            'skill_view',
            summary: 'hermes-android-chat-rendering',
          ),
        ),
        ActivityRow.tool(
          key: const ValueKey('image-legacy'),
          activity: call('vision_analyze', summary: 'shot.png'),
        ),
        ActivityRow.tool(
          key: const ValueKey('skill-purpose'),
          activity: call(
            'skill_view',
            purpose: 'reading the Android rendering runbook',
            category: ToolActionCategory.readSkill,
          ),
        ),
        ActivityRow.tool(
          key: const ValueKey('image-purpose'),
          activity: call(
            'vision_analyze',
            purpose: 'examining the screenshot',
            category: ToolActionCategory.inspectImage,
          ),
        ),
      ]);
      for (final key in ['skill-legacy', 'skill-purpose']) {
        expect(
          find.descendant(
            of: find.byKey(ValueKey(key)),
            matching: find.byIcon(HermesIcons.menuBook),
          ),
          findsOneWidget,
          reason: key,
        );
      }
      for (final key in ['image-legacy', 'image-purpose']) {
        expect(
          find.descendant(
            of: find.byKey(ValueKey(key)),
            matching: find.byIcon(HermesIcons.imageSearch),
          ),
          findsOneWidget,
          reason: key,
        );
      }
      // The action, not the internal function name.
      expect(
        find.text('Read skill: hermes-android-chat-rendering'),
        findsOneWidget,
      );
      expect(find.text('Inspect image: shot.png'), findsOneWidget);
      expect(
        find.text(
          'Reading the Android rendering runbook (Read skill)',
          findRichText: true,
        ),
        findsOneWidget,
      );
      expect(
        find.text(
          'Examining the screenshot (Inspect image)',
          findRichText: true,
        ),
        findsOneWidget,
      );
      expect(find.textContaining('Skill view'), findsNothing);
      expect(find.textContaining('Vision analyze'), findsNothing);
    });

    testWidgets('an absent or "other" category keeps the tool-class icon', (
      tester,
    ) async {
      await pump(tester, [
        ActivityRow.tool(
          key: const ValueKey('none'),
          activity: call('terminal', purpose: 'listing the worktrees'),
        ),
        ActivityRow.tool(
          key: const ValueKey('other'),
          activity: call(
            'read_file',
            purpose: 'reading the design',
            category: ToolActionCategory.other,
          ),
        ),
      ]);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('none')),
          matching: find.byIcon(HermesIcons.terminal),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('other')),
          matching: find.byIcon(HermesIcons.description),
        ),
        findsOneWidget,
      );
      expect(
        find.text('Reading the design (Read file)', findRichText: true),
        findsOneWidget,
      );
    });

    testWidgets('a long purpose stays one line at cover-screen width and with '
        'large text; the full line stays in the accessible label', (
      tester,
    ) async {
      const purpose =
          'checking whether an existing bug report already covers the '
          'reconnect banner that stays visible after the gateway restarts';
      for (final (width, scale) in [(320.0, 1.0), (320.0, 2.0), (700.0, 1.3)]) {
        await pump(
          tester,
          [
            ActivityRow.tool(
              activity: call('terminal', purpose: purpose),
              onTap: () {},
            ),
          ],
          width: width,
          textScale: scale,
        );
        expect(tester.takeException(), isNull);
        final paragraph = tester.renderObject<RenderParagraph>(
          find
              .descendant(
                of: find.byType(ActivityRow),
                matching: find.byType(RichText),
              )
              .last,
        );
        expect(paragraph.maxLines, 1);
        if (width == 320) expect(paragraph.didExceedMaxLines, isTrue);
        final semantics = tester.ensureSemantics();
        expect(
          tester.getSemantics(find.byType(ActivityRow)).label,
          startsWith('Checking whether an existing bug report'),
        );
        expect(
          tester.getSemantics(find.byType(ActivityRow)).label,
          contains('restarts, Terminal'),
        );
        semantics.dispose();
      }
    });

    testWidgets('the suffix is localized', (tester) async {
      await tester.pumpWidget(
        testAppWithL10n(
          Scaffold(
            body: ListView(
              children: [
                ActivityRow.tool(
                  activity: call('skill_view', purpose: '读取渲染手册'),
                ),
              ],
            ),
          ),
          locale: const Locale('zh'),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('读取渲染手册 （读取技能）', findRichText: true), findsOneWidget);
    });

    testWidgets('the detail sheet shows the purpose, the exact tool id, '
        'state and the redacted receipt', (tester) async {
      final activity = GatewayToolActivity(
        name: 'terminal',
        toolId: 'call-1',
        phase: GatewayToolActivityPhase.completed,
        purpose: 'checking for an existing bug report',
        actionCategory: ToolActionCategory.search,
        summary: 'bd list --status open',
      );
      final detail = ActivityCallDetail.resolve(
        ChatActivityStep.tool(
          id: activity.identity,
          activity: activity,
          storedRow: const {
            'role': 'tool',
            'tool_call_id': 'call-1',
            'content': 'no matching issues',
          },
        ),
        [
          {
            'role': 'assistant',
            'tool_calls': [
              {
                'id': 'call-1',
                'function': {
                  'name': 'terminal',
                  'arguments': jsonEncode({'command': 'bd list --status open'}),
                },
              },
            ],
          },
        ],
      );
      await tester.pumpWidget(
        testAppWithL10n(Scaffold(body: ActivityDetailSheet.call(detail))),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Terminal'), findsOneWidget); // friendly title
      expect(find.text('Checking for an existing bug report'), findsOneWidget);
      expect(find.text('Tool: terminal'), findsOneWidget);
      expect(find.text('Completed'), findsOneWidget);
      expect(find.textContaining('no matching issues'), findsWidgets);
      expect(find.textContaining('bd list --status open'), findsWidgets);
    });

    testWidgets('a group row keeps its grouping and the group sheet lists '
        'each call by its purpose', (tester) async {
      final calls = [
        GatewayToolActivity(
          name: 'terminal',
          toolId: 'a',
          phase: GatewayToolActivityPhase.completed,
          purpose: 'checking for an existing bug report',
        ),
        GatewayToolActivity(
          name: 'terminal',
          toolId: 'b',
          phase: GatewayToolActivityPhase.completed,
          summary: 'running the test suite',
        ),
      ];
      await pump(tester, [ActivityRow.group(first: calls.first, count: 2)]);
      expect(find.text('Ran 2 commands'), findsOneWidget);
      await tester.pumpWidget(
        testAppWithL10n(
          Scaffold(
            body: ActivityDetailSheet.group([
              for (final call in calls)
                ActivityCallDetail.resolve(
                  ChatActivityStep.tool(id: call.identity, activity: call),
                  const [],
                ),
            ]),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        find.text('Checking for an existing bug report (Terminal)'),
        findsOneWidget,
      );
      expect(find.text('Running the test suite'), findsOneWidget);
    });
  });

  group('described improvements', () {
    const receipt =
        "💾 Self-improvement review: Skill 'repo-agent-workflow' patched";
    Map<String, dynamic> described({
      String id = 'rev-1',
      String? explanation =
          'Handoffs now name ryderdavid/hermes-android and its target branch. '
          'Naming upstream sent a merge to the wrong repository.',
    }) => {
      'text': receipt,
      'review_id': id,
      'headline': 'Name your fork as the merge destination',
      'explanation': ?explanation,
    };

    test('reads the review id, headline and explanation; the receipt stays '
        'the text', () {
      final notice = GatewayNotice.fromGatewayEvent(
        'review.summary',
        described(),
      )!;
      expect(notice.reviewId, 'rev-1');
      expect(notice.headline, 'Name your fork as the merge destination');
      expect(notice.explanation, startsWith('Handoffs now name'));
      expect(notice.text, receipt);
      expect(notice.reviewOutcomes, ["Skill 'repo-agent-workflow' patched"]);
    });

    test('the review id is the identity wherever and however often the '
        'review is delivered', () {
      final a = GatewayNotice.fromGatewayEvent('review.summary', described())!;
      final replay = a.withAnchor('message:9').withGatewaySeq(40);
      expect(replay.identity, a.identity);
      expect(replay.sameReview(a), isTrue);
      final other = GatewayNotice.fromGatewayEvent(
        'review.summary',
        described(id: 'rev-2'),
      )!;
      expect(other.identity, isNot(a.identity));
      expect(other.sameWording(a), isTrue);
      // A legacy receipt-only notice keeps its old identity.
      final legacy = GatewayNotice.fromGatewayEvent('review.summary', {
        'text': receipt,
      })!;
      expect(legacy.reviewId, isNull);
      expect(legacy.identity, 'review||$receipt');
      expect(legacy.sameReview(legacy), isFalse);
    });

    test('bounded, single-line fields; a background notice takes none', () {
      final notice = GatewayNotice.fromGatewayEvent('review.summary', {
        'text': receipt,
        'review_id': 'r\n1',
        'headline': 'Line one\nline two ${'x' * 300}',
        'explanation': 'y' * 2000,
      })!;
      expect(notice.reviewId, 'r 1');
      expect(notice.headline!.contains('\n'), isFalse);
      expect(notice.headline!.length, 160);
      expect(notice.explanation!.length, 600);
      final background = GatewayNotice.fromGatewayEvent('background.complete', {
        'text': 'done',
        'review_id': 'x',
        'headline': 'nope',
      })!;
      expect(background.reviewId, isNull);
      expect(background.headline, isNull);
    });

    test('a headline-only frame still renders; an empty one does not', () {
      final notice = GatewayNotice.fromGatewayEvent('review.summary', {
        'headline': 'Name your fork',
      })!;
      expect(notice.text, 'Name your fork');
      expect(
        GatewayNotice.fromGatewayEvent('review.summary', {'review_id': 'x'}),
        isNull,
      );
    });

    test('the gateway anchor maps to a chat row id', () {
      expect(
        GatewayNotice.gatewayAnchorOf({'anchor_message_id': 12}),
        'message:12',
      );
      expect(
        GatewayNotice.gatewayAnchorOf({'anchor_message_id': 'abc'}),
        'message:abc',
      );
      expect(GatewayNotice.gatewayAnchorOf({'anchor_message_id': ''}), isNull);
      expect(GatewayNotice.gatewayAnchorOf(const {}), isNull);
    });

    test('the store keeps the description and identity across a restart; '
        'older saved entries still read', () async {
      SharedPreferences.setMockInitialValues({});
      final store = await GatewayNoticeStore.open();
      final notice = GatewayNotice.fromGatewayEvent(
        'review.summary',
        described(),
      )!.withAnchor('message:3').withGatewaySeq(7);
      await store.save(
        connectionIdentity: 'c',
        sessionId: 's',
        notices: [
          notice,
          const GatewayNotice(kind: GatewayNoticeKind.review, text: receipt),
        ],
      );
      final read = (await GatewayNoticeStore.open()).read(
        connectionIdentity: 'c',
        sessionId: 's',
      );
      expect(read.first.identity, notice.identity);
      expect(read.first.headline, notice.headline);
      expect(read.first.explanation, notice.explanation);
      expect(read.first.anchorMessageId, 'message:3');
      expect(read.last.reviewId, isNull);
      expect(read.last.headline, isNull);
    });

    Future<void> pumpBubble(
      WidgetTester tester,
      GatewayNotice notice, {
      required bool expanded,
    }) async {
      await tester.pumpWidget(
        testAppWithL10n(
          Scaffold(
            body: Center(
              child: SizedBox(
                width: 360,
                child: ImprovementBubble(
                  notice: notice,
                  expanded: expanded,
                  onToggle: () {},
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    testWidgets('collapsed: Improvement and the headline; expanded: the '
        'explanation, then the receipt once, secondary', (tester) async {
      final notice = GatewayNotice.fromGatewayEvent(
        'review.summary',
        described(),
      )!;
      await pumpBubble(tester, notice, expanded: false);
      expect(
        find.text(
          'Improvement: Name your fork as the merge destination',
          findRichText: true,
        ),
        findsOneWidget,
      );
      final collapsedHeight = tester.getSize(find.byType(InkWell)).height;
      expect(collapsedHeight, ImprovementBubble.lineMinHeight);
      expect(find.textContaining('patched'), findsNothing);

      await pumpBubble(tester, notice, expanded: true);
      expect(find.textContaining('Handoffs now name'), findsOneWidget);
      final receiptLine = find.text("Skill 'repo-agent-workflow' patched");
      expect(receiptLine, findsOneWidget);
      expect(find.text('Self-improvement review'), findsOneWidget);
      // Receipt below the explanation, small and muted.
      expect(
        tester.getTopLeft(receiptLine).dy,
        greaterThan(
          tester.getTopLeft(find.textContaining('Handoffs now name')).dy,
        ),
      );
      final context = tester.element(receiptLine);
      final receiptText = tester.widget<Text>(receiptLine);
      expect(receiptText.style!.color, HermesTokens.of(context).muted);
      expect(
        receiptText.style!.fontSize,
        Theme.of(context).textTheme.bodySmall!.fontSize,
      );
      // The headline line keeps its height when open.
      expect(
        tester.getSize(find.byType(InkWell)).height,
        ImprovementBubble.lineMinHeight,
      );
    });

    testWidgets('no explanation: the headline leads and the receipt shows '
        'once, without an invented explanation', (tester) async {
      final notice = GatewayNotice.fromGatewayEvent(
        'review.summary',
        described(explanation: null),
      )!;
      await pumpBubble(tester, notice, expanded: true);
      expect(
        find.byKey(const ValueKey('improvement-explanation')),
        findsNothing,
      );
      expect(find.text("Skill 'repo-agent-workflow' patched"), findsOneWidget);
    });

    testWidgets('a legacy receipt-only review renders as before', (
      tester,
    ) async {
      final notice = GatewayNotice.fromGatewayEvent('review.summary', {
        'text': receipt,
      })!;
      await pumpBubble(tester, notice, expanded: false);
      expect(
        find.text(
          "Improvement: Skill 'repo-agent-workflow' patched",
          findRichText: true,
        ),
        findsOneWidget,
      );
      await pumpBubble(tester, notice, expanded: true);
      final outcome = find.text("Skill 'repo-agent-workflow' patched");
      expect(outcome, findsOneWidget);
      final context = tester.element(outcome);
      expect(
        tester.widget<Text>(outcome).style!.color,
        Theme.of(context).colorScheme.onSurface,
      );
    });
  });

  group('backend history shapes', () {
    test('the raw REST tool row carries the enrichment only under '
        'display_metadata.tool_activity (map or JSON text); it wins over flat '
        'deterministic fields', () {
      final byId = toolCallDisplayById([
        {
          'role': 'tool',
          'tool_call_id': 'call-1',
          'name': 'terminal',
          'display_metadata': {
            'tool_activity': {
              'purpose': 'Checking the test suite status',
              'action_category': 'search',
            },
          },
        },
        {
          'role': 'tool',
          'tool_call_id': 'call-2',
          'name': 'terminal',
          'action_category': 'command',
          'display_metadata': jsonEncode({
            'tool_activity': {'purpose': 'Filing an issue'},
          }),
        },
        {
          'role': 'tool',
          'tool_call_id': 'call-3',
          'name': 'terminal',
          'purpose': 'Reading a file',
          'action_category': 'read',
          'display_metadata': '{not json',
        },
      ]);
      expect(byId['call-1']!.purpose, 'Checking the test suite status');
      expect(byId['call-1']!.category, ToolActionCategory.search);
      expect(byId['call-2']!.purpose, 'Filing an issue');
      expect(byId['call-2']!.category, ToolActionCategory.command);
      expect(byId['call-3']!.purpose, 'Reading a file');
      expect(byId['call-3']!.category, ToolActionCategory.read);
    });

    Map<String, dynamic> reviewRow(Object? metadata, {Object id = 7}) => {
      'id': id,
      'role': 'assistant',
      'content':
          "💾 Self-improvement review: Skill 'repo-agent-workflow' patched",
      'display_kind': 'review_summary',
      'display_metadata': ?metadata,
      'timestamp': 1792544200,
    };
    final record = {
      'review_id': 'rev-1',
      'text': "💾 Self-improvement review: Skill 'repo-agent-workflow' patched",
      'receipt': ["Skill 'repo-agent-workflow' patched"],
      'headline': 'Name your fork as the merge destination',
      'explanation': 'Handoffs now name the fork.',
    };

    test('a stored review_summary row is the same review the live frame '
        'was; other rows are not reviews', () {
      final live = GatewayNotice.fromGatewayEvent('review.summary', record)!;
      for (final metadata in [record, jsonEncode(record)]) {
        final stored = GatewayNotice.fromStoredReviewRow(reviewRow(metadata))!;
        expect(stored.identity, live.identity);
        expect(stored.headline, record['headline']);
        expect(stored.explanation, record['explanation']);
        expect(stored.receivedAt, isNotNull);
      }
      final legacy = GatewayNotice.fromStoredReviewRow(reviewRow(null))!;
      expect(legacy.reviewId, isNull);
      expect(legacy.reviewSummary, "Skill 'repo-agent-workflow' patched");
      expect(
        GatewayNotice.fromStoredReviewRow({
          ...reviewRow(record),
          'display_kind': null,
        }),
        isNull,
      );
      expect(
        GatewayNotice.fromStoredReviewRow({
          ...reviewRow(record),
          'role': 'user',
        }),
        isNull,
      );
    });

    test('the stored row draws once, as a notice at its place; a live copy '
        'with the same id is not drawn again; a different id still is; '
        'export quotes it instead of a Hermes reply', () {
      final messages = <Map<String, dynamic>>[
        {'id': 1, 'role': 'user', 'content': 'go'},
        {'id': 2, 'role': 'assistant', 'content': 'All done'},
        reviewRow(record, id: 3),
        {'id': 4, 'role': 'user', 'content': 'next'},
        {'id': 5, 'role': 'assistant', 'content': 'Sure'},
      ];
      final live = GatewayNotice.fromGatewayEvent(
        'review.summary',
        record,
      )!.withAnchor('message:5');
      final other = GatewayNotice.fromGatewayEvent('review.summary', {
        ...record,
        'review_id': 'rev-2',
      })!.withAnchor('message:5');
      final items = buildChatDisplayItems(
        messages: messages,
        notices: [live, other],
      );
      expect(
        [
          for (final item in items)
            if (item is GatewayNotice)
              'notice:${item.reviewId}'
            else if (item is Map<String, dynamic>)
              '${item['role']}:${item['_display_content']}',
        ],
        [
          'user:go',
          'assistant:All done',
          'notice:rev-1',
          'user:next',
          'assistant:Sure',
          'notice:rev-2',
        ],
      );
      // The reply after the review keeps the user's prompt for retry.
      final sure = items.whereType<Map<String, dynamic>>().last;
      expect(sure['_retry_prompt'], 'next');

      final text = conversationExportText(
        title: 'T',
        messages: messages,
        youHeading: 'You',
        hermesHeading: 'Hermes',
        processFallback: 'Process',
      );
      expect(text, contains('> Name your fork as the merge destination'));
      expect('Hermes'.allMatches(text).length, 2);
      expect(text, isNot(contains('💾')));
    });
  });
}
