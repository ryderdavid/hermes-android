/// Preview-only models for the Kanban Workflow prototype
/// (`openspec/changes/android-kanban-workflow-view`).
///
/// They parse the dashboard plugin's real reads on hermes-agent `0c0989ce`:
/// `GET /api/plugins/kanban/board` (for `link_counts` and the event cursor)
/// and `GET /tasks/{id}` (`task`, `links`, `link_tasks`, `runs`, `events`).
/// Edges come only from task detail `links`; board `link_counts` are counts.
///
/// Handoff, workspace-check and integration evidence live in the
/// **proposed** `runs[].metadata` keys from the change's design. They are
/// not canonical on the board and only the synthetic fixture fills them.
/// The coordinator's Beads batch record ([KanbanBatchRecord]) is likewise
/// fixture-only: Android has no read of it. Nothing here parses free text.
library;

import '../../core/models/kanban_board.dart';

/// Where a value came from, so the UI can label it.
enum KanbanFieldSource {
  /// `GET /board`.
  boardRead,

  /// `GET /tasks/{id}`: task, links, link_tasks, runs, events.
  taskDetail,

  /// A proposed `runs[].metadata` key (fixture-only today).
  proposedRunMetadata,

  /// The coordinator's Beads batch record (fixture-only today).
  coordinatorRecord,
}

/// A card's status as a task read reports it: a board column or `archived`.
enum KanbanCardState {
  triage('triage'),
  todo('todo'),
  scheduled('scheduled'),
  ready('ready'),
  running('running'),
  blocked('blocked'),
  review('review'),
  done('done'),
  archived('archived'),
  unknown('');

  const KanbanCardState(this.wire);

  final String wire;

  static KanbanCardState parse(Object? value) {
    for (final state in values) {
      if (state != unknown && state.wire == value) return state;
    }
    return unknown;
  }

  /// The board column, for marks and labels; `null` for archived/unknown.
  KanbanColumn? get column => KanbanColumn.parse(wire);

  /// Whether the scheduler counts this parent as finished
  /// (`kanban_db._parents_satisfied`: `done` or `archived`).
  bool get satisfiesScheduler => this == done || this == archived;
}

DateTime? _epoch(Object? value) => value is int && value > 0
    ? DateTime.fromMillisecondsSinceEpoch(value * 1000, isUtc: true)
    : null;

String? _text(Object? value) =>
    value is String && value.trim().isNotEmpty ? value : null;

Map<String, Object?> _map(Object? value) =>
    value is Map ? value.cast<String, Object?>() : const {};

List<String> _strings(Object? value) => value is List
    ? List.unmodifiable(value.whereType<String>().where((s) => s.isNotEmpty))
    : const [];

/// The workflow's view of one board read: the board's cards plus the
/// per-card link counts and event cursor the board model does not keep.
class KanbanWorkflowBoard {
  const KanbanWorkflowBoard({
    required this.board,
    this.linkCounts = const {},
    this.latestEventId,
  });

  final KanbanBoardSnapshot board;

  /// `link_counts` per card id. Counts only: never used to draw an edge.
  final Map<String, ({int parents, int children})> linkCounts;
  final int? latestEventId;

  ({int parents, int children}) countsOf(String id) =>
      linkCounts[id] ?? (parents: 0, children: 0);

  bool isLinked(String id) {
    final counts = countsOf(id);
    return counts.parents > 0 || counts.children > 0;
  }

  factory KanbanWorkflowBoard.parse(
    Map<String, dynamic> result, {
    required KanbanBoardProvenance provenance,
    String? boardName,
  }) {
    final counts = <String, ({int parents, int children})>{};
    final columns = result['columns'];
    if (columns is List) {
      for (final column in columns.whereType<Map>()) {
        final rows = column['tasks'];
        if (rows is! List) continue;
        for (final row in rows.whereType<Map>()) {
          final id = _text(row['id']);
          final links = _map(row['link_counts']);
          if (id == null) continue;
          counts[id] = (
            parents: links['parents'] is int ? links['parents'] as int : 0,
            children: links['children'] is int ? links['children'] as int : 0,
          );
        }
      }
    }
    return KanbanWorkflowBoard(
      board: KanbanBoardSnapshot.parse(
        result,
        provenance: provenance,
        boardName: boardName,
      ),
      linkCounts: Map.unmodifiable(counts),
      latestEventId: result['latest_event_id'] is int
          ? result['latest_event_id'] as int
          : null,
    );
  }
}

