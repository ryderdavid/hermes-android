import 'dart:async';

import '../models/kanban_board.dart';

/// Reads the whole Kanban execution board. Read only: no implementation may
/// create, move, claim, dispatch or stop a card.
///
/// Only [SyntheticKanbanBoardSource] exists today. A live source needs a
/// verified full-board read from the phone (the dashboard plugin's
/// `GET /api/plugins/kanban/board`, or a gateway RPC); until one exists the
/// board is reachable only from the preview entry, never production
/// navigation, and never falls back to Beads or chat-scoped
/// `kanban.threads` data.
abstract interface class KanbanBoardSource {
  KanbanBoardProvenance get provenance;

  /// One read of the board. Throws [KanbanBoardUnavailable] when the
  /// connection offers no board read, or any other error when the read
  /// failed.
  Future<KanbanBoardSnapshot> read();
}

/// The connection has no board read the app can use.
class KanbanBoardUnavailable implements Exception {
  const KanbanBoardUnavailable();

  @override
  String toString() => 'KanbanBoardUnavailable';
}

/// The preview's scenarios: the states the first slice designs for.
enum KanbanPreviewScenario { populated, empty, loading, unavailable, failed }

/// Made-up board data for the preview and tests. Every snapshot it returns
/// is [KanbanBoardProvenance.syntheticFixture], every id starts `fixture-`,
/// and the UI labels it as synthetic.
class SyntheticKanbanBoardSource implements KanbanBoardSource {
  SyntheticKanbanBoardSource({
    this.scenario = KanbanPreviewScenario.populated,
    DateTime? now,
  }) : now = now ?? DateTime.utc(2026, 12, 1, 17, 30);

  final KanbanPreviewScenario scenario;

  /// The fixture's clock, fixed so goldens and tests are stable.
  final DateTime now;

  int reads = 0;

  @override
  KanbanBoardProvenance get provenance =>
      KanbanBoardProvenance.syntheticFixture;

  @override
  Future<KanbanBoardSnapshot> read() {
    reads++;
    return switch (scenario) {
      KanbanPreviewScenario.populated => Future.value(
        syntheticKanbanBoard(now),
      ),
      KanbanPreviewScenario.empty => Future.value(
        KanbanBoardSnapshot(
          provenance: KanbanBoardProvenance.syntheticFixture,
          tasks: const [],
          readAt: now,
          boardName: 'fixture-board',
        ),
      ),
      // Never completes: the preview holds its loading state.
      KanbanPreviewScenario.loading => Completer<KanbanBoardSnapshot>().future,
      KanbanPreviewScenario.unavailable => Future.error(
        const KanbanBoardUnavailable(),
      ),
      KanbanPreviewScenario.failed => Future.error(
        StateError('synthetic read failure'),
      ),
    };
  }
}

/// The populated synthetic board: every column, assigned and unassigned
/// cards, two block kinds, a retried run and a parent with subtasks.
KanbanBoardSnapshot syntheticKanbanBoard(DateTime now) {
  DateTime ago(int minutes) => now.subtract(Duration(minutes: minutes));
  return KanbanBoardSnapshot(
    provenance: KanbanBoardProvenance.syntheticFixture,
    readAt: now,
    boardName: 'fixture-board',
    assignees: const ['fixture-coder', 'fixture-reviewer', 'fixture-writer'],
    tasks: [
      KanbanBoardTask(
        id: 'fixture-t07',
        title: 'Confirm cover-screen layout on the folded device',
        column: KanbanColumn.blocked,
        assignee: 'fixture-coder',
        priority: 2,
        blockKind: KanbanBlockKind.needsInput,
        createdAt: ago(190),
        startedAt: ago(75),
        currentRunId: 41,
        latestSummary:
            'Sample handoff: layout tests pass; waiting for a person to '
            'check the folded screen before continuing.',
        commentCount: 2,
      ),
      KanbanBoardTask(
        id: 'fixture-t12',
        title: 'Publish synthetic release notes draft',
        column: KanbanColumn.blocked,
        blockKind: KanbanBlockKind.dependency,
        createdAt: ago(140),
        latestSummary: 'Sample handoff: waits on fixture-t03 finishing.',
      ),
      KanbanBoardTask(
        id: 'fixture-t03',
        title: 'Review list-detail pane behavior',
        column: KanbanColumn.review,
        assignee: 'fixture-reviewer',
        priority: 1,
        createdAt: ago(300),
        startedAt: ago(40),
        currentRunId: 38,
        childrenDone: 2,
        childrenTotal: 3,
        latestSummary:
            'Sample handoff: implementation complete, ready for a reviewer.',
      ),
      KanbanBoardTask(
        id: 'fixture-t05',
        title: 'Generate sample board goldens',
        column: KanbanColumn.running,
        assignee: 'fixture-coder',
        createdAt: ago(60),
        startedAt: ago(12),
        currentRunId: 44,
        latestSummary: 'Sample handoff: rendering light and dark variants.',
      ),
      KanbanBoardTask(
        id: 'fixture-t09',
        title: 'Summarize sample worker transcripts',
        column: KanbanColumn.running,
        assignee: 'fixture-writer',
        createdAt: ago(95),
        startedAt: ago(30),
        currentRunId: 43,
        consecutiveFailures: 1,
        lastFailureError: 'Sample error: first attempt timed out.',
      ),
      KanbanBoardTask(
        id: 'fixture-t10',
        title: 'Tidy fixture card copy',
        column: KanbanColumn.ready,
        assignee: 'fixture-writer',
        createdAt: ago(50),
      ),
      KanbanBoardTask(
        id: 'fixture-t11',
        title: 'Add TalkBack labels to sample lanes',
        column: KanbanColumn.todo,
        createdAt: ago(45),
      ),
      KanbanBoardTask(
        id: 'fixture-t13',
        title: 'Nightly sample board export',
        column: KanbanColumn.scheduled,
        assignee: 'fixture-coder',
        createdAt: ago(600),
      ),
      KanbanBoardTask(
        id: 'fixture-t14',
        title: 'Sort an unlabeled sample request',
        column: KanbanColumn.triage,
        createdAt: ago(20),
      ),
      KanbanBoardTask(
        id: 'fixture-t01',
        title: 'Draft the board read contract notes',
        column: KanbanColumn.done,
        assignee: 'fixture-writer',
        createdAt: ago(900),
        startedAt: ago(700),
        completedAt: ago(640),
        latestSummary: 'Sample handoff: notes written and linked.',
      ),
      KanbanBoardTask(
        id: 'fixture-t02',
        title: 'Set up the sample board',
        column: KanbanColumn.done,
        assignee: 'fixture-coder',
        createdAt: ago(1000),
        completedAt: ago(820),
      ),
    ],
  );
}
