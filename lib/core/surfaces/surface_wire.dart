/// Wire shapes of the gateway's UI surface contract.
///
/// Every field name the app reads from, or sends to, the gateway for the
/// `generative-ui-and-interactive-artifacts` change lives in this file, so it
/// can be reconciled against the gateway contract (`docs/ui-surfaces.md` in
/// the hermes-agent fork) in one place. Nothing here touches Flutter or a
/// socket.
library;

import 'dart:convert';

import 'canvas/canvas_wire.dart' show CanvasRenderer;
import 'mcp_app/mcp_app_wire.dart' show McpAppRenderer;
import 'mock/mock_wire.dart' show MockRenderer, mockPackVersions;
import 'vega_lite/vega_lite_wire.dart' show VegaLiteRenderer;

/// RPC method names (contract sections 4 and 5).
abstract final class SurfaceRpc {
  static const get = 'ui.surface.get';
  static const list = 'ui.surface.list';
  static const action = 'ui.surface.action';
}

/// Capability keys advertised in `session.info.capabilities` (section 1).
abstract final class SurfaceCapabilityKey {
  /// The envelope, the reads, the action call, the events and the history
  /// row.
  static const surfaces = 'ui.surfaces';

  /// Renderer `a2ui` and the `ui_render` tool.
  static const a2ui = 'ui.a2ui';

  /// The `ui_ask` tool: forms that hold the turn (`waiting`, `answered`,
  /// `open_asks`, the `answer` action kind).
  static const ask = 'ui.ask';

  /// The streamed parts of a card the model is still writing
  /// (`ui.surface.stream`, `ui.surface.stream_abort`). Listed per session,
  /// only while its provider streams tool arguments.
  static const stream = 'ui.surface.stream';
}

/// Renderer ids used in the envelope and in `client.capabilities`.
abstract final class SurfaceRendererId {
  static const a2ui = 'a2ui';
}

/// The Hermes A2UI catalog this build draws, version 1.1. An identifier
/// only: it is never fetched.
const hermesCatalogId =
    'https://github.com/ryderdavid/hermes-agent/a2ui/catalogs/hermes/v1.1/catalog.json';

/// Hermes catalog version 1, which 1.1 only adds to. Surfaces stored under
/// it, and a gateway that knows no newer catalog, are drawn by the same
/// renderer (openspec `hermes-catalog-v1-1`, C3-D1).
const hermesCatalogV1Id =
    'https://github.com/ryderdavid/hermes-agent/a2ui/catalogs/hermes/v1/catalog.json';

/// The catalog ids this build advertises, newest first, so the gateway
/// validates against version 1.1 when it has it.
const hermesCatalogIds = [hermesCatalogId, hermesCatalogV1Id];

/// What this build tells the gateway it can draw (section 1, client to
/// gateway).
abstract final class SurfaceClientCapabilities {
  /// The envelope schema this build reads.
  static const schema = 1;

  /// The largest `payload` this build accepts, in bytes.
  static const maxPayloadBytes = 262144;

  /// A2UI protocol versions the native renderer draws.
  static const a2uiVersions = ['1.0'];

  /// Optional surface features this build handles, for the `capabilities`
  /// list inside `surfaces` (section 1). An older gateway ignores the key.
  static const features = [SurfaceCapabilityKey.stream];

  /// The `surfaces` value for `client.capabilities`. [mcpAppServers] are
  /// the MCP servers the owner opted in on this phone; with none, no MCP App
  /// host is advertised (openspec `mcp-apps-host`, design M3).
  static Map<String, dynamic> advertisement({
    Iterable<String> mcpAppServers = const [],
  }) => {
    'schema': schema,
    'renderers': {
      SurfaceRendererId.a2ui: {
        'versions': a2uiVersions,
        'catalogs': hermesCatalogIds,
      },
      // canvas: the canvas renderer (contract part "Canvas").
      CanvasRenderer.id: CanvasRenderer.advertisement(),
      // mock: MockStudio (contract part "Mock", M1), with the packs this
      // build bundles and their versions.
      MockRenderer.id: {
        'versions': MockRenderer.versions.toList(),
        'packs': mockPackVersions,
      },
      // vega_lite: Vega-Lite views in the bundled T1 page (C3-D9a), by the
      // Vega-Lite major, with no catalogs.
      VegaLiteRenderer.id: VegaLiteRenderer.advertisement(),
      // mcp_app: third-party MCP App views (T3), only for opted-in servers
      // (contract §14a, "Negotiation").
      McpAppRenderer.id: ?McpAppRenderer.advertisement(mcpAppServers),
    },
    'max_payload_bytes': maxPayloadBytes,
    // surface-streaming: this build takes the streamed parts of a card.
    'capabilities': features,
  };
}

