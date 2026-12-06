/// Wire shapes of the canvas part of the gateway's UI surface contract
/// (`docs/ui-surfaces.md` part "Canvas" in the hermes-agent fork, and
/// `web/canvas/CONTRACT.md` here).
///
/// Every canvas field name the app reads from, or sends to, the gateway
/// lives in this file. Nothing here touches Flutter or a socket.
library;

/// RPC method names (sections C3, C6, C7).
abstract final class CanvasRpc {
  static const apply = 'ui.canvas.apply';
  static const watch = 'ui.canvas.watch';
  static const unwatch = 'ui.canvas.unwatch';
  static const imagePut = 'ui.canvas.image.put';
  static const imageGet = 'ui.canvas.image.get';

  /// The app creates an empty canvas (section C4a).
  static const create = 'ui.canvas.create';
}

/// The key in `session.info.capabilities` that says the gateway serves
/// canvases.
abstract final class CanvasCapabilityKey {
  static const canvas = 'ui.canvas';

  /// `ui.canvas.create` (C4a).
  static const create = 'ui.canvas.create';

  /// `ask_about` and `start_thread` on an element (C9a).
  static const actions = 'ui.canvas.actions';

  /// `surface_context` on `prompt.submit` (C9b). Without it the gateway
  /// refuses the param, and the message with it.
  static const selection = 'ui.canvas.selection';

  /// `updated_at`, `title` and `fallback_text` in a canvas patch (C3).
  static const patchMeta = 'ui.canvas.patch_meta';
}

/// `ui.canvas.create` params (C4a).
abstract final class CanvasCreateWire {
  static const maxTitleChars = 200;

  static Map<String, dynamic> params({
    required String sessionId,
    required String title,
    required String requestId,
  }) => {'session_id': sessionId, 'title': title, 'request_id': requestId};
}

/// The `surface_context` of a `prompt.submit` (C9b): what the owner had
/// selected on a canvas when they wrote the message.
abstract final class CanvasSelectionWire {
  static const maxElements = 20;
  static const maxLabelChars = 200;
  static final _elementId = RegExp(r'^[a-z][a-z0-9_]{0,47}$');
  static final _surfaceId = RegExp(r'^s_[0-9a-f]{12}$');

  /// The param, or `null` when nothing well-formed can be sent: the gateway
  /// refuses a malformed context and does not submit the message, so a
  /// selection that does not fit the rules is left out, never sent broken.
  /// More than [maxElements] ids are cut to the first twenty; a longer
  /// label is cut to [maxLabelChars] characters.
  static Map<String, dynamic>? context({
    required String surfaceId,
    required int revision,
    required List<String> elementIds,
    required List<String> labels,
  }) {
    if (!_surfaceId.hasMatch(surfaceId) || revision < 1) return null;
    final ids = <String>[];
    final names = <String>[];
    for (var index = 0; index < elementIds.length; index++) {
      if (ids.length >= maxElements) break;
      final id = elementIds[index];
      if (!_elementId.hasMatch(id)) continue;
      final label = index < labels.length ? labels[index] : '';
      ids.add(id);
      names.add(
        label.runes.length > maxLabelChars
            ? String.fromCharCodes(label.runes.take(maxLabelChars))
            : label,
      );
    }
    if (ids.isEmpty) return null;
    return {
      'surface_id': surfaceId,
      'revision': revision,
      'element_ids': ids,
      'labels': names,
    };
  }
}

/// The envelope's `renderer` value, and what the app advertises under
/// `surfaces.renderers` in `client.capabilities`.
abstract final class CanvasRenderer {
  static const id = 'canvas';
  static const versions = ['1'];

  /// The value of `renderers.canvas`.
  static Map<String, dynamic> advertisement() => {'versions': versions};
}

/// Async event types that are not `ui.surface.*` (section C3).
abstract final class CanvasEventType {
  static const facts = 'ui.canvas.facts';
  static const hint = 'ui.canvas.hint';
  static const all = {facts, hint};
}

