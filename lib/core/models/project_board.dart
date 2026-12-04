import 'package:flutter/foundation.dart';

/// The project board's data, as the gateway's read-only reads return it
/// (`projects.beads`, `projects.beads.issue`, `epic_runs.live`,
/// `epic_runs.card`; hmy-cc3m). Parsing is strict about the fields the board
/// shows: a reply without them is a [FormatException], never a half board.

String _req(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is String && value.isNotEmpty) return value;
  throw FormatException('missing $key');
}

String? _str(Object? value) =>
    value is String && value.isNotEmpty ? value : null;
int? _int(Object? value) => value is int ? value : null;

List<Map<String, dynamic>> _maps(Object? value) => value is List
    ? [
        for (final item in value)
          if (item is Map) Map<String, dynamic>.from(item),
      ]
    : const [];

/// Where an issue sits on the board. Ready and blocked are exactly what
/// `bd ready` and `bd blocked` report on the server.
enum BoardColumn { inProgress, ready, blocked, done, other }

BoardColumn _column(String? value) => switch (value) {
  'in_progress' => BoardColumn.inProgress,
  'ready' => BoardColumn.ready,
  'blocked' => BoardColumn.blocked,
  'done' => BoardColumn.done,
  _ => BoardColumn.other,
};

@immutable
class BeadRow {
  const BeadRow({
    required this.id,
    required this.title,
    required this.status,
    required this.column,
    this.priority,
    this.issueType,
    this.labels = const [],
    this.assignee,
    this.waitingOn = 0,
    this.unlocks = 0,
    this.updatedAt,
  });

  final String id;
  final String title;

  /// Beads's own status word.
  final String status;
  final BoardColumn column;
  final int? priority;
  final String? issueType;
  final List<String> labels;
  final String? assignee;
  final int waitingOn;
  final int unlocks;
  final String? updatedAt;

  factory BeadRow.fromJson(Map<String, dynamic> json) => BeadRow(
    id: _req(json, 'id'),
    title: _req(json, 'title'),
    status: _req(json, 'status'),
    column: _column(_str(json['board_status'])),
    priority: _int(json['priority']),
    issueType: _str(json['issue_type']),
    labels: [
      for (final label
          in json['labels'] is List ? json['labels'] as List : const [])
        if (label is String && label.isNotEmpty) label,
    ],
    assignee: _str(json['assignee']),
    waitingOn: _int(json['waiting_on']) ?? 0,
    unlocks: _int(json['unlocks']) ?? 0,
    updatedAt: _str(json['updated_at']),
  );
}

@immutable
class ProjectBoard {
  const ProjectBoard({
    required this.projectId,
    required this.readAt,
    required this.beadsPresent,
    required this.issues,
    required this.doneTotal,
    required this.truncated,
  });

  final String projectId;

  /// Server time of the read, in seconds since the epoch.
  final int readAt;
  final bool beadsPresent;
  final List<BeadRow> issues;
  final int doneTotal;
  final bool truncated;

  List<BeadRow> column(BoardColumn column) => [
    for (final issue in issues)
      if (issue.column == column) issue,
  ];

  factory ProjectBoard.fromJson(Map<String, dynamic> json) => ProjectBoard(
    projectId: _req(json, 'project_id'),
    readAt: _int(json['read_at']) ?? 0,
    beadsPresent: json['beads_present'] == true,
    issues: [for (final row in _maps(json['issues'])) BeadRow.fromJson(row)],
    doneTotal: _int(json['done_total']) ?? 0,
    truncated: json['truncated'] == true,
  );
}

@immutable
class BeadLink {
  const BeadLink({required this.id, this.title, this.status});
  final String id;
  final String? title;
  final String? status;

  factory BeadLink.fromJson(Map<String, dynamic> json) => BeadLink(
    id: _req(json, 'id'),
    title: _str(json['title']),
    status: _str(json['status']),
  );
}

@immutable
class BeadDetail {
  const BeadDetail({
    required this.row,
    this.description,
    this.design,
    this.acceptanceItems = const [],
    this.notes,
    this.createdAt,
    this.closeReason,
    this.commentCount = 0,
    this.waitingOnIssues = const [],
    this.unlocksIssues = const [],
    this.parent,
  });

  final BeadRow row;
  final String? description;
  final String? design;
  final List<String> acceptanceItems;
  final String? notes;
  final String? createdAt;
  final String? closeReason;
  final int commentCount;
  final List<BeadLink> waitingOnIssues;
  final List<BeadLink> unlocksIssues;
  final BeadLink? parent;

