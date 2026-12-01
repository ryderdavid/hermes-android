/// A thread: one background subagent of a chat.
library;

/// What a thread is doing, as the roster shows it.
enum AgentThreadState {
  /// A follow-up waiting for a free background slot.
  queued,
  running,

  /// Waiting for an answer to a question it asked.
  needsYou,
  done,
  failed,

  /// Interrupted by the user.
  stopped;

  /// Still holds, or waits for, a background slot.
  bool get isActive =>
      this == AgentThreadState.queued ||
      this == AgentThreadState.running ||
      this == AgentThreadState.needsYou;

  /// Has a live agent that can be tailed, steered and stopped.
  bool get isLive =>
      this == AgentThreadState.running || this == AgentThreadState.needsYou;

  bool get isFinished => !isActive;
}

/// A question a thread is waiting on.
class AgentThreadQuestion {
  const AgentThreadQuestion({
    required this.questionId,
    required this.text,
    this.options = const [],
    this.askedAt,
    this.expiresAt,
  });

  final String questionId;
  final String text;
  final List<String> options;
  final DateTime? askedAt;
  final DateTime? expiresAt;
}

/// One runtime setting of a worker (its model or its reasoning effort), with
/// where the value came from. The gateway's `runtime.model` /
/// `runtime.effort` object, read as sent: nothing here is derived.
class AgentThreadRuntimeSetting {
  const AgentThreadRuntimeSetting({
    this.requested,
    this.value,
    this.source,
    this.confirmed,
    this.state,
  });

  /// What the task asked for, or `null` when it asked for nothing.
  final String? requested;

  /// What the runtime reports it uses, or `null` while it has not said.
  final String? value;

  /// `explicit`, `route_default`, `antigravity_default`, `route`, ...
  final String? source;

  /// Model only: the worker confirmed [value] after it was set.
  final bool? confirmed;

  /// Effort only: `acknowledged`, `antigravity_default`, `unavailable`,
  /// `default`, ...
  final String? state;
}

/// What a worker runs on: the gateway's `runtime` object.
class AgentThreadRuntime {
  const AgentThreadRuntime({
    required this.kind,
    this.agent,
    this.agentVersion,
    this.model,
    this.effort,
    this.terminalReason,
  });

  /// `external` for a worker outside Hermes (an Antigravity CLI session),
  /// `hermes` for a native child.
  final String kind;

  /// The external agent's id (`antigravity`).
  final String? agent;
  final String? agentVersion;
  final AgentThreadRuntimeSetting? model;
  final AgentThreadRuntimeSetting? effort;
  final String? terminalReason;

  bool get isExternal => kind == 'external';
}

/// How far one step of a worker's own plan is, as the worker reported it.
enum AgentThreadPlanStepStatus {
  done,
  inProgress,
  pending,

  /// A status this app does not know; the raw word stays on the step.
  other,
}

/// One step of the plan an external worker reported (`plan` on a
/// `subagent.progress` event, a roster row, `subagent.complete` and a stored
/// completion's `display_metadata.threads[]`). Read as sent: the app never
/// derives a plan from tool activity or reasoning.
class AgentThreadPlanStep {
  const AgentThreadPlanStep({required this.text, required this.rawStatus});

  final String text;

  /// The gateway's status word (`done`, `in_progress`, `pending`, ...).
  final String rawStatus;

  AgentThreadPlanStepStatus get status => switch (rawStatus) {
    'done' || 'completed' || 'complete' => AgentThreadPlanStepStatus.done,
    'in_progress' ||
    'active' ||
    'running' => AgentThreadPlanStepStatus.inProgress,
    'pending' || 'todo' || 'not_started' => AgentThreadPlanStepStatus.pending,
    _ => AgentThreadPlanStepStatus.other,
  };

  @override
  bool operator ==(Object other) =>
      other is AgentThreadPlanStep &&
      other.text == text &&
      other.rawStatus == rawStatus;

  @override
  int get hashCode => Object.hash(text, rawStatus);
}

class AgentThread {
  const AgentThread({
    required this.id,
    required this.goal,
    required this.state,
    this.delegationId,
    this.model,
    this.runtime,
    this.plan,
    this.workerState,
    this.toolCount = 0,
    this.spawnedAt,
    this.startedAt,
    this.endedAt,
    this.durationSeconds,
    this.lastTool,
    this.acceptingSteer,
    this.childSessionId,
    this.pendingQuestion,
    this.summary,
    this.outcome,
  });

