import 'package:flutter/foundation.dart';

import '../models/context_window.dart';
import '../models/gateway_activity.dart';
import 'ws_client.dart';

/// The latest remaining-context sample of each chat, keyed by mobile session
/// id, fed only from the gateway's authenticated session scope.
///
/// Samples come from three places on the wire (all the nested `usage` view,
/// see [ContextWindowSample.fromUsage]): the `info.usage` a session.resume or
/// session.create returns ([bind]), and `session.usage` / `message.complete`
/// / `turn.end` frames on the bound socket ([observe]).
///
/// A sample never outlives what it measured:
/// * a frame is taken only from the socket the chat is bound on and only
///   for the runtime session that binding names, so another chat's or an
///   old socket's frame cannot land here;
/// * a rebind replaces the sample with whatever the new snapshot reports,
///   including nothing; a lost socket clears it;
/// * a compaction start clears it: the pre-compaction figure is no longer
///   true, and nothing claims room was freed until a new frame says so;
/// * a model change clears it, and until a frame names the new model, a
///   frame naming another model is ignored;
/// * a `usage` object without valid context figures clears it rather than
///   leaving an older figure up.
class ContextWindowTracker {
  final Map<String, ValueNotifier<ContextWindowSample?>> _samples = {};
  final Map<String, _Binding> _bindings = {};
  final Map<String, String> _expectedModels = {};

  /// Event types whose payload `usage` is the status-bar view.
  static const usageEventTypes = {
    'session.usage',
    'message.complete',
    'turn.end',
    'session.info',
  };

  /// The chat's current sample; null while none is valid.
  ValueListenable<ContextWindowSample?> watch(String mobileSessionId) =>
      _notifier(mobileSessionId);

  ContextWindowSample? sampleFor(String mobileSessionId) =>
      _samples[mobileSessionId]?.value;

  /// [mobileSessionId] is now bound to [runtimeSessionId] on [connection];
  /// [info] is the session.info object the bind returned, if any.
  void bind(
    String mobileSessionId, {
    required String runtimeSessionId,
    required Object connection,
    Map<String, dynamic>? info,
  }) {
    _bindings[mobileSessionId] = _Binding(runtimeSessionId, connection);
    _offer(mobileSessionId, ContextWindowSample.fromUsage(info?['usage']));
  }

  /// One gateway frame from [connection]; ignored unless it belongs to a
  /// chat bound to that exact socket and runtime session.
  void observe(Object connection, StreamEvent event) {
    final runtimeSessionId =
        event.sessionId ?? event.data['session_id']?.toString();
    if (runtimeSessionId == null || runtimeSessionId.isEmpty) return;
    String? mobileSessionId;
    _Binding? binding;
    for (final entry in _bindings.entries) {
      if (entry.value.runtimeSessionId == runtimeSessionId &&
          identical(entry.value.connection, connection)) {
        mobileSessionId = entry.key;
        binding = entry.value;
        break;
      }
    }
    if (mobileSessionId == null || binding == null) return;
    final seq = event.seq;
    if (seq != null) {
      // A replayed or reordered frame older than one already read.
      if (seq <= binding.lastSeq) return;
      binding.lastSeq = seq;
    }
    if (GatewayTurnStatus.compactionPhase(event.type, event.data) == true) {
      _set(mobileSessionId, null);
      return;
    }
    if (!usageEventTypes.contains(event.type)) return;
    if (!event.data.containsKey('usage')) return;
    _offer(mobileSessionId, ContextWindowSample.fromUsage(event.data['usage']));
  }

  /// [connection] closed: its bindings and samples are no longer current.
  void connectionLost(Object connection) {
    final lost = [
      for (final entry in _bindings.entries)
        if (identical(entry.value.connection, connection)) entry.key,
    ];
    for (final mobileSessionId in lost) {
      _bindings.remove(mobileSessionId);
      _set(mobileSessionId, null);
    }
  }

  /// The chat now runs [model]. A sample measured for another model is
  /// dropped, and frames naming another model are ignored until one names
  /// [model].
  void modelChanged(String mobileSessionId, String model) {
    final clean = model.trim();
    if (clean.isEmpty) return;
    final current = _samples[mobileSessionId]?.value;
    if (current != null && sameModel(current.model, clean)) return;
    _expectedModels[mobileSessionId] = clean;
    _set(mobileSessionId, null);
  }

  void forget(String mobileSessionId) {
    _bindings.remove(mobileSessionId);
    _expectedModels.remove(mobileSessionId);
    _set(mobileSessionId, null);
  }

  void clear() {
    _bindings.clear();
    _expectedModels.clear();
    for (final notifier in _samples.values) {
      notifier.value = null;
    }
  }

  /// Whether two model ids name the same model, allowing a provider prefix
  /// (`anthropic/claude-x` and `claude-x`).
  static bool sameModel(String a, String b) {
    final left = a.trim().toLowerCase();
    final right = b.trim().toLowerCase();
    if (left.isEmpty || right.isEmpty) return false;
    return left == right ||
        left.endsWith('/$right') ||
        right.endsWith('/$left');
  }

  void _offer(String mobileSessionId, ContextWindowSample? sample) {
    final expected = _expectedModels[mobileSessionId];
    if (sample != null && expected != null && sample.model.isNotEmpty) {
      if (!sameModel(sample.model, expected)) return;
      _expectedModels.remove(mobileSessionId);
    }
    _set(mobileSessionId, sample);
  }

  void _set(String mobileSessionId, ContextWindowSample? sample) {
    final notifier = _samples[mobileSessionId];
    if (notifier == null && sample == null) return;
    _notifier(mobileSessionId).value = sample;
  }

  ValueNotifier<ContextWindowSample?> _notifier(String mobileSessionId) =>
      _samples.putIfAbsent(mobileSessionId, () => ValueNotifier(null));
}

class _Binding {
  _Binding(this.runtimeSessionId, this.connection);

  final String runtimeSessionId;
  final Object connection;
  int lastSeq = 0;
}