/// A linked card as task detail names it (`link_tasks[]`).
class KanbanLinkedCard {
  const KanbanLinkedCard({
    required this.id,
    required this.title,
    required this.state,
  });

  final String id;
  final String title;
  final KanbanCardState state;
}

/// One `task_events` row. Only the kind and the structured payload are
/// read; a payload's free-text `reason` for a block is shown, not parsed.
class KanbanTaskEvent {
  const KanbanTaskEvent({
    required this.kind,
    this.payload = const {},
    this.at,
    this.runId,
  });

  final String kind;
  final Map<String, Object?> payload;
  final DateTime? at;
  final int? runId;

  static KanbanTaskEvent? parse(Object? raw) {
    if (raw is! Map) return null;
    final kind = _text(raw['kind']);
    if (kind == null) return null;
    return KanbanTaskEvent(
      kind: kind,
      payload: _map(raw['payload']),
      at: _epoch(raw['created_at']),
      runId: raw['run_id'] is int ? raw['run_id'] as int : null,
    );
  }
}

/// How a run ended (`task_runs.outcome`), or that it is still running.
enum KanbanRunOutcome {
  running(''),
  completed('completed'),
  blocked('blocked'),
  crashed('crashed'),
  timedOut('timed_out'),
  reclaimed('reclaimed'),
  spawnFailed('spawn_failed'),
  gaveUp('gave_up'),
  stale('stale'),
  reviewRequested('review_requested'),
  changesRequested('changes_requested'),
  scheduled('scheduled'),
  unknown('?');

  const KanbanRunOutcome(this.wire);

  final String wire;

  static KanbanRunOutcome parse(Object? outcome, {required bool ended}) {
    if (!ended) return running;
    for (final value in values) {
      if (value != running && value != unknown && value.wire == outcome) {
        return value;
      }
    }
    return unknown;
  }
}

enum KanbanCheckResult { passed, failed, unknown }

/// One reported check and its outcome.
class KanbanCheckOutcome {
  const KanbanCheckOutcome(this.name, this.result);

  final String name;
  final KanbanCheckResult result;

  static List<KanbanCheckOutcome> parseList(Object? raw) => raw is List
      ? [
          for (final item in raw.whereType<Map>())
            if (_text(item['name']) case final name?)
              KanbanCheckOutcome(name, switch (item['outcome']) {
                'passed' => KanbanCheckResult.passed,
                'failed' => KanbanCheckResult.failed,
                _ => KanbanCheckResult.unknown,
              }),
        ]
      : const [];
}

/// The fields a lane handoff must report (`beads-kanban-dispatch`, R3).
enum KanbanEvidenceField { branch, baseSha, resultSha, changedPaths, checks }

/// A lane's reported handoff: proposed `runs[].metadata.handoff`.
class KanbanHandoffEvidence {
  const KanbanHandoffEvidence({
    this.branch,
    this.baseSha,
    this.resultSha,
    this.changedPaths = const [],
    this.checks = const [],
  });

  final String? branch;
  final String? baseSha;
  final String? resultSha;
  final List<String> changedPaths;
  final List<KanbanCheckOutcome> checks;

  List<KanbanEvidenceField> get missing => [
    if (branch == null) KanbanEvidenceField.branch,
    if (baseSha == null) KanbanEvidenceField.baseSha,
    if (resultSha == null) KanbanEvidenceField.resultSha,
    if (changedPaths.isEmpty) KanbanEvidenceField.changedPaths,
    if (checks.isEmpty) KanbanEvidenceField.checks,
  ];

  bool get anyCheckFailed =>
      checks.any((check) => check.result == KanbanCheckResult.failed);

  static KanbanHandoffEvidence? parse(Map<String, Object?> metadata) {
    final raw = metadata['handoff'];
    if (raw is! Map) return null;
    return KanbanHandoffEvidence(
      branch: _text(raw['branch']),
      baseSha: _text(raw['base_sha']),
      resultSha: _text(raw['result_sha']),
      changedPaths: _strings(raw['changed_paths']),
      checks: KanbanCheckOutcome.parseList(raw['checks']),
    );
  }
}

