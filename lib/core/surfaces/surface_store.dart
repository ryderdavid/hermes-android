import 'dart:async';

import 'package:flutter/foundation.dart';

import '../services/ws_client.dart' show JsonRpcError;
import 'canvas/canvas_store_ops.dart';
import 'surface_wire.dart';

/// Reads one surface with its payload (`ui.surface.get`).
typedef SurfaceFetcher = Future<SurfaceEnvelope> Function(String surfaceId);

/// Why the last read of a surface failed.
enum SurfaceLoadFailure {
  /// The gateway has no such surface in this session.
  unknownSurface,

  /// The read did not complete (offline, timeout, another error). A reseed
  /// tries again.
  unavailable,
}

/// What the chat knows about one surface.
class SurfaceEntry {
  SurfaceEntry._(this.surfaceId);

  final String surfaceId;

  /// The newest envelope applied, or `null` while only a history row is
  /// known.
  SurfaceEnvelope? get envelope => _envelope;
  SurfaceEnvelope? _envelope;

  /// The history row annotation, when the surface was seen in the stored
  /// transcript.
  SurfaceRowAnnotation? get row => _row;
  SurfaceRowAnnotation? _row;

  /// A read is in flight.
  bool get loading => _loading;
  bool _loading = false;

  SurfaceLoadFailure? get failure => _failure;
  SurfaceLoadFailure? _failure;

  bool _refetch = false;

  /// Why the surface is in its `error` status, when a status event said:
  /// `timeout` or `interrupted` for a form that ended with no answer.
  String? get statusReason => _statusReason;
  String? _statusReason;

  int? get revision => _envelope?.revision ?? _row?.revision;
  String get title => _envelope?.title ?? _row?.title ?? '';
  String get fallbackText =>
      _envelope?.fallbackText ?? _row?.fallbackText ?? '';
  String get renderer => _envelope?.renderer ?? _row?.renderer ?? '';

  SurfaceStatus get status {
    final envelope = _envelope;
    if (envelope != null) return envelope.status;
    return _row?.status ?? SurfaceStatus.unknown;
  }

  /// The payload is held and can be drawn.
  bool get hasPayload => _envelope?.hasPayload ?? false;
}

/// One line of the surface log: ids and reasons only, never payloads, form
/// values or fallback text.
class SurfaceDiagnostic {
  const SurfaceDiagnostic(this.event, {this.surfaceId, this.reason});

  final String event;
  final String? surfaceId;
  final String? reason;

  @override
  String toString() =>
      '$event${surfaceId == null ? '' : ' $surfaceId'}'
      '${reason == null ? '' : ' ($reason)'}';
}

/// The surfaces of one chat, kept current by the client rule of the wire
/// contract (section 3):
///
/// - a snapshot with a higher revision replaces the copy held;
/// - a patch applies only on top of its `base_revision`, a status or removed
///   event only on top of `revision - 1`;
/// - an event at or below the revision held is a duplicate and changes
///   nothing;
/// - anything else (a gap, an unknown `ui.surface.*` type, an event for a
///   surface not held, a reconnect, a new replay epoch) is repaired by
///   reading the surface again with [SurfaceFetcher].
///
/// It notifies when any entry changes.
class SurfaceStore extends ChangeNotifier {
  // ignore: prefer_initializing_formals
  SurfaceStore({SurfaceFetcher? fetch}) : _fetch = fetch;

  final SurfaceFetcher? _fetch;
  final Map<String, SurfaceEntry> _entries = {};
  final List<SurfaceDiagnostic> _diagnostics = [];
  bool _disposed = false;

  static const _maxDiagnostics = 100;

  /// Surface ids in the order they were first seen.
  Iterable<String> get surfaceIds => _entries.keys;

  SurfaceEntry? entry(String surfaceId) => _entries[surfaceId];

  SurfaceEnvelope? envelope(String surfaceId) => _entries[surfaceId]?._envelope;

  /// The most recent log lines, oldest first.
  List<SurfaceDiagnostic> get diagnostics => List.unmodifiable(_diagnostics);

  /// Adds a log line. Callers pass ids and reason codes only.
  void log(String event, {String? surfaceId, String? reason}) =>
      _log(event, surfaceId: surfaceId, reason: reason);