/// Async event types (section 3). Anything else starting with
/// [SurfaceEventType.prefix] is an update this build does not know, and is
/// repaired with a read.
abstract final class SurfaceEventType {
  static const prefix = 'ui.surface.';
  static const snapshot = 'ui.surface.snapshot';
  static const patch = 'ui.surface.patch';
  static const status = 'ui.surface.status';
  static const removed = 'ui.surface.removed';

  /// A provisional part of the pending revision of a card still being
  /// written (section 3, "Streamed parts"). Not in the replay ring.
  static const stream = 'ui.surface.stream';

  /// The pending revision's streamed parts are withdrawn.
  static const streamAbort = 'ui.surface.stream_abort';

  /// The types the gateway sends today. The Desktop client routes exactly
  /// these to a chat; none of them is ever part of a `turn.reconcile` page.
  static const all = {snapshot, patch, status, removed, stream, streamAbort};

  static bool isSurfaceEvent(String type) => type.startsWith(prefix);
}

/// The `display_kind` of the transcript row a surface is anchored to
/// (section 6), and the keys of its `display_metadata`.
abstract final class SurfaceDisplayKind {
  static const uiSurface = 'ui_surface';

  /// A user turn the gateway submitted for the client and never paints: the
  /// labelled text of a follow-up action (section 5).
  static const hidden = 'hidden';
}

/// The mark on the tool-result row of a `ui_render`, `ui_ask` or
/// `canvas_edit` call the gateway refused because a local model served the
/// turn (section 6, "Text-only turns"): `display_metadata.text_only`.
abstract final class SurfaceTextOnly {
  static const key = 'text_only';

  /// Whether [row] carries the mark. Its `display_metadata` may be a map or
  /// the JSON text of one.
  static bool isMarkedRow(Map<String, dynamic> row) {
    Object? metadata = row['display_metadata'];
    if (metadata is String && metadata.trimLeft().startsWith('{')) {
      try {
        metadata = jsonDecode(metadata);
      } on FormatException {
        return false;
      }
    }
    return metadata is Map && metadata[key] == true;
  }
}

/// The text of the hidden turn a follow-up action becomes (section 5).
abstract final class SurfaceFollowUpText {
  /// Its first line.
  static const header = '[surface action]';

  /// Whether a stored user row is such a turn: annotated `hidden`, or (on a
  /// history endpoint that drops the annotation) text that begins with the
  /// gateway's own header and `surface:` line.
  static bool isHiddenRow(Map<String, dynamic> row, String text) {
    if (row['display_kind'] == SurfaceDisplayKind.hidden) return true;
    final kind = row['display_kind'];
    return (kind == null || kind == '') &&
        text.startsWith('$header\nsurface: ');
  }
}

/// `status` of a surface (section 2).
enum SurfaceStatus {
  streaming('streaming'),
  ready('ready'),

  /// A form holding the turn. Served later, with `ui.ask`.
  waiting('waiting'),
  answered('answered'),
  error('error'),
  removed('removed'),

  /// A status this build does not know. Drawn like [ready], without actions.
  unknown('');

  const SurfaceStatus(this.wire);

  final String wire;

  static SurfaceStatus parse(Object? raw) {
    for (final status in values) {
      if (status != unknown && status.wire == raw) return status;
    }
    return unknown;
  }

  /// The surface takes no action in this state (`not_actionable`).
  bool get isClosed =>
      this == removed || this == error || this == answered || this == unknown;
}

Map<String, dynamic>? _jsonObject(Object? value) {
  if (value is! Map) return null;
  final result = <String, dynamic>{};
  for (final entry in value.entries) {
    final key = entry.key;
    if (key is! String) return null;
    result[key] = entry.value;
  }
  return result;
}

String? _nonEmptyString(Object? value) =>
    value is String && value.isNotEmpty ? value : null;

int? _revision(Object? value) => value is int && value >= 1 ? value : null;

List<String>? _stringList(Object? value) {
  if (value == null) return const [];
  if (value is! List) return null;
  final result = <String>[];
  for (final item in value) {
    if (item is! String) return null;
    result.add(item);
  }
  return List.unmodifiable(result);
}

/// A list of whole JSON objects, or `null` when any element is not one: an
/// incomplete message list is never handed on in part.
List<Map<String, dynamic>>? _messageList(Object? value) {
  if (value is! List) return null;
  final result = <Map<String, dynamic>>[];
  for (final item in value) {
    // An object that is already typed is kept as it is, so a list a patch
    // was appended to still holds the same earlier messages.
    final message = item is Map<String, dynamic> ? item : _jsonObject(item);
    if (message == null) return null;
    result.add(message);
  }
  return List.unmodifiable(result);
}