/// A run's workspace preflight: proposed `runs[].metadata.workspace_check`.
class KanbanWorkspaceCheck {
  const KanbanWorkspaceCheck({
    this.expectedBase,
    this.observedBase,
    this.wrote,
  });

  final String? expectedBase;
  final String? observedBase;

  /// Whether the run reports writing anything; `null` when not reported.
  final bool? wrote;

  bool get mismatch =>
      expectedBase != null &&
      observedBase != null &&
      expectedBase != observedBase;

  static KanbanWorkspaceCheck? parse(Map<String, Object?> metadata) {
    final raw = metadata['workspace_check'];
    if (raw is! Map) return null;
    return KanbanWorkspaceCheck(
      expectedBase: _text(raw['expected_base']),
      observedBase: _text(raw['observed_base']),
      wrote: raw['wrote'] is bool ? raw['wrote'] as bool : null,
    );
  }
}

/// One input the integrator considered.
class KanbanIntegrationInput {
  const KanbanIntegrationInput({
    required this.taskId,
    this.runId,
    this.sha,
    required this.accepted,
    this.reason,
  });

  final String taskId;
  final int? runId;
  final String? sha;
  final bool accepted;
  final String? reason;
}

enum KanbanLandingOutcome { notAttempted, landed, refusedMoved, unknown }

/// What an integration run recorded: proposed
/// `runs[].metadata.integration`.
class KanbanIntegrationRecord {
  const KanbanIntegrationRecord({
    this.inputs = const [],
    this.checkout,
    this.combinedSha,
    this.checks = const [],
    this.conflict,
    this.destinationRef,
    this.expectedSha,
    this.observedSha,
    this.landing = KanbanLandingOutcome.unknown,
    this.landedSha,
    this.publication,
  });

  final List<KanbanIntegrationInput> inputs;

  /// The separate checkout's name (last path segment only).
  final String? checkout;
  final String? combinedSha;
  final List<KanbanCheckOutcome> checks;
  final String? conflict;
  final String? destinationRef;
  final String? expectedSha;
  final String? observedSha;
  final KanbanLandingOutcome landing;
  final String? landedSha;

  /// Only when a publication or deployment was genuinely recorded.
  final String? publication;

  bool get destinationMoved =>
      expectedSha != null && observedSha != null && expectedSha != observedSha;

  KanbanIntegrationInput? inputFor(String taskId) {
    for (final input in inputs) {
      if (input.taskId == taskId) return input;
    }
    return null;
  }

  static KanbanIntegrationRecord? parse(Map<String, Object?> metadata) {
    final raw = metadata['integration'];
    if (raw is! Map) return null;
    final destination = _map(raw['destination']);
    final landing = _map(raw['landing']);
    final checkout = _text(raw['checkout']);
    return KanbanIntegrationRecord(
      inputs: [
        for (final item
            in (raw['inputs'] is List ? raw['inputs'] as List : [])
                .whereType<Map>())
          if (_text(item['task_id']) case final id?)
            KanbanIntegrationInput(
              taskId: id,
              runId: item['run_id'] is int ? item['run_id'] as int : null,
              sha: _text(item['sha']),
              accepted: item['accepted'] == true,
              reason: _text(item['reason']),
            ),
      ],
      checkout: checkout?.split('/').where((s) => s.isNotEmpty).lastOrNull,
      combinedSha: _text(raw['combined_sha']),
      checks: KanbanCheckOutcome.parseList(raw['checks']),
      conflict: _text(raw['conflict']),
      destinationRef: _text(destination['ref']),
      expectedSha: _text(destination['expected_sha']),
      observedSha: _text(destination['observed_sha']),
      landing: switch (landing['outcome']) {
        'not_attempted' => KanbanLandingOutcome.notAttempted,
        'landed' => KanbanLandingOutcome.landed,
        'refused_moved' => KanbanLandingOutcome.refusedMoved,
        _ => KanbanLandingOutcome.unknown,
      },
      landedSha: _text(landing['sha']),
      publication: _text(raw['publication']),
    );
  }
}

