// Preview-only entry for the Kanban Workflow prototype
// (openspec/changes/android-kanban-workflow-view). Not reachable from the
// app's navigation; it runs the synthetic Beads → Kanban walkthrough only.
//
//   flutter run -t lib/preview/kanban_workflow_preview.dart
//   flutter run -t lib/preview/kanban_workflow_preview.dart \
//       --dart-define=KANBAN_WORKFLOW_STEP=archivedParent
//
// The replay menu sits in the preview's own frame, above every route and
// outside the simulated screens. Picking a step is a refresh of the same
// board: card ids are stable, so the Board's lane and selection and the
// Workflow's focus and trail carry over. "Fail reads" makes every read
// fail, as a dropped connection would; nothing reads or changes a live job.
import 'package:dynamic_color/dynamic_color.dart';
import 'package:material_ui/material_ui.dart';

import '../core/models/kanban_board.dart';
import '../core/expressive/menu.dart';
import '../core/screens/kanban_board_screen.dart';
import '../core/theme/hermes_theme.dart';
import '../l10n/app_localizations.dart';
import 'kanban_workflow/kanban_workflow_fixture.dart';
import 'kanban_workflow/kanban_workflow_models.dart';
import 'kanban_workflow/kanban_workflow_view.dart';

import 'package:hermes_android/core/theme/hermes_icons.dart';

void main() => runApp(
  KanbanWorkflowPreviewApp(
    initialStep:
        KanbanWorkflowStep.values.asNameMap()[const String.fromEnvironment(
          'KANBAN_WORKFLOW_STEP',
        )] ??
        KanbanWorkflowStep.integratorWaiting,
  ),
);

class KanbanWorkflowPreviewApp extends StatefulWidget {
  const KanbanWorkflowPreviewApp({
    this.initialStep = KanbanWorkflowStep.integratorWaiting,
    super.key,
  });

  final KanbanWorkflowStep initialStep;

  @override
  State<KanbanWorkflowPreviewApp> createState() =>
      _KanbanWorkflowPreviewAppState();
}

class _KanbanWorkflowPreviewAppState extends State<KanbanWorkflowPreviewApp> {
  late final replay = KanbanWorkflowReplay(step: widget.initialStep);

  @override
  void dispose() {
    replay.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DynamicColorBuilder(
      builder: (lightDynamic, darkDynamic) => MaterialApp(
        title: 'Kanban workflow preview',
        debugShowCheckedModeBanner: false,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: hermesTheme(
          Brightness.light,
          colorScheme: hermesColorScheme(
            Brightness.light,
            dynamicScheme: lightDynamic,
          ),
        ),
        darkTheme: hermesTheme(
          Brightness.dark,
          colorScheme: hermesColorScheme(
            Brightness.dark,
            dynamicScheme: darkDynamic,
          ),
        ),
        builder: (context, child) => Banner(
          message: 'PREVIEW',
          location: BannerLocation.topEnd,
          // The replay menu sits above the app's Navigator, so it gets an
          // overlay of its own to open in.
          child: Overlay.wrap(
            child: Stack(
              children: [
                child!,
                Positioned(
                  left: 16,
                  bottom: 16,
                  child: SafeArea(child: KanbanWorkflowReplayMenu(replay)),
                ),
              ],
            ),
          ),
        ),
        home: KanbanWorkflowBoardHost(replay: replay),
      ),
    );
  }
}

/// The Board on the replay, with the Workflow entry under linked cards.
class KanbanWorkflowBoardHost extends StatefulWidget {
  const KanbanWorkflowBoardHost({required this.replay, super.key});

  final KanbanWorkflowReplay replay;

  @override
  State<KanbanWorkflowBoardHost> createState() =>
      _KanbanWorkflowBoardHostState();
}

class _KanbanWorkflowBoardHostState extends State<KanbanWorkflowBoardHost> {
  late final _boardSource = ReplayKanbanBoardSource(widget.replay);
  late final _workflowSource = ReplayKanbanWorkflowSource(widget.replay);

  void _openWorkflow(BuildContext context, String id) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => KanbanWorkflowScreen(
          source: _workflowSource,
          focusId: id,
          reloadWhen: widget.replay,
          clock: () => widget.replay.now,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return KanbanBoardScreen(
      source: _boardSource,
      reloadWhen: widget.replay,
      detailExtras: (context, task) {
        final board = widget.replay.fixture.board;
        if (!board.isLinked(task.id)) return null;
        final counts = board.countsOf(task.id);
        return KanbanWorkflowEntry(
          parents: counts.parents,
          children: counts.children,
          onOpen: () => _openWorkflow(context, task.id),
        );
      },
    );
  }
}

/// The preview frame's replay controls: walkthrough step and failing
/// reads. Outside the simulated screens; never part of the app.
class KanbanWorkflowReplayMenu extends StatelessWidget {
  const KanbanWorkflowReplayMenu(this.replay, {super.key});

  final KanbanWorkflowReplay replay;

  static const key_ = Key('kanban-workflow-replay-menu');

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: replay,
      builder: (context, _) => ExpressiveMenuAnchor<KanbanWorkflowStep>(
        key: key_,
        position: M3EMenuAnchorPosition.topStart,
        selectedValue: replay.step,
        onSelected: (step) => replay.step = step,
        entries: (_) => [
          M3EMenuGroup(
            children: [
              for (final step in KanbanWorkflowStep.values)
                M3EMenuSelectable(
                  value: step,
                  label: '${step.index + 1}. ${step.name}',
                  leading: ExpressiveMenu.check(selected: step == replay.step),
                ),
            ],
          ),
          M3EMenuGroup(
            children: [
              M3EMenuToggleable(
                label: 'Fail reads (connection lost)',
                checked: replay.readsFail,
                leading: ExpressiveMenu.checkbox(checked: replay.readsFail),
                onChanged: (fail) => replay.readsFail = fail,
              ),
            ],
          ),
        ],
        builder: (context, open, _) => ActionChip(
          tooltip: 'Replay step',
          avatar: Icon(
            replay.readsFail ? HermesIcons.cloudOff : HermesIcons.science,
            size: 18,
          ),
          label: Text('Step ${replay.step.index + 1}: ${replay.step.name}'),
          onPressed: open,
        ),
      ),
    );
  }
}

/// For tests and captures: the provenance every replay snapshot carries.
const kanbanWorkflowPreviewProvenance = KanbanBoardProvenance.syntheticFixture;

/// The Workflow source type the preview uses, re-exported for tests.
typedef KanbanWorkflowPreviewSource = KanbanWorkflowSource;
