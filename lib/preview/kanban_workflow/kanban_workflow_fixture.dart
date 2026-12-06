/// The synthetic Beads → Kanban walkthrough for the Workflow prototype.
///
/// Every id starts `fixture-`, every SHA is made up, and every snapshot is
/// [KanbanBoardProvenance.syntheticFixture]. Board and task payloads are
/// written in the dashboard plugin's wire shape (`GET /board`,
/// `GET /tasks/{id}` on hermes-agent `0c0989ce`) and parsed by the same
/// readers a live source would use. Handoff, workspace-check and
/// integration values use the change's **proposed** `runs[].metadata` keys,
/// and the Beads batch record is fixture-only: neither is a board field.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/models/kanban_board.dart';
import '../../core/services/kanban_board_source.dart';
import 'kanban_workflow_models.dart';

/// The walkthrough, in replay order. Steps after [parentsDone] branch:
/// [missingHandoff], [archivedParent] and [partialRead] are negative
/// variants of it; [combinedFailed] and [targetMoved] of [verified].
enum KanbanWorkflowStep {
  /// Explicit opt-in: three held cards, the integrator's parent links set;
  /// the Codex lane's create response was lost, so its link is unverified.
  intakeHeld,

  /// Recovery adopted the same Codex card id; links verified both sides.
  intakeRecovered,

  /// The integrator was released first: it waits on both held writers.
  integratorWaiting,

  /// Both writers released. Codex: a workspace refusal, a crash, a retry.
  writersRunning,

  /// Both writers done with full handoffs: the integrator is ready.
  parentsDone,

  /// Codex is done, but its handoff reports no checks.
  missingHandoff,

  /// Codex was archived without a handoff: it satisfies the scheduler.
  archivedParent,

  /// Codex's details are refused to this connection.
  partialRead,

  /// The integrator is running in its separate checkout.
  integrationRunning,

  /// The combined revision's test check failed.
  combinedFailed,

  /// Combined checks passed; the destination moved before landing.
  targetMoved,

  /// Verified, landed on the unchanged destination, issue accepted.
  verified,
}

/// One step's data: the board, each card's task detail, cards whose
/// detail read fails, and the coordinator's batch record.
class KanbanWorkflowFixture {
  const KanbanWorkflowFixture({
    required this.step,
    required this.board,
    required this.details,
    required this.batch,
    this.readFailures = const {},
  });

  final KanbanWorkflowStep step;
  final KanbanWorkflowBoard board;
  final Map<String, KanbanTaskDetail> details;
  final KanbanBatchRecord batch;

  /// Detail reads that fail in this step, by card id.
  final Map<String, Exception> readFailures;
}

/// Card ids used by the walkthrough and its tests.
abstract final class KanbanWorkflowIds {
  static const claude = 'fixture-lane-claude';
  static const codex = 'fixture-lane-codex';
  static const integrate = 'fixture-integrate';
  static const snapApi = 'fixture-snap-api';
  static const snapUi = 'fixture-snap-ui';
  static const metrics = 'fixture-metrics';
  static const metricsSummary = 'fixture-metrics-summary';
  static const report = 'fixture-report';
  static const copy = 'fixture-copy';
  static const triage = 'fixture-triage';
  static const nightly = 'fixture-nightly';
  static const chatNotes = 'fixture-chat-notes';
}

/// Made-up SHAs.
abstract final class KanbanWorkflowShas {
  static const pin = '1f0c2ab7d9e4';
  static const wrongBase = '2e7d9a0c4f61';
  static const claude = '7c41d0e2a9b3';
  static const codex = '9e2b6f15c0a8';
  static const combined = '4d8a1c7e3b20';
  static const moved = '6b93e0f4a1d7';
}

const _destination = 'refs/heads/fixture-test-target';

/// The fixed clock every fixture is relative to.
final DateTime kanbanWorkflowFixtureNow = DateTime.utc(2026, 12, 1, 17, 30);

KanbanWorkflowFixture kanbanWorkflowFixture(
  KanbanWorkflowStep step, {
  DateTime? now,
}) => _Builder(step, now ?? kanbanWorkflowFixtureNow).build();