/// A `pr_acceptance` event (exact-head GitHub receipt), when a card has a
/// completion contract. Distinct from any combined integration result.
class KanbanPrAcceptance {
  const KanbanPrAcceptance({required this.ok, this.headSha, this.prUrl});

  final bool ok;
  final String? headSha;
  final String? prUrl;
}

/// One attempt (`task_runs` row).
class KanbanRunAttempt {
  const KanbanRunAttempt({
    required this.id,
    required this.outcome,
    required this.startedAt,
    this.profile,
    this.endedAt,
    this.summary,
    this.error,
    this.handoff,
    this.workspaceCheck,
    this.integration,
  });

  final int id;
  final KanbanRunOutcome outcome;
  final DateTime startedAt;
  final String? profile;
  final DateTime? endedAt;
  final String? summary;
  final String? error;
  final KanbanHandoffEvidence? handoff;
  final KanbanWorkspaceCheck? workspaceCheck;
  final KanbanIntegrationRecord? integration;

  bool get active => endedAt == null;

  static KanbanRunAttempt? parse(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id'];
    final started = _epoch(raw['started_at']);
    if (id is! int || started == null) return null;
    final ended = _epoch(raw['ended_at']);
    final metadata = _map(raw['metadata']);
    return KanbanRunAttempt(
      id: id,
      outcome: KanbanRunOutcome.parse(raw['outcome'], ended: ended != null),
      startedAt: started,
      profile: _text(raw['profile']),
      endedAt: ended,
      summary: _text(raw['summary']),
      error: _text(raw['error']),
      handoff: KanbanHandoffEvidence.parse(metadata),
      workspaceCheck: KanbanWorkspaceCheck.parse(metadata),
      integration: KanbanIntegrationRecord.parse(metadata),
    );
  }
}

/// One `GET /tasks/{id}` read.
class KanbanTaskDetail {
  const KanbanTaskDetail({
    required this.task,
    required this.state,
    this.parentIds = const [],
    this.childIds = const [],
    this.linked = const {},
    this.runs = const [],
    this.events = const [],
    this.branchName,
    this.workspaceKind,
    this.fromChat = false,
    this.prAcceptance,
  });

  /// The card, as the board model holds it. An archived card keeps
  /// [state] archived; its [KanbanBoardTask.column] is a placeholder the
  /// workflow never labels.
  final KanbanBoardTask task;
  final KanbanCardState state;

  /// Direct prerequisites (`links.parents`), in the server's order.
  final List<String> parentIds;

  /// Direct dependents (`links.children`).
  final List<String> childIds;

  /// `link_tasks` by id.
  final Map<String, KanbanLinkedCard> linked;

  /// Attempts in start order.
  final List<KanbanRunAttempt> runs;
  final List<KanbanTaskEvent> events;
  final String? branchName;
  final String? workspaceKind;

  /// The card records an originating chat session (`session_id`). The id
  /// itself is not kept: a chat is an origin, never a board dependency.
  final bool fromChat;
  final KanbanPrAcceptance? prAcceptance;

  String get id => task.id;

  KanbanRunAttempt? get activeRun {
    for (final run in runs.reversed) {
      if (run.active) return run;
    }
    return null;
  }

  /// The newest completed attempt: the one whose handoff Kanban passes to
  /// dependents (`kanban_db_context._ctx_parent_results`).
  KanbanRunAttempt? get latestCompletedRun {
    for (final run in runs.reversed) {
      if (run.outcome == KanbanRunOutcome.completed) return run;
    }
    return null;
  }

  /// The newest structured integration record on any attempt.
  KanbanIntegrationRecord? get integration {
    for (final run in runs.reversed) {
      if (run.integration case final record?) return record;
    }
    return null;
  }

  KanbanTaskEvent? latestEvent(Set<String> kinds) {
    for (final event in events.reversed) {
      if (kinds.contains(event.kind)) return event;
    }
    return null;
  }

  /// Prerequisites the scheduler still counts as open
  /// (`kanban_db.unsatisfied_parents`), from `link_tasks`.
  List<KanbanLinkedCard> get openParents => [
    for (final id in parentIds)
      if (linked[id] case final card? when !card.state.satisfiesScheduler) card,
  ];