/// The kinds of block a [SurfaceSizeHint] names (section 2, "Size hint").
enum SurfaceSizeBlockKind {
  text,
  rows,
  chart,
  diagram,
  table,
  control,
  media;

  static SurfaceSizeBlockKind? parse(Object? raw) {
    for (final kind in values) {
      if (kind.name == raw) return kind;
    }
    return null;
  }
}

/// One band of a [SurfaceSizeHint]: `lines` of text, a `count` of rows,
/// table rows or controls, or the box `aspect` (width / height) of a chart
/// or diagram. A `media` block carries neither.
class SurfaceSizeBlock {
  const SurfaceSizeBlock(this.kind, {this.amount = 0, this.aspect});

  final SurfaceSizeBlockKind kind;

  /// `lines` for text, `count` for rows, table and control; 0 otherwise.
  final int amount;

  /// For chart and diagram: width over height, positive and finite.
  final double? aspect;

  @override
  bool operator ==(Object other) =>
      other is SurfaceSizeBlock &&
      other.kind == kind &&
      other.amount == amount &&
      other.aspect == aspect;

  @override
  int get hashCode => Object.hash(kind, amount, aspect);
}

/// The structural `size_hint` of an `a2ui` surface (section 2): the blocks it
/// stacks, top to bottom, never pixels. The app turns it into a height with
/// its own type scale and column width, and reserves that height before the
/// surface is drawn. It is a reservation, not a promise.
class SurfaceSizeHint {
  const SurfaceSizeHint(this.blocks);

  /// The version of the hint this build reads.
  static const version = 1;

  /// Blocks read at most; the gateway sends no more (section 8).
  static const maxBlocks = 64;

  final List<SurfaceSizeBlock> blocks;

  /// Reads a hint. Returns `null` for another version, a malformed value, or
  /// one with no block this build knows: the surface is then shown as
  /// before. A block of an unknown kind, or with a bad amount, is skipped.
  static SurfaceSizeHint? parse(Object? raw) {
    final map = _jsonObject(raw);
    final rawBlocks = map?['blocks'];
    if (map == null || map['v'] != version || rawBlocks is! List) return null;
    final blocks = <SurfaceSizeBlock>[];
    for (final item in rawBlocks.take(maxBlocks)) {
      final block = _jsonObject(item);
      final kind = SurfaceSizeBlockKind.parse(block?['kind']);
      if (block == null || kind == null) continue;
      switch (kind) {
        case SurfaceSizeBlockKind.text:
        case SurfaceSizeBlockKind.rows:
        case SurfaceSizeBlockKind.table:
        case SurfaceSizeBlockKind.control:
          final amount =
              block[kind == SurfaceSizeBlockKind.text ? 'lines' : 'count'];
          if (amount is! int || amount < 0 || amount > 100000) continue;
          blocks.add(SurfaceSizeBlock(kind, amount: amount));
        case SurfaceSizeBlockKind.chart:
        case SurfaceSizeBlockKind.diagram:
          final aspect = block['aspect'];
          if (aspect is! num || !aspect.isFinite || aspect <= 0) continue;
          blocks.add(SurfaceSizeBlock(kind, aspect: aspect.toDouble()));
        case SurfaceSizeBlockKind.media:
          blocks.add(const SurfaceSizeBlock(SurfaceSizeBlockKind.media));
      }
    }
    return blocks.isEmpty ? null : SurfaceSizeHint(List.unmodifiable(blocks));
  }
}

/// One surface at one revision (section 2).
class SurfaceEnvelope {
  const SurfaceEnvelope({
    required this.surfaceId,
    required this.name,
    required this.renderer,
    required this.rendererVersion,
    required this.revision,
    required this.title,
    required this.fallbackText,
    required this.status,
    this.schema = SurfaceClientCapabilities.schema,
    this.catalogId,
    this.actions = const [],
    this.payload,
    this.messageId,
    this.createdAt,
    this.updatedAt,
    this.statusReason,
    this.sizeHint,
  });

  final int schema;
  final String surfaceId;

  /// Why the surface is in its status, when the envelope says (`reason`, or
  /// `status_reason`): `timeout` or `interrupted` for a form that ended
  /// with no answer. The contract gives a reason on the status event only;
  /// this is read so that a gateway that also stores it is understood.
  final String? statusReason;

  /// The short name the model gave. Not unique across conversations.
  final String name;
  final String renderer;
  final String rendererVersion;

