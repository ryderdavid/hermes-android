import 'dart:async';
import 'dart:collection';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../services/ws_client.dart' show JsonRpcError;
import 'canvas/canvas_store_ops.dart';
import 'canvas/canvas_wire.dart' show CanvasRenderer;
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

  /// The payload is larger than this app accepts. It is not held and not
  /// drawn; the fallback text is shown.
  tooLarge,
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

  /// Cards on screen (or a workspace) showing this surface.
  int _retained = 0;

  /// When the surface was last shown or changed, as a store-wide counter.
  int _used = 0;

  /// The payload was let go to save memory, or a reseed left it unread: it
  /// is read again when the surface is next shown.
  bool _needsRead = false;

  /// Bytes of the payload held, as compact JSON. For an A2UI surface that
  /// has taken patches, the sum of what was added.
  int _payloadBytes = 0;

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

  // surface-streaming: begin
  /// A committed revision is known: an envelope, or a history row.
  bool get hasCommitted => _envelope != null || _row != null;

  /// The pending revision is streaming: parts are drawn provisionally, or
  /// (after a gap in its parts) the card waits for the commit.
  bool get streaming => _stream != null;

  /// The pending revision being streamed, while [streaming].
  int? get pendingRevision => _stream?.revision;

  /// The parts so far include an input, a button or an action.
  bool get streamHasControls => _stream?.hasControls ?? false;

  /// The provisional view of the pending revision: the streamed parts so
  /// far as an envelope with status `streaming`. `null` when nothing is
  /// streaming, nothing drawable has arrived, or a part was missed. Never
  /// the committed copy: [envelope] stays what was committed.
  SurfaceEnvelope? get provisional => _stream?.view;

  /// The provisional view that was just withdrawn, while it fades out.
  SurfaceEnvelope? get withdrawing => _withdrawing;

  /// A card that never committed could not be finished (`invalid` or
  /// `error`): its place says so, and the model's own text follows.
  bool get streamFailed => _streamFailed;

  _SurfaceStream? _stream;
  SurfaceEnvelope? _withdrawing;
  String? _withdrawReason;
  bool _streamFailed = false;
  // surface-streaming: end
}

/// The provisional parts of one pending revision (surface-streaming SS3):
/// kept beside the committed revision, never mixed into it.
class _SurfaceStream {
  _SurfaceStream(this.revision);

  final int revision;

  /// The `seq` the next part must carry.
  int nextSeq = 0;

  /// A part was missed or the parts grew past the limits: nothing more of
  /// this revision is drawn, and the commit (or abort) is waited for.
  bool broken = false;
  final List<Map<String, dynamic>> messages = [];
  int bytes = 0;
  SurfaceSizeHint? sizeHint;

  /// Whether a part names an input, a button or an action: the card says
  /// its controls work once it is finished.
  bool hasControls = false;
  SurfaceEnvelope? view;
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
  SurfaceStore({
    SurfaceFetcher? fetch,
    this.maxPayloadBytes = SurfaceClientCapabilities.maxPayloadBytes,
    this.maxHeldPayloads = 24,
    this.maxEntries = 400,
    this.maxPatchMessages = 500,
    // ignore: prefer_initializing_formals
  }) : _fetch = fetch;

  /// The largest payload kept, in bytes of compact UTF-8 JSON: what the app
  /// advertised. A canvas may be twice that, because its facts are sent on
  /// top of a document that has this limit itself (contract C11, item 19).
  final int maxPayloadBytes;

  /// Payloads kept for surfaces that are not on screen. Past this the least
  /// recently shown one is let go, and read again when it is shown.
  final int maxHeldPayloads;

  /// Surfaces remembered per chat at all. The gateway keeps 200.
  final int maxEntries;

  /// A2UI messages a surface may grow to through patches before it is read
  /// again whole.
  final int maxPatchMessages;

  /// Reads a reseed runs at once.
  static const reseedBatch = 3;

  /// Surfaces not on screen a reseed reads straight away. The rest are read
  /// when they are shown.
  static const reseedEager = 12;