/// Limits (section C1). The gateway enforces them; the app checks before it
/// sends and when it applies operations to its own copy.
abstract final class CanvasLimits {
  static const maxElements = 500;
  static const maxDocumentBytes = 262144;
  static const maxOpsPerBatch = 200;
  static const maxImages = 20;
  static const maxImageBytes = 5242880;
  static const imageTypes = ['image/png', 'image/jpeg', 'image/webp'];
  static const maxLabelChars = 500;
  static const maxDataBytes = 2048;

  /// The largest image data URL one bridge message carries.
  static const maxBridgeImageDataUrlBytes = 393216;

  /// The `limit` names of a `limit_exceeded` refusal.
  static const elements = 'elements';
  static const documentBytes = 'document bytes';
  static const opsPerBatch = 'operations per batch';
  static const imagesPerCanvas = 'images per canvas';
  static const imageBytes = 'image bytes';
  static const imageTypesName = 'image types';
}

/// `error.data.reason` of a refused canvas call.
enum CanvasRefusalReason {
  unknownSurface('unknown_surface'),
  staleRevision('stale_revision'),
  unknownElement('unknown_element'),
  duplicateElement('duplicate_element'),
  invalidOp('invalid_op'),
  limitExceeded('limit_exceeded'),
  unknownImage('unknown_image'),

  /// An error without a reason this build knows.
  other('');

  const CanvasRefusalReason(this.wire);
  final String wire;

  static CanvasRefusalReason parse(Object? raw) {
    for (final reason in values) {
      if (reason != other && reason.wire == raw) return reason;
    }
    return other;
  }
}

/// A refused canvas call, read from a JSON-RPC error's `data`.
class CanvasRefusal {
  const CanvasRefusal({
    required this.reason,
    this.currentRevision,
    this.changed = const [],
    this.elementId,
    this.index,
    this.limit,
    this.max,
  });

  final CanvasRefusalReason reason;

  /// `stale_revision`: the stored revision.
  final int? currentRevision;

  /// `stale_revision`: ids changed since the base, at most 50.
  final List<String> changed;

  /// `unknown_element`, `duplicate_element`.
  final String? elementId;

  /// The position of the offending operation in the batch as sent.
  final int? index;

  /// `limit_exceeded`: the limit's name, and its value when it is a number.
  final String? limit;
  final int? max;

  static CanvasRefusal fromErrorData(Map<String, dynamic> data) {
    final reason = CanvasRefusalReason.parse(data['reason']);
    final revision = data['revision'];
    final changed = data['changed'];
    return CanvasRefusal(
      reason: reason,
      currentRevision: revision is int && revision >= 1 ? revision : null,
      changed: [
        if (changed is List)
          for (final id in changed)
            if (id is String) id,
      ],
      elementId: data['id'] is String ? data['id'] as String : null,
      index: data['index'] is int ? data['index'] as int : null,
      limit: data['limit'] is String ? data['limit'] as String : null,
      max: data['max'] is int ? data['max'] as int : null,
    );
  }
}

Map<String, dynamic>? _object(Object? value) {
  if (value is Map<String, dynamic>) return value;
  if (value is! Map) return null;
  final result = <String, dynamic>{};
  for (final entry in value.entries) {
    if (entry.key is! String) return null;
    result[entry.key as String] = entry.value;
  }
  return result;
}

/// `ui.canvas.apply` params.
abstract final class CanvasApplyWire {
  static Map<String, dynamic> params({
    required String sessionId,
    required String surfaceId,
    required int baseRevision,
    required String requestId,
    required List<Map<String, dynamic>> ops,
  }) => {
    'session_id': sessionId,
    'surface_id': surfaceId,
    'base_revision': baseRevision,
    'request_id': requestId,
    'ops': ops,
  };

  /// The `revision` of the result, or `null` when it is missing.
  static int? revision(Map<String, dynamic> result) {
    final revision = result['revision'];
    return revision is int && revision >= 1 ? revision : null;
  }
}

/// Result of `ui.canvas.watch`: the full facts now.
class CanvasWatchResult {
  const CanvasWatchResult({
    required this.revision,
    required this.facts,
    this.refreshSeconds,
  });