  /// Present for renderer `a2ui` only.
  final String? catalogId;
  final int revision;
  final String title;

  /// The contract says it is never empty. An envelope that arrives without
  /// one is kept, so its title and status are known, but it is not drawn.
  final String fallbackText;
  final SurfaceStatus status;

  /// The action names this revision defines. Any other is refused.
  final List<String> actions;

  /// The renderer's own payload. `null` for an envelope read from
  /// `ui.surface.list` or built from a history row: the title, status and
  /// fallback are known, and the payload has to be read.
  final Map<String, dynamic>? payload;

  /// The stored transcript row the surface is anchored to, once it exists.
  final String? messageId;
  final String? createdAt;
  final String? updatedAt;

  /// How much room the surface takes before it is drawn, for an `a2ui`
  /// surface read with its payload. `null` when the gateway sent none. It is
  /// kept while the payload is let go and through patches, so a surface read
  /// again still reserves its room.
  final SurfaceSizeHint? sizeHint;

  bool get hasPayload => payload != null;

  /// The complete A2UI message list of an `a2ui` payload, or `null` when it
  /// is missing or any element is not a JSON object.
  List<Map<String, dynamic>>? get a2uiMessages =>
      _messageList(payload?['messages']);

  /// Reads an envelope. Returns `null` for anything this build cannot read:
  /// another schema, or a missing or mistyped required field. A missing or
  /// empty `fallback_text` reads as empty; see [fallbackText].
  static SurfaceEnvelope? parse(Object? raw) {
    final map = _jsonObject(raw);
    if (map == null) return null;
    if (map['schema'] != SurfaceClientCapabilities.schema) return null;
    final surfaceId = _nonEmptyString(map['surface_id']);
    final renderer = _nonEmptyString(map['renderer']);
    final rendererVersion = _nonEmptyString(map['renderer_version']);
    final revision = _revision(map['revision']);
    final rawFallback = map['fallback_text'];
    final Object fallbackText = rawFallback ?? '';
    final title = map['title'];
    final name = map['name'];
    final actions = _stringList(map['actions']);
    final rawPayload = map['payload'];
    final payload = rawPayload == null ? null : _jsonObject(rawPayload);
    if (surfaceId == null ||
        renderer == null ||
        rendererVersion == null ||
        revision == null ||
        fallbackText is! String ||
        title is! String ||
        (name != null && name is! String) ||
        actions == null ||
        (rawPayload != null && payload == null)) {
      return null;
    }
    final messageId = map['message_id'];
    return SurfaceEnvelope(
      schema: SurfaceClientCapabilities.schema,
      surfaceId: surfaceId,
      name: (name as String?) ?? '',
      renderer: renderer,
      rendererVersion: rendererVersion,
      catalogId: _nonEmptyString(map['catalog_id']),
      revision: revision,
      title: title,
      fallbackText: fallbackText,
      status: SurfaceStatus.parse(map['status']),
      actions: actions,
      payload: payload,
      // The contract types it as a string; a stored row id may be a number.
      messageId: messageId is String || messageId is num
          ? messageId.toString()
          : null,
      createdAt: _nonEmptyString(map['created_at']),
      updatedAt: _nonEmptyString(map['updated_at']),
      statusReason: switch (map['status_reason'] ?? map['reason']) {
        final String reason when reason.isNotEmpty && reason.length <= 64 =>
          reason,
        _ => null,
      },
      sizeHint: SurfaceSizeHint.parse(map['size_hint']),
    );
  }

  /// This envelope with no payload: what is known of a surface whose
  /// payload is not held (too large, or let go to save memory).
  SurfaceEnvelope withoutPayload() => SurfaceEnvelope(
    schema: schema,
    surfaceId: surfaceId,
    name: name,
    renderer: renderer,
    rendererVersion: rendererVersion,
    catalogId: catalogId,
    revision: revision,
    title: title,
    fallbackText: fallbackText,
    status: status,
    actions: actions,
    messageId: messageId,
    createdAt: createdAt,
    updatedAt: updatedAt,
    statusReason: statusReason,
    sizeHint: sizeHint,
  );

  SurfaceEnvelope copyWith({
    int? revision,
    SurfaceStatus? status,
    List<String>? actions,
    Map<String, dynamic>? payload,
  }) => SurfaceEnvelope(
    schema: schema,
    surfaceId: surfaceId,
    name: name,
    renderer: renderer,
    rendererVersion: rendererVersion,
    catalogId: catalogId,
    revision: revision ?? this.revision,
    title: title,
    fallbackText: fallbackText,
    status: status ?? this.status,
    actions: actions ?? this.actions,
    payload: payload ?? this.payload,
    messageId: messageId,
    createdAt: createdAt,
    updatedAt: updatedAt,
    // A reason belongs to the status it came with.
    statusReason: status == null || status == this.status ? statusReason : null,
    sizeHint: sizeHint,
  );
}