  int _clock = 0;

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
    if (_disposed) return;
    if (_batchDepth > 0) {
      _batchChanged = true;
      return;
    }
    notifyListeners();
  }

  int _batchDepth = 0;
  bool _batchChanged = false;

  /// Runs [apply], and notifies listeners once at the end if anything in it
  /// changed, instead of once per change: events that arrived together are
  /// drawn together (transcript-placement-and-streaming P5).
  void batch(void Function() apply) {
    _batchDepth++;
    try {
      apply();
    } finally {
      _batchDepth--;
      if (_batchDepth == 0 && _batchChanged) {
        _batchChanged = false;
        _notify();
      }
    }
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
      case SurfaceStreamEvent():
        _applyStream(event);
      case SurfaceStreamAbortEvent():
        _applyStreamAbort(event);
      case SurfaceStreamIgnoredEvent(:final surfaceId):
        _log('stream_unreadable', surfaceId: surfaceId, reason: event.type);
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

  /// Takes [surface] as a snapshot would be taken: the result of a call
  /// that returns a whole envelope (`ui.canvas.create`).
  void applySnapshot(SurfaceEnvelope surface) => _applySnapshot(surface);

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
    // surface-streaming: the snapshot at the pending revision commits it
    // and replaces the provisional view (SS3).
    final committedStream = _endStreamAt(entry, surface.revision);
    if (!replaces) {
      _log('duplicate', surfaceId: surface.surfaceId, reason: 'snapshot');
      if (committedStream) _notify();
      return;
    }
    _hold(entry, surface);
    entry._statusReason = null;
    _notify();
  }

  // surface-streaming: begin
  /// Told when a surface that never committed was dropped with its
  /// streamed parts (a reconnect, a withdrawal): the chat forgets where it
  /// placed it.
  void Function(String surfaceId)? onStreamDropped;

  /// Ends the stream and any withdrawal of [entry] at or below [revision]:
  /// a committed snapshot now stands for it. Returns whether anything
  /// changed.
  bool _endStreamAt(SurfaceEntry entry, int revision) {
    var changed = false;
    final stream = entry._stream;
    if (stream != null && stream.revision <= revision) {
      entry._stream = null;
      changed = true;
    }
    if (entry._withdrawing != null || entry._streamFailed) {
      entry
        .._withdrawing = null
        .._withdrawReason = null
        .._streamFailed = false;
      changed = true;
    }
    return changed;
  }

  /// Applies one streamed part (surface-streaming SS3, SS5). A part of a
  /// revision at or below the committed one is late and dropped; a newer
  /// pending revision starts again from `seq` 0. A duplicate `seq` is
  /// dropped. A gap (a part missed, or the first parts missed after a
  /// reconnect) stops drawing that revision: the card waits for the commit.
  void _applyStream(SurfaceStreamEvent event) {
    final committed = _entries[event.surfaceId]?.revision ?? 0;
    if (event.revision <= committed) {
      _log('duplicate', surfaceId: event.surfaceId, reason: 'stream');
      return;
    }
    final entry = _entryFor(event.surfaceId);
    var stream = entry._stream;
    if (stream != null && event.revision < stream.revision) {
      _log('duplicate', surfaceId: event.surfaceId, reason: 'stream');
      return;
    }
    if (stream == null || event.revision > stream.revision) {
      stream = entry._stream = _SurfaceStream(event.revision);
      entry
        .._withdrawing = null
        .._withdrawReason = null
        .._streamFailed = false
        .._used = ++_clock;
      if (event.seq != 0) {
        _log('gap', surfaceId: event.surfaceId, reason: 'stream_start');
        stream.broken = true;
        _notify();
        return;
      }
    }
    if (stream.broken) return;
    if (event.seq < stream.nextSeq) {
      _log('duplicate', surfaceId: event.surfaceId, reason: 'stream');
      return;
    }
    if (event.seq > stream.nextSeq) {
      _log('gap', surfaceId: event.surfaceId, reason: 'stream');
      _breakStream(stream);
      _notify();
      return;
    }
    final added = payloadBytes({'messages': event.messages});
    if (added == null ||
        stream.bytes + added > maxPayloadBytes ||
        stream.messages.length + event.messages.length > maxPatchMessages ||
        payloadTooDeep(event.messages)) {
      _log('gap', surfaceId: event.surfaceId, reason: 'stream_over_limit');
      _breakStream(stream);
      _notify();
      return;
    }
    stream
      ..nextSeq = event.seq + 1
      ..bytes += added
      ..sizeHint = event.sizeHint ?? stream.sizeHint
      ..messages.addAll(event.messages)
      ..hasControls = stream.hasControls || event.messages.any(_namesControl);
    stream.view = stream.messages.isEmpty ? null : _provisionalView(entry);
    _notify();
  }

  static void _breakStream(_SurfaceStream stream) {
    stream
      ..broken = true
      ..messages.clear()
      ..view = null;
  }

  /// The streamed parts so far as an envelope: status `streaming`, the
  /// pending revision, the messages in the order they came. What the
  /// committed copy says of the surface (its title, its fallback) stands in
  /// until the commit brings the new one.
  SurfaceEnvelope _provisionalView(SurfaceEntry entry) {
    final stream = entry._stream!;
    final held = entry._envelope;
    String? catalogId;
    for (final message in stream.messages) {
      final create = message['createSurface'];
      if (create is Map && create['catalogId'] is String) {
        catalogId = create['catalogId'] as String;
        break;
      }
    }
    return SurfaceEnvelope(
      surfaceId: entry.surfaceId,
      name: held?.name ?? entry._row?.name ?? '',
      renderer: SurfaceRendererId.a2ui,
      rendererVersion: held?.renderer == SurfaceRendererId.a2ui
          ? held!.rendererVersion
          : SurfaceClientCapabilities.a2uiVersions.first,
      catalogId: catalogId ?? held?.catalogId,
      revision: stream.revision,
      title: entry.title,
      fallbackText: entry.fallbackText,
      status: SurfaceStatus.streaming,
      // The same message objects every time: a renderer that holds the
      // earlier ones applies only the new tail.
      payload: {'messages': UnmodifiableListView(List.of(stream.messages))},
      sizeHint: stream.sizeHint ?? held?.sizeHint,
    );
  }

  /// Component types that take input or send something.
  static const _controlComponents = {
    'Button',
    'TextField',
    'CheckBox',
    'Slider',
    'ChoicePicker',
    'DateTimeInput',
    'Toggle',
  };

  /// Whether [message] adds a component that takes input or carries an
  /// action.
  static bool _namesControl(Map<String, dynamic> message) {
    final body = message['updateComponents'];
    final components = body is Map ? body['components'] : null;
    if (components is! List) return false;
    for (final component in components) {
      if (component is! Map) continue;
      if (_controlComponents.contains(component['component']) ||
          component.containsKey('action')) {
        return true;
      }
    }
    return false;
  }

  /// Withdraws the pending revision's parts (surface-streaming SS4). The
  /// provisional view is kept as [SurfaceEntry.withdrawing] while it fades;
  /// [finishWithdraw] ends that.
  void _applyStreamAbort(SurfaceStreamAbortEvent event) {
    final entry = _entries[event.surfaceId];
    final stream = entry?._stream;
    if (entry == null || stream == null || stream.revision != event.revision) {
      _log('duplicate', surfaceId: event.surfaceId, reason: 'stream_abort');
      return;
    }
    _log('stream_withdrawn', surfaceId: event.surfaceId, reason: event.reason);
    entry
      .._stream = null
      .._withdrawing = stream.view
      .._withdrawReason = event.reason;
    if (stream.view == null) {
      // Nothing was drawn: nothing fades.
      finishWithdraw(event.surfaceId);
      return;
    }
    _notify();
  }

  /// The withdrawn view of [surfaceId] has faded out. A surface that has a
  /// committed revision shows it again. One that never committed shows that
  /// it could not be finished, after a failure, or is dropped.
  void finishWithdraw(String surfaceId) {
    final entry = _entries[surfaceId];
    if (entry == null || entry._stream != null) return;
    final reason = entry._withdrawReason;
    entry
      .._withdrawing = null
      .._withdrawReason = null;
    if (!entry.hasCommitted) {
      if (reason != null && SurfaceStreamAbortReason.isFailure(reason)) {
        entry._streamFailed = true;
      } else if (!entry._streamFailed) {
        _drop(entry);
      }
    }
    _notify();
  }

  void _drop(SurfaceEntry entry) {
    _entries.remove(entry.surfaceId);
    onStreamDropped?.call(entry.surfaceId);
  }

  /// Discards every provisional part: the connection was lost, and stream
  /// parts are not replayed (SS4). A surface that never committed is
  /// dropped; its snapshot, if it was sent meanwhile, is replayed or read.
  void discardStreams() {
    var changed = false;
    for (final entry in _entries.values.toList()) {
      if (entry._stream == null && entry._withdrawing == null) continue;
      changed = true;
      entry
        .._stream = null
        .._withdrawing = null
        .._withdrawReason = null;
      if (!entry.hasCommitted && !entry._streamFailed) _drop(entry);
      _log('stream_discarded', surfaceId: entry.surfaceId);
    }
    if (changed) _notify();
  }
  // surface-streaming: end

  /// The size of [payload] as the contract counts it, or `null` when it is
  /// not JSON.
  static int? payloadBytes(Map<String, dynamic>? payload) {
    if (payload == null) return 0;
    try {
      return utf8.encode(jsonEncode(payload)).length;
    } catch (_) {
      return null;
    }
  }

  /// Levels of JSON a payload may nest. Code further on walks a payload
  /// recursively; nothing deeper than this reaches it.
  static const maxPayloadDepth = 64;

  /// Whether [payload] nests deeper than [maxPayloadDepth]. Walked without
  /// recursion.
  static bool payloadTooDeep(Object? payload) {
    final stack = <(Object?, int)>[(payload, 1)];
    while (stack.isNotEmpty) {
      final (value, depth) = stack.removeLast();
      final Iterable<Object?> children;
      if (value is Map) {
        children = value.values;
      } else if (value is List) {
        children = value;
      } else {
        continue;
      }
      if (depth > maxPayloadDepth) return true;
      for (final child in children) {
        if (child is Map || child is List) stack.add((child, depth + 1));
      }
    }
    return false;
  }

  int _limitFor(SurfaceEnvelope surface) =>
      surface.renderer == CanvasRenderer.id
      ? maxPayloadBytes * 2
      : maxPayloadBytes;

  /// Makes [surface] the copy held by [entry], unless its payload is over
  /// the limit: then only what describes it is kept.
  void _hold(SurfaceEntry entry, SurfaceEnvelope surface, {int? bytes}) {
    final size = payloadTooDeep(surface.payload)
        ? null
        : bytes ?? payloadBytes(surface.payload);
    entry._used = ++_clock;
    if (size == null || size > _limitFor(surface)) {
      _log('too_large', surfaceId: surface.surfaceId);
      entry
        .._envelope = surface.withoutPayload()
        .._payloadBytes = 0
        .._needsRead = false
        .._failure = SurfaceLoadFailure.tooLarge;
      return;
    }
    entry
      .._envelope = surface
      .._payloadBytes = size
      .._needsRead = false
      .._failure = null;
    _trim();
  }

  /// Lets go of what is past the caps: payloads of surfaces not on screen,
  /// least recently shown first, then whole entries nothing shows.
  void _trim() {
    final idle = [
      for (final entry in _entries.values)
        if (entry._retained == 0 && !entry._loading) entry,
    ]..sort((a, b) => a._used.compareTo(b._used));
    var held = idle.where((entry) => entry.hasPayload).length;
    for (final entry in idle) {
      if (held <= maxHeldPayloads) break;
      if (!entry.hasPayload) continue;
      // A form that is waiting keeps what it needs to be answered.
      if (entry.status == SurfaceStatus.waiting) continue;
      entry
        .._envelope = entry._envelope!.withoutPayload()
        .._payloadBytes = 0
        .._needsRead = true;
      held--;
      _log('evicted', surfaceId: entry.surfaceId, reason: 'payload');
    }
    var extra = _entries.length - maxEntries;
    for (final entry in idle) {
      if (extra <= 0) break;
      if (entry.status == SurfaceStatus.waiting) continue;
      if (entry.streaming || entry.withdrawing != null) continue;
      _entries.remove(entry.surfaceId);
      extra--;
      _log('evicted', surfaceId: entry.surfaceId, reason: 'entry');
    }
  }

  /// A card (or a workspace) now shows [surfaceId]. Its payload is kept
  /// while it does, and read if it was let go.
  void retain(String surfaceId) {
    if (_disposed) return;
    final entry = _entryFor(surfaceId);
    entry
      .._retained += 1
      .._used = ++_clock;
    if (entry._needsRead && !entry._loading) {
      entry._needsRead = false;
      unawaited(repair(surfaceId));
    }
  }

  /// A surface the gateway listed, with what the list says of it and no
  /// payload. Nothing is read now: it is marked to be read when a card
  /// shows it. An entry that already holds an envelope is left alone.
  void seedFromList(SurfaceEnvelope listed) {
    final entry = _entryFor(listed.surfaceId);
    if (entry._envelope != null || entry._loading) return;
    entry
      .._envelope = listed.withoutPayload()
      .._needsRead = entry._retained == 0;
    if (entry._retained > 0) unawaited(repair(listed.surfaceId));
    _trim();
  }

  /// The card that showed [surfaceId] is gone.
  void release(String surfaceId) {
    if (_disposed) return;
    final entry = _entries[surfaceId];
    if (entry == null) return;
    if (entry._retained > 0) entry._retained -= 1;
    if (entry._retained == 0) _trim();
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
      // canvas: the gateway's patch for an edit the app already applied
      // still says when it was saved, and the title and summary it has now.
      final meta = patch.ops == null
          ? null
          : canvasEnvelopeWithPatchMeta(held, patch);
      if (meta != null) {
        entry._envelope = meta;
        _notify();
        return;
      }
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
      // The document after an edit is measured again: operations add up.
      _hold(entry, next);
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
    // What a patch adds counts toward the payload limit like the rest: the
    // list a surface is rebuilt from never grows past what a snapshot of it
    // could be. Past the limit, or past a count of messages, the surface is
    // read again whole: the gateway's copy is the bounded one.
    final added = payloadBytes({'messages': patch.messages});
    final total = added == null ? null : entry._payloadBytes + added;
    if (total == null ||
        total > maxPayloadBytes ||
        messages.length + patch.messages.length > maxPatchMessages) {
      _log('gap', surfaceId: patch.surfaceId, reason: 'patch_over_limit');
      entry
        .._envelope = held.withoutPayload()
        .._payloadBytes = 0;
      repair(patch.surfaceId);
      _notify();
      return;
    }
    _hold(
      entry,
      held.copyWith(
        revision: patch.revision,
        status: patch.status,
        actions: patch.actions,
        // The stored list stays the complete list that rebuilds the surface.
        payload: {
          ...?held.payload,
          'messages': UnmodifiableListView([...messages, ...patch.messages]),
        },
      ),
      bytes: total,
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
    final next = held.copyWith(
      revision: event.revision,
      status: event.status,
      // The answer is the only thing an `answered` event adds.
      payload: answer == null || held.payload == null
          ? null
          : {...held.payload!, 'answer': answer},
    );
    if (answer == null || held.payload == null) {
      entry
        .._envelope = next
        .._used = ++_clock;
    } else {
      _hold(entry, next);
    }
    entry._statusReason = event.reason;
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
    var staleReads = 0;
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
        // A read that is older than what events have brought since it was
        // asked for must not replace it (review L8). The same revision is
        // taken: it may carry the payload a placeholder lacks.
        final heldNow = entry._envelope;
        if (heldNow != null && surface.revision < heldNow.revision) {
          _log('stale_read', surfaceId: surfaceId);
          entry._failure = null;
          // With no payload held there is nothing to draw: ask once more.
          if (!heldNow.hasPayload && staleReads++ < 1) entry._refetch = true;
          continue;
        }
        if (heldNow != null &&
            surface.revision == heldNow.revision &&
            heldNow.hasPayload &&
            !surface.hasPayload) {
          entry._failure = null;
          continue;
        }
        _hold(entry, surface);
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

  /// Reads the known surfaces again: after a reconnect, or when the gateway
  /// announces a new replay epoch (its event ring was lost).
  ///
  /// The reads are bounded: [reseedBatch] run at a time, and only the
  /// surfaces on screen, the waiting forms and the [reseedEager] most
  /// recently shown others are read now. Any other surface is read when it
  /// is next shown.
  void reseed({String reason = 'reconnect'}) {
    // surface-streaming: a reconnect discards provisional parts first, so a
    // surface that never committed is not read (it does not exist yet).
    discardStreams();
    if (_entries.isEmpty) return;
    _log('reseed', reason: reason);
    final entries = _entries.values.toList()
      ..sort((a, b) => b._used.compareTo(a._used));
    final now = <String>[];
    var eager = 0;
    for (final entry in entries) {
      if (entry._retained > 0 || entry.status == SurfaceStatus.waiting) {
        now.add(entry.surfaceId);
      } else if (eager < reseedEager) {
        eager++;
        now.add(entry.surfaceId);
      } else {
        entry._needsRead = true;
      }
    }
    _reseedQueue
      ..removeWhere(now.contains)
      ..addAll(now);
    _pumpReseed();
  }

  final List<String> _reseedQueue = [];
  int _reseedRunning = 0;

  void _pumpReseed() {
    while (!_disposed &&
        _reseedRunning < reseedBatch &&
        _reseedQueue.isNotEmpty) {
      final surfaceId = _reseedQueue.removeAt(0);
      if (!_entries.containsKey(surfaceId)) continue;
      _reseedRunning++;
      unawaited(
        repair(surfaceId).whenComplete(() {
          _reseedRunning--;
          _pumpReseed();
        }),
      );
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
    // Facts are part of what is held, so they count toward its limit.
    _hold(entry, next);
    _notify();
  }
  // canvas: end

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