  final int? revision;
  final Map<String, dynamic> facts;
  final double? refreshSeconds;

  static CanvasWatchResult parse(Map<String, dynamic> result) {
    final revision = result['revision'];
    final refresh = result['refresh_seconds'];
    return CanvasWatchResult(
      revision: revision is int ? revision : null,
      facts: _object(result['facts']) ?? const {},
      refreshSeconds: refresh is num ? refresh.toDouble() : null,
    );
  }
}

/// Result of `ui.canvas.image.put` and, with [dataBase64],
/// `ui.canvas.image.get`.
class CanvasImageResult {
  const CanvasImageResult({
    required this.imageId,
    required this.contentType,
    this.bytes,
    this.dataBase64,
  });

  final String imageId;
  final String contentType;
  final int? bytes;
  final String? dataBase64;

  static CanvasImageResult? parse(Map<String, dynamic> result) {
    final id = result['image_id'];
    final type = result['content_type'];
    if (id is! String || id.isEmpty || type is! String) return null;
    return CanvasImageResult(
      imageId: id,
      contentType: type,
      bytes: result['bytes'] is int ? result['bytes'] as int : null,
      dataBase64: result['data_base64'] is String
          ? result['data_base64'] as String
          : null,
    );
  }
}

/// `ui.canvas.facts` payload: partial, only changed entries.
class CanvasFactsEvent {
  const CanvasFactsEvent({required this.surfaceId, required this.facts});

  final String surfaceId;
  final Map<String, dynamic> facts;

  static CanvasFactsEvent? parse(Map<String, dynamic> data) {
    final surfaceId = data['surface_id'];
    final facts = _object(data['facts']);
    if (surfaceId is! String || surfaceId.isEmpty || facts == null) {
      return null;
    }
    return CanvasFactsEvent(surfaceId: surfaceId, facts: facts);
  }
}

/// A view position: the canvas point at the top-left corner of the view,
/// and screen pixels per canvas unit.
class CanvasViewport {
  const CanvasViewport({required this.x, required this.y, required this.zoom});

  final num x;
  final num y;
  final num zoom;

  Map<String, dynamic> toJson() => {'x': x, 'y': y, 'zoom': zoom};

  static CanvasViewport? parse(Object? raw) {
    final map = _object(raw);
    if (map == null) return null;
    final x = map['x'], y = map['y'], zoom = map['zoom'];
    if (x is! num || y is! num || zoom is! num) return null;
    if (!x.isFinite || !y.isFinite || !zoom.isFinite || zoom <= 0) return null;
    return CanvasViewport(x: x, y: y, zoom: zoom);
  }

  @override
  bool operator ==(Object other) =>
      other is CanvasViewport &&
      other.x == x &&
      other.y == y &&
      other.zoom == zoom;

  @override
  int get hashCode => Object.hash(x, y, zoom);
}

/// `ui.canvas.hint` payload.
class CanvasHintEvent {
  const CanvasHintEvent({required this.surfaceId, this.select, this.viewport});

  final String surfaceId;
  final List<String>? select;
  final CanvasViewport? viewport;

  static CanvasHintEvent? parse(Map<String, dynamic> data) {
    final surfaceId = data['surface_id'];
    if (surfaceId is! String || surfaceId.isEmpty) return null;
    final select = data['select'];
    List<String>? ids;
    if (select is List) {
      if (!select.every((id) => id is String)) return null;
      ids = List<String>.from(select);
    }
    return CanvasHintEvent(
      surfaceId: surfaceId,
      select: ids,
      viewport: CanvasViewport.parse(data['viewport']),
    );
  }
}

/// The page's `action` names (contract section 4), and the keys of the
/// `context` the app sends with the matching `ui.surface.action`.
abstract final class CanvasAction {
  static const openRef = 'open_ref';
  static const startThread = 'start_thread';
  static const askAbout = 'ask_about';

  static Map<String, dynamic> context({
    required String elementId,
    required String label,
  }) => {'element_id': elementId, 'label': label};
}