/// The `display_metadata` of a `ui_surface` history row (section 6): enough
/// to draw the title and the fallback before the payload has been read.
class SurfaceRowAnnotation {
  const SurfaceRowAnnotation({
    required this.surfaceId,
    required this.name,
    required this.renderer,
    required this.revision,
    required this.title,
    required this.status,
    required this.fallbackText,
  });

  final String surfaceId;
  final String name;
  final String renderer;
  final int? revision;
  final String title;
  final SurfaceStatus status;
  final String fallbackText;

  /// The annotation of [row], or `null` when the row is not a surface row or
  /// its metadata does not name a surface. Such a row is an ordinary row.
  static SurfaceRowAnnotation? ofRow(Map<String, dynamic> row) {
    if (row['display_kind'] != SurfaceDisplayKind.uiSurface) return null;
    final metadata = _jsonObject(row['display_metadata']);
    final surfaceId = _nonEmptyString(metadata?['surface_id']);
    if (metadata == null || surfaceId == null) return null;
    String text(String key) =>
        metadata[key] is String ? metadata[key] as String : '';
    return SurfaceRowAnnotation(
      surfaceId: surfaceId,
      name: text('name'),
      renderer: text('renderer'),
      revision: _revision(metadata['revision']),
      title: text('title'),
      status: SurfaceStatus.parse(metadata['status']),
      fallbackText: text('fallback_text'),
    );
  }
}

/// One `ui.surface.*` event (section 3).
sealed class SurfaceEvent {
  const SurfaceEvent();

  /// The surface the event is about, when it could be read.
  String? get surfaceId;

  /// Reads the payload of an event whose type starts with `ui.surface.`.
  /// Returns `null` for any other type. A type this build does not know, or
  /// a payload that does not match its type, is a [SurfaceUnknownEvent]: the
  /// client repairs it with a read.
  static SurfaceEvent? parse(String type, Map<String, dynamic> data) {
    if (!SurfaceEventType.isSurfaceEvent(type)) return null;
    final surfaceId = _nonEmptyString(data['surface_id']);
    final revision = _revision(data['revision']);
    switch (type) {
      case SurfaceEventType.snapshot:
        final surface = SurfaceEnvelope.parse(data['surface']);
        if (surface != null) return SurfaceSnapshotEvent(surface);
        final raw = _jsonObject(data['surface']);
        return SurfaceUnknownEvent(
          type,
          surfaceId: _nonEmptyString(raw?['surface_id']),
        );
      case SurfaceEventType.patch:
        final base = data['base_revision'];
        // canvas: a canvas patch carries `ops` and no `messages`.
        final ops = data.containsKey('ops') ? _messageList(data['ops']) : null;
        final messages = ops != null && !data.containsKey('messages')
            ? const <Map<String, dynamic>>[]
            : _messageList(data['messages']);
        final actions = data.containsKey('actions')
            ? _stringList(data['actions'])
            : null;
        if (surfaceId == null ||
            revision == null ||
            base is! int ||
            messages == null ||
            (data.containsKey('actions') && actions == null)) {
          break;
        }
        return SurfacePatchEvent(
          surfaceId: surfaceId,
          baseRevision: base,
          revision: revision,
          messages: messages,
          ops: ops,
          status: data.containsKey('status')
              ? SurfaceStatus.parse(data['status'])
              : null,
          actions: actions,
          updatedAt: _nonEmptyString(data['updated_at']),
          title: data['title'] is String ? data['title'] as String : null,
          fallbackText: _nonEmptyString(data['fallback_text']),
        );
      case SurfaceEventType.status:
        if (surfaceId == null || revision == null) break;
        return SurfaceStatusEvent(
          surfaceId: surfaceId,
          revision: revision,
          status: SurfaceStatus.parse(data['status']),
          reason: _nonEmptyString(data['reason']),
          answer: _jsonObject(data['answer']),
        );
      case SurfaceEventType.removed:
        if (surfaceId == null || revision == null) break;
        return SurfaceRemovedEvent(surfaceId: surfaceId, revision: revision);
      // surface-streaming: a part that cannot be read is dropped, never
      // repaired with a read: the surface may not exist until it commits.
      case SurfaceEventType.stream:
        final seq = data['seq'];
        final messages = _messageList(data['messages']);
        if (surfaceId == null ||
            revision == null ||
            seq is! int ||
            seq < 0 ||
            messages == null) {
          return SurfaceStreamIgnoredEvent(type, surfaceId: surfaceId);
        }
        return SurfaceStreamEvent(
          surfaceId: surfaceId,
          revision: revision,
          seq: seq,
          messages: messages,
          sizeHint: SurfaceSizeHint.parse(data['size_hint']),
        );
      case SurfaceEventType.streamAbort:
        if (surfaceId == null || revision == null) {
          return SurfaceStreamIgnoredEvent(type, surfaceId: surfaceId);
        }
        return SurfaceStreamAbortEvent(
          surfaceId: surfaceId,
          revision: revision,
          reason: data['reason'] is String ? data['reason'] as String : '',
        );
    }
    return SurfaceUnknownEvent(type, surfaceId: surfaceId);
  }
}