  /// The gateway's `subagent_id`. It stays the same when a finished thread
  /// is continued.
  final String id;

  /// The task the coordinator gave the thread. Empty until known.
  final String goal;
  final AgentThreadState state;
  final String? delegationId;
  final String? model;

  /// What the worker runs on, as the gateway reported it (`runtime` on a
  /// roster row). `null` on a gateway that does not report it; the app then
  /// knows only [model] and never guesses the rest (least of all from the
  /// goal or a chat title).
  final AgentThreadRuntime? runtime;

  /// The worker's own latest reported plan, or `null` when it reported none
  /// (a native child, an older gateway, or a worker that never planned).
  final List<AgentThreadPlanStep>? plan;

  /// The external worker's own session state (`worker_state`: `starting`,
  /// `active`, `waiting`, `idle`, `terminal`, ...), when reported.
  final String? workerState;
  final int toolCount;

  /// When the thread was first started. Unlike [startedAt] it does not move
  /// when the thread is continued, so it names the parent turn that started
  /// the thread. `null` for a thread only known from a failure record.
  final DateTime? spawnedAt;

  /// When the current run started: the gateway's time when it reports one,
  /// else the moment this device first saw the run.
  final DateTime? startedAt;
  final DateTime? endedAt;

  /// The gateway's own measure of a finished run.
  final double? durationSeconds;
  final String? lastTool;

  /// `false` when the gateway says this thread does not take steer text.
  /// `null` when it has not said.
  final bool? acceptingSteer;

  /// The stored session holding the thread's transcript.
  final String? childSessionId;
  final AgentThreadQuestion? pendingQuestion;

  /// The result text of a finished thread, when an event carried it.
  final String? summary;

  /// The gateway's raw end status (`completed`, `failed`, `timeout`, ...).
  final String? outcome;

  /// How long the thread has run, or ran.
  Duration? elapsed(DateTime now) {
    final seconds = durationSeconds;
    if (state.isFinished && seconds != null) {
      return Duration(milliseconds: (seconds * 1000).round());
    }
    final start = startedAt;
    if (start == null) return null;
    final end = state.isFinished ? (endedAt ?? now) : now;
    return end.isBefore(start) ? Duration.zero : end.difference(start);
  }

  static const _unset = Object();

  AgentThread copyWith({
    String? goal,
    AgentThreadState? state,
    String? delegationId,
    String? model,
    AgentThreadRuntime? runtime,
    Object? plan = _unset,
    String? workerState,
    int? toolCount,
    DateTime? spawnedAt,
    DateTime? startedAt,
    Object? endedAt = _unset,
    Object? durationSeconds = _unset,
    String? lastTool,
    bool? acceptingSteer,
    String? childSessionId,
    Object? pendingQuestion = _unset,
    Object? summary = _unset,
    Object? outcome = _unset,
  }) => AgentThread(
    id: id,
    goal: goal ?? this.goal,
    state: state ?? this.state,
    delegationId: delegationId ?? this.delegationId,
    model: model ?? this.model,
    runtime: runtime ?? this.runtime,
    plan: identical(plan, _unset)
        ? this.plan
        : plan as List<AgentThreadPlanStep>?,
    workerState: workerState ?? this.workerState,
    toolCount: toolCount ?? this.toolCount,
    spawnedAt: spawnedAt ?? this.spawnedAt,
    startedAt: startedAt ?? this.startedAt,
    endedAt: identical(endedAt, _unset) ? this.endedAt : endedAt as DateTime?,
    durationSeconds: identical(durationSeconds, _unset)
        ? this.durationSeconds
        : durationSeconds as double?,
    lastTool: lastTool ?? this.lastTool,
    acceptingSteer: acceptingSteer ?? this.acceptingSteer,
    childSessionId: childSessionId ?? this.childSessionId,
    pendingQuestion: identical(pendingQuestion, _unset)
        ? this.pendingQuestion
        : pendingQuestion as AgentThreadQuestion?,
    summary: identical(summary, _unset) ? this.summary : summary as String?,
    outcome: identical(outcome, _unset) ? this.outcome : outcome as String?,
  );
}
