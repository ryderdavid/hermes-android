/// One model run a thread made through a model CLI: the model it asked for
/// and, from the CLI's own record, the model that actually answered
/// (`model_runs` on the gateway's thread rows, events and transcript).
library;

import 'package:flutter/foundation.dart';

/// How the served model compares with the requested one.
enum ModelRunMatch {
  /// The CLI's record names the requested model.
  same,

  /// The CLI's record names another model, or another thinking level.
  different,

  /// The CLI kept no record. Never assumed to be the requested model.
  notReported,
}

@immutable
class ModelRun {
  const ModelRun({
    required this.runId,
    required this.cli,
    required this.requested,
    this.served,
    this.servedLabel,
    this.source,
    this.mismatch,
    this.ok,
    this.startedAt,
    this.durationSeconds,
    this.warnings = const [],
  });

  final String runId;

  /// `claude`, `codex`, `agy acp`, ...
  final String cli;

  /// The model ID that was asked for.
  final String requested;

  /// The model IDs the CLI recorded as answering, or null when it kept no
  /// record.
  final List<String>? served;

  /// The CLI's display name for the served model (agy's carries the
  /// thinking level, e.g. "Gemini 4 Hydrogen (Low)").
  final String? servedLabel;

  /// Where [served] came from: `model_usage` (Claude), `api_response`
  /// (Codex) or `conversation_db` (agy).
  final String? source;

  /// Whether the served model differs from [requested]. Null when [served]
  /// is null.
  final bool? mismatch;

  /// Whether the run or turn completed.
  final bool? ok;
  final DateTime? startedAt;
  final double? durationSeconds;

  /// What the CLI's record or log said beside the answer: a model switched
  /// mid-session, capacity retries, ...
  final List<String> warnings;

  ModelRunMatch get match {
    final served = this.served;
    if (served == null || served.isEmpty) return ModelRunMatch.notReported;
    return mismatch == true ? ModelRunMatch.different : ModelRunMatch.same;
  }

  /// The served model as the row names it: the CLI's label, else its IDs.
  /// Null when not reported.
  String? get servedName {
    final served = this.served;
    if (served == null || served.isEmpty) return null;
    return servedLabel ?? served.join(', ');
  }

  Duration? get duration {
    final seconds = durationSeconds;
    if (seconds == null || seconds < 0) return null;
    return Duration(milliseconds: (seconds * 1000).round());
  }

  /// [current] plus [incoming], one entry per [runId], oldest first. A newer
  /// report of a run replaces the older one in place; at most [max] kept.
  static List<ModelRun> merge(
    List<ModelRun> current,
    List<ModelRun>? incoming, {
    int max = 32,
  }) {
    if (incoming == null || incoming.isEmpty) return current;
    final byId = <String, ModelRun>{for (final run in current) run.runId: run};
    for (final run in incoming) {
      byId[run.runId] = run;
    }
    final merged = byId.values.toList();
    return merged.length <= max ? merged : merged.sublist(merged.length - max);
  }

  @override
  bool operator ==(Object other) =>
      other is ModelRun &&
      other.runId == runId &&
      other.cli == cli &&
      other.requested == requested &&
      listEquals(other.served, served) &&
      other.servedLabel == servedLabel &&
      other.source == source &&
      other.mismatch == mismatch &&
      other.ok == ok &&
      other.startedAt == startedAt &&
      other.durationSeconds == durationSeconds &&
      listEquals(other.warnings, warnings);

  @override
  int get hashCode => Object.hash(
    runId,
    cli,
    requested,
    served == null ? null : Object.hashAll(served!),
    servedLabel,
    source,
    mismatch,
    ok,
    startedAt,
    durationSeconds,
    Object.hashAll(warnings),
  );
}