class SurfaceSnapshotEvent extends SurfaceEvent {
  const SurfaceSnapshotEvent(this.surface);
  final SurfaceEnvelope surface;
  @override
  String get surfaceId => surface.surfaceId;
}

class SurfacePatchEvent extends SurfaceEvent {
  const SurfacePatchEvent({
    required this.surfaceId,
    required this.baseRevision,
    required this.revision,
    required this.messages,
    this.ops,
    this.status,
    this.actions,
    this.updatedAt,
    this.title,
    this.fallbackText,
  });
  @override
  final String surfaceId;

  /// canvas: what the envelope changed besides the document (section C3,
  /// capability `ui.canvas.patch_meta`). [updatedAt] comes with every such
  /// patch; [title] and [fallbackText] only when the edit changed them.
  /// All `null` from a gateway that does not send them.
  final String? updatedAt;
  final String? title;
  final String? fallbackText;

  /// canvas: the document operations of a canvas patch, as applied by the
  /// gateway. `null` for an A2UI patch.
  final List<Map<String, dynamic>>? ops;
  final int baseRevision;
  final int revision;

  /// A2UI messages to apply on top of [baseRevision].
  final List<Map<String, dynamic>> messages;
  final SurfaceStatus? status;
  final List<String>? actions;
}

class SurfaceStatusEvent extends SurfaceEvent {
  const SurfaceStatusEvent({
    required this.surfaceId,
    required this.revision,
    required this.status,
    this.reason,
    this.answer,
  });
  @override
  final String surfaceId;
  final int revision;
  final SurfaceStatus status;

  /// With `error`: why a form ended without an answer (`timeout`,
  /// `interrupted`).
  final String? reason;

  /// With `answered`: the `payload.answer` the surface now has.
  final Map<String, dynamic>? answer;
}

class SurfaceRemovedEvent extends SurfaceEvent {
  const SurfaceRemovedEvent({required this.surfaceId, required this.revision});
  @override
  final String surfaceId;
  final int revision;
}

/// One streamed part of a card the model is still writing (section 3,
/// "Streamed parts"): whole A2UI messages of the pending [revision], the
/// committed revision plus one. [seq] orders the parts of one pending
/// revision from 0. Provisional: never mixed into the committed revision.
class SurfaceStreamEvent extends SurfaceEvent {
  const SurfaceStreamEvent({
    required this.surfaceId,
    required this.revision,
    required this.seq,
    required this.messages,
    this.sizeHint,
  });
  @override
  final String surfaceId;
  final int revision;
  final int seq;
  final List<Map<String, dynamic>> messages;

  /// Sent again whenever the structure so far changes it.
  final SurfaceSizeHint? sizeHint;
}

/// The streamed parts of the pending [revision] are withdrawn.
class SurfaceStreamAbortEvent extends SurfaceEvent {
  const SurfaceStreamAbortEvent({
    required this.surfaceId,
    required this.revision,
    required this.reason,
  });
  @override
  final String surfaceId;
  final int revision;

  /// One of [SurfaceStreamAbortReason]; an unknown one is withdrawn the
  /// same way.
  final String reason;
}

/// A streamed part or abort that could not be read. It is dropped.
class SurfaceStreamIgnoredEvent extends SurfaceEvent {
  const SurfaceStreamIgnoredEvent(this.type, {this.surfaceId});
  final String type;
  @override
  final String? surfaceId;
}

/// `reason` of a `ui.surface.stream_abort` (section 3, "Streamed parts").
abstract final class SurfaceStreamAbortReason {
  /// The completed call was refused; the model gets the error.
  static const invalid = 'invalid';

  /// The call failed.
  static const error = 'error';
  static const stopped = 'stopped';
  static const retried = 'retried';

