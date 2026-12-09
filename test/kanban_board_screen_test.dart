import 'dart:convert';
import 'dart:io';
import 'dart:ui'
    show DisplayFeature, DisplayFeatureState, DisplayFeatureType, Tristate;

import 'package:material_ui/material_ui.dart';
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
// The same display turned to landscape.
const _landscape = Size(840, 720);

// A book-posture fold down the middle of the landscape display.
const _halfOpenFold = DisplayFeature(
  bounds: Rect.fromLTWH(420, 0, 0, 720),
  type: DisplayFeatureType.fold,
  state: DisplayFeatureState.postureHalfOpened,
);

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
Finder get _columns => find.byKey(KanbanBoardScreen.columnsKey);
Finder get _sheet => find.byKey(KanbanBoardScreen.detailSheetKey);
Finder _boardLane(KanbanBoardLane lane) =>
    find.byKey(KanbanBoardScreen.boardLaneKey(lane));

bool _laneSelected(WidgetTester tester, KanbanLaneFilter lane) =>
    tester.widget<ChoiceChip>(_lane(lane)).selected;

/// Whether the live semantics tree under the scaffold has a node with
/// exactly [label] (stale debug semantics on hidden widgets don't count).
bool _inSemanticsTree(WidgetTester tester, String label) {
  bool visit(SemanticsNode node) {
    if (node.label == label) return true;
    var found = false;
    node.visitChildren((child) {
      found = visit(child);
      return !found;
    });
    return found;
  }

  return visit(tester.getSemantics(find.byType(Scaffold)));
}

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

  group('column layout', () {
    test('only an unfolded landscape window with readable lanes', () {
      // Cover screen, unfolded portrait, and a cover screen turned
      // sideways keep the list.
      expect(
        kanbanColumnLayout(const Size(380, 800), const [], laneCount: 4),
        isNull,
      );
      expect(
        kanbanColumnLayout(const Size(720, 840), const [], laneCount: 4),
        isNull,
      );
      expect(
        kanbanColumnLayout(const Size(900, 411), const [], laneCount: 4),
        isNull,
      );
      // A one-lane filter has nothing to set beside it.
      expect(
        kanbanColumnLayout(const Size(840, 720), const [], laneCount: 1),
        isNull,
      );
      final layout = kanbanColumnLayout(
        const Size(840, 720),
        const [],
        laneCount: 4,
      )!;
      expect(layout.regions, hasLength(1));
      expect(layout.laneWidth, closeTo(193, 0.1)); // (840 - 32 - 36) / 4
      expect(layout.sheetLeft + layout.sheetWidth, 840);
      // Lanes would be cramped: fall back.
      expect(
        kanbanColumnLayout(const Size(760, 600), const [], laneCount: 4),
        isNull,
      );
      // Larger text asks for wider lanes.
      expect(
        kanbanColumnLayout(
          const Size(840, 720),
          const [],
          laneCount: 4,
          minLaneWidth: 184 * 1.3,
        ),
        isNull,
      );
    });

    test('a separating fold splits the lanes; a flat fold does not', () {
      final split = kanbanColumnLayout(const Size(840, 720), const [
        _halfOpenFold,
      ], laneCount: 4)!;
      expect(split.regions.map((r) => r.lanes), [2, 2]);
      final left = split.regions.first;
      expect(left.left + left.width, lessThanOrEqualTo(420));
      expect(split.regions.last.left, greaterThanOrEqualTo(420));
      expect(split.laneWidth, greaterThanOrEqualTo(184));
      // The details take the whole right side.
      expect(split.sheetLeft, 420);
      expect(split.sheetWidth, 420);

      const flat = DisplayFeature(
        bounds: Rect.fromLTWH(420, 0, 0, 720),
        type: DisplayFeatureType.fold,
        state: DisplayFeatureState.postureFlat,
      );
      expect(
        kanbanColumnLayout(const Size(840, 720), const [
          flat,
        ], laneCount: 4)!.regions,
        hasLength(1),
      );

      // An off-center hinge that leaves a side too narrow falls back.
      const offCenter = DisplayFeature(
        bounds: Rect.fromLTWH(250, 0, 20, 720),
        type: DisplayFeatureType.hinge,
        state: DisplayFeatureState.unknown,
      );
      expect(
        kanbanColumnLayout(const Size(840, 720), const [
          offCenter,
        ], laneCount: 4),
        isNull,
      );
      // A fold across the lanes would cut every one of them.
      const across = DisplayFeature(
        bounds: Rect.fromLTWH(0, 360, 840, 0),
        type: DisplayFeatureType.fold,
        state: DisplayFeatureState.postureHalfOpened,
      );
      expect(
        kanbanColumnLayout(const Size(840, 720), const [across], laneCount: 4),
        isNull,
      );
    });

    test('lanes keep every card of their columns, in order', () async {
      final board = await SyntheticKanbanBoardSource().read();
      final active = KanbanLaneFilter.active.boardLanes;
      expect(active.map((lane) => lane.id), [
        'blocked',
        'review',
        'running',
        'queued',
      ]);
      expect(active.last.tasks(board).map((t) => t.id), [
        'fixture-t10',
        'fixture-t11',
        'fixture-t13',
        'fixture-t14',
      ]);
      expect(KanbanLaneFilter.queued.boardLanes.map((lane) => lane.id), [
        'ready',
        'todo',
        'scheduled',
        'triage',
      ]);
      expect(KanbanLaneFilter.blocked.boardLanes, hasLength(1));
      expect(KanbanLaneFilter.done.boardLanes, hasLength(1));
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

  testWidgets('unfolded landscape: status columns, tap for details, Back '
      'closes them', (tester) async {
    final handle = tester.ensureSemantics();
    await _pumpBoard(tester, SyntheticKanbanBoardSource(), size: _landscape);

    expect(_columns, findsOneWidget);
    expect(_list, findsNothing);
    expect(find.byKey(KanbanBoardScreen.previewBannerKey), findsOneWidget);
    final lanes = KanbanLaneFilter.active.boardLanes;
    final rects = [for (final lane in lanes) tester.getRect(_boardLane(lane))];
    // Side by side, left to right, each at a readable width.
    for (var i = 1; i < rects.length; i++) {
      expect(rects[i].left, greaterThanOrEqualTo(rects[i - 1].right));
    }
    for (final rect in rects) {
      expect(rect.width, greaterThanOrEqualTo(184));
    }
    expect(
      find.descendant(of: _boardLane(lanes[0]), matching: _card('fixture-t07')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: _boardLane(lanes[3]), matching: _card('fixture-t10')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: _boardLane(lanes[1]),
        matching: find.bySemanticsLabel('In review, 1 card'),
      ),
      findsOneWidget,
    );
    // A narrow card still reads title first, then its exact status.
    final card = tester.getSemantics(_card('fixture-t07')).getSemanticsData();
    expect(card.label, startsWith('Confirm cover-screen layout'));
    expect(card.label, contains('Blocked · Needs input'));
    expect(card.hasAction(SemanticsAction.tap), isTrue);

    // Tap: the details open beside the lanes, read only.
    expect(_inSemanticsTree(tester, 'In review, 1 card'), isTrue);
    await _tapCard(tester, 'fixture-t07');
    expect(_sheet, findsOneWidget);
    // The scrim takes the covered lanes out of TalkBack's reach.
    expect(_inSemanticsTree(tester, 'In review, 1 card'), isFalse);
    expect(_inSemanticsTree(tester, 'Close details'), isTrue);
    expect(
      find.descendant(of: _sheet, matching: find.text("Why it's blocked")),
      findsOneWidget,
    );
    expect(find.text('Read-only here · no Steer or Stop'), findsOneWidget);
    expect(_columns, findsOneWidget);
    final close = find.byKey(KanbanBoardScreen.closeDetailKey);
    expect(tester.getSize(close).width, greaterThanOrEqualTo(48));
    expect(tester.getSize(close).height, greaterThanOrEqualTo(48));
    expect(tester.getRect(_sheet).right, lessThanOrEqualTo(_landscape.width));

    // System Back closes the details first; the board and lane stay.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(_sheet, findsNothing);
    expect(_columns, findsOneWidget);
    expect(_laneSelected(tester, KanbanLaneFilter.active), isTrue);

    // The close button and the scrim close it too; a scrim tap over a
    // card does not open that card.
    await _tapCard(tester, 'fixture-t05');
    await tester.tap(close);
    await tester.pumpAndSettle();
    expect(_sheet, findsNothing);
    await _tapCard(tester, 'fixture-t05');
    final under = tester.getCenter(_card('fixture-t07'));
    await tester.tapAt(under);
    await tester.pumpAndSettle();
    expect(_sheet, findsNothing);
    expect(_detail, findsNothing);
    handle.dispose();
    expect(tester.takeException(), isNull);
  });

  testWidgets('selection and lane survive rotating, folding and Back', (
    tester,
  ) async {
    await _pumpBoard(tester, SyntheticKanbanBoardSource(), size: _landscape);
    // Queued opens into its exact columns.
    await tester.tap(_lane(KanbanLaneFilter.queued));
    await tester.pumpAndSettle();
    for (final lane in KanbanLaneFilter.queued.boardLanes) {
      expect(_boardLane(lane), findsOneWidget);
    }
    await _tapCard(tester, 'fixture-t10');
    expect(_sheet, findsOneWidget);

    // Rotate to portrait: list-detail, same card, same lane.
    await _resize(tester, _unfolded);
    expect(_columns, findsNothing);
    expect(_list, findsOneWidget);
    expect(
      find.descendant(
        of: _detail,
        matching: find.text('Tidy fixture card copy'),
      ),
      findsOneWidget,
    );
    expect(_card('fixture-t07'), findsNothing); // still Queued
    expect(_laneSelected(tester, KanbanLaneFilter.queued), isTrue);

    // Fold: the card alone; Back returns to the Queued list.
    await _resize(tester, _cover);
    expect(_list, findsNothing);
    expect(_detail, findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(_detail, findsNothing);
    expect(_card('fixture-t10'), findsOneWidget);
    expect(_laneSelected(tester, KanbanLaneFilter.queued), isTrue);

    // Unfold in landscape: columns again, nothing open, still Queued.
    await _resize(tester, _landscape);
    expect(_columns, findsOneWidget);
    expect(_sheet, findsNothing);
    expect(_laneSelected(tester, KanbanLaneFilter.queued), isTrue);

    // A one-lane filter keeps list-detail, then Active brings the lanes
    // back.
    await tester.tap(_lane(KanbanLaneFilter.running));
    await tester.pumpAndSettle();
    expect(_columns, findsNothing);
    expect(_list, findsOneWidget);
    expect(find.byKey(KanbanBoardScreen.selectPromptKey), findsOneWidget);
    await tester.tap(_lane(KanbanLaneFilter.active));
    await tester.pumpAndSettle();
    expect(_columns, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('half-open fold: lanes stay off it, details fill one side, and '
      'a cramped window falls back with the card kept', (tester) async {
    tester.view.displayFeatures = const [_halfOpenFold];
    await _pumpBoard(tester, SyntheticKanbanBoardSource(), size: _landscape);
    expect(_columns, findsOneWidget);
    for (final lane in KanbanLaneFilter.active.boardLanes) {
      final rect = tester.getRect(_boardLane(lane));
      expect(
        rect.right <= _halfOpenFold.bounds.left ||
            rect.left >= _halfOpenFold.bounds.right,
        isTrue,
        reason: '${lane.id} lane crosses the fold: $rect',
      );
    }
    await _tapCard(tester, 'fixture-t03');
    expect(
      tester.getRect(_sheet).left,
      greaterThanOrEqualTo(_halfOpenFold.bounds.right),
    );

    // A narrower landscape window cannot fit readable lanes: list-detail,
    // with the same card open and the lane kept.
    tester.view.displayFeatures = const [];
    await _resize(tester, const Size(760, 600));
    expect(_columns, findsNothing);
    expect(_list, findsOneWidget);
    expect(
      find.descendant(
        of: _detail,
        matching: find.text('Review list-detail pane behavior'),
      ),
      findsOneWidget,
    );
    expect(_laneSelected(tester, KanbanLaneFilter.active), isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('landscape at 200% text keeps list-detail, without overflow', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _pumpBoard(tester, SyntheticKanbanBoardSource(), size: _landscape);
    expect(_columns, findsNothing);
    expect(_list, findsOneWidget);
    await tester.scrollUntilVisible(
      _card('fixture-t07'),
      200,
      scrollable: find.descendant(of: _list, matching: find.byType(Scrollable)),
    );
    await _tapCard(tester, 'fixture-t07');
    expect(_detail, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('landscape board states: empty and unavailable', (tester) async {
    await _pumpBoard(
      tester,
      SyntheticKanbanBoardSource(scenario: KanbanPreviewScenario.empty),
      size: _landscape,
    );
    expect(_columns, findsOneWidget);
    expect(find.byKey(KanbanBoardScreen.emptyKey), findsOneWidget);
    expect(find.byKey(KanbanBoardScreen.previewBannerKey), findsOneWidget);

    await _pumpBoard(
      tester,
      SyntheticKanbanBoardSource(scenario: KanbanPreviewScenario.unavailable),
      size: _landscape,
    );
    expect(find.byKey(KanbanBoardScreen.unavailableKey), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('landscape details open and close with motion allowed', (
    tester,
  ) async {
    await _pumpBoard(
      tester,
      SyntheticKanbanBoardSource(),
      size: _landscape,
      reduceMotion: false,
    );
    // The running marks morph forever, so step frames instead of settling.
    await tester.tap(_card('fixture-t07'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(_sheet, findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(_sheet, findsNothing);
    expect(_columns, findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