  factory BeadDetail.fromJson(Map<String, dynamic> json) {
    final issue = json['issue'];
    if (issue is! Map) throw const FormatException('missing issue');
    final map = Map<String, dynamic>.from(issue);
    final parent = map['parent'];
    return BeadDetail(
      row: BeadRow.fromJson(map),
      description: _str(map['description']),
      design: _str(map['design']),
      acceptanceItems: [
        for (final item
            in map['acceptance_items'] is List
                ? map['acceptance_items'] as List
                : const [])
          if (item is String && item.isNotEmpty) item,
      ],
      notes: _str(map['notes']),
      createdAt: _str(map['created_at']),
      closeReason: _str(map['close_reason']),
      commentCount: _int(map['comment_count']) ?? 0,
      waitingOnIssues: [
        for (final l in _maps(map['waiting_on_issues'])) BeadLink.fromJson(l),
      ],
      unlocksIssues: [
        for (final l in _maps(map['unlocks_issues'])) BeadLink.fromJson(l),
      ],
      parent: parent is Map
          ? BeadLink.fromJson(Map<String, dynamic>.from(parent))
          : null,
    );
  }
}

/// The seven phases the board shows, from the server's `issue_phase` keys.
enum LivePhase {
  queued,
  working,
  handedOff,
  verifying,
  landing,
  landed,
  done,
  needsYou,
  other,
}

LivePhase livePhaseOf(String key) => switch (key) {
  'waiting' => LivePhase.queued,
  'running' => LivePhase.working,
  'handed_off' => LivePhase.handedOff,
  'verifying' => LivePhase.verifying,
  'accepted' || 'integrating' => LivePhase.landing,
  'integrated' => LivePhase.landed,
  'done' => LivePhase.done,
  'parked' || 'blocked' => LivePhase.needsYou,
  _ => LivePhase.other,
};

@immutable
class RunRoute {
  const RunRoute({required this.provider, required this.model});
  final String provider;
  final String model;

  static RunRoute? fromJson(Object? json) {
    if (json is! Map) return null;
    final provider = _str(json['provider']);
    final model = _str(json['model']);
    return provider == null || model == null
        ? null
        : RunRoute(provider: provider, model: model);
  }
}

@immutable
class LiveCard {
  const LiveCard({
    required this.runId,
    required this.issueId,
    required this.phaseKey,
    required this.phase,
    required this.phaseLabel,
    required this.live,
    required this.needsYou,
    this.taskId,
    this.detail,
    this.attempt,
    this.route,
    this.attemptStartedAt,
  });

  final String runId;
  final String issueId;
  final String? taskId;

  /// The server's phase key, kept for anything [phase] doesn't name.
  final String phaseKey;
  final LivePhase phase;
  final String phaseLabel;
  final String? detail;
  final int? attempt;

  /// A worker or the runner is moving it now: the board animates it.
  final bool live;
  final bool needsYou;
  final RunRoute? route;
  final int? attemptStartedAt;

  factory LiveCard.fromJson(Map<String, dynamic> json) {
    final key = _req(json, 'phase');
    return LiveCard(
      runId: _req(json, 'run_id'),
      issueId: _req(json, 'issue_id'),
      taskId: _str(json['task_id']),
      phaseKey: key,
      phase: livePhaseOf(key),
      phaseLabel: _str(json['phase_label']) ?? key,
      detail: _str(json['detail']),
      attempt: _int(json['attempt']),
      live: json['live'] == true,
      needsYou: json['needs_you'] == true,
      route: RunRoute.fromJson(json['route']),
      attemptStartedAt: _int(json['attempt_started_at']),
    );
  }
}

@immutable
class EpicRunSummary {
  const EpicRunSummary({
    required this.runId,
    required this.epicId,
    required this.status,
    required this.total,
    required this.done,
    required this.live,
    required this.needsYou,
  });

  final String runId;
  final String epicId;
  final String status;
  final int total;
  final int done;
  final int live;
  final int needsYou;

  factory EpicRunSummary.fromJson(Map<String, dynamic> json) => EpicRunSummary(
    runId: _req(json, 'run_id'),
    epicId: _req(json, 'epic_id'),
    status: _req(json, 'status'),
    total: _int(json['total']) ?? 0,
    done: _int(json['done']) ?? 0,
    live: _int(json['live']) ?? 0,
    needsYou: _int(json['needs_you']) ?? 0,
  );
}

@immutable
class LiveRuns {
  const LiveRuns({
    required this.runs,
    required this.cards,
    required this.cursor,
  });
  final List<EpicRunSummary> runs;

  /// By issue id; an issue in two runs keeps the newest run's card.
  final Map<String, LiveCard> cards;

  /// The board's newest event id: a reply with a lower one is older.
  final int cursor;

  static const empty = LiveRuns(runs: [], cards: {}, cursor: -1);