  factory KanbanTaskDetail.parse(Map<String, dynamic> result) {
    final raw = _map(result['task']);
    final state = KanbanCardState.parse(raw['status']);
    final task = KanbanBoardTask.parse(raw, state.column ?? KanbanColumn.done);
    if (task == null) {
      throw const FormatException('task detail without id or title');
    }
    final links = _map(result['links']);
    final linked = <String, KanbanLinkedCard>{};
    final linkRows = result['link_tasks'];
    if (linkRows is List) {
      for (final row in linkRows.whereType<Map>()) {
        final id = _text(row['id']);
        final title = _text(row['title']);
        if (id == null || title == null) continue;
        linked[id] = KanbanLinkedCard(
          id: id,
          title: title,
          state: KanbanCardState.parse(row['status']),
        );
      }
    }
    final events = [
      for (final row in (result['events'] is List ? result['events'] : []))
        ?KanbanTaskEvent.parse(row),
    ];
    final runs = [
      for (final row in (result['runs'] is List ? result['runs'] : []))
        ?KanbanRunAttempt.parse(row),
    ]..sort((a, b) => a.startedAt.compareTo(b.startedAt));
    KanbanPrAcceptance? pr;
    for (final event in events.reversed) {
      if (event.kind != 'pr_acceptance') continue;
      pr = KanbanPrAcceptance(
        ok: event.payload['ok'] == true,
        headSha: _text(event.payload['head_sha']),
        prUrl: _text(event.payload['pr_url']),
      );
      break;
    }
    return KanbanTaskDetail(
      task: task,
      state: state,
      parentIds: _strings(links['parents']),
      childIds: _strings(links['children']),
      linked: Map.unmodifiable(linked),
      runs: List.unmodifiable(runs),
      events: List.unmodifiable(events),
      branchName: _text(raw['branch_name']),
      workspaceKind: _text(raw['workspace_kind']),
      fromChat: _text(raw['session_id']) != null,
      prAcceptance: pr,
    );
  }
}

// ── Coordinator record (fixture-only) ────────────────────────────────────

enum KanbanLaneRole { writer, integration }

/// One lane of a coordinator batch.
class KanbanBatchLane {
  const KanbanBatchLane({
    required this.key,
    required this.cardId,
    required this.role,
    required this.linkVerified,
  });

  final String key;
  final String cardId;
  final KanbanLaneRole role;

  /// The coordinator read the link back on both the issue and the card.
  final bool linkVerified;
}

enum KanbanIssueAcceptance { open, accepted, unknown }

/// The coordinator's Beads batch record. Beads owns it; Android cannot
/// read it today, so only the synthetic fixture provides one.
class KanbanBatchRecord {
  const KanbanBatchRecord({
    required this.issueId,
    required this.batchId,
    required this.coordinator,
    required this.lanes,
    this.pinnedBase,
    this.destinationRef,
    this.expectedSha,
    this.recovery = const [],
    this.acceptance = KanbanIssueAcceptance.unknown,
    this.acceptedRevision,
  });

  final String issueId;
  final String batchId;
  final String coordinator;
  final List<KanbanBatchLane> lanes;
  final String? pinnedBase;
  final String? destinationRef;
  final String? expectedSha;

  /// Recovery notes the coordinator recorded, shown as written.
  final List<String> recovery;
  final KanbanIssueAcceptance acceptance;
  final String? acceptedRevision;

  KanbanBatchLane? laneOf(String cardId) {
    for (final lane in lanes) {
      if (lane.cardId == cardId) return lane;
    }
    return null;
  }
}

// ── Derived state ────────────────────────────────────────────────────────

enum KanbanReadinessKind {
  intakeHold,
  waiting,
  todo,
  readyUnclaimed,
  readyPaused,
  scheduled,
  triage,
  running,
  blocked,
  review,
  changesRequested,
  done,
  archived,
  unknown,
}

/// The one readiness reason shown beside a card.
class KanbanReadiness {
  const KanbanReadiness(
    this.kind, {
    this.openParents = const [],
    this.blockKind,
    this.pauseEvent,
  });

  final KanbanReadinessKind kind;
  final List<KanbanLinkedCard> openParents;
  final KanbanBlockKind? blockKind;

  /// The event kind that paused dispatch, when one was reported.
  final String? pauseEvent;
}

