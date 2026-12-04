/// The Hermes Kanban execution board, as a typed frontend seam.
///
/// This is the whole board (every run/handoff card on it), not the Beads
/// issues of a project and not the chat-scoped `kanban.threads` rows a chat
/// launched. Beads stays the authority for issue resolution; a board card
/// describes a run or a handoff, and nothing here mirrors a Beads status.
///
/// The wire shape follows the dashboard plugin read
/// `GET /api/plugins/kanban/board` (`plugins/kanban/dashboard/plugin_api.py`
/// `get_board`): `{columns: [{name, tasks: [...]}], tenants, assignees,
/// latest_event_id, now}`, one task per `kanban_db.Task` row plus derived
/// fields. The app has no client for that read yet, so this parser is only
/// exercised by tests and the synthetic preview. The board read documents
/// no Beads link field, so none is parsed or shown.
library;

/// A board column, in the default workflow's left-to-right order
/// (`hermes_cli/kanban_workflow.py` `DEFAULT_WORKFLOW`).
enum KanbanColumn {
  triage('triage'),
  todo('todo'),
  scheduled('scheduled'),
  ready('ready'),
  running('running'),
  blocked('blocked'),
  review('review'),
  done('done');

  const KanbanColumn(this.wire);

  final String wire;

  static KanbanColumn? parse(Object? value) {
    for (final column in values) {
      if (column.wire == value) return column;
    }
    return null;
  }
}

/// Why a card is blocked (`kanban_db.VALID_BLOCK_KINDS`). A legacy block has
/// no kind; an unknown kind is not guessed at.
enum KanbanBlockKind {
  dependency('dependency'),
  needsInput('needs_input'),
  capability('capability'),
  transient('transient'),
  unknown('');

  const KanbanBlockKind(this.wire);

  final String wire;

  static KanbanBlockKind? parse(Object? value) {
    if (value is! String || value.isEmpty) return null;
    for (final kind in values) {
      if (kind != unknown && kind.wire == value) return kind;
    }
    return unknown;
  }
}

/// Where a snapshot came from. The UI labels anything but [gatewayRead] as
/// not live, so fixture values can never pass as a real board.
enum KanbanBoardProvenance { syntheticFixture, gatewayRead }

/// One card on the board.
class KanbanBoardTask {
  const KanbanBoardTask({
    required this.id,
    required this.title,
    required this.column,
    this.body,
    this.assignee,
    this.priority = 0,
    this.createdAt,
    this.startedAt,
    this.completedAt,
    this.tenant,
    this.blockKind,
    this.latestSummary,
    this.lastFailureError,
    this.consecutiveFailures = 0,
    this.currentRunId,
    this.commentCount = 0,
    this.childrenDone,
    this.childrenTotal,
    this.warningCount = 0,
  });

  final String id;
  final String title;
  final KanbanColumn column;
  final String? body;

  /// The profile the card is assigned to; `null` when unassigned.
  final String? assignee;
  final int priority;
  final DateTime? createdAt;
  final DateTime? startedAt;
  final DateTime? completedAt;
  final String? tenant;
  final KanbanBlockKind? blockKind;

  /// The newest run handoff (`task_runs.summary`), a 200-char preview on the
  /// board read.
  final String? latestSummary;
  final String? lastFailureError;
  final int consecutiveFailures;
  final int? currentRunId;
  final int commentCount;
  final int? childrenDone;
  final int? childrenTotal;
  final int warningCount;

  bool get isAssigned => assignee != null && assignee!.trim().isNotEmpty;

  static DateTime? _epoch(Object? value) => value is int && value > 0
      ? DateTime.fromMillisecondsSinceEpoch(value * 1000, isUtc: true)
      : null;

  static String? _text(Object? value) =>
      value is String && value.trim().isNotEmpty ? value : null;

  static int _int(Object? value) => value is int ? value : 0;

  /// One task of a column; `null` for a row without an id or title. The
  /// column the server placed it in wins over its `status` field, as the
  /// dashboard buckets an unknown status into `todo`.
  static KanbanBoardTask? parse(Object? raw, KanbanColumn column) {
    if (raw is! Map) return null;
    final id = _text(raw['id']);
    final title = _text(raw['title']);
    if (id == null || title == null) return null;
    final progress = raw['progress'];
    final warnings = raw['warnings'];
    return KanbanBoardTask(
      id: id,
      title: title,
      column: column,
      body: _text(raw['body']),
      assignee: _text(raw['assignee']),
      priority: _int(raw['priority']),
      createdAt: _epoch(raw['created_at']),
      startedAt: _epoch(raw['current_run_started_at'] ?? raw['started_at']),
      completedAt: _epoch(raw['completed_at']),
      tenant: _text(raw['tenant']),
      blockKind: KanbanBlockKind.parse(raw['block_kind']),
      latestSummary: _text(raw['latest_summary']),
      lastFailureError: _text(raw['last_failure_error']),
      consecutiveFailures: _int(raw['consecutive_failures']),
      currentRunId: raw['current_run_id'] is int
          ? raw['current_run_id'] as int
          : null,
      commentCount: _int(raw['comment_count']),
      childrenDone: progress is Map ? progress['done'] as int? : null,
      childrenTotal: progress is Map ? progress['total'] as int? : null,
      warningCount: warnings is Map ? _int(warnings['count']) : 0,
    );
  }
}