  factory LiveRuns.fromJson(Map<String, dynamic> json) {
    final cards = <String, LiveCard>{};
    for (final raw in _maps(json['cards'])) {
      final card = LiveCard.fromJson(raw);
      cards[card.issueId] = card;
    }
    return LiveRuns(
      runs: [
        for (final run in _maps(json['runs'])) EpicRunSummary.fromJson(run),
      ],
      cards: cards,
      cursor: _int(json['cursor']) ?? 0,
    );
  }
}

/// One step of a card's journey.
enum JourneyState { done, active, pending, failed, notReported }

JourneyState _step(Object? json) => switch (json is Map ? json['state'] : null) {
  'done' => JourneyState.done,
  'active' => JourneyState.active,
  'failed' => JourneyState.failed,
  'pending' => JourneyState.pending,
  _ => JourneyState.notReported,
};

@immutable
class JourneyAttempt {
  const JourneyAttempt({
    required this.n,
    required this.status,
    this.outcome,
    this.startedAt,
    this.endedAt,
    this.error,
    this.route,
  });
  final int n;
  final String status;
  final String? outcome;
  final int? startedAt;
  final int? endedAt;
  final String? error;
  final RunRoute? route;

  factory JourneyAttempt.fromJson(Map<String, dynamic> json) => JourneyAttempt(
    n: _int(json['n']) ?? 0,
    status: _str(json['status']) ?? 'unknown',
    outcome: _str(json['outcome']),
    startedAt: _int(json['started_at']),
    endedAt: _int(json['ended_at']),
    error: _str(json['error']),
    route: RunRoute.fromJson(json['route']),
  );
}

@immutable
class CriterionEvidence {
  const CriterionEvidence({required this.criterion, required this.evidence});
  final String criterion;
  final String evidence;
}

@immutable
class CardJourney {
  const CardJourney({
    required this.card,
    required this.pickedUp,
    required this.pickedUpAt,
    required this.attempts,
    required this.handoff,
    required this.handoffAt,
    required this.handoffSummary,
    required this.evidence,
    required this.changedPaths,
    required this.verification,
    required this.checks,
    required this.probes,
    required this.verificationReason,
    required this.landing,
    required this.landedSha,
    required this.closed,
    required this.cursor,
    this.baseSha,
  });

  final LiveCard card;
  final JourneyState pickedUp;
  final int? pickedUpAt;
  final String? baseSha;
  final List<JourneyAttempt> attempts;
  final JourneyState handoff;
  final int? handoffAt;
  final String? handoffSummary;
  final List<CriterionEvidence> evidence;
  final int? changedPaths;
  final JourneyState verification;

  /// Check label → passed.
  final List<MapEntry<String, bool>> checks;

  /// Acceptance criterion → its probe passed (null: not run).
  final List<MapEntry<String, bool?>> probes;
  final String? verificationReason;
  final JourneyState landing;
  final String? landedSha;
  final JourneyState closed;
  final int cursor;

  factory CardJourney.fromJson(Map<String, dynamic> json) {
    final picked = json['picked_up'] is Map
        ? json['picked_up'] as Map
        : const {};
    final handoff = json['handoff'] is Map ? json['handoff'] as Map : const {};
    final verification = json['verification'] is Map
        ? json['verification'] as Map
        : const {};
    final landing = json['landing'] is Map ? json['landing'] as Map : const {};
    return CardJourney(
      card: LiveCard.fromJson(json),
      pickedUp: _step(json['picked_up']),
      pickedUpAt: _int(picked['at']),
      baseSha: _str(picked['base_sha']),
      attempts: [
        for (final a in _maps(json['attempts'])) JourneyAttempt.fromJson(a),
      ],
      handoff: _step(json['handoff']),
      handoffAt: _int(handoff['at']),
      handoffSummary: _str(handoff['summary']),
      evidence: [
        for (final e in _maps(handoff['evidence']))
          if (_str(e['criterion']) != null)
            CriterionEvidence(
              criterion: e['criterion'] as String,
              evidence: _str(e['evidence']) ?? '',
            ),
      ],
      changedPaths: _int(handoff['changed_paths']),
      verification: _step(json['verification']),
      checks: [
        for (final c in _maps(verification['checks']))
          if (_str(c['name']) != null)
            MapEntry(c['name'] as String, c['passed'] == true),
      ],
      probes: [
        for (final p in _maps(verification['probes']))
          if (_str(p['criterion']) != null)
            MapEntry(
              p['criterion'] as String,
              p['passed'] is bool ? p['passed'] as bool : null,
            ),
      ],
      verificationReason: _str(verification['reason']),
      landing: _step(json['landing']),
      landedSha: _str(landing['sha']),
      closed: _step(json['closed_in_beads']),
      cursor: _int(json['cursor']) ?? 0,
    );
  }
}
