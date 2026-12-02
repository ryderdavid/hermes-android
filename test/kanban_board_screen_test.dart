import 'dart:convert';
import 'dart:io';
import 'dart:ui'
    show DisplayFeature, DisplayFeatureState, DisplayFeatureType, Tristate;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/kanban_board.dart';
import 'package:hermes_android/core/screens/kanban_board_screen.dart';
import 'package:hermes_android/core/services/kanban_board_source.dart';
import 'package:hermes_android/core/surfaces/a2ui/a2ui_surface_renderer.dart';
import 'package:hermes_android/core/surfaces/a2ui/hermes_catalog.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/utils/kanban_board_a2ui.dart';
import 'package:hermes_android/l10n/app_localizations.dart';

const _cover = Size(380, 800);
// Fold-class inner display, portrait.
const _unfolded = Size(720, 840);

Future<void> _pumpBoard(
  WidgetTester tester,
  KanbanBoardSource source, {
  Size size = _cover,
  bool reduceMotion = true,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: hermesTheme(Brightness.light),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('en'),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
        child: child!,
      ),
      home: KanbanBoardScreen(source: source),
    ),
  );
  if (reduceMotion) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }
}

Future<void> _resize(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  await tester.pumpAndSettle();
}

/// Built cards, including ones laid out just past the viewport edge (the
/// square test font wraps more than Roboto).
Finder _card(String id) =>
    find.byKey(KanbanBoardScreen.cardKey(id), skipOffstage: false);

Future<void> _tapCard(WidgetTester tester, String id) async {
  await tester.ensureVisible(_card(id));
  await tester.pumpAndSettle();
  await tester.tap(_card(id));
  await tester.pumpAndSettle();
}

Finder _lane(KanbanLaneFilter lane) =>
    find.byKey(KanbanBoardScreen.laneKey(lane));
Finder get _detail => find.byKey(KanbanBoardScreen.detailKey);
Finder get _list => find.byKey(KanbanBoardScreen.listKey);