  /// The call committed under another id or revision; its snapshot follows.
  static const superseded = 'superseded';
  static const notDrawn = 'not_drawn';

  /// The card could not be finished: the place it held says so, and the
  /// model's own text follows (board 4). Any other reason leaves nothing.
  static bool isFailure(String reason) => reason == invalid || reason == error;
}

/// A `ui.surface.*` event this build cannot apply.
class SurfaceUnknownEvent extends SurfaceEvent {
  const SurfaceUnknownEvent(this.type, {this.surfaceId});
  final String type;
  @override
  final String? surfaceId;
}

/// What a form was answered with: `payload.answer` of an `answered` surface
/// (section 7a).
class SurfaceAnswer {
  const SurfaceAnswer({required this.action, required this.context});

  final String action;
  final Map<String, dynamic> context;

  /// The answer in [payload], or `null` when it holds none.
  static SurfaceAnswer? ofPayload(Map<String, dynamic>? payload) {
    final raw = _jsonObject(payload?['answer']);
    final action = _nonEmptyString(raw?['action']);
    if (raw == null || action == null) return null;
    return SurfaceAnswer(
      action: action,
      context: _jsonObject(raw['context']) ?? const {},
    );
  }
}

/// Who a card's content came from, when Hermes drew it from an MCP tool's
/// result: `payload.source` (contract sections 2 and 14, openspec
/// `mcp-apps-host`). The app names the server in a chip under the card.
class SurfaceSource {
  const SurfaceSource({
    required this.server,
    required this.label,
    this.tool,
    this.via,
  });

  /// The configured server name, e.g. `fastmail`.
  final String server;

  /// The server's display name, e.g. `Fastmail`; the server name when the
  /// gateway gave none.
  final String label;

  final String? tool;

  /// `server` (the server sent A2UI) or `mapper` (a gateway mapper drew it).
  final String? via;

  /// The source in [payload], or `null` when there is none this build reads.
  /// Only `kind: mcp` is defined today.
  static SurfaceSource? ofPayload(Map<String, dynamic>? payload) {
    final raw = _jsonObject(payload?['source']);
    if (raw == null || raw['kind'] != 'mcp') return null;
    final server = _nonEmptyString(raw['server'])?.trim();
    if (server == null || server.isEmpty) return null;
    final label = _nonEmptyString(raw['label'])?.trim();
    return SurfaceSource(
      server: server,
      label: label == null || label.isEmpty ? server : label,
      tool: _nonEmptyString(raw['tool']),
      via: _nonEmptyString(raw['via']),
    );
  }
}

/// `reason` of a `ui.surface.status` event that closes a form without an
/// answer (section 7a).
abstract final class SurfaceCloseReason {
  static const timeout = 'timeout';
  static const interrupted = 'interrupted';

  static bool isFormClose(String? reason) =>
      reason == timeout || reason == interrupted;
}

/// Where the values an answered form was submitted with belong in its data
/// model.
///
/// The context of an A2UI event is written by the model: its keys are its
/// own, not data-model paths. But a form's submit action usually binds each
/// key to the path of the field it reads (`{"name": {"@path": "/name"}}`).
/// For those keys the submitted value can be shown in its field again; any
/// other key appears in the receipt only.
Map<String, Object?> surfaceAnswerDataPaths(
  SurfaceEnvelope surface,
  SurfaceAnswer answer,
) {
  final messages = surface.a2uiMessages;
  if (messages == null || answer.context.isEmpty) return const {};
  final result = <String, Object?>{};
  final conflicting = <String>{};
  var budget = 20000;
  void walk(Object? node, int depth) {
    if (depth > 24 || budget-- <= 0) return;
    if (node is List) {
      for (final item in node) {
        walk(item, depth + 1);
      }
      return;
    }
    if (node is! Map) return;
    final event = node['event'];
    if (event is Map && event['name'] == answer.action) {
      final context = event['context'];
      if (context is Map) {
        for (final entry in context.entries) {
          final key = entry.key;
          final binding = entry.value;
          if (key is! String || !answer.context.containsKey(key)) continue;
          final path = binding is Map
              ? (binding['@path'] ?? binding['path'])
              : null;
          // Only an absolute path names one place in the data model.
          if (path is! String || !path.startsWith('/') || path.length < 2) {
            continue;
          }
          final value = answer.context[key];
          if (result.containsKey(path) && result[path] != value) {
            conflicting.add(path);
          }
          result[path] = value;
        }
      }
    }
    for (final value in node.values) {
      if (value is Map || value is List) walk(value, depth + 1);
    }
  }

  walk(messages, 0);
  conflicting.forEach(result.remove);
  return result;
}

