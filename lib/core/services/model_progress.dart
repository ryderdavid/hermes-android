/// Local model progress (hmy-zl8d).
///
/// A gateway that runs a local model reports, in the turn's event stream,
/// how far it is with loading the model (cold start only, about four
/// reports a second) and reading the prompt before the first token (only 0
/// when the request goes out and 1 at the first token: LM Studio cannot
/// report more on routes that keep tool calls):
///
/// ```json
/// {"type": "model.progress",
///  "payload": {"session_id": "…", "phase": "load" | "read",
///              "progress": 0..1, "model": "Gemma 4 26B"}}
/// ```
///
/// and `message.complete` may carry
/// `"timings": {"load_seconds", "read_seconds", "tokens_per_second",
/// "cold_start"}`. Other providers send neither, and nothing is shown.
library;

import 'package:flutter/foundation.dart';

import 'ws_client.dart';

/// What the model is doing before the reply's first token.
enum ModelProgressPhase {
  /// Loading the model into memory (a cold start).
  load,

  /// Reading the prompt and the chat history.
  read,
}

/// One `model.progress` report.
@immutable
class ModelProgress {
  const ModelProgress({
    required this.phase,
    required this.progress,
    this.model,
    this.sessionId,
  });

  final ModelProgressPhase phase;

  /// 0 to 1.
  final double progress;

  /// The model's display name, when sent.
  final String? model;

  /// The payload's `session_id`, when sent.
  final String? sessionId;

  /// Whole percent, 0 to 100.
  int get percent => (progress * 100).round().clamp(0, 100);

  /// True when [percent] means something. Loading always reports real steps.
  /// Reading does once the gateway sends a value above 0 (LM Studio's live
  /// log, hermes-agent-0ee.8); a read at exactly 0 has none yet, and older
  /// gateways send only 0 and then 1.
  bool get hasPercent => phase == ModelProgressPhase.load || progress > 0;

  /// Parses a `model.progress` payload; null when it is not one.
  static ModelProgress? fromPayload(Map<String, dynamic> data) {
    final phase = switch (data['phase']) {
      'load' => ModelProgressPhase.load,
      'read' => ModelProgressPhase.read,
      _ => null,
    };
    final raw = data['progress'];
    if (phase == null || raw is! num || !raw.isFinite) return null;
    final model = data['model'];
    final session = data['session_id'];
    return ModelProgress(
      phase: phase,
      progress: raw.toDouble().clamp(0.0, 1.0),
      model: model is String && model.trim().isNotEmpty ? model.trim() : null,
      sessionId: session is String && session.isNotEmpty ? session : null,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is ModelProgress &&
      other.phase == phase &&
      other.progress == progress &&
      other.model == model &&
      other.sessionId == sessionId;

  @override
  int get hashCode => Object.hash(phase, progress, model, sessionId);
}

/// How long a reply took, from `message.complete`'s `timings`.
@immutable
class ModelTurnTimings {
  const ModelTurnTimings({
    this.loadSeconds,
    this.readSeconds,
    this.tokensPerSecond,
    this.coldStart = false,
    this.model,
  });

  final double? loadSeconds;
  final double? readSeconds;
  final double? tokensPerSecond;
  final bool coldStart;

  /// The model's display name from the turn's progress reports, if any.
  final String? model;

  /// Parses `message.complete`'s payload; null when it has no timings or
  /// nothing in them to show.
  static ModelTurnTimings? fromComplete(
    Map<String, dynamic> data, {
    String? model,
  }) {
    final raw = data['timings'];
    if (raw is! Map) return null;
    double? seconds(Object? value) =>
        value is num && value.isFinite && value >= 0 ? value.toDouble() : null;
    final timings = ModelTurnTimings(
      loadSeconds: seconds(raw['load_seconds']),
      readSeconds: seconds(raw['read_seconds']),
      tokensPerSecond: seconds(raw['tokens_per_second']),
      coldStart: raw['cold_start'] == true,
      model: model,
    );
    return timings.isEmpty ? null : timings;
  }

  bool get isEmpty =>
      loadSeconds == null && readSeconds == null && tokensPerSecond == null;
}

/// The latest `model.progress` per chat, for the chat list's ring.
///
/// Fed by every socket's events and by open chats. A report stays until
/// the reply starts (its first text, a tool, or the turn's end).
class ModelProgressRegistry extends ChangeNotifier {
  ModelProgressRegistry({DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final DateTime Function() _now;
  final Map<String, _Entry> _bySession = {};

  /// A report older than this is stale (a gateway that stopped reporting).
  static const Duration staleAfter = Duration(minutes: 5);

  /// The current report for [sessionId], if any.
  ModelProgress? of(String sessionId) {
    final entry = _bySession[sessionId];
    if (entry == null) return null;
    if (_now().difference(entry.at) > staleAfter) return null;
    return entry.progress;
  }

  /// Records [progress] under every one of [sessionIds].
  void record(Iterable<String?> sessionIds, ModelProgress progress) {
    final keys = {
      for (final id in [...sessionIds, progress.sessionId])
        if (id != null && id.isNotEmpty) id,
    };
    if (keys.isEmpty) return;
    // A chat known by more than one id shares one entry.
    for (final key in keys.toList()) {
      keys.addAll(_bySession[key]?.keys ?? const {});
    }
    final entry = _Entry(progress, _now(), keys);
    for (final key in keys) {
      _bySession[key] = entry;
    }
    notifyListeners();
  }

  /// The reply for the chat known by any of [sessionIds] started or ended.
  void clear(Iterable<String?> sessionIds) {
    var changed = false;
    for (final id in sessionIds) {
      if (id == null) continue;
      final entry = _bySession[id];
      if (entry == null) continue;
      for (final key in entry.keys) {
        _bySession.remove(key);
      }
      changed = true;
    }
    if (changed) notifyListeners();
  }

  /// Types after which the model is no longer loading or reading.
  static const _ends = {
    'message.complete',
    'message.interim',
    'turn.end',
    'turn.error',
    'error',
  };

  /// Follows one socket event.
  void noteEvent(StreamEvent event) {
    if (event.type == 'model.progress') {
      final progress = ModelProgress.fromPayload(event.data);
      if (progress != null) record([event.sessionId], progress);
      return;
    }
    if (_bySession.isEmpty) return;
    final text = event.data['text'];
    final started =
        (event.type == 'message.delta' && text is String && text.isNotEmpty) ||
        event.type.startsWith('tool.') ||
        _ends.contains(event.type);
    if (!started) return;
    final payloadSession = event.data['session_id'];
    clear([event.sessionId, if (payloadSession is String) payloadSession]);
  }

  @visibleForTesting
  void reset() {
    _bySession.clear();
    notifyListeners();
  }
}

class _Entry {
  _Entry(this.progress, this.at, this.keys);

  final ModelProgress progress;
  final DateTime at;
  final Set<String> keys;
}

/// The app's one registry.
final ModelProgressRegistry modelProgress = ModelProgressRegistry();