class _Builder {
  _Builder(this.step, this.now);

  final KanbanWorkflowStep step;
  final DateTime now;

  int at(int minutesAgo) =>
      now.subtract(Duration(minutes: minutesAgo)).millisecondsSinceEpoch ~/
      1000;

  bool after(KanbanWorkflowStep s) => step.index >= s.index;

  /// The success branch from [parentsDone] on, without its variants.
  bool get _writersDone => after(KanbanWorkflowStep.parentsDone);

  // ── Wire helpers ──────────────────────────────────────────────────────

  Map<String, Object?> task(
    String id,
    String title,
    String status, {
    String? assignee,
    int created = 400,
    int? started,
    int? completed,
    int? currentRun,
    String? blockKind,
    String? branch,
    String? sessionId,
    int priority = 0,
  }) => {
    'id': id,
    'title': title,
    'status': status,
    'assignee': assignee,
    'priority': priority,
    'created_at': at(created),
    'started_at': started == null ? null : at(started),
    'completed_at': completed == null ? null : at(completed),
    'current_run_id': currentRun,
    'block_kind': blockKind,
    'workspace_kind': branch == null ? 'scratch' : 'worktree',
    'branch_name': branch,
    'session_id': sessionId,
  };

  Map<String, Object?> run(
    int id,
    String profile,
    int started, {
    int? ended,
    String? outcome,
    String? summary,
    String? error,
    Map<String, Object?>? metadata,
  }) => {
    'id': id,
    'profile': profile,
    'status': ended == null ? 'running' : (outcome ?? 'done'),
    'outcome': ended == null ? null : outcome,
    'started_at': at(started),
    'ended_at': ended == null ? null : at(ended),
    'summary': summary,
    'error': error,
    'metadata': metadata,
  };

  Map<String, Object?> event(
    String kind, {
    Map<String, Object?>? payload,
    int ago = 0,
    int? runId,
  }) => {
    'kind': kind,
    'payload': payload,
    'created_at': at(ago),
    'run_id': runId,
  };

  Map<String, Object?> held(int ago) => event(
    'blocked',
    payload: {
      'reason': 'initial_status',
      'status': 'blocked',
      'actor': 'fixture-coordinator',
    },
    ago: ago,
  );

  List<Map<String, Object?>> passing(List<String> names) => [
    for (final name in names) {'name': name, 'outcome': 'passed'},
  ];

  // ── Pilot lanes ───────────────────────────────────────────────────────

  ({Map<String, Object?> task, List<Object?> runs, List<Object?> events})
  claude() {
    if (step.index < KanbanWorkflowStep.writersRunning.index) {
      return (
        task: task(
          KanbanWorkflowIds.claude,
          'Add the sample parser guard',
          'blocked',
          assignee: 'fixture-claude',
          created: 52,
          branch: 'fixture/lane-claude',
        ),
        runs: const [],
        events: [held(52)],
      );
    }
    final done = _writersDone;
    return (
      task: task(
        KanbanWorkflowIds.claude,
        'Add the sample parser guard',
        done ? 'done' : 'running',
        assignee: 'fixture-claude',
        created: 52,
        started: 38,
        completed: done ? 18 : null,
        currentRun: done ? null : 11,
        branch: 'fixture/lane-claude',
      ),
      runs: [
        run(
          11,
          'fixture-claude',
          38,
          ended: done ? 18 : null,
          outcome: done ? 'completed' : null,
          summary: done
              ? 'Sample handoff: parser guard added with its test.'
              : null,
          metadata: done
              ? {
                  'workspace_check': {
                    'expected_base': KanbanWorkflowShas.pin,
                    'observed_base': KanbanWorkflowShas.pin,
                    'wrote': true,
                  },
                  'handoff': {
                    'branch': 'fixture/lane-claude',
                    'base_sha': KanbanWorkflowShas.pin,
                    'result_sha': KanbanWorkflowShas.claude,
                    'changed_paths': [
                      'lib/sample/parser.dart',
                      'test/sample_parser_test.dart',
                    ],
                    'checks': passing([
                      'flutter analyze',
                      'flutter test test/sample_parser_test.dart',
                    ]),
                  },
                }
              : null,
        ),
      ],
      events: [
        held(52),
        event('unblocked', ago: 40),
        event('claimed', payload: {'run_id': 11}, ago: 38, runId: 11),
        if (done) event('completed', ago: 18, runId: 11),
      ],
    );
  }