  void _log(String event, {String? surfaceId, String? reason}) {
    _diagnostics.add(
      SurfaceDiagnostic(event, surfaceId: surfaceId, reason: reason),
    );
    if (_diagnostics.length > _maxDiagnostics) _diagnostics.removeAt(0);
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  SurfaceEntry _entryFor(String surfaceId) =>
      _entries.putIfAbsent(surfaceId, () => SurfaceEntry._(surfaceId));

  /// Applies one async event. Returns false when [type] is not a
  /// `ui.surface.*` event, so the caller can pass it on.
  bool applyEvent(String type, Map<String, dynamic> data) {
    final event = SurfaceEvent.parse(type, data);
    if (event == null) return false;
    switch (event) {
      case SurfaceSnapshotEvent(:final surface):
        _applySnapshot(surface);
      case SurfacePatchEvent():
        _applyPatch(event);
      case SurfaceStatusEvent():
        _applyStatus(event);
      case SurfaceRemovedEvent():
        _applyRemoved(event);
      case SurfaceUnknownEvent(:final surfaceId):
        _log('unknown_event', surfaceId: surfaceId, reason: event.type);
        if (surfaceId != null) {
          repair(surfaceId);
        } else {
          reseed(reason: 'unknown_event');
        }
    }
    return true;
  }

  void _applySnapshot(SurfaceEnvelope surface) {
    final entry = _entryFor(surface.surfaceId);
    final held = entry._envelope;
    final replaces =
        held == null ||
        surface.revision > held.revision ||
        // The same revision with the payload a placeholder lacks.
        (surface.revision == held.revision &&
            !held.hasPayload &&
            surface.hasPayload);
    if (!replaces) {
      _log('duplicate', surfaceId: surface.surfaceId, reason: 'snapshot');
      return;
    }
    entry
      .._envelope = surface
      .._statusReason = null
      .._failure = null;
    _notify();
  }

  void _applyPatch(SurfacePatchEvent patch) {
    final entry = _entries[patch.surfaceId];
    final held = entry?._envelope;
    if (entry == null || held == null) {
      _log('gap', surfaceId: patch.surfaceId, reason: 'patch_without_base');
      repair(patch.surfaceId);
      return;
    }
    if (patch.revision <= held.revision) {
      _log('duplicate', surfaceId: patch.surfaceId, reason: 'patch');
      return;
    }
    // canvas: begin — a canvas patch applies operations to the document.
    if (patch.ops != null) {
      final next = patch.baseRevision == held.revision
          ? canvasEnvelopeAfterPatch(held, patch)
          : null;
      if (next == null) {
        _log('gap', surfaceId: patch.surfaceId, reason: 'canvas_patch');
        repair(patch.surfaceId);
        return;
      }
      entry._envelope = next;
      _notify();
      return;
    }
    // canvas: end
    final messages = held.a2uiMessages;
    if (patch.baseRevision != held.revision ||
        patch.revision <= patch.baseRevision ||
        messages == null) {
      _log('gap', surfaceId: patch.surfaceId, reason: 'patch');
      repair(patch.surfaceId);
      return;
    }
    entry._envelope = held.copyWith(
      revision: patch.revision,
      status: patch.status,
      actions: patch.actions,
      // The stored list stays the complete list that rebuilds the surface.
      payload: {
        ...?held.payload,
        'messages': [...messages, ...patch.messages],
      },
    );
    _notify();
  }

  void _applyStatus(SurfaceStatusEvent event) {
    final entry = _entries[event.surfaceId];
    final held = entry?._envelope;
    if (entry == null || held == null) {
      _log('gap', surfaceId: event.surfaceId, reason: 'status_without_base');
      repair(event.surfaceId);
      return;
    }
    if (event.revision <= held.revision) {
      _log('duplicate', surfaceId: event.surfaceId, reason: 'status');
      return;
    }
    if (event.revision - 1 != held.revision) {
      _log('gap', surfaceId: event.surfaceId, reason: 'status');
      repair(event.surfaceId);
      return;
    }
    final answer = event.answer;
    entry
      .._envelope = held.copyWith(
        revision: event.revision,
        status: event.status,
        // The answer is the only thing an `answered` event adds.
        payload: answer == null || held.payload == null
            ? null
            : {...held.payload!, 'answer': answer},
      )
      .._statusReason = event.reason;
    _notify();
  }

  void _applyRemoved(SurfaceRemovedEvent event) {
    final entry = _entries[event.surfaceId];
    final held = entry?._envelope;
    if (entry == null || held == null) {
      // Nothing to mark. The read returns the removed surface, or says it is
      // unknown; either way the row's fallback text stays.
      _log('gap', surfaceId: event.surfaceId, reason: 'removed_without_base');
      repair(event.surfaceId);
      return;
    }
    if (event.revision <= held.revision) {
      _log('duplicate', surfaceId: event.surfaceId, reason: 'removed');
      return;
    }
    if (event.revision - 1 != held.revision) {
      _log('gap', surfaceId: event.surfaceId, reason: 'removed');
      repair(event.surfaceId);
      return;
    }
    // The title and fallback text stay, marked as removed.
    entry._envelope = held.copyWith(
      revision: event.revision,
      status: SurfaceStatus.removed,
      actions: const [],
    );
    _notify();
  }

  /// A `ui_surface` history row was seen. The title and fallback are shown
  /// from it at once; the payload is read when it is not held, or when the
  /// row names a newer revision than the one held.
  void seedFromRow(SurfaceRowAnnotation row) {
    final entry = _entryFor(row.surfaceId);
    final hadRow = entry._row;
    entry._row = row;
    final held = entry._envelope;
    final rowRevision = row.revision;
    final stale =
        held == null ||
        !held.hasPayload ||
        (rowRevision != null && rowRevision > held.revision);
    if (stale && !entry._loading && entry._failure == null) {
      repair(row.surfaceId);
    } else if (stale &&
        entry._failure != null &&
        hadRow != null &&
        hadRow.revision != rowRevision) {
      // The row moved on since the failed read: worth one more try.
      repair(row.surfaceId);
    }
  }

  /// Reads [surfaceId] again and replaces the copy held. One read per
  /// surface runs at a time; a request made meanwhile runs once after it.
  Future<void> repair(String surfaceId) async {
    final fetch = _fetch;
    final entry = _entryFor(surfaceId);
    if (fetch == null) return;
    if (entry._loading) {
      entry._refetch = true;
      return;
    }
    entry
      .._loading = true
      .._failure = null;
    _notify();
    try {
      do {
        entry._refetch = false;
        final surface = await fetch(surfaceId);
        if (_disposed) return;
        if (surface.surfaceId != surfaceId) {
          throw StateError('read returned another surface');
        }
        // A read does not say why a form closed: what an event told stays
        // while the surface is still in that state.
        if (surface.status != entry._envelope?.status) {
          entry._statusReason = null;
        }
        entry
          .._envelope = surface
          .._failure = null;
        _log('repaired', surfaceId: surfaceId);
      } while (entry._refetch);
    } catch (error) {
      if (_disposed) return;
      final unknown =
          error is JsonRpcError &&
          SurfaceRefusal.fromErrorData(error.data).reason ==
              SurfaceRefusalReason.unknownSurface;
      entry._failure = unknown
          ? SurfaceLoadFailure.unknownSurface
          : SurfaceLoadFailure.unavailable;
      _log(
        'read_failed',
        surfaceId: surfaceId,
        reason: unknown ? 'unknown_surface' : 'unavailable',
      );
    } finally {
      entry
        .._loading = false
        .._refetch = false;
      _notify();
    }
  }

  /// Reads every known surface again: after a reconnect, or when the gateway
  /// announces a new replay epoch (its event ring was lost).
  void reseed({String reason = 'reconnect'}) {
    if (_entries.isEmpty) return;
    _log('reseed', reason: reason);
    for (final surfaceId in _entries.keys.toList()) {
      unawaited(repair(surfaceId));
    }
  }

  String? _replayEpoch;

  /// Records the gateway's replay epoch. A change after the first one seen
  /// reseeds every surface.
  void noteReplayEpoch(Object? epoch) {
    if (epoch == null) return;
    final value = epoch.toString();
    final previous = _replayEpoch;
    _replayEpoch = value;
    if (previous != null && previous != value) reseed(reason: 'replay_epoch');
  }

  // canvas: begin
  /// Replaces the facts of the cards [facts] names on a canvas surface
  /// (`ui.canvas.facts`, or all of them after `ui.canvas.watch`). Facts are
  /// not part of the document: the revision does not change.
  void applyCanvasFacts(
    String surfaceId,
    Map<String, dynamic> facts, {
    bool replaceAll = false,
  }) {
    final entry = _entries[surfaceId];
    final held = entry?._envelope;
    if (entry == null || held == null || !held.hasPayload) return;
    final next = canvasEnvelopeWithFacts(held, facts, replaceAll: replaceAll);
    if (next == null) return;
    entry._envelope = next;
    _notify();
  }
  // canvas: end

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
