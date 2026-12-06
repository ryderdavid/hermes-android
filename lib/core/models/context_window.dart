import 'package:flutter/foundation.dart';

/// How much of the model's context window one conversation still has free,
/// read from the gateway's status-bar `usage` view.
///
/// The gateway (`gateway/session_usage.py::tui_usage`) adds `context_used`,
/// `context_max` and `context_estimated` to a nested `usage` object only when
/// the session's agent has measured its last prompt against a sized window:
/// on `session.usage` frames, on `message.complete.usage`, and on the
/// `info.usage` of a resume when the agent has called the model since the
/// gateway started. Otherwise the figures are omitted, never zero-filled, so
/// a missing figure means "not reported" and is never shown as 0% or 100%.
///
/// Only the window occupancy is read. Cumulative token counters, cost,
/// quotas and the visible transcript say nothing about the window and are
/// never used to estimate it.
@immutable
class ContextWindowSample {
  const ContextWindowSample({
    required this.used,
    required this.max,
    this.estimated = false,
    this.model = '',
  }) : assert(max > 0),
       assert(used >= 0 && used <= max);

  /// Tokens the last prompt occupied in the window.
  final int used;

  /// The model's window size in tokens.
  final int max;

  /// The gateway estimated [used] instead of reading provider usage.
  final bool estimated;

  /// The model the gateway measured against, when it said.
  final String model;

  /// Remaining at or below this share shows the low cue. A presentation
  /// cue for "little room left in this window" only: it is not the
  /// gateway's compaction trigger, which the client does not know.
  static const double lowRemainingFraction = 0.15;

  /// Share of the window still free, 0..1.
  double get remainingFraction => (max - used) / max;

  /// Whole percent still free. Only an empty or a full window reads 100 or
  /// 0; anything between rounds into 1..99 so rounding never claims either.
  int get approxPercentLeft {
    if (used == 0) return 100;
    if (used >= max) return 0;
    return (remainingFraction * 100).round().clamp(1, 99);
  }

  bool get isLow => remainingFraction <= lowRemainingFraction;

  /// Reads the context figures of a gateway `usage` object.
  ///
  /// Returns null when [usage] is not a map, when either figure is absent,
  /// or when the figures are not a usable pair (non-integral, negative, a
  /// zero window, or more used than the window holds). Callers treat null as
  /// "not reported" rather than falling back to an older sample.
  static ContextWindowSample? fromUsage(Object? usage) {
    if (usage is! Map) return null;
    final used = _count(usage['context_used']);
    final max = _count(usage['context_max']);
    if (used == null || max == null || max <= 0 || used > max) return null;
    final model = usage['model'];
    return ContextWindowSample(
      used: used,
      max: max,
      estimated: usage['context_estimated'] == true,
      model: model is String ? model.trim() : '',
    );
  }

  static int? _count(Object? value) {
    if (value is int) return value >= 0 ? value : null;
    if (value is double &&
        value.isFinite &&
        value >= 0 &&
        value == value.roundToDouble() &&
        value <= 1e12) {
      return value.toInt();
    }
    return null;
  }

  @override
  bool operator ==(Object other) =>
      other is ContextWindowSample &&
      other.used == used &&
      other.max == max &&
      other.estimated == estimated &&
      other.model == model;

  @override
  int get hashCode => Object.hash(used, max, estimated, model);

  @override
  String toString() => 'ContextWindowSample($used/$max, $model)';
}

/// What the composer ring and the model sheet's Context row show.
enum ContextWindowStatus { available, low, compacting, unavailable }

/// The ring's view of one chat: the latest valid sample, if any, and whether
/// the conversation is being summarized right now.
@immutable
class ContextWindowView {
  const ContextWindowView({this.sample, this.compacting = false});

  static const unavailable = ContextWindowView();

  final ContextWindowSample? sample;
  final bool compacting;

  ContextWindowStatus get status {
    if (compacting) return ContextWindowStatus.compacting;
    final current = sample;
    if (current == null) return ContextWindowStatus.unavailable;
    return current.isLow
        ? ContextWindowStatus.low
        : ContextWindowStatus.available;
  }

  @override
  bool operator ==(Object other) =>
      other is ContextWindowView &&
      other.sample == sample &&
      other.compacting == compacting;

  @override
  int get hashCode => Object.hash(sample, compacting);
}