  ({Map<String, Object?> task, List<Object?> runs, List<Object?> events})
  codex() {
    const title = 'Add the sample formatter test';
    if (step.index < KanbanWorkflowStep.writersRunning.index) {
      return (
        task: task(
          KanbanWorkflowIds.codex,
          title,
          'blocked',
          assignee: 'fixture-codex',
          created: 51,
          branch: 'fixture/lane-codex',
        ),
        runs: const [],
        events: [held(51)],
      );
    }
    final archived = step == KanbanWorkflowStep.archivedParent;
    final done = _writersDone && !archived;
    final missingChecks = step == KanbanWorkflowStep.missingHandoff;
    final attempts = [
      run(
        12,
        'fixture-codex-legacy',
        39,
        ended: 37,
        outcome: 'blocked',
        summary: 'Sample: workspace preflight refused the lane.',
        error: 'Sample: worktree base did not match the batch pin.',
        metadata: {
          'workspace_check': {
            'expected_base': KanbanWorkflowShas.pin,
            'observed_base': KanbanWorkflowShas.wrongBase,
            'wrote': false,
          },
        },
      ),
      run(
        13,
        'fixture-codex-legacy',
        33,
        ended: 29,
        outcome: 'crashed',
        error: 'Sample: worker process exited before a heartbeat.',
      ),
      if (archived)
        run(
          14,
          'fixture-codex',
          27,
          ended: 22,
          outcome: 'reclaimed',
          error: 'Sample: run reclaimed when the card was archived.',
        )
      else
        run(
          14,
          'fixture-codex',
          27,
          ended: done ? 16 : null,
          outcome: done ? 'completed' : null,
          summary: done
              ? 'Sample handoff: formatter test added; see run metadata.'
              : null,
          metadata: done
              ? {
                  'workspace_check': {
                    'expected_base': KanbanWorkflowShas.pin,
                    'observed_base': KanbanWorkflowShas.pin,
                    'wrote': true,
                  },
                  'handoff': {
                    'branch': 'fixture/lane-codex',
                    'base_sha': KanbanWorkflowShas.pin,
                    'result_sha': KanbanWorkflowShas.codex,
                    'changed_paths': ['test/sample_formatter_test.dart'],
                    if (!missingChecks)
                      'checks': passing([
                        'flutter analyze',
                        'flutter test test/sample_formatter_test.dart',
                      ]),
                  },
                }
              : null,
        ),
    ];
    return (
      task: task(
        KanbanWorkflowIds.codex,
        title,
        archived ? 'archived' : (done ? 'done' : 'running'),
        assignee: 'fixture-codex',
        created: 51,
        started: 39,
        completed: done ? 16 : null,
        currentRun: done || archived ? null : 14,
        branch: 'fixture/lane-codex',
      ),
      runs: attempts,
      events: [
        held(51),
        event('unblocked', ago: 40),
        event('claimed', payload: {'run_id': 12}, ago: 39, runId: 12),
        event(
          'blocked',
          payload: {'reason': 'Sample: workspace base mismatch'},
          ago: 37,
          runId: 12,
        ),
        event('unblocked', ago: 35),
        event('claimed', payload: {'run_id': 13}, ago: 33, runId: 13),
        event('crashed', ago: 29, runId: 13),
        event('claimed', payload: {'run_id': 14}, ago: 27, runId: 14),
        if (done) event('completed', ago: 16, runId: 14),
        if (archived) event('archived', ago: 22),
      ],
    );
  }