/// The readiness reason from structured state only.
KanbanReadiness kanbanReadiness(KanbanTaskDetail detail) {
  final lastRun = detail.runs.isEmpty ? null : detail.runs.last;
  switch (detail.state) {
    case KanbanCardState.archived:
      return const KanbanReadiness(KanbanReadinessKind.archived);
    case KanbanCardState.done:
      return const KanbanReadiness(KanbanReadinessKind.done);
    case KanbanCardState.running:
      return const KanbanReadiness(KanbanReadinessKind.running);
    case KanbanCardState.scheduled:
      return const KanbanReadiness(KanbanReadinessKind.scheduled);
    case KanbanCardState.triage:
      return const KanbanReadiness(KanbanReadinessKind.triage);
    case KanbanCardState.review:
      return const KanbanReadiness(KanbanReadinessKind.review);
    case KanbanCardState.blocked:
      final block = detail.latestEvent(const {'blocked', 'unblocked'});
      if (block?.kind == 'blocked' &&
          block?.payload['reason'] == 'initial_status') {
        return const KanbanReadiness(KanbanReadinessKind.intakeHold);
      }
      return KanbanReadiness(
        KanbanReadinessKind.blocked,
        blockKind: detail.task.blockKind,
      );
    case KanbanCardState.todo:
    case KanbanCardState.ready:
      final open = detail.openParents;
      if (open.isNotEmpty) {
        return KanbanReadiness(KanbanReadinessKind.waiting, openParents: open);
      }
      if (lastRun?.outcome == KanbanRunOutcome.changesRequested) {
        return const KanbanReadiness(KanbanReadinessKind.changesRequested);
      }
      if (detail.state == KanbanCardState.todo) {
        return const KanbanReadiness(KanbanReadinessKind.todo);
      }
      final pause = detail.latestEvent(const {
        'promoted',
        'unblocked',
        'rate_limited',
        'spawn_failed',
      });
      if (pause != null &&
          (pause.kind == 'rate_limited' || pause.kind == 'spawn_failed')) {
        return KanbanReadiness(
          KanbanReadinessKind.readyPaused,
          pauseEvent: pause.kind,
        );
      }
      return const KanbanReadiness(KanbanReadinessKind.readyUnclaimed);
    case KanbanCardState.unknown:
      return const KanbanReadiness(KanbanReadinessKind.unknown);
  }
}

/// A prerequisite's handoff, as its dependent needs it.
enum KanbanEvidenceState {
  /// Every required field is present, and no check failed.
  reported,

  /// A required field is missing ([KanbanEvidenceAssessment.missing]).
  incomplete,
  checksFailed,

  /// The reported base differs from the batch's pinned base.
  baseMismatch,

  /// Archived: the scheduler counts it, but Kanban passes no handoff.
  archivedNoHandoff,

  /// Done with no completed attempt.
  noHandoff,

  /// Still open: no handoff yet; its status is shown as reported.
  notYet,

  /// Its details could not be read.
  unknown,
}

class KanbanEvidenceAssessment {
  const KanbanEvidenceAssessment(
    this.state, {
    this.run,
    this.evidence,
    this.missing = const [],
  });

  final KanbanEvidenceState state;
  final KanbanRunAttempt? run;
  final KanbanHandoffEvidence? evidence;
  final List<KanbanEvidenceField> missing;
}