/// A whole-board read.
class KanbanBoardSnapshot {
  const KanbanBoardSnapshot({
    required this.provenance,
    required this.tasks,
    this.assignees = const [],
    this.readAt,
    this.boardName,
  });

  final KanbanBoardProvenance provenance;

  /// Every card, in the server's per-column order.
  final List<KanbanBoardTask> tasks;
  final List<String> assignees;

  /// The server clock at read time (`now`).
  final DateTime? readAt;
  final String? boardName;

  bool get isLive => provenance == KanbanBoardProvenance.gatewayRead;

  KanbanBoardTask? taskById(String? id) {
    if (id == null) return null;
    for (final task in tasks) {
      if (task.id == id) return task;
    }
    return null;
  }

  int count(KanbanColumn column) =>
      tasks.where((task) => task.column == column).length;

  /// Parses a `GET /board` result. Columns this build does not know (and
  /// `archived`, which the board read omits by default) are skipped.
  factory KanbanBoardSnapshot.parse(
    Map<String, dynamic> result, {
    required KanbanBoardProvenance provenance,
    String? boardName,
  }) {
    final tasks = <KanbanBoardTask>[];
    final columns = result['columns'];
    if (columns is List) {
      for (final raw in columns) {
        if (raw is! Map) continue;
        final column = KanbanColumn.parse(raw['name']);
        final rows = raw['tasks'];
        if (column == null || rows is! List) continue;
        for (final row in rows) {
          final task = KanbanBoardTask.parse(row, column);
          if (task != null) tasks.add(task);
        }
      }
    }
    final assignees = result['assignees'];
    return KanbanBoardSnapshot(
      provenance: provenance,
      tasks: List.unmodifiable(tasks),
      assignees: assignees is List
          ? List.unmodifiable(assignees.whereType<String>())
          : const [],
      readAt: KanbanBoardTask._epoch(result['now']),
      boardName: boardName,
    );
  }
}

/// The phone's lane filter. Eight columns do not fit a cover screen, so the
/// four queue columns share one lane and done work is out of the default
/// view; a card's exact column is always shown on it.
enum KanbanLaneFilter {
  active,
  blocked,
  review,
  running,
  queued,
  done;

  /// Section order inside the lane: what needs a person first.
  List<KanbanColumn> get columns => switch (this) {
    active => const [
      KanbanColumn.blocked,
      KanbanColumn.review,
      KanbanColumn.running,
      KanbanColumn.ready,
      KanbanColumn.todo,
      KanbanColumn.scheduled,
      KanbanColumn.triage,
    ],
    blocked => const [KanbanColumn.blocked],
    review => const [KanbanColumn.review],
    running => const [KanbanColumn.running],
    queued => const [
      KanbanColumn.ready,
      KanbanColumn.todo,
      KanbanColumn.scheduled,
      KanbanColumn.triage,
    ],
    done => const [KanbanColumn.done],
  };

  int count(KanbanBoardSnapshot board) =>
      board.tasks.where((task) => columns.contains(task.column)).length;

  /// The lanes this filter shows side by side on a wide board, left to
  /// right. Active keeps the queue columns in one Queued lane so four lanes
  /// stay readable; Queued opens that lane into its exact columns. A
  /// one-lane filter has nothing to set beside it, so the board keeps its
  /// list there.
  List<KanbanBoardLane> get boardLanes => switch (this) {
    active => const [
      KanbanBoardLane([KanbanColumn.blocked]),
      KanbanBoardLane([KanbanColumn.review]),
      KanbanBoardLane([KanbanColumn.running]),
      KanbanBoardLane([
        KanbanColumn.ready,
        KanbanColumn.todo,
        KanbanColumn.scheduled,
        KanbanColumn.triage,
      ], group: KanbanLaneFilter.queued),
    ],
    queued => const [
      KanbanBoardLane([KanbanColumn.ready]),
      KanbanBoardLane([KanbanColumn.todo]),
      KanbanBoardLane([KanbanColumn.scheduled]),
      KanbanBoardLane([KanbanColumn.triage]),
    ],
    blocked || review || running || done => [KanbanBoardLane(columns)],
  };
}

/// One lane of the wide board: a single column, or a [group] of columns
/// whose cards each still show their exact column.
class KanbanBoardLane {
  const KanbanBoardLane(this.columns, {this.group});

  final List<KanbanColumn> columns;
  final KanbanLaneFilter? group;

  /// A stable name for keys and tests.
  String get id => group?.name ?? columns.first.wire;

  /// The lane's cards: column by column in lane order, each column in the
  /// server's order.
  List<KanbanBoardTask> tasks(KanbanBoardSnapshot board) => [
    for (final column in columns)
      ...board.tasks.where((task) => task.column == column),
  ];
}

/// The sections [filter] shows, in order, with empty sections omitted.
List<(KanbanColumn, List<KanbanBoardTask>)> kanbanLaneSections(
  KanbanBoardSnapshot board,
  KanbanLaneFilter filter,
) => [
  for (final column in filter.columns)
    if (board.tasks.where((task) => task.column == column).toList()
        case final tasks when tasks.isNotEmpty)
      (column, tasks),
];