  ({Map<String, Object?> task, List<Object?> runs, List<Object?> events})
  integrate() {
    const title = 'Integrate the two sample lanes';
    final events = <Map<String, Object?>>[held(50)];
    if (step.index < KanbanWorkflowStep.integratorWaiting.index) {
      return (
        task: task(
          KanbanWorkflowIds.integrate,
          title,
          'blocked',
          assignee: 'fixture-integrator',
          created: 50,
          branch: 'fixture/integrate',
          priority: 1,
        ),
        runs: const [],
        events: events,
      );
    }
    events
      ..add(event('unblocked', payload: {'status': 'todo'}, ago: 45))
      ..add(
        event(
          'dependency_wait',
          payload: {
            'reason': 'parent_not_done',
            'parent': KanbanWorkflowIds.claude,
          },
          ago: 45,
        ),
      );
    if (!_writersDone) {
      return (
        task: task(
          KanbanWorkflowIds.integrate,
          title,
          'todo',
          assignee: 'fixture-integrator',
          created: 50,
          branch: 'fixture/integrate',
          priority: 1,
        ),
        runs: const [],
        events: events,
      );
    }
    events.add(event('promoted', ago: 16));
    if (step.index < KanbanWorkflowStep.integrationRunning.index) {
      return (
        task: task(
          KanbanWorkflowIds.integrate,
          title,
          'ready',
          assignee: 'fixture-integrator',
          created: 50,
          branch: 'fixture/integrate',
          priority: 1,
        ),
        runs: const [],
        events: events,
      );
    }
    final running = step == KanbanWorkflowStep.integrationRunning;
    final verified = step == KanbanWorkflowStep.verified;
    final record = switch (step) {
      KanbanWorkflowStep.combinedFailed => integration(
        checks: [
          {'name': 'flutter analyze', 'outcome': 'passed'},
          {'name': 'flutter test', 'outcome': 'failed'},
        ],
        landing: {'outcome': 'not_attempted'},
      ),
      KanbanWorkflowStep.targetMoved => integration(
        checks: passing(['flutter analyze', 'flutter test']),
        observed: KanbanWorkflowShas.moved,
        landing: {'outcome': 'refused_moved'},
      ),
      KanbanWorkflowStep.verified => integration(
        checks: passing(['flutter analyze', 'flutter test']),
        observed: KanbanWorkflowShas.pin,
        landing: {'outcome': 'landed', 'sha': KanbanWorkflowShas.combined},
      ),
      _ => null,
    };
    events.add(event('claimed', payload: {'run_id': 21}, ago: 12, runId: 21));
    if (!running) {
      events.add(
        event(
          verified ? 'completed' : 'blocked',
          payload: verified
              ? null
              : {
                  'reason': 'Sample: integration needs a person',
                  'kind': 'needs_input',
                },
          ago: 4,
          runId: 21,
        ),
      );
    }
    return (
      task: task(
        KanbanWorkflowIds.integrate,
        title,
        running ? 'running' : (verified ? 'done' : 'blocked'),
        assignee: 'fixture-integrator',
        created: 50,
        started: 12,
        completed: verified ? 4 : null,
        currentRun: running ? 21 : null,
        blockKind: running || verified ? null : 'needs_input',
        branch: 'fixture/integrate',
        priority: 1,
      ),
      runs: [
        run(
          21,
          'fixture-integrator',
          12,
          ended: running ? null : 4,
          outcome: running ? null : (verified ? 'completed' : 'blocked'),
          summary: switch (step) {
            KanbanWorkflowStep.combinedFailed =>
              'Sample: combined revision fails one test; inputs kept.',
            KanbanWorkflowStep.targetMoved =>
              'Sample: combined revision passes; destination moved, not landed.',
            KanbanWorkflowStep.verified =>
              'Sample: combined revision verified and landed on the test ref.',
            _ => null,
          },
          metadata: record == null ? null : {'integration': record},
        ),
      ],
      events: events,
    );
  }