void main() {
  group('board read seam', () {
    test('parses the dashboard GET /board shape without inventing data', () {
      final board = KanbanBoardSnapshot.parse({
        'columns': [
          {
            'name': 'blocked',
            'tasks': [
              {
                'id': 't_1',
                'title': 'Check folded layout',
                'status': 'blocked',
                'assignee': 'coder',
                'priority': 2,
                'block_kind': 'needs_input',
                'latest_summary': 'waiting',
                'progress': {'done': 1, 'total': 3},
                'warnings': {'count': 2},
                'created_at': 1764600000,
              },
              {'id': 't_2'}, // no title: dropped
            ],
          },
          {
            'name': 'running',
            'tasks': [
              {
                'id': 't_3',
                'title': 'Render goldens',
                'block_kind': 'something_new',
                'current_run_id': 9,
              },
            ],
          },
          {
            'name': 'archived',
            'tasks': [
              {'id': 't_4', 'title': 'old'},
            ],
          },
        ],
        'assignees': ['coder', 3],
        'now': 1764601000,
      }, provenance: KanbanBoardProvenance.gatewayRead);

      expect(board.isLive, isTrue);
      expect(board.tasks.map((t) => t.id), ['t_1', 't_3']);
      final blocked = board.taskById('t_1')!;
      expect(blocked.column, KanbanColumn.blocked);
      expect(blocked.blockKind, KanbanBlockKind.needsInput);
      expect(blocked.childrenDone, 1);
      expect(blocked.childrenTotal, 3);
      expect(blocked.warningCount, 2);
      expect(blocked.isAssigned, isTrue);
      final running = board.taskById('t_3')!;
      expect(running.blockKind, KanbanBlockKind.unknown);
      expect(running.isAssigned, isFalse);
      expect(running.currentRunId, 9);
      expect(board.assignees, ['coder']);
      expect(board.readAt, isNotNull);
    });

    test('the synthetic source never reports a live read', () async {
      final source = SyntheticKanbanBoardSource();
      final board = await source.read();
      expect(source.provenance, KanbanBoardProvenance.syntheticFixture);
      expect(board.isLive, isFalse);
      expect(board.tasks, isNotEmpty);
      expect(board.tasks.every((t) => t.id.startsWith('fixture-')), isTrue);
    });
  });

  group('pane split', () {
    test('one pane on a cover screen, two when the detail fits', () {
      expect(kanbanPaneSplit(380, const []), isNull);
      expect(kanbanPaneSplit(600, const []), isNull);
      final split = kanbanPaneSplit(740, const [])!;
      expect(split.listWidth, closeTo(310.8, 0.1)); // 42% of 740
      expect(740 - split.listWidth, greaterThanOrEqualTo(320));
      expect(split.gap, 0);
    });

    test('a separating hinge becomes the gap; a flat fold is ignored', () {
      const hinge = DisplayFeature(
        bounds: Rect.fromLTWH(400, 0, 20, 800),
        type: DisplayFeatureType.hinge,
        state: DisplayFeatureState.unknown,
      );
      final split = kanbanPaneSplit(820, const [hinge])!;
      expect(split.listWidth, 400);
      expect(split.gap, 20);

      const flatFold = DisplayFeature(
        bounds: Rect.fromLTWH(368, 0, 0, 800),
        type: DisplayFeatureType.fold,
        state: DisplayFeatureState.postureFlat,
      );
      expect(kanbanPaneSplit(736, const [flatFold])!.gap, 0);

      const halfOpen = DisplayFeature(
        bounds: Rect.fromLTWH(368, 0, 0, 800),
        type: DisplayFeatureType.fold,
        state: DisplayFeatureState.postureHalfOpened,
      );
      final folded = kanbanPaneSplit(736, const [halfOpen])!;
      expect(folded.listWidth, 368);
    });
  });

  testWidgets('cover screen: one column, lane filter, tap-through and Back', (
    tester,
  ) async {
    await _pumpBoard(tester, SyntheticKanbanBoardSource());

    expect(find.byKey(KanbanBoardScreen.previewBannerKey), findsOneWidget);
    expect(find.text('Synthetic preview'), findsOneWidget);
    expect(find.text('Preview · synthetic data'), findsOneWidget);
    expect(_detail, findsNothing);
    // Blocked first, and the cards span the pane's width: one column.
    final listRect = tester.getRect(_list);
    final cardRect = tester.getRect(_card('fixture-t07'));
    expect(cardRect.width, greaterThan(listRect.width - 40));
    expect(find.text('Blocked · Needs input'), findsOneWidget);
    expect(find.text('Unassigned'), findsWidgets);
    // Done work is out of the default lane.
    expect(_card('fixture-t01'), findsNothing);

    await tester.tap(_lane(KanbanLaneFilter.blocked));
    await tester.pumpAndSettle();
    expect(_card('fixture-t07'), findsOneWidget);
    expect(_card('fixture-t12'), findsOneWidget);
    expect(_card('fixture-t05'), findsNothing);

    await _tapCard(tester, 'fixture-t07');
    expect(_detail, findsOneWidget);
    expect(_list, findsNothing);
    expect(find.text("Why it's blocked"), findsOneWidget);
    expect(find.text('Synthetic'), findsOneWidget);
    expect(find.text('Read-only here · no Steer or Stop'), findsOneWidget);
    // Times are relative to the read's clock, not the phone's time zone.
    expect(find.text('3 hours ago'), findsOneWidget); // created
    expect(find.text('1 hour ago'), findsOneWidget); // run started

    // System Back returns to the list, with the lane kept.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(_detail, findsNothing);
    expect(_card('fixture-t12'), findsOneWidget);
    expect(_card('fixture-t05'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('selection and lane survive unfolding, folding and Back', (
    tester,
  ) async {
    await _pumpBoard(tester, SyntheticKanbanBoardSource());
    await tester.tap(_lane(KanbanLaneFilter.running));
    await tester.pumpAndSettle();
    await _tapCard(tester, 'fixture-t09');
    expect(_detail, findsOneWidget);
    expect(_list, findsNothing);

    // Unfold: list and detail side by side, same card, same lane.
    await _resize(tester, _unfolded);
    expect(_list, findsOneWidget);
    expect(_detail, findsOneWidget);
    expect(
      find.descendant(
        of: _detail,
        matching: find.text('Summarize sample worker transcripts'),
      ),
      findsOneWidget,
    );
    expect(
      tester.getRect(_list).right,
      lessThanOrEqualTo(tester.getRect(_detail).left),
    );
    expect(_card('fixture-t09'), findsOneWidget);
    expect(_card('fixture-t07'), findsNothing); // still the Running lane
    final handle = tester.ensureSemantics();
    final tile = tester.getSemantics(_card('fixture-t09')).getSemanticsData();
    expect(tile.flagsCollection.isSelected, Tristate.isTrue);
    expect(tile.hasAction(SemanticsAction.tap), isTrue);
    handle.dispose();

    // Pick another card in the wide layout, then fold.
    await _tapCard(tester, 'fixture-t05');
    await _resize(tester, _cover);
    expect(_list, findsNothing);
    expect(
      find.descendant(
        of: _detail,
        matching: find.text('Generate sample board goldens'),
      ),
      findsOneWidget,
    );

    // Back on the folded screen: the list, still on Running.
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(_detail, findsNothing);
    expect(_card('fixture-t05'), findsOneWidget);
    expect(_card('fixture-t07'), findsNothing);

    // Unfold with nothing selected: the select prompt and the summary.
    await _resize(tester, _unfolded);
    expect(find.byKey(KanbanBoardScreen.selectPromptKey), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('board summary draws the real A2UI payload, with no actions', (
    tester,
  ) async {
    await _pumpBoard(tester, SyntheticKanbanBoardSource(), size: _unfolded);
    final summary = find.byKey(KanbanBoardScreen.summaryKey);
    expect(summary, findsOneWidget);
    expect(
      find.descendant(of: summary, matching: find.text('Board summary')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: summary,
        matching: find.text('Synthetic fixture · not live data'),
      ),
      findsOneWidget,
    );
    // The fallback text would mean the renderer refused the payload.
    final board = await SyntheticKanbanBoardSource().read();
    final envelope = kanbanBoardSummaryEnvelope(
      board,
      title: 'Board summary',
      caption: 'Synthetic fixture · not live data',
      columnLabel: (column) => column.wire,
    );
    expect(
      find.descendant(of: summary, matching: find.text(envelope.fallbackText)),
      findsNothing,
    );
    expect(
      find.descendant(of: summary, matching: find.text('Ready')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: summary, matching: find.byType(FilledButton)),
      findsNothing,
    );
    expect(
      find.descendant(of: summary, matching: find.byType(TextButton)),
      findsNothing,
    );

    final messages = (envelope.payload!['messages'] as List)
        .cast<Map<String, dynamic>>();
    expect(
      () => guardA2uiMessages(
        messages,
        surfaceId: envelope.surfaceId,
        catalog: hermesCatalog,
      ),
      returnsNormally,
    );
    final out = Platform.environment['KANBAN_A2UI_OUT'];
    if (out != null) {
      File(out).writeAsStringSync(
        const JsonEncoder.withIndent('  ').convert({
          'note':
              'Preview payload for review: synthetic fixture values, not '
              'published to any chat.',
          'envelope': {
            'surface_id': envelope.surfaceId,
            'renderer': envelope.renderer,
            'renderer_version': envelope.rendererVersion,
            'catalog_id': envelope.catalogId,
            'title': envelope.title,
            'fallback_text': envelope.fallbackText,
            'payload': envelope.payload,
          },
        }),
      );
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('lane chips and cards read well to TalkBack', (tester) async {
    final handle = tester.ensureSemantics();
    await _pumpBoard(tester, SyntheticKanbanBoardSource());
    expect(find.bySemanticsLabel('Blocked, 2 cards'), findsWidgets);
    final active = tester
        .getSemantics(_lane(KanbanLaneFilter.active))
        .getSemanticsData();
    expect(active.label, 'Active, 9 cards');
    expect(active.flagsCollection.isSelected, Tristate.isTrue);
    expect(active.hasAction(SemanticsAction.tap), isTrue);
    final card = tester.getSemantics(_card('fixture-t12')).getSemanticsData();
    expect(card.label, contains('Publish synthetic release notes draft'));
    expect(card.label, contains('Waiting on another card'));
    expect(card.label, contains('Unassigned'));
    expect(card.hasAction(SemanticsAction.tap), isTrue);
    // 48dp targets for the lane chips.
    expect(
      tester.getSize(_lane(KanbanLaneFilter.done)).height,
      greaterThanOrEqualTo(48),
    );
    handle.dispose();
  });

  testWidgets('empty, unavailable and failed states', (tester) async {
    await _pumpBoard(
      tester,
      SyntheticKanbanBoardSource(scenario: KanbanPreviewScenario.empty),
    );
    expect(find.byKey(KanbanBoardScreen.emptyKey), findsOneWidget);
    expect(find.byKey(KanbanBoardScreen.previewBannerKey), findsOneWidget);

    await _pumpBoard(
      tester,
      SyntheticKanbanBoardSource(scenario: KanbanPreviewScenario.unavailable),
    );
    expect(find.byKey(KanbanBoardScreen.unavailableKey), findsOneWidget);
    expect(find.text('Board not available'), findsOneWidget);

    final failing = SyntheticKanbanBoardSource(
      scenario: KanbanPreviewScenario.failed,
    );
    await _pumpBoard(tester, failing);
    expect(find.byKey(KanbanBoardScreen.errorKey), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(failing.reads, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('loading state, with motion allowed', (tester) async {
    await _pumpBoard(
      tester,
      SyntheticKanbanBoardSource(scenario: KanbanPreviewScenario.loading),
      reduceMotion: false,
    );
    expect(find.byKey(KanbanBoardScreen.loadingKey), findsOneWidget);
    expect(find.text('Reading the board…'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('cover screen at 200% text does not overflow', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _pumpBoard(
      tester,
      SyntheticKanbanBoardSource(),
      size: const Size(360, 780),
    );
    await _tapCard(tester, 'fixture-t07');
    expect(_detail, findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
