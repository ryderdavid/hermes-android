import '../models/agent_thread.dart';

/// Where a worker's model value comes from, as the gateway reported it.
enum ThreadModelProvenance {
  /// Set on the worker and confirmed by it.
  confirmed,

  /// Not set; the external worker reported its own default.
  workerDefault,

  /// A native child's configured model (Hermes set it; nothing confirmed).
  configured,

  /// Asked for, but the worker has not reported a model yet.
  requestedOnly,

  /// Reported without provenance.
  unknown,
}

/// Where a worker's reasoning effort comes from, as the gateway reported it.
enum ThreadEffortProvenance {
  /// Set on the external worker and echoed back by its server.
  acknowledged,

  /// Not set; the external worker's own default.
  workerDefault,

  /// A native child's configured default.
  configured,

  /// The worker offers no effort setting.
  unavailable,

  /// Asked for, without a value reported yet.
  requestedOnly,

  /// Reported without known provenance.
  unknown,
}

/// What the worker page shows about who is doing the work: read only from
/// the gateway's `runtime` object (and its `model` fallback), never from a
/// goal or chat title.
class ThreadWorkerIdentity {
  const ThreadWorkerIdentity({
    this.agentName,
    this.agentVersion,
    this.model,
    this.modelProvenance = ThreadModelProvenance.unknown,
    this.requestedModel,
    this.effort,
    this.effortProvenance = ThreadEffortProvenance.unknown,
    this.requestedEffort,
  });

  /// The external agent's display name (`Antigravity`); `null` for a
  /// native Hermes child.
  final String? agentName;
  final String? agentVersion;

  /// The model to name: the reported value, else the requested one (see
  /// [modelProvenance]).
  final String? model;
  final ThreadModelProvenance modelProvenance;

  /// What the task asked for, when it differs from [model] or [model] is
  /// the request itself.
  final String? requestedModel;

  final String? effort;
  final ThreadEffortProvenance effortProvenance;
  final String? requestedEffort;

  bool get isEmpty => agentName == null && model == null && effort == null;
}

const _agentNames = {'antigravity': 'Antigravity'};

/// The identity of [thread]'s worker, or `null` when the gateway did not
/// report a `runtime` (an older gateway: the page then stays as it was).
ThreadWorkerIdentity? threadWorkerIdentity(AgentThread thread) {
  final runtime = thread.runtime;
  if (runtime == null) return null;

  String? agentName;
  if (runtime.isExternal) {
    final agent = runtime.agent;
    agentName = agent == null
        ? null
        : _agentNames[agent] ??
              (agent.isEmpty
                  ? null
                  : agent[0].toUpperCase() + agent.substring(1));
  }

  final modelSetting = runtime.model;
  // A native child's `model` is the same configured value. An external
  // worker's is not trusted: progress events stamp the coordinator's own
  // model on it (the worker's route has none), so only `runtime.model`
  // names what an external worker runs.
  final value =
      modelSetting?.value ?? (runtime.isExternal ? null : thread.model);
  final requested = modelSetting?.requested;
  final ThreadModelProvenance modelProvenance;
  if (value == null) {
    modelProvenance = requested == null
        ? ThreadModelProvenance.unknown
        : ThreadModelProvenance.requestedOnly;
  } else if (modelSetting?.confirmed == true) {
    modelProvenance = ThreadModelProvenance.confirmed;
  } else if (runtime.isExternal) {
    modelProvenance = modelSetting?.source == 'antigravity_default'
        ? ThreadModelProvenance.workerDefault
        : ThreadModelProvenance.unknown;
  } else {
    modelProvenance = ThreadModelProvenance.configured;
  }

  final effortSetting = runtime.effort;
  final effortValue = effortSetting?.value;
  final effortRequested = effortSetting?.requested;
  final effortState = effortSetting?.state;
  final ThreadEffortProvenance effortProvenance;
  if (effortState == 'unavailable') {
    effortProvenance = ThreadEffortProvenance.unavailable;
  } else if (effortValue == null) {
    effortProvenance = effortRequested == null
        ? ThreadEffortProvenance.unknown
        : ThreadEffortProvenance.requestedOnly;
  } else if (effortState == 'acknowledged') {
    effortProvenance = ThreadEffortProvenance.acknowledged;
  } else if (effortState == 'antigravity_default') {
    effortProvenance = ThreadEffortProvenance.workerDefault;
  } else if (effortState == 'default') {
    effortProvenance = ThreadEffortProvenance.configured;
  } else {
    effortProvenance = ThreadEffortProvenance.unknown;
  }

  return ThreadWorkerIdentity(
    agentName: agentName,
    agentVersion: runtime.agentVersion,
    model: value ?? requested,
    modelProvenance: modelProvenance,
    requestedModel: requested != null && requested != value ? requested : null,
    effort: effortProvenance == ThreadEffortProvenance.unavailable
        ? null
        : effortValue ?? effortRequested,
    effortProvenance: effortProvenance,
    requestedEffort: effortRequested != null && effortRequested != effortValue
        ? effortRequested
        : null,
  );
}