  Map<String, Object?> integration({
    required List<Map<String, Object?>> checks,
    required Map<String, Object?> landing,
    String? observed,
  }) => {
    'inputs': [
      {
        'task_id': KanbanWorkflowIds.claude,
        'run_id': 11,
        'sha': KanbanWorkflowShas.claude,
        'accepted': true,
      },
      {
        'task_id': KanbanWorkflowIds.codex,
        'run_id': 14,
        'sha': KanbanWorkflowShas.codex,
        'accepted': true,
      },
    ],
    'checkout': '/fixture/worktrees/integrate',
    'combined_sha': KanbanWorkflowShas.combined,
    'checks': checks,
    'destination': {
      'ref': _destination,
      'expected_sha': KanbanWorkflowShas.pin,
      'observed_sha': ?observed,
    },
    'landing': landing,
  };

  // ── The rest of the board ─────────────────────────────────────────────

  /// A detached, Kanban-only flow with no Beads link: three independent
  /// roots, a two-stage chain and a fan-in of three.
  List<({Map<String, Object?> task, List<Object?> runs, List<Object?> events})>
  detached() => [
    (
      task: task(
        KanbanWorkflowIds.snapApi,
        'Capture the sample API snapshot',
        'done',
        assignee: 'fixture-writer',
        created: 300,
        started: 280,
        completed: 260,
      ),
      runs: [
        run(
          3,
          'fixture-writer',
          280,
          ended: 260,
          outcome: 'completed',
          summary: 'Sample handoff: API snapshot saved.',
        ),
      ],
      events: const [],
    ),
    (
      task: task(
        KanbanWorkflowIds.snapUi,
        'Capture the sample UI snapshot',
        'running',
        assignee: 'fixture-writer',
        created: 300,
        started: 20,
        currentRun: 19,
      ),
      runs: [run(19, 'fixture-writer', 20)],
      events: const [],
    ),
    (
      task: task(
        KanbanWorkflowIds.metrics,
        'Collect nightly sample metrics',
        'done',
        assignee: 'fixture-coder',
        created: 600,
        started: 590,
        completed: 560,
      ),
      runs: [run(1, 'fixture-coder', 590, ended: 560, outcome: 'completed')],
      events: const [],
    ),
    (
      task: task(
        KanbanWorkflowIds.metricsSummary,
        'Summarize the sample metrics',
        'done',
        assignee: 'fixture-writer',
        created: 600,
        started: 540,
        completed: 500,
      ),
      runs: [run(2, 'fixture-writer', 540, ended: 500, outcome: 'completed')],
      events: const [],
    ),
    (
      task: task(
        KanbanWorkflowIds.report,
        'Assemble the sample status report',
        'todo',
        assignee: 'fixture-writer',
        created: 600,
      ),
      runs: const [],
      events: [
        event(
          'dependency_wait',
          payload: {
            'reason': 'parent_not_done',
            'parent': KanbanWorkflowIds.snapUi,
          },
          ago: 20,
        ),
      ],
    ),
    (
      task: task(
        KanbanWorkflowIds.copy,
        'Tidy fixture card copy',
        'ready',
        assignee: 'fixture-writer',
        created: 50,
      ),
      runs: const [],
      events: [event('rate_limited', ago: 3)],
    ),
    (
      task: task(
        KanbanWorkflowIds.triage,
        'Sort an unlabeled sample request',
        'triage',
        created: 20,
      ),
      runs: const [],
      events: const [],
    ),
    (
      task: task(
        KanbanWorkflowIds.nightly,
        'Nightly sample board export',
        'scheduled',
        assignee: 'fixture-coder',
        created: 600,
      ),
      runs: const [],
      events: const [],
    ),
    (
      task: task(
        KanbanWorkflowIds.chatNotes,
        'Draft sample reply notes',
        'review',
        assignee: 'fixture-reviewer',
        created: 90,
        started: 60,
        sessionId: 'fixture-session',
      ),
      runs: [
        run(
          7,
          'fixture-writer',
          60,
          ended: 30,
          outcome: 'review_requested',
          summary: 'Sample handoff: notes drafted for review.',
        ),
      ],
      events: const [],
    ),
  ];

