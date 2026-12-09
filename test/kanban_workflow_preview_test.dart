import 'dart:convert';
import 'dart:io';
import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/kanban_board.dart';
import 'package:hermes_android/core/screens/kanban_board_screen.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/l10n/app_localizations.dart';
import 'package:hermes_android/l10n/app_localizations_en.dart';
import 'package:hermes_android/preview/kanban_workflow/kanban_workflow_a2ui.dart';
import 'package:hermes_android/preview/kanban_workflow/kanban_workflow_fixture.dart';
import 'package:hermes_android/preview/kanban_workflow/kanban_workflow_models.dart';
import 'package:hermes_android/preview/kanban_workflow/kanban_workflow_view.dart';
import 'package:hermes_android/preview/kanban_workflow_preview.dart';

const _cover = Size(380, 800);
const _landscape = Size(840, 720);
const _halfOpenFold = DisplayFeature(
  bounds: Rect.fromLTWH(420, 0, 0, 720),
  type: DisplayFeatureType.fold,
  state: DisplayFeatureState.postureHalfOpened,
);

const _ids = (
  claude: KanbanWorkflowIds.claude,
  codex: KanbanWorkflowIds.codex,
  integrate: KanbanWorkflowIds.integrate,
  report: KanbanWorkflowIds.report,
);

const _assetPath =
    'openspec/changes/android-kanban-workflow-view/assets/'
    'integration-checkpoints-a2ui.json';

Widget _app(Widget home, {double textScale = 1}) => MaterialApp(
  theme: hermesTheme(Brightness.light),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  locale: const Locale('en'),
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(
      disableAnimations: true,
      textScaler: TextScaler.linear(textScale),
    ),
    child: child!,
  ),
  home: home,
);

void _size(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
}

/// The preview's Board host, as the preview entry runs it.
Future<KanbanWorkflowReplay> _pumpHost(
  WidgetTester tester, {
  KanbanWorkflowStep step = KanbanWorkflowStep.writersRunning,
  Size size = _cover,
}) async {
  _size(tester, size);
  final replay = KanbanWorkflowReplay(step: step);
  addTearDown(replay.dispose);
  await tester.pumpWidget(_app(KanbanWorkflowBoardHost(replay: replay)));
  await tester.pumpAndSettle();
  return replay;
}

/// The Workflow screen alone, focused on [focus].
Future<KanbanWorkflowReplay> _pumpWorkflow(
  WidgetTester tester, {
  required String focus,
  KanbanWorkflowStep step = KanbanWorkflowStep.writersRunning,
  Size size = _cover,
  double textScale = 1,
}) async {
  _size(tester, size);
  final replay = KanbanWorkflowReplay(step: step);
  addTearDown(replay.dispose);
  await tester.pumpWidget(
    _app(
      KanbanWorkflowScreen(
        source: ReplayKanbanWorkflowSource(replay),
        focusId: focus,
        reloadWhen: replay,
        clock: () => replay.now,
      ),
      textScale: textScale,
    ),
  );
  await tester.pumpAndSettle();
  return replay;
}

Finder _link(String relation, String id) =>
    find.byKey(KanbanWorkflowScreen.linkKey(relation, id), skipOffstage: false);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _back(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pump();
  await tester.pumpAndSettle();
}

/// The readiness card's text, for the current focus.
String _readiness(WidgetTester tester) {
  final card = find.byKey(KanbanWorkflowScreen.readinessKey);
  return tester
      .widgetList<Text>(find.descendant(of: card, matching: find.byType(Text)))
      .map((t) => t.data)
      .join('\n');
}