/// Result of `ui.surface.list` (section 4).
class SurfaceListResult {
  const SurfaceListResult({required this.surfaces, required this.openAsks});

  /// Envelopes without payload. Entries that cannot be read are left out.
  final List<SurfaceEnvelope> surfaces;
  final List<String> openAsks;

  static SurfaceListResult parse(Map<String, dynamic> result) {
    final raw = result['surfaces'];
    return SurfaceListResult(
      surfaces: [
        if (raw is List)
          for (final item in raw) ?SurfaceEnvelope.parse(item),
      ],
      openAsks: _stringList(result['open_asks']) ?? const [],
    );
  }
}

/// `ui.surface.action` params and result (section 5).
abstract final class SurfaceActionWire {
  /// The largest serialized `context`, in bytes.
  static const maxContextBytes = 16384;

  static Map<String, dynamic> params({
    required String sessionId,
    required String surfaceId,
    required int revision,
    required String action,
    required String requestId,
    required Map<String, dynamic> context,
  }) => {
    'session_id': sessionId,
    'surface_id': surfaceId,
    'revision': revision,
    'action': action,
    'request_id': requestId,
    'context': context,
  };
}

class SurfaceActionResult {
  const SurfaceActionResult({
    required this.kind,
    required this.revision,
    this.turnId,
    this.queued,
    this.marksTurns = false,
  });

  /// `follow_up`: submitted as a hidden user turn. `answer` (later): the
  /// action resolved a waiting ask.
  final String kind;

  /// The surface's current revision.
  final int? revision;

  /// The gateway's name for the turn that answers a follow-up (`turn_id`):
  /// the id on that turn's `message.start` and `message.delta`. `null` when
  /// another process runs the turn, and on a gateway that sends none.
  final String? turnId;

  /// The follow-up waits behind a running turn (`queued`). `null` when the
  /// gateway does not say.
  final bool? queued;

  /// The result had `turn_id` or `queued`: this gateway marks follow-up
  /// turns, so a turn without the id or a surface-action `origin` is not
  /// the reply.
  final bool marksTurns;

  bool get isFollowUp => kind == 'follow_up';

  /// The action answered the surface's waiting form (section 7a).
  bool get isAnswer => kind == 'answer';

  static SurfaceActionResult parse(Map<String, dynamic> result) =>
      SurfaceActionResult(
        kind: result['kind'] is String ? result['kind'] as String : '',
        revision: _revision(result['revision']),
        turnId: switch (result['turn_id']) {
          final String id when id.isNotEmpty && id.length <= 200 => id,
          _ => null,
        },
        queued: result['queued'] is bool ? result['queued'] as bool : null,
        marksTurns:
            result.containsKey('turn_id') || result.containsKey('queued'),
      );
}

/// `error.data.reason` of a refused surface call (section 5).
enum SurfaceRefusalReason {
  unknownSurface('unknown_surface'),
  staleRevision('stale_revision'),
  unknownAction('unknown_action'),
  tooLarge('too_large'),
  notActionable('not_actionable'),
  busy('busy'),

  /// A canvas only: the element the action names is not in the document at
  /// this revision (section C9a).
  unknownElement('unknown_element'),

  /// An error without a reason this build knows.
  other('');

  const SurfaceRefusalReason(this.wire);
  final String wire;
}

/// A refused surface call, read from a JSON-RPC error's `data`.
class SurfaceRefusal {
  const SurfaceRefusal({
    required this.reason,
    this.currentRevision,
    this.limit,
    this.status,
  });

  final SurfaceRefusalReason reason;

  /// `stale_revision`: the stored revision.
  final int? currentRevision;

  /// `too_large`: the limit in bytes.
  final int? limit;

  /// `not_actionable`: the surface's status.
  final SurfaceStatus? status;

  /// Reads `reason` and its extras from an error's `data` object.
  static SurfaceRefusal fromErrorData(Map<String, dynamic> data) {
    final raw = data['reason'];
    final reason = SurfaceRefusalReason.values.firstWhere(
      (value) => value != SurfaceRefusalReason.other && value.wire == raw,
      orElse: () => SurfaceRefusalReason.other,
    );
    return SurfaceRefusal(
      reason: reason,
      currentRevision: reason == SurfaceRefusalReason.staleRevision
          ? _revision(data['revision'])
          : null,
      limit: reason == SurfaceRefusalReason.tooLarge && data['limit'] is int
          ? data['limit'] as int
          : null,
      status: reason == SurfaceRefusalReason.notActionable
          ? SurfaceStatus.parse(data['status'])
          : null,
    );
  }
}