  /// Direct links, parent → child.
  List<(String, String)> get links => const [
    (KanbanWorkflowIds.claude, KanbanWorkflowIds.integrate),
    (KanbanWorkflowIds.codex, KanbanWorkflowIds.integrate),
    (KanbanWorkflowIds.metrics, KanbanWorkflowIds.metricsSummary),
    (KanbanWorkflowIds.metricsSummary, KanbanWorkflowIds.report),
    (KanbanWorkflowIds.snapApi, KanbanWorkflowIds.report),
    (KanbanWorkflowIds.snapUi, KanbanWorkflowIds.report),
  ];

  KanbanWorkflowFixture build() {
    final cards = [claude(), codex(), integrate(), ...detached()];
    final byId = {for (final card in cards) card.task['id']! as String: card};
    String statusOf(String id) => byId[id]!.task['status']! as String;
    List<String> parentsOf(String id) => [
      for (final (parent, child) in links)
        if (child == id) parent,
    ]..sort();
    List<String> childrenOf(String id) => [
      for (final (parent, child) in links)
        if (parent == id) child,
    ]..sort();

    // GET /board: archived cards are omitted (include_archived=false).
    final columns = <String, List<Map<String, Object?>>>{
      for (final column in KanbanColumn.values) column.wire: [],
    };
    for (final card in cards) {
      final id = card.task['id']! as String;
      final status = statusOf(id);
      if (!columns.containsKey(status)) continue;
      columns[status]!.add({
        ...card.task,
        'latest_summary': _latestSummary(card.runs),
        'link_counts': {
          'parents': parentsOf(id).length,
          'children': childrenOf(id).length,
        },
      });
    }
    final board = KanbanWorkflowBoard.parse(
      {
        'columns': [
          for (final entry in columns.entries)
            {'name': entry.key, 'tasks': entry.value},
        ],
        'assignees': const [
          'fixture-claude',
          'fixture-codex',
          'fixture-integrator',
          'fixture-writer',
        ],
        'latest_event_id': 100 + step.index,
        'now': now.millisecondsSinceEpoch ~/ 1000,
      },
      provenance: KanbanBoardProvenance.syntheticFixture,
      boardName: 'fixture-pilot-board',
    );

    // GET /tasks/{id} for each card.
    final details = <String, KanbanTaskDetail>{
      for (final card in cards)
        card.task['id']! as String: KanbanTaskDetail.parse({
          // The drawer read carries the full newest summary.
          'task': {...card.task, 'latest_summary': _latestSummary(card.runs)},
          'events': card.events,
          'runs': card.runs,
          'links': {
            'parents': parentsOf(card.task['id']! as String),
            'children': childrenOf(card.task['id']! as String),
          },
          'link_tasks': [
            for (final id in {
              ...parentsOf(card.task['id']! as String),
              ...childrenOf(card.task['id']! as String),
            })
              {
                'id': id,
                'title': byId[id]!.task['title'],
                'status': statusOf(id),
              },
          ],
        }),
    };

    final recovered = after(KanbanWorkflowStep.intakeRecovered);
    return KanbanWorkflowFixture(
      step: step,
      board: board,
      details: Map.unmodifiable(details),
      readFailures: step == KanbanWorkflowStep.partialRead
          ? const {
              KanbanWorkflowIds.codex: KanbanReadDenied(
                KanbanWorkflowIds.codex,
              ),
            }
          : const {},
      batch: KanbanBatchRecord(
        issueId: 'fixture-bd-12',
        batchId: 'fixture-batch-1',
        coordinator: 'fixture-coordinator',
        pinnedBase: KanbanWorkflowShas.pin,
        destinationRef: _destination,
        expectedSha: KanbanWorkflowShas.pin,
        lanes: [
          const KanbanBatchLane(
            key: 'claude',
            cardId: KanbanWorkflowIds.claude,
            role: KanbanLaneRole.writer,
            linkVerified: true,
          ),
          KanbanBatchLane(
            key: 'codex',
            cardId: KanbanWorkflowIds.codex,
            role: KanbanLaneRole.writer,
            linkVerified: recovered,
          ),
          const KanbanBatchLane(
            key: 'integration',
            cardId: KanbanWorkflowIds.integrate,
            role: KanbanLaneRole.integration,
            linkVerified: true,
          ),
        ],
        recovery: recovered
            ? const [
                'Sample: the create response for lane codex was lost. '
                    'Recovery found fixture-lane-codex by its stable key and '
                    'recorded that same id; no second card was created.',
              ]
            : const [],
        acceptance: step == KanbanWorkflowStep.verified
            ? KanbanIssueAcceptance.accepted
            : KanbanIssueAcceptance.open,
        acceptedRevision: step == KanbanWorkflowStep.verified
            ? KanbanWorkflowShas.combined
            : null,
      ),
    );
  }