/// [parent]'s handoff for a dependent. [parentDetail] is `null` when its
/// details could not be read; [pinnedBase] is the batch pin, when known.
KanbanEvidenceAssessment kanbanAssessHandoff(
  KanbanLinkedCard parent,
  KanbanTaskDetail? parentDetail, {
  String? pinnedBase,
}) {
  final state = parentDetail?.state ?? parent.state;
  if (state == KanbanCardState.archived) {
    return const KanbanEvidenceAssessment(
      KanbanEvidenceState.archivedNoHandoff,
    );
  }
  if (parentDetail == null) {
    return const KanbanEvidenceAssessment(KanbanEvidenceState.unknown);
  }
  if (state != KanbanCardState.done) {
    return const KanbanEvidenceAssessment(KanbanEvidenceState.notYet);
  }
  final run = parentDetail.latestCompletedRun;
  if (run == null) {
    return const KanbanEvidenceAssessment(KanbanEvidenceState.noHandoff);
  }
  final evidence = run.handoff;
  final missing = evidence?.missing ?? KanbanEvidenceField.values;
  if (missing.isNotEmpty) {
    return KanbanEvidenceAssessment(
      KanbanEvidenceState.incomplete,
      run: run,
      evidence: evidence,
      missing: missing,
    );
  }
  if (evidence!.anyCheckFailed) {
    return KanbanEvidenceAssessment(
      KanbanEvidenceState.checksFailed,
      run: run,
      evidence: evidence,
    );
  }
  if (pinnedBase != null && evidence.baseSha != pinnedBase) {
    return KanbanEvidenceAssessment(
      KanbanEvidenceState.baseMismatch,
      run: run,
      evidence: evidence,
    );
  }
  return KanbanEvidenceAssessment(
    KanbanEvidenceState.reported,
    run: run,
    evidence: evidence,
  );
}

// ── Focused graph ────────────────────────────────────────────────────────

enum KanbanGraphRelation { focus, prerequisite, earlier, dependent, peer }

class KanbanGraphNode {
  const KanbanGraphNode({
    required this.id,
    required this.title,
    required this.state,
    required this.relation,
    this.loaded = false,
  });

  final String id;
  final String title;
  final KanbanCardState state;
  final KanbanGraphRelation relation;

  /// Whether this card's own details were read.
  final bool loaded;
}

/// A direct link: [parentId] is the prerequisite, [childId] the dependent.
/// [direct] when it touches the focus; otherwise a secondary link.
class KanbanGraphEdge {
  const KanbanGraphEdge(this.parentId, this.childId, {required this.direct});

  final String parentId;
  final String childId;
  final bool direct;
}

/// The bounded neighbourhood of a focused card. Rows run top to bottom:
/// [earlier], [prerequisites], focus and [peers], [dependents].
class KanbanFocusGraph {
  const KanbanFocusGraph({
    required this.focus,
    this.earlier = const [],
    this.prerequisites = const [],
    this.peers = const [],
    this.dependents = const [],
    this.edges = const [],
    this.earlierAvailable = 0,
    this.otherPrerequisites = const {},
    this.hiddenPrerequisites = 0,
    this.hiddenDependents = 0,
  });

  final KanbanGraphNode focus;
  final List<KanbanGraphNode> earlier;
  final List<KanbanGraphNode> prerequisites;
  final List<KanbanGraphNode> peers;
  final List<KanbanGraphNode> dependents;
  final List<KanbanGraphEdge> edges;

  /// How many earlier-stage cards the prerequisites name or count, when
  /// [earlier] is not shown.
  final int earlierAvailable;

  /// Per dependent: its prerequisites other than the focus, with whether
  /// that number comes from its details (`true`) or only a board count.
  final Map<String, ({int count, bool known})> otherPrerequisites;

  /// Board counts beyond the edges task detail names (a read in flight
  /// or links on cards this board does not return). Never drawn as edges.
  final int hiddenPrerequisites;
  final int hiddenDependents;

  List<KanbanGraphNode> get all => [
    ...earlier,
    ...prerequisites,
    focus,
    ...peers,
    ...dependents,
  ];
}