void main() {
  final l10n = AppLocalizationsEn();

  group('models', () {
    test('edges come from task detail; board link counts stay counts', () {
      final board = KanbanWorkflowBoard.parse({
        'columns': [
          {
            'name': 'todo',
            'tasks': [
              {
                'id': 't_child',
                'title': 'Child',
                'link_counts': {'parents': 3, 'children': 0},
              },
            ],
          },
        ],
        'latest_event_id': 42,
        'now': 1764600000,
      }, provenance: KanbanBoardProvenance.gatewayRead);
      expect(board.countsOf('t_child').parents, 3);
      expect(board.latestEventId, 42);

      final detail = KanbanTaskDetail.parse({
        'task': {'id': 't_child', 'title': 'Child', 'status': 'todo'},
        'links': {
          'parents': ['t_a', 't_b'],
          'children': <String>[],
        },
        'link_tasks': [
          {'id': 't_a', 'title': 'A', 'status': 'done'},
          {'id': 't_b', 'title': 'B', 'status': 'running'},
        ],
        'runs': const [],
        'events': const [],
      });
      final graph = kanbanFocusGraph(
        focus: detail,
        details: const {},
        board: board,
      );
      expect(graph.prerequisites.map((n) => n.id), ['t_a', 't_b']);
      expect(
        graph.edges.every((e) => e.childId == 't_child' && e.direct),
        isTrue,
      );
      // The board counts a third prerequisite: shown as not shown, no edge.
      expect(graph.hiddenPrerequisites, 1);
      expect(graph.edges, hasLength(2));
      expect(detail.openParents.map((p) => p.id), ['t_b']);
    });

    test('prose that looks like evidence is never parsed', () {
      final detail = KanbanTaskDetail.parse({
        'task': {'id': 't_lane', 'title': 'Lane', 'status': 'done'},
        'runs': [
          {
            'id': 5,
            'outcome': 'completed',
            'started_at': 1764600000,
            'ended_at': 1764600600,
            'summary':
                'branch fixture/x base 1f0c2ab7d9e4 result 7c41d0e2a9b3; '
                'flutter test passed',
          },
        ],
      });
      final assessment = kanbanAssessHandoff(
        const KanbanLinkedCard(
          id: 't_lane',
          title: 'Lane',
          state: KanbanCardState.done,
        ),
        detail,
      );
      expect(detail.runs.single.handoff, isNull);
      expect(assessment.state, KanbanEvidenceState.incomplete);
      expect(assessment.missing, KanbanEvidenceField.values);
    });

    test('readiness comes from structured state', () {
      KanbanReadiness readiness(KanbanWorkflowStep step, String id) =>
          kanbanReadiness(kanbanWorkflowFixture(step).details[id]!);

      expect(
        readiness(KanbanWorkflowStep.intakeHeld, _ids.claude).kind,
        KanbanReadinessKind.intakeHold,
      );
      final waiting = readiness(
        KanbanWorkflowStep.integratorWaiting,
        _ids.integrate,
      );
      expect(waiting.kind, KanbanReadinessKind.waiting);
      expect(waiting.openParents.map((p) => p.id), [_ids.claude, _ids.codex]);
      expect(
        readiness(KanbanWorkflowStep.parentsDone, _ids.integrate).kind,
        KanbanReadinessKind.readyUnclaimed,
      );
      final paused = readiness(
        KanbanWorkflowStep.parentsDone,
        KanbanWorkflowIds.copy,
      );
      expect(paused.kind, KanbanReadinessKind.readyPaused);
      expect(paused.pauseEvent, 'rate_limited');
      final blocked = readiness(
        KanbanWorkflowStep.combinedFailed,
        _ids.integrate,
      );
      expect(blocked.kind, KanbanReadinessKind.blocked);
      expect(blocked.blockKind, KanbanBlockKind.needsInput);
      // A dependency wait is todo with an open parent on this fork.
      expect(
        readiness(KanbanWorkflowStep.parentsDone, _ids.report).kind,
        KanbanReadinessKind.waiting,
      );
    });

    test('scheduler readiness is not handoff evidence', () {
      KanbanEvidenceAssessment codexFor(KanbanWorkflowStep step) {
        final fixture = kanbanWorkflowFixture(step);
        final integrate = fixture.details[_ids.integrate]!;
        return kanbanAssessHandoff(
          integrate.linked[_ids.codex]!,
          fixture.readFailures.containsKey(_ids.codex)
              ? null
              : fixture.details[_ids.codex],
          pinnedBase: fixture.batch.pinnedBase,
        );
      }

      expect(
        codexFor(KanbanWorkflowStep.parentsDone).state,
        KanbanEvidenceState.reported,
      );
      final missing = codexFor(KanbanWorkflowStep.missingHandoff);
      expect(missing.state, KanbanEvidenceState.incomplete);
      expect(missing.missing, [KanbanEvidenceField.checks]);
      expect(
        codexFor(KanbanWorkflowStep.archivedParent).state,
        KanbanEvidenceState.archivedNoHandoff,
      );
      expect(
        codexFor(KanbanWorkflowStep.partialRead).state,
        KanbanEvidenceState.unknown,
      );
      expect(
        codexFor(KanbanWorkflowStep.writersRunning).state,
        KanbanEvidenceState.notYet,
      );

      // Every one of those leaves the integrator schedulable or waiting:
      // the scheduler counts an archived parent as finished.
      final archived = kanbanWorkflowFixture(KanbanWorkflowStep.archivedParent);
      expect(
        archived
            .details[_ids.integrate]!
            .linked[_ids.codex]!
            .state
            .satisfiesScheduler,
        isTrue,
      );
      expect(
        kanbanReadiness(archived.details[_ids.integrate]!).kind,
        KanbanReadinessKind.readyUnclaimed,
      );

      // A reported base that differs from the batch pin.
      final done = kanbanWorkflowFixture(KanbanWorkflowStep.parentsDone);
      expect(
        kanbanAssessHandoff(
          done.details[_ids.integrate]!.linked[_ids.codex]!,
          done.details[_ids.codex],
          pinnedBase: KanbanWorkflowShas.wrongBase,
        ).state,
        KanbanEvidenceState.baseMismatch,
      );
    });

    test('same card ids across retries, intake and integration', () {
      final running = kanbanWorkflowFixture(KanbanWorkflowStep.writersRunning);
      final codex = running.details[_ids.codex]!;
      expect(codex.runs.map((r) => r.id), [12, 13, 14]);
      expect(codex.runs.map((r) => r.outcome), [
        KanbanRunOutcome.blocked,
        KanbanRunOutcome.crashed,
        KanbanRunOutcome.running,
      ]);
      final check = codex.runs.first.workspaceCheck!;
      expect(check.mismatch, isTrue);
      expect(check.wrote, isFalse);
      expect(codex.runs.first.profile, isNot(codex.task.assignee));

      final done = kanbanWorkflowFixture(KanbanWorkflowStep.parentsDone);
      expect(done.details[_ids.codex]!.runs.map((r) => r.id), [12, 13, 14]);
      expect(
        done.details[_ids.codex]!.runs.last.outcome,
        KanbanRunOutcome.completed,
      );
      for (final step in KanbanWorkflowStep.values) {
        final fixture = kanbanWorkflowFixture(step);
        expect(fixture.batch.lanes.map((l) => l.cardId), [
          _ids.claude,
          _ids.codex,
          _ids.integrate,
        ], reason: '$step');
        expect(fixture.details[_ids.integrate]!.parentIds, [
          _ids.claude,
          _ids.codex,
        ], reason: '$step');
      }
      // Interrupted intake: the codex link is verified only after recovery.
      expect(
        kanbanWorkflowFixture(KanbanWorkflowStep.intakeHeld).batch
            .laneOf(_ids.codex)!
            .linkVerified,
        isFalse,
      );
      expect(
        kanbanWorkflowFixture(KanbanWorkflowStep.intakeRecovered).batch
            .laneOf(_ids.codex)!
            .linkVerified,
        isTrue,
      );
    });

    test('focused graph: fan-in of three, earlier stage, sourced peers', () {
      final fixture = kanbanWorkflowFixture(KanbanWorkflowStep.parentsDone);
      final report = fixture.details[_ids.report]!;
      final collapsed = kanbanFocusGraph(
        focus: report,
        details: fixture.details,
        board: fixture.board,
      );
      expect(collapsed.prerequisites, hasLength(3));
      expect(collapsed.earlier, isEmpty);
      expect(collapsed.earlierAvailable, 1);
      final expanded = kanbanFocusGraph(
        focus: report,
        details: fixture.details,
        board: fixture.board,
        showEarlier: true,
      );
      expect(expanded.earlier.single.id, KanbanWorkflowIds.metrics);
      final chain = expanded.edges.singleWhere(
        (e) => e.parentId == KanbanWorkflowIds.metrics,
      );
      expect(chain.childId, KanbanWorkflowIds.metricsSummary);
      expect(chain.direct, isFalse);
      // Independent roots have no prerequisites of their own.
      expect(fixture.details[KanbanWorkflowIds.snapApi]!.parentIds, isEmpty);
      expect(fixture.details[KanbanWorkflowIds.metrics]!.parentIds, isEmpty);

      // Peers only when the dependent's details were read.
      final claude = fixture.details[_ids.claude]!;
      final withPeer = kanbanFocusGraph(
        focus: claude,
        details: fixture.details,
        board: fixture.board,
      );
      expect(withPeer.peers.single.id, _ids.codex);
      expect(
        withPeer.edges.where((e) => e.parentId == _ids.codex).single.direct,
        isFalse,
      );
      final unread = kanbanFocusGraph(
        focus: claude,
        details: {_ids.claude: claude},
        board: fixture.board,
      );
      expect(unread.peers, isEmpty);
      expect(unread.otherPrerequisites[_ids.integrate], (
        count: 1,
        known: false,
      ));
      // Every edge runs prerequisite → dependent.
      for (final edge in withPeer.edges) {
        expect(
          fixture.details[edge.childId]!.parentIds,
          contains(edge.parentId),
        );
      }
    });

    test('pane split: hinge-safe, cover stays one column', () {
      expect(kanbanWorkflowPaneSplit(380, const []), isNull);
      final flat = kanbanWorkflowPaneSplit(840, const [])!;
      expect(flat.gap, 0);
      expect(840 - flat.graphWidth, greaterThanOrEqualTo(320));
      final fold = kanbanWorkflowPaneSplit(840, const [_halfOpenFold])!;
      expect(fold.graphWidth, 420);
      const narrowHinge = DisplayFeature(
        bounds: Rect.fromLTWH(300, 0, 20, 720),
        type: DisplayFeatureType.hinge,
        state: DisplayFeatureState.unknown,
      );
      expect(kanbanWorkflowPaneSplit(700, const [narrowHinge]), isNull);
      expect(kanbanWorkflowUsesList(420, 2), isTrue);
      expect(kanbanWorkflowUsesList(420, 1), isFalse);
      expect(kanbanWorkflowUsesList(320, 1), isTrue);
    });
  });

  group('A2UI checkpoint summary', () {
    List<KanbanCheckpointRow> rowsFor(KanbanWorkflowStep step) {
      final fixture = kanbanWorkflowFixture(step);
      final integrate = fixture.details[_ids.integrate]!;
      return kanbanCheckpointRows(
        l10n,
        detail: integrate,
        evidence: {
          for (final id in integrate.parentIds)
            id: kanbanAssessHandoff(
              integrate.linked[id]!,
              fixture.details[id],
              pinnedBase: fixture.batch.pinnedBase,
            ),
        },
        batch: fixture.batch,
      );
    }

    test('unknown, failed and refused read differently; payload has no '
        'action and matches the review asset', () {
      final moved = rowsFor(KanbanWorkflowStep.targetMoved);
      final byId = {for (final row in moved) row.id: row};
      expect(byId['combined']!.status, 'ok');
      expect(byId['landing']!.status, 'error');
      expect(byId['landing']!.detail, l10n.kanban_workflow_cp_moved);
      expect(byId['closure']!.status, 'pending');
      expect(byId['publication']!.detail, l10n.kanban_workflow_not_recorded);

      final failed = {
        for (final row in rowsFor(KanbanWorkflowStep.combinedFailed))
          row.id: row,
      };
      expect(failed['combined']!.status, 'error');
      expect(failed['landing']!.status, 'pending');

      final verified = {
        for (final row in rowsFor(KanbanWorkflowStep.verified)) row.id: row,
      };
      expect(verified['closure']!.status, 'ok');
      expect(verified['scheduler']!.detail, l10n.kanban_workflow_cp_card_done);

      final payload = kanbanCheckpointMessages(
        surfaceId: 's_kanban_integration_checkpoints',
        caption: l10n.kanban_workflow_checkpoints_caption_fixture,
        rows: moved,
      );
      final json = const JsonEncoder.withIndent('  ').convert(payload);
      expect(json, isNot(contains('"Button"')));
      expect(json, isNot(contains('"action"')));
      final asset = File(_assetPath);
      if (Platform.environment['UPDATE_KANBAN_WORKFLOW_ASSET'] == '1') {
        asset
          ..createSync(recursive: true)
          ..writeAsStringSync('$json\n');
      }
      expect(asset.readAsStringSync(), '$json\n');
    });

    testWidgets('drawn by the real renderer inside the integration block', (
      tester,
    ) async {
      await _pumpWorkflow(
        tester,
        focus: _ids.integrate,
        step: KanbanWorkflowStep.targetMoved,
      );
      final summary = find.byKey(
        KanbanWorkflowScreen.checkpointsKey,
        skipOffstage: false,
      );
      await tester.ensureVisible(summary);
      await tester.pumpAndSettle();
      for (final text in [
        l10n.kanban_workflow_checkpoint_scheduler,
        l10n.kanban_workflow_cp_moved,
        l10n.kanban_workflow_cp_open,
      ]) {
        expect(
          find.descendant(of: summary, matching: find.text(text)),
          findsOneWidget,
          reason: text,
        );
      }
      expect(
        find.descendant(of: summary, matching: find.byType(ButtonStyleButton)),
        findsNothing,
      );
      // Expected and observed destination revisions, both shown.
      expect(
        find.text(KanbanWorkflowShas.moved, skipOffstage: false),
        findsOneWidget,
      );
    });
  });

  testWidgets('Board → Workflow → integrator → prerequisite attempt, then '
      'Back returns through the trail to the Board', (tester) async {
    await _pumpHost(tester);
    await _tap(
      tester,
      find.byKey(KanbanBoardScreen.cardKey(_ids.claude), skipOffstage: false),
    );
    expect(find.byKey(KanbanBoardScreen.detailKey), findsOneWidget);
    await _tap(tester, find.byKey(KanbanWorkflowEntry.openKey));

    expect(find.byType(KanbanWorkflowScreen), findsOneWidget);
    expect(_readiness(tester), contains('Running · attempt 1, run #11'));
    await _tap(tester, _link('dependent', _ids.integrate));

    expect(_readiness(tester), contains('Waiting on 2 prerequisites'));
    expect(_link('prerequisite', _ids.claude), findsOneWidget);
    expect(_link('prerequisite', _ids.codex), findsOneWidget);
    await _tap(tester, _link('prerequisite', _ids.codex));

    expect(
      find.text(
        l10n.kanban_workflow_same_card(_ids.codex, 3),
        skipOffstage: false,
      ),
      findsOneWidget,
    );
    final first = find.byKey(
      KanbanWorkflowScreen.attemptKey(12),
      skipOffstage: false,
    );
    expect(
      find.descendant(
        of: first,
        matching: find.text(
          l10n.kanban_workflow_ran_as('fixture-codex-legacy'),
        ),
      ),
      findsOneWidget,
    );
    await _tap(tester, first);
    expect(
      find.text(l10n.kanban_workflow_no_write, skipOffstage: false),
      findsOneWidget,
    );

    await _back(tester);
    expect(_readiness(tester), contains('Waiting on 2 prerequisites'));
    await _back(tester);
    expect(_readiness(tester), contains('Running · attempt 1, run #11'));
    await _back(tester);
    expect(find.byType(KanbanWorkflowScreen), findsNothing);
    // The Board is as it was: the writer's details still open.
    expect(find.byKey(KanbanBoardScreen.detailKey), findsOneWidget);
    expect(find.text('Add the sample parser guard'), findsWidgets);
    await _back(tester);
    expect(find.byKey(KanbanBoardScreen.listKey), findsOneWidget);
  });

  testWidgets('a refresh with stable ids keeps focus, trail and an open '
      'attempt; the Board keeps its selection', (tester) async {
    final replay = await _pumpHost(tester);
    await _tap(
      tester,
      find.byKey(KanbanBoardScreen.cardKey(_ids.codex), skipOffstage: false),
    );
    await _tap(tester, find.byKey(KanbanWorkflowEntry.openKey));
    await _tap(
      tester,
      find.byKey(KanbanWorkflowScreen.attemptKey(13), skipOffstage: false),
    );
    expect(
      find.text(
        'Sample: worker process exited before a heartbeat.',
        skipOffstage: false,
      ),
      findsOneWidget,
    );

    replay.step = KanbanWorkflowStep.parentsDone;
    await tester.pumpAndSettle();

    // Same focus; the open attempt stays open; attempt 3 is now completed.
    expect(
      find.text(
        'Sample: worker process exited before a heartbeat.',
        skipOffstage: false,
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(
          KanbanWorkflowScreen.attemptKey(14),
          skipOffstage: false,
        ),
        matching: find.textContaining(l10n.kanban_workflow_outcome_completed),
      ),
      findsOneWidget,
    );
    await tester.tap(find.byKey(KanbanWorkflowScreen.boardKey));
    await tester.pumpAndSettle();
    expect(find.byKey(KanbanBoardScreen.detailKey), findsOneWidget);
    expect(find.text('Add the sample formatter test'), findsWidgets);
  });

  testWidgets('readiness versus handoff evidence: missing, archived, '
      'unreadable', (tester) async {
    final replay = await _pumpWorkflow(
      tester,
      focus: _ids.integrate,
      step: KanbanWorkflowStep.missingHandoff,
    );
    expect(_readiness(tester), contains(l10n.kanban_workflow_ready_unclaimed));
    expect(
      _readiness(tester),
      contains(l10n.kanban_workflow_schedulable_not_evidence),
    );
    expect(
      find.text(
        l10n.kanban_workflow_evidence_incomplete(
          l10n.kanban_workflow_field_checks,
        ),
        skipOffstage: false,
      ),
      findsWidgets,
    );

    replay.step = KanbanWorkflowStep.archivedParent;
    await tester.pumpAndSettle();
    expect(_readiness(tester), contains(l10n.kanban_workflow_ready_unclaimed));
    expect(
      find.text(l10n.kanban_workflow_evidence_archived, skipOffstage: false),
      findsWidgets,
    );
    expect(
      find.descendant(
        of: _link('prerequisite', _ids.codex),
        matching: find.text(l10n.kanban_workflow_state_archived),
      ),
      findsOneWidget,
    );

    replay.step = KanbanWorkflowStep.partialRead;
    await tester.pumpAndSettle();
    expect(
      find.text(l10n.kanban_workflow_evidence_unknown, skipOffstage: false),
      findsWidgets,
    );
    expect(
      find.descendant(
        of: _link('prerequisite', _ids.codex),
        matching: find.text(l10n.kanban_workflow_card_denied_title),
      ),
      findsOneWidget,
    );
    // Its status still comes from the integrator's links.
    expect(
      find.descendant(
        of: _link('prerequisite', _ids.codex),
        matching: find.text(kanbanColumnLabelEn(KanbanColumn.done)),
      ),
      findsOneWidget,
    );

    replay.step = KanbanWorkflowStep.verified;
    await tester.pumpAndSettle();
    expect(
      _readiness(tester),
      contains(l10n.kanban_workflow_done_not_accepted),
    );
    expect(
      find.text(
        l10n.kanban_workflow_closure_accepted(
          'fixture-coordinator',
          KanbanWorkflowShas.combined,
        ),
        skipOffstage: false,
      ),
      findsOneWidget,
    );
    // Read only: no control that lands, merges, accepts or closes.
    expect(find.byType(FilledButton), findsNothing);
    expect(find.byType(ElevatedButton), findsNothing);
  });

  testWidgets('resize and hinge keep focus and trail; panes stay off the '
      'fold; Back still walks the trail', (tester) async {
    final replay = KanbanWorkflowReplay(step: KanbanWorkflowStep.parentsDone);
    addTearDown(replay.dispose);
    _size(tester, _cover);
    await tester.pumpWidget(
      _app(
        KanbanWorkflowScreen(
          source: ReplayKanbanWorkflowSource(replay),
          focusId: _ids.claude,
          clock: () => replay.now,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await _tap(tester, _link('dependent', _ids.integrate));
    expect(find.byKey(KanbanWorkflowScreen.listKey), findsOneWidget);

    tester.view.physicalSize = _landscape;
    await tester.pumpAndSettle();
    expect(find.byKey(KanbanWorkflowScreen.graphKey), findsOneWidget);
    final focusNode = find.byKey(KanbanWorkflowScreen.nodeKey(_ids.integrate));
    expect(focusNode, findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(KanbanWorkflowScreen.detailPaneKey),
        matching: find.text('Integrate the two sample lanes'),
      ),
      findsOneWidget,
    );

    tester.view.displayFeatures = const [_halfOpenFold];
    addTearDown(tester.view.resetDisplayFeatures);
    await tester.pumpAndSettle();
    final graphPane = tester.getRect(
      find.byKey(KanbanWorkflowScreen.graphPaneKey),
    );
    final detailPane = tester.getRect(
      find.byKey(KanbanWorkflowScreen.detailPaneKey),
    );
    expect(graphPane.right, lessThanOrEqualTo(420));
    expect(detailPane.left, greaterThanOrEqualTo(420));
    for (final id in [_ids.claude, _ids.codex, _ids.integrate]) {
      final node = tester.getRect(find.byKey(KanbanWorkflowScreen.nodeKey(id)));
      expect(node.right, lessThanOrEqualTo(420), reason: id);
    }

    await _back(tester);
    expect(
      find.byKey(KanbanWorkflowScreen.nodeKey(_ids.claude)),
      findsOneWidget,
    );
    expect(
      tester
          .widget<Semantics>(
            find
                .descendant(
                  of: find.byKey(KanbanWorkflowScreen.nodeKey(_ids.claude)),
                  matching: find.byType(Semantics),
                )
                .first,
          )
          .properties
          .selected,
      isTrue,
    );

    tester.view.displayFeatures = const [];
    tester.view.physicalSize = _cover;
    await tester.pumpAndSettle();
    expect(find.byKey(KanbanWorkflowScreen.listKey), findsOneWidget);
    // Back on the writer; a done writer's status is in its header, so no
    // readiness card repeats it.
    expect(find.text('Add the sample parser guard'), findsWidgets);
    expect(find.byKey(KanbanWorkflowScreen.readinessKey), findsNothing);
  });

  testWidgets('large text: the accessible list replaces the graph, with no '
      'overflow, on unfolded and cover screens', (tester) async {
    await _pumpWorkflow(
      tester,
      focus: _ids.integrate,
      step: KanbanWorkflowStep.missingHandoff,
      size: _landscape,
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
    expect(find.byKey(KanbanWorkflowScreen.graphKey), findsNothing);
    expect(find.byKey(KanbanWorkflowScreen.relationsKey), findsOneWidget);
    expect(find.byKey(KanbanWorkflowScreen.toggleListKey), findsNothing);

    tester.view.physicalSize = _cover;
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.drag(
      find.byKey(KanbanWorkflowScreen.listKey),
      const Offset(0, -3000),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('graph nodes read their relation, status and evidence to '
      'TalkBack, and activating one refocuses', (tester) async {
    await _pumpWorkflow(
      tester,
      focus: _ids.integrate,
      step: KanbanWorkflowStep.missingHandoff,
      size: _landscape,
    );
    final handle = tester.ensureSemantics();
    final node = find.byKey(KanbanWorkflowScreen.nodeKey(_ids.codex));
    final data = tester.getSemantics(node).getSemanticsData();
    expect(
      data.label,
      allOf(
        startsWith(
          '${l10n.kanban_workflow_relation_prerequisite}: '
          'Add the sample formatter test',
        ),
        contains(
          l10n.kanban_workflow_evidence_incomplete(
            l10n.kanban_workflow_field_checks,
          ),
        ),
      ),
    );
    expect(data.hasAction(SemanticsAction.tap), isTrue);
    final focus = tester
        .getSemantics(find.byKey(KanbanWorkflowScreen.nodeKey(_ids.integrate)))
        .getSemanticsData();
    expect(focus.label, startsWith(l10n.kanban_workflow_relation_focus));
    expect(focus.hasAction(SemanticsAction.tap), isFalse);

    final semantics = tester.getSemantics(node);
    semantics.owner!.performAction(semantics.id, SemanticsAction.tap);
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(KanbanWorkflowScreen.detailPaneKey),
        matching: find.text('Add the sample formatter test'),
      ),
      findsOneWidget,
    );
    handle.dispose();
  });

  testWidgets('Kanban-only, chat origin, not found and a failed refresh', (
    tester,
  ) async {
    final replay = await _pumpWorkflow(
      tester,
      focus: _ids.report,
      step: KanbanWorkflowStep.parentsDone,
    );
    expect(find.byKey(KanbanWorkflowScreen.noBeadsKey), findsOneWidget);
    expect(find.byKey(KanbanWorkflowScreen.batchKey), findsNothing);
    expect(_link('prerequisite', KanbanWorkflowIds.snapUi), findsOneWidget);
    expect(
      find.text(l10n.kanban_workflow_satisfied(2), skipOffstage: false),
      findsOneWidget,
    );

    // Expand the earlier stage of the chain.
    await _tap(
      tester,
      find.byKey(KanbanWorkflowScreen.earlierToggleKey, skipOffstage: false),
    );
    expect(_link('earlier', KanbanWorkflowIds.metrics), findsOneWidget);

    // Reads fail: the last read stays, labeled as older.
    replay.readsFail = true;
    await tester.pumpAndSettle();
    expect(find.byKey(KanbanWorkflowScreen.staleKey), findsOneWidget);
    expect(find.byKey(KanbanWorkflowScreen.noBeadsKey), findsOneWidget);
    expect(_link('earlier', KanbanWorkflowIds.metrics), findsOneWidget);

    await _pumpWorkflow(
      tester,
      focus: KanbanWorkflowIds.chatNotes,
      step: KanbanWorkflowStep.parentsDone,
    );
    expect(find.text(l10n.kanban_workflow_chat_origin), findsOneWidget);

    await _pumpWorkflow(
      tester,
      focus: 'fixture-missing',
      step: KanbanWorkflowStep.parentsDone,
    );
    expect(
      find.text(l10n.kanban_workflow_card_not_found_title),
      findsOneWidget,
    );
  });

  testWidgets('intake: held writers, an unverified link, then recovery on '
      'the same card id', (tester) async {
    final replay = await _pumpWorkflow(
      tester,
      focus: _ids.codex,
      step: KanbanWorkflowStep.intakeHeld,
    );
    expect(
      _readiness(tester),
      contains(l10n.kanban_workflow_ready_intake_hold),
    );
    expect(
      find.text(l10n.kanban_workflow_batch_link_missing, skipOffstage: false),
      findsOneWidget,
    );
    replay.step = KanbanWorkflowStep.intakeRecovered;
    await tester.pumpAndSettle();
    expect(
      find.text(l10n.kanban_workflow_batch_link_verified, skipOffstage: false),
      findsOneWidget,
    );
    expect(
      find.textContaining('recorded that same id', skipOffstage: false),
      findsOneWidget,
    );
    expect(find.textContaining(_ids.codex, skipOffstage: false), findsWidgets);
  });
}

/// The English column label, without a BuildContext.
String kanbanColumnLabelEn(KanbanColumn column) {
  final l10n = AppLocalizationsEn();
  return switch (column) {
    KanbanColumn.triage => l10n.kanban_board_column_triage,
    KanbanColumn.todo => l10n.kanban_board_column_todo,
    KanbanColumn.scheduled => l10n.kanban_board_column_scheduled,
    KanbanColumn.ready => l10n.kanban_board_column_ready,
    KanbanColumn.running => l10n.kanban_status_running,
    KanbanColumn.blocked => l10n.kanban_status_blocked,
    KanbanColumn.review => l10n.kanban_status_review,
    KanbanColumn.done => l10n.kanban_status_done,
  };
}