  static String? _latestSummary(List<Object?> runs) {
    for (final run in runs.reversed.whereType<Map>()) {
      final summary = run['summary'];
      if (summary is String && summary.isNotEmpty) {
        return summary.length > 200 ? summary.substring(0, 200) : summary;
      }
    }
    return null;
  }
}

// ── Replay sources ───────────────────────────────────────────────────────

/// The preview's replay state: the current step, and whether reads fail
/// as if the connection dropped. Changing either is a refresh of the same
/// board, so card ids, focus and selection carry over.
class KanbanWorkflowReplay extends ChangeNotifier {
  KanbanWorkflowReplay({
    KanbanWorkflowStep step = KanbanWorkflowStep.integratorWaiting,
    DateTime? now,
  }) : _step = step,
       now = now ?? kanbanWorkflowFixtureNow,
       _fixture = kanbanWorkflowFixture(step, now: now);

  final DateTime now;
  KanbanWorkflowStep _step;
  KanbanWorkflowFixture _fixture;
  bool _readsFail = false;

  KanbanWorkflowStep get step => _step;
  KanbanWorkflowFixture get fixture => _fixture;
  bool get readsFail => _readsFail;

  set step(KanbanWorkflowStep value) {
    if (value == _step) return;
    _step = value;
    _fixture = kanbanWorkflowFixture(value, now: now);
    notifyListeners();
  }

  set readsFail(bool value) {
    if (value == _readsFail) return;
    _readsFail = value;
    notifyListeners();
  }
}

/// The Board's reads for the replay: the step's board snapshot.
class ReplayKanbanBoardSource implements KanbanBoardSource {
  ReplayKanbanBoardSource(this.replay);

  final KanbanWorkflowReplay replay;

  @override
  KanbanBoardProvenance get provenance =>
      KanbanBoardProvenance.syntheticFixture;

  @override
  Future<KanbanBoardSnapshot> read() => replay.readsFail
      ? Future.error(StateError('synthetic: connection lost'))
      : Future.value(replay.fixture.board.board);
}

/// The Workflow's reads for the replay.
class ReplayKanbanWorkflowSource implements KanbanWorkflowSource {
  ReplayKanbanWorkflowSource(this.replay);

  final KanbanWorkflowReplay replay;

  @override
  KanbanBoardProvenance get provenance =>
      KanbanBoardProvenance.syntheticFixture;

  @override
  String get scope => 'fixture-connection|fixture-pilot-board';

  @override
  Future<KanbanWorkflowBoard> readBoard() => replay.readsFail
      ? Future.error(StateError('synthetic: connection lost'))
      : Future.value(replay.fixture.board);

  @override
  Future<KanbanTaskDetail> readTask(String id) {
    if (replay.readsFail) {
      return Future.error(StateError('synthetic: connection lost'));
    }
    final fixture = replay.fixture;
    if (fixture.readFailures[id] case final failure?) {
      return Future.error(failure);
    }
    final detail = fixture.details[id];
    return detail == null
        ? Future.error(KanbanTaskNotFound(id))
        : Future.value(detail);
  }

  @override
  KanbanBatchRecord? batchFor(String id) {
    final batch = replay.fixture.batch;
    return batch.laneOf(id) == null ? null : batch;
  }
}