/// Builds the focus's neighbourhood from task details only.
KanbanFocusGraph kanbanFocusGraph({
  required KanbanTaskDetail focus,
  required Map<String, KanbanTaskDetail> details,
  KanbanWorkflowBoard? board,
  bool showEarlier = false,
}) {
  KanbanGraphNode node(
    String id,
    KanbanGraphRelation relation, {
    KanbanLinkedCard? linked,
  }) {
    final detail = details[id];
    return KanbanGraphNode(
      id: id,
      title: detail?.task.title ?? linked?.title ?? id,
      state: detail?.state ?? linked?.state ?? KanbanCardState.unknown,
      relation: relation,
      loaded: detail != null,
    );
  }

  final placed = <String>{focus.id};
  final edges = <KanbanGraphEdge>[];
  final prerequisites = <KanbanGraphNode>[];
  for (final id in focus.parentIds) {
    if (!placed.add(id)) continue;
    prerequisites.add(
      node(id, KanbanGraphRelation.prerequisite, linked: focus.linked[id]),
    );
    edges.add(KanbanGraphEdge(id, focus.id, direct: true));
  }
  final dependents = <KanbanGraphNode>[];
  for (final id in focus.childIds) {
    if (!placed.add(id)) continue;
    dependents.add(
      node(id, KanbanGraphRelation.dependent, linked: focus.linked[id]),
    );
    edges.add(KanbanGraphEdge(focus.id, id, direct: true));
  }

  // Earlier stage and links among prerequisites, from their details.
  final earlier = <KanbanGraphNode>[];
  var earlierAvailable = 0;
  for (final prerequisite in prerequisites) {
    final detail = details[prerequisite.id];
    final upstream = detail?.parentIds ?? const <String>[];
    if (detail == null) {
      earlierAvailable += board?.countsOf(prerequisite.id).parents ?? 0;
      continue;
    }
    for (final id in upstream) {
      if (focus.parentIds.contains(id)) {
        edges.add(KanbanGraphEdge(id, prerequisite.id, direct: false));
        continue;
      }
      if (!showEarlier) {
        if (!placed.contains(id)) earlierAvailable++;
        continue;
      }
      if (placed.add(id)) {
        earlier.add(
          node(id, KanbanGraphRelation.earlier, linked: detail.linked[id]),
        );
      }
      edges.add(KanbanGraphEdge(id, prerequisite.id, direct: false));
    }
  }

  // Peers: the other prerequisites of each dependent whose details loaded.
  final peers = <KanbanGraphNode>[];
  final others = <String, ({int count, bool known})>{};
  for (final dependent in dependents) {
    final detail = details[dependent.id];
    if (detail == null) {
      final counted = board?.countsOf(dependent.id).parents ?? 0;
      others[dependent.id] = (
        count: counted > 0 ? counted - 1 : 0,
        known: false,
      );
      continue;
    }
    final otherIds = detail.parentIds.where((id) => id != focus.id).toList();
    others[dependent.id] = (count: otherIds.length, known: true);
    for (final id in otherIds) {
      if (placed.add(id)) {
        peers.add(
          node(id, KanbanGraphRelation.peer, linked: detail.linked[id]),
        );
      }
      edges.add(KanbanGraphEdge(id, dependent.id, direct: false));
    }
  }

  final counts = board?.countsOf(focus.id);
  return KanbanFocusGraph(
    focus: KanbanGraphNode(
      id: focus.id,
      title: focus.task.title,
      state: focus.state,
      relation: KanbanGraphRelation.focus,
      loaded: true,
    ),
    earlier: earlier,
    prerequisites: prerequisites,
    peers: peers,
    dependents: dependents,
    edges: edges,
    earlierAvailable: earlierAvailable,
    otherPrerequisites: others,
    hiddenPrerequisites: counts == null
        ? 0
        : (counts.parents - focus.parentIds.length).clamp(0, 1 << 20),
    hiddenDependents: counts == null
        ? 0
        : (counts.children - focus.childIds.length).clamp(0, 1 << 20),
  );
}

// ── Reads ────────────────────────────────────────────────────────────────

/// The board has no card with that id (HTTP 404).
class KanbanTaskNotFound implements Exception {
  const KanbanTaskNotFound(this.id);

  final String id;

  @override
  String toString() => 'KanbanTaskNotFound($id)';
}

/// The connection may not read that card (HTTP 401/403).
class KanbanReadDenied implements Exception {
  const KanbanReadDenied(this.id);

  final String id;

  @override
  String toString() => 'KanbanReadDenied($id)';
}

/// The workflow's reads. Read only: nothing here creates, moves, releases,
/// retries, lands or closes anything.
abstract interface class KanbanWorkflowSource {
  KanbanBoardProvenance get provenance;

  /// Connection and board: the scope a focused card's id belongs to.
  String get scope;

  /// One board read. Throws on failure.
  Future<KanbanWorkflowBoard> readBoard();

  /// One task detail read. Throws [KanbanTaskNotFound], [KanbanReadDenied]
  /// or any other error.
  Future<KanbanTaskDetail> readTask(String id);

  /// The coordinator batch record for a card, when one is readable.
  /// Always `null` for a live source today.
  KanbanBatchRecord? batchFor(String id);
}
