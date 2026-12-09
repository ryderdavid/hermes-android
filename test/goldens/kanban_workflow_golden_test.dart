import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/screens/kanban_board_screen.dart';
import 'package:hermes_android/preview/kanban_workflow/kanban_workflow_fixture.dart';
import 'package:hermes_android/preview/kanban_workflow/kanban_workflow_view.dart';
import 'package:hermes_android/preview/kanban_workflow_preview.dart';

import 'golden_harness.dart';

// The Workflow prototype on the synthetic Beads → Kanban walkthrough
// (openspec/changes/android-kanban-workflow-view). Simulated geometry:
// these images are not device captures.
const _cover = Size(380, 820);
const _landscape = Size(840, 720);
const _halfOpenFold = DisplayFeature(
  bounds: Rect.fromLTWH(420, 0, 0, 720),
  type: DisplayFeatureType.fold,
  state: DisplayFeatureState.postureHalfOpened,
);

const light = GoldenVariant('light_blue', Brightness.light, goldenBlueSeed);
const dark = GoldenVariant('dark_blue', Brightness.dark, goldenBlueSeed);

/// Reduced motion keeps running marks still, so frames are stable.
Widget _still(Widget child) => Builder(
  builder: (context) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: true),
    child: child,
  ),
);

KanbanWorkflowReplay _replay(KanbanWorkflowStep step) {
  final replay = KanbanWorkflowReplay(step: step);
  addTearDown(replay.dispose);
  return replay;
}

Widget _workflow(KanbanWorkflowReplay replay, String focus) => _still(
  KanbanWorkflowScreen(
    source: ReplayKanbanWorkflowSource(replay),
    focusId: focus,
    reloadWhen: replay,
    clock: () => replay.now,
  ),
);

Future<void> _show(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('cover: Workflow entry under an integration card on the Board', (
    tester,
  ) async {
    final replay = _replay(KanbanWorkflowStep.integratorWaiting);
    await pumpGolden(
      tester,
      _still(KanbanWorkflowBoardHost(replay: replay)),
      variant: light,
      size: _cover,
    );
    final card = find.byKey(
      KanbanBoardScreen.cardKey(KanbanWorkflowIds.integrate),
      skipOffstage: false,
    );
    await _show(tester, card);
    await tester.tap(card);
    await tester.pumpAndSettle();
    await _show(tester, find.byKey(KanbanWorkflowEntry.openKey));
    await matchGolden(
      tester,
      'kanban_workflow/kanban_workflow_cover_board_entry_light_blue.png',
    );
  });

  testWidgets('cover: integrator Waiting on two held writers', (tester) async {
    final replay = _replay(KanbanWorkflowStep.integratorWaiting);
    await pumpGolden(
      tester,
      _workflow(replay, KanbanWorkflowIds.integrate),
      variant: light,
      size: _cover,
    );
    await _show(tester, find.byKey(KanbanWorkflowScreen.readinessKey));
    await matchGolden(
      tester,
      'kanban_workflow/kanban_workflow_cover_waiting_light_blue.png',
    );
  });

  testWidgets('cover: archived prerequisite without a handoff', (tester) async {
    final replay = _replay(KanbanWorkflowStep.archivedParent);
    await pumpGolden(
      tester,
      _workflow(replay, KanbanWorkflowIds.integrate),
      variant: light,
      size: _cover,
    );
    await _show(
      tester,
      find.byKey(KanbanWorkflowScreen.relationsKey, skipOffstage: false),
    );
    await matchGolden(
      tester,
      'kanban_workflow/kanban_workflow_cover_archived_light_blue.png',
    );
  });

  testWidgets('unfolded: fan-in of three with the earlier stage open', (
    tester,
  ) async {
    final replay = _replay(KanbanWorkflowStep.parentsDone);
    await pumpGolden(
      tester,
      _workflow(replay, KanbanWorkflowIds.report),
      variant: light,
      size: _landscape,
    );
    await tester.tap(find.byKey(KanbanWorkflowScreen.earlierToggleKey));
    await tester.pumpAndSettle();
    await matchGolden(
      tester,
      'kanban_workflow/kanban_workflow_unfolded_fanin_light_blue.png',
    );
  });

  testWidgets('unfolded: integrator ready, one handoff incomplete, dark', (
    tester,
  ) async {
    final replay = _replay(KanbanWorkflowStep.missingHandoff);
    await pumpGolden(
      tester,
      _workflow(replay, KanbanWorkflowIds.integrate),
      variant: dark,
      size: _landscape,
    );
    await matchGolden(
      tester,
      'kanban_workflow/kanban_workflow_unfolded_missing_handoff_dark_blue.png',
    );
  });

  testWidgets('unfolded: destination moved before landing', (tester) async {
    final replay = _replay(KanbanWorkflowStep.targetMoved);
    await pumpGolden(
      tester,
      _workflow(replay, KanbanWorkflowIds.integrate),
      variant: light,
      size: _landscape,
    );
    await _show(
      tester,
      find.byKey(KanbanWorkflowScreen.checkpointsKey, skipOffstage: false),
    );
    await matchGolden(
      tester,
      'kanban_workflow/kanban_workflow_unfolded_target_moved_light_blue.png',
    );
  });

  testWidgets('half-open fold: writer, its parallel peer and the '
      'integrator on one side, details on the other', (tester) async {
    tester.view.displayFeatures = const [_halfOpenFold];
    addTearDown(tester.view.resetDisplayFeatures);
    final replay = _replay(KanbanWorkflowStep.parentsDone);
    await pumpGolden(
      tester,
      _workflow(replay, KanbanWorkflowIds.claude),
      variant: light,
      size: _landscape,
    );
    await matchGolden(
      tester,
      'kanban_workflow/kanban_workflow_unfolded_hinge_light_blue.png',
    );
  });
}
