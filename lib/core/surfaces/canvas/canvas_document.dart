/// The canvas document and its operations, in pure Dart.
///
/// The same rules as the gateway's `ui_surfaces/canvas.py`: a document is a
/// JSON object, a batch is a list, and [CanvasDocument.apply] returns a new
/// document or throws [CanvasOpRefused], leaving its input untouched. Only
/// what the contract defines is checked. Unknown kinds, unknown fields,
/// `data` and `engine_data` are carried through exactly as they came: the
/// JSON maps are kept, with their key order, and never rebuilt from typed
/// fields.
library;

import 'dart:convert';

import 'canvas_wire.dart';

/// Why a batch was refused. The names are the gateway's `reason` values.
class CanvasOpRefused implements Exception {
  const CanvasOpRefused(
    this.reason, {
    this.message = '',
    this.index,
    this.elementId,
    this.limit,
  });

  final CanvasRefusalReason reason;
  final String message;

  /// The position of the offending operation in the batch.
  final int? index;
  final String? elementId;

  /// `limit_exceeded`: the limit's name.
  final String? limit;

  CanvasOpRefused _at(int at) => CanvasOpRefused(
    reason,
    message: message,
    index: index ?? at,
    elementId: elementId,
    limit: limit,
  );

  @override
  String toString() =>
      'CanvasOpRefused(${reason.wire}${index == null ? '' : ' at $index'})';
}

class _Invalid implements Exception {
  const _Invalid(this.message);
  final String message;
}

/// The six kinds the contract defines. Any other kind is legal and kept.
abstract final class CanvasKind {
  static const node = 'node';
  static const note = 'note';
  static const image = 'image';
  static const group = 'group';
  static const card = 'card';
  static const edge = 'edge';
  static const known = [node, note, image, group, card, edge];
}

/// One element, read from its JSON object without copying it.
extension type const CanvasElement(Map<String, dynamic> json) {
  String get id => json['id'] is String ? json['id'] as String : '';
  String get kind => json['kind'] is String ? json['kind'] as String : '';
  String get label => json['label'] is String ? json['label'] as String : '';

  bool get isEdge => kind == CanvasKind.edge;
  bool get isKnownKind => CanvasKind.known.contains(kind);

  num? _num(String key) {
    final value = json[key];
    return value is num && value.isFinite ? value : null;
  }

  /// Whether the element has a drawable box.
  bool get hasBox =>
      !isEdge &&
      _num('x') != null &&
      _num('y') != null &&
      _num('w') != null &&
      _num('h') != null;

  double get x => (_num('x') ?? 0).toDouble();
  double get y => (_num('y') ?? 0).toDouble();
  double get w => (_num('w') ?? 0).toDouble();
  double get h => (_num('h') ?? 0).toDouble();

  String? get parent =>
      json['parent'] is String ? json['parent'] as String : null;
  String get tone =>
      json['tone'] is String ? json['tone'] as String : 'neutral';
  String get shape => json['shape'] is String ? json['shape'] as String : 'box';
  String? get imageId =>
      json['image_id'] is String ? json['image_id'] as String : null;
  String? get source =>
      json['source'] is String ? json['source'] as String : null;
  String? get target =>
      json['target'] is String ? json['target'] as String : null;
  bool get directed =>
      json['directed'] is bool ? json['directed'] as bool : true;

  /// A card's `ref.kind` and `ref.id`, when it has both.
  ({String kind, String id})? get ref {
    final ref = json['ref'];
    if (ref is! Map) return null;
    final kind = ref['kind'], id = ref['id'];
    if (kind is! String || id is! String || kind.isEmpty || id.isEmpty) {
      return null;
    }
    return (kind: kind, id: id);
  }
}

/// A fact's text as plain text. The gateway copies a thread's goal or a
/// bead's description, which may be written with Markdown emphasis; a card
/// shows text only, so the markers are dropped and the words kept.
String canvasPlainText(String text) => text
    .replaceAll(RegExp(r'^\s{0,3}#{1,6}\s+', multiLine: true), '')
    .replaceAllMapped(RegExp(r'\*\*([^\n]+?)\*\*'), (m) => m[1]!)
    .replaceAllMapped(RegExp(r'(?<!\w)__([^\n]+?)__(?!\w)'), (m) => m[1]!)
    .replaceAllMapped(RegExp(r'`([^`\n]+)`'), (m) => m[1]!)
    .replaceAllMapped(
      RegExp(r'(?<![\w*])\*(?!\s)([^*\n]+?)(?<!\s)\*(?![\w*])'),
      (m) => m[1]!,
    )
    .replaceAllMapped(
      RegExp(r'(?<!\w)_(?!\s)([^_\n]+?)(?<!\s)_(?!\w)'),
      (m) => m[1]!,
    )
    .replaceAll('**', '');

/// What a `card` shows: the current state of the thing it refers to, as the
/// gateway read it. Never part of the document.
class CanvasFact {
  const CanvasFact({
    this.title,
    this.status = 'unknown',
    this.detail,
    this.progress,
    this.readAt,
    this.stale = true,
  });

  /// The fact of a card with no entry: drawn as stale.
  static const missing = CanvasFact();

  final String? title;
  final String status;
  final String? detail;
  final double? progress;

  /// When the object was last read successfully (UTC), if it ever was.
  final DateTime? readAt;
  final bool stale;

  static const statuses = {
    'running',
    'waiting',
    'done',
    'failed',
    'open',
    'closed',
    'unknown',
  };

  static CanvasFact parse(Object? raw) {
    if (raw is! Map) return missing;
    final status = raw['status'];
    final progress = raw['progress'];
    final readAt = raw['read_at'];
    return CanvasFact(
      title: raw['title'] is String
          ? canvasPlainText(raw['title'] as String)
          : null,
      status: status is String && statuses.contains(status)
          ? status
          : 'unknown',
      detail: raw['detail'] is String
          ? canvasPlainText(raw['detail'] as String)
          : null,
      progress: progress is num && progress.isFinite
          ? progress.toDouble().clamp(0.0, 1.0)
          : null,
      readAt: readAt is String ? DateTime.tryParse(readAt)?.toUtc() : null,
      // Only an explicit `false` is fresh.
      stale: raw['stale'] != false,
    );
  }
}

/// The transient hints found in a batch: not operations on the document.
class CanvasHints {
  const CanvasHints({this.select, this.viewport});
  final List<String>? select;
  final CanvasViewport? viewport;
  bool get isEmpty => select == null && viewport == null;
}

/// A batch's outcome.
class CanvasApplied {
  const CanvasApplied({
    required this.document,
    required this.ops,
    required this.hints,
  });

  final CanvasDocument document;

  /// The document operations as applied: hints left out, a `create`
  /// carrying the element as stored.
  final List<Map<String, dynamic>> ops;
  final CanvasHints hints;
}

final RegExp _elementId = RegExp(r'^[a-z][a-z0-9_]{0,47}$');
final RegExp _imageRef = RegExp(r'^[A-Za-z0-9_-]{1,128}$');
const _tones = ['neutral', 'ok', 'warn', 'bad', 'info'];
const _shapes = ['box', 'pill', 'diamond'];

Object? _deepCopy(Object? value) {
  if (value is Map) {
    return <String, dynamic>{
      for (final entry in value.entries)
        entry.key as String: _deepCopy(entry.value),
    };
  }
  if (value is List) return [for (final item in value) _deepCopy(item)];
  return value;
}

bool _number(Object? value) => value is num && value.isFinite;

int _utf8Length(Object? json) => utf8.encode(jsonEncode(json)).length;

/// Key names the canvas page refuses anywhere in a document: assigning them
/// on a JavaScript object reaches its prototype.
const canvasUnsafeKeys = {'__proto__', 'constructor', 'prototype'};

/// Levels of JSON the canvas page accepts inside one element, or inside
/// `engine_data` (the value itself is level 1).
const canvasMaxNesting = 16;

/// Why a JSON value is over [maxDepth] levels or holds an unsafe key, or
/// `null`. Walked without recursion.
String? _nestingProblem(Object? root, {int maxDepth = canvasMaxNesting}) {
  final stack = <(Object?, int)>[(root, 1)];
  while (stack.isNotEmpty) {
    final (value, depth) = stack.removeLast();
    if (value is! Map && value is! List) continue;
    if (depth > maxDepth) return 'too_deep';
    if (value is Map) {
      for (final entry in value.entries) {
        if (entry.key is! String) return 'key';
        if (canvasUnsafeKeys.contains(entry.key)) return 'unsafe_key';
        stack.add((entry.value, depth + 1));
      }
    } else if (value is List) {
      for (final item in value) {
        stack.add((item, depth + 1));
      }
    }
  }
  return null;
}

/// Why the canvas [raw] document is not shown, as a short code for the log,
/// or `null` when it is within the bounds every party applies: the
/// contract's limits (elements, label length, `data` bytes, document
/// bytes) and the page's (nesting depth, no prototype-named key). The
/// gateway refuses the first group itself; a client checks all the same,
/// and shows the fallback rather than hand the page a document it drops.
String? canvasDocumentProblem(Object? raw) {
  if (raw is! Map) return 'not_a_document';
  final elements = raw['elements'];
  if (elements is! List) return 'not_a_document';
  if (elements.length > CanvasLimits.maxElements) return 'too_many_elements';
  for (final key in raw.keys) {
    if (key is! String) return 'key';
    if (canvasUnsafeKeys.contains(key)) return 'unsafe_key';
  }
  for (final element in elements) {
    if (element is! Map) return 'not_a_document';
    final nesting = _nestingProblem(element);
    if (nesting != null) return nesting;
    final label = element['label'];
    if (label is String && label.runes.length > CanvasLimits.maxLabelChars) {
      return 'label_too_long';
    }
  }
  final engineData = raw['engine_data'];
  if (engineData != null) {
    final nesting = _nestingProblem(engineData);
    if (nesting != null) return nesting;
  }
  try {
    for (final element in elements) {
      final data = (element as Map)['data'];
      if (data is Map && _utf8Length(data) > CanvasLimits.maxDataBytes) {
        return 'data_too_large';
      }
    }
    if (_utf8Length(raw) > CanvasLimits.maxDocumentBytes) {
      return 'document_too_large';
    }
  } catch (_) {
    return 'not_json';
  }
  return null;
}

/// A canvas document: `{"schema": 1, "elements": [...], "engine_data"?}`.
///
/// Immutable from the outside. [json] is the document as it would be sent:
/// encoding it gives the compact form the limits are counted on.
class CanvasDocument {
  CanvasDocument._(this.json);

  static const schema = 1;

  /// An empty document.
  factory CanvasDocument.empty() =>
      CanvasDocument._({'schema': schema, 'elements': <dynamic>[]});

  /// Reads a document. Returns `null` for anything that is not one: another
  /// schema, no element list, or an element that is not a JSON object with
  /// a string `id` and `kind`. Nothing else is checked here, and nothing is
  /// changed or dropped.
  static CanvasDocument? parse(Object? raw) {
    if (raw is! Map) return null;
    if (raw['schema'] != schema) return null;
    final elements = raw['elements'];
    if (elements is! List) return null;
    for (final element in elements) {
      if (element is! Map ||
          element['id'] is! String ||
          element['kind'] is! String) {
        return null;
      }
      if (element.keys.any((key) => key is! String)) return null;
    }
    if (raw.keys.any((key) => key is! String)) return null;
    return CanvasDocument._(_deepCopy(raw)! as Map<String, dynamic>);
  }

  /// The `document` of a canvas surface payload.
  static CanvasDocument? ofPayload(Map<String, dynamic>? payload) =>
      parse(payload?['document']);

  final Map<String, dynamic> json;

  List<CanvasElement>? _elements;

  /// Every element, in document order.
  List<CanvasElement> get elements => _elements ??= List.unmodifiable([
    for (final element in json['elements'] as List)
      CanvasElement(element as Map<String, dynamic>),
  ]);

  bool get isEmpty => elements.isEmpty;

  CanvasElement? element(String id) {
    for (final element in elements) {
      if (element.id == id) return element;
    }
    return null;
  }

  Iterable<CanvasElement> get edges => elements.where((e) => e.isEdge);
  Iterable<CanvasElement> get cards =>
      elements.where((e) => e.kind == CanvasKind.card);

  /// Distinct `image_id` values in use, in document order.
  List<String> get imageIds {
    final seen = <String>{};
    return [
      for (final element in elements)
        if (element.kind == CanvasKind.image &&
            element.imageId != null &&
            seen.add(element.imageId!))
          element.imageId!,
    ];
  }

  /// The size the document limit is counted on: compact UTF-8 JSON.
  int get byteLength => _utf8Length(json);

  /// A deep copy of [json], safe to hand to code that may change it.
  Map<String, dynamic> toJson() => _deepCopy(json)! as Map<String, dynamic>;

  /// Checks the limits and every element as the gateway does. Throws
  /// [CanvasOpRefused].
  void check() {
    final byId = <String, Map<String, dynamic>>{};
    final engineData = json['engine_data'];
    if (json.containsKey('engine_data') && engineData is! Map) {
      throw const CanvasOpRefused(
        CanvasRefusalReason.invalidOp,
        message: 'engine_data must be a JSON object',
      );
    }
    try {
      for (final element in elements) {
        _checkCommon(element.json);
        _checkKind(element.json);
        if (byId.containsKey(element.id)) {
          throw CanvasOpRefused(
            CanvasRefusalReason.duplicateElement,
            elementId: element.id,
          );
        }
        byId[element.id] = element.json;
      }
      for (final element in elements) {
        _checkLinks(element.json, byId);
      }
    } on _Invalid catch (invalid) {
      throw CanvasOpRefused(
        CanvasRefusalReason.invalidOp,
        message: invalid.message,
      );
    }
    _checkSize(json);
  }

  /// [ops] applied to a copy of this document, all or nothing.
  CanvasApplied apply(List<Object?> ops) {
    if (ops.length > CanvasLimits.maxOpsPerBatch) {
      throw const CanvasOpRefused(
        CanvasRefusalReason.limitExceeded,
        limit: CanvasLimits.opsPerBatch,
      );
    }
    final result = toJson();
    final elements = (result['elements'] as List).cast<Map<String, dynamic>>();
    final byId = {
      for (final element in elements) element['id'] as String: element,
    };
    final applied = <Map<String, dynamic>>[];
    List<String>? select;
    CanvasViewport? viewport;
    for (var index = 0; index < ops.length; index++) {
      final op = ops[index];
      try {
        if (op is! Map || op['op'] is! String) {
          throw const _Invalid('an operation is a JSON object with "op"');
        }
        final typed = <String, dynamic>{
          for (final entry in op.entries)
            if (entry.key is String) entry.key as String: entry.value,
        };
        switch (typed['op'] as String) {
          case 'select':
            final ids = typed['ids'];
            if (ids is! List ||
                ids.length > CanvasLimits.maxElements ||
                !ids.every((id) => id is String)) {
              throw const _Invalid('select needs ids: a list of element ids');
            }
            select = List<String>.from(ids);
          case 'set_viewport':
            final parsed = CanvasViewport.parse(typed);
            if (parsed == null) {
              throw const _Invalid(
                'set_viewport needs numbers x, y and a zoom above 0',
              );
            }
            viewport = parsed;
          case 'create':
            applied.add(_create(typed, elements, byId));
          case 'connect':
            applied.add(_connect(typed, elements, byId));
          case 'update':
            applied.add(_update(typed, byId));
          case 'delete':
            applied.add(_delete(typed, elements, byId));
          case 'set_engine_data':
            // Replaces the engine's private block whole; null removes it
            // (contract C2). It changes no element.
            if (!typed.containsKey('engine_data')) {
              throw const _Invalid('set_engine_data needs engine_data');
            }
            final block = typed['engine_data'];
            if (block == null) {
              result.remove('engine_data');
            } else if (block is Map &&
                block.keys.every((key) => key is String)) {
              result['engine_data'] = _deepCopy(block);
            } else {
              throw const _Invalid('engine_data must be a JSON object or null');
            }
            applied.add({'op': 'set_engine_data', 'engine_data': block});
          default:
            throw const _Invalid('unknown op');
        }
      } on _Invalid catch (invalid) {
        throw CanvasOpRefused(
          CanvasRefusalReason.invalidOp,
          message: invalid.message,
          index: index,
        );
      } on CanvasOpRefused catch (refused) {
        throw refused._at(index);
      }
    }
    if (applied.isNotEmpty) _checkSize(result);
    return CanvasApplied(
      document: CanvasDocument._(result),
      ops: applied,
      hints: CanvasHints(select: select, viewport: viewport),
    );
  }

  /// Whether [ops] holds anything but hints.
  static bool hasDocumentOps(List<Object?> ops) => ops.any(
    (op) => op is Map && op['op'] != 'select' && op['op'] != 'set_viewport',
  );

  // ── checks ─────────────────────────────────────────────────────────────

  static void _checkSize(Map<String, dynamic> document) {
    if ((document['elements'] as List).length > CanvasLimits.maxElements) {
      throw const CanvasOpRefused(
        CanvasRefusalReason.limitExceeded,
        limit: CanvasLimits.elements,
      );
    }
    if (_utf8Length(document) > CanvasLimits.maxDocumentBytes) {
      throw const CanvasOpRefused(
        CanvasRefusalReason.limitExceeded,
        limit: CanvasLimits.documentBytes,
      );
    }
  }

  static void _checkCommon(Map<String, dynamic> element) {
    final id = element['id'];
    if (id is! String || !_elementId.hasMatch(id)) {
      throw const _Invalid(
        'id must be a lowercase letter, then up to 47 lowercase letters, '
        'digits or underscores',
      );
    }
    final kind = element['kind'];
    if (kind is! String || kind.isEmpty) {
      throw const _Invalid('kind must be a non-empty string');
    }
    final label = element['label'];
    if (label is! String || label.runes.length > CanvasLimits.maxLabelChars) {
      throw const _Invalid('label must be a string of at most 500 characters');
    }
    if (element.containsKey('data')) {
      final data = element['data'];
      if (data is! Map || _utf8Length(data) > CanvasLimits.maxDataBytes) {
        throw const _Invalid(
          'data must be a JSON object of at most 2048 bytes',
        );
      }
    }
  }

  static void _checkKind(Map<String, dynamic> element) {
    final kind = element['kind'] as String;
    if (!CanvasKind.known.contains(kind)) return;
    if (kind == CanvasKind.edge) {
      for (final end in const ['source', 'target']) {
        final value = element[end];
        if (value is! String || value.isEmpty) {
          throw _Invalid('an edge needs $end: the id of an element');
        }
      }
      if (element.containsKey('directed') && element['directed'] is! bool) {
        throw const _Invalid('directed must be true or false');
      }
      return;
    }
    for (final key in const ['x', 'y', 'w', 'h']) {
      if (!_number(element[key])) throw _Invalid('$key must be a number');
    }
    if ((element['w'] as num) < 0 || (element['h'] as num) < 0) {
      throw const _Invalid('w and h must not be negative');
    }
    if (element.containsKey('parent')) {
      final parent = element['parent'];
      if (parent is! String || parent.isEmpty) {
        throw const _Invalid('parent must be the id of a group');
      }
    }
    void choice(String key, List<String> choices) {
      if (element.containsKey(key) && !choices.contains(element[key])) {
        throw _Invalid('$key must be one of ${choices.join(', ')}');
      }
    }

    if (kind == CanvasKind.node || kind == CanvasKind.note) {
      choice('tone', _tones);
    }
    if (kind == CanvasKind.node) choice('shape', _shapes);
    if (kind == CanvasKind.image) {
      final imageId = element['image_id'];
      if (imageId is! String || !_imageRef.hasMatch(imageId)) {
        throw const _Invalid('an image needs image_id');
      }
      if (element.containsKey('alt') && element['alt'] is! String) {
        throw const _Invalid('alt must be a string');
      }
    }
    if (kind == CanvasKind.card) {
      final ref = element['ref'];
      if (ref is! Map ||
          ref['kind'] is! String ||
          (ref['kind'] as String).isEmpty ||
          ref['id'] is! String ||
          (ref['id'] as String).isEmpty ||
          (ref['id'] as String).runes.length > 1024) {
        throw const _Invalid('a card needs ref: {"kind", "id"}');
      }
    }
  }

  static void _checkLinks(
    Map<String, dynamic> element,
    Map<String, Map<String, dynamic>> byId,
  ) {
    final kind = element['kind'] as String;
    if (kind == CanvasKind.edge) {
      for (final end in const ['source', 'target']) {
        final other = byId[element[end]];
        if (other == null) {
          throw CanvasOpRefused(
            CanvasRefusalReason.unknownElement,
            elementId: element[end] as String,
          );
        }
        if (other['kind'] == CanvasKind.edge) {
          throw _Invalid('$end must not be an edge');
        }
      }
      return;
    }
    if (!CanvasKind.known.contains(kind) || !element.containsKey('parent')) {
      return;
    }
    final parent = byId[element['parent']];
    if (parent == null) {
      throw CanvasOpRefused(
        CanvasRefusalReason.unknownElement,
        elementId: element['parent'] as String,
      );
    }
    final parentKind = parent['kind'];
    final allowed =
        parentKind == CanvasKind.group ||
        (kind == CanvasKind.note && parentKind == CanvasKind.image) ||
        !CanvasKind.known.contains(parentKind);
    if (!allowed) {
      throw const _Invalid('parent must be a group (or, for a note, an image)');
    }
    final seen = <Object?>{element['id']};
    Map<String, dynamic>? cursor = parent;
    while (cursor != null) {
      if (!seen.add(cursor['id'])) {
        throw const _Invalid('parent would make a loop');
      }
      final next = cursor['parent'];
      cursor = next is String ? byId[next] : null;
    }
  }

  // ── operations ─────────────────────────────────────────────────────────

  static Map<String, dynamic> _target(
    Map<String, dynamic> op,
    Map<String, Map<String, dynamic>> byId,
  ) {
    final id = op['id'];
    if (id is! String || id.isEmpty) throw _Invalid('${op['op']} needs id');
    final element = byId[id];
    if (element == null) {
      throw CanvasOpRefused(CanvasRefusalReason.unknownElement, elementId: id);
    }
    return element;
  }

  static Map<String, dynamic> _add(
    List<Map<String, dynamic>> elements,
    Map<String, Map<String, dynamic>> byId,
    Map<String, dynamic> element,
  ) {
    // A create without a label is stored with an empty one.
    element.putIfAbsent('label', () => '');
    _checkCommon(element);
    final id = element['id'] as String;
    if (byId.containsKey(id)) {
      throw CanvasOpRefused(
        CanvasRefusalReason.duplicateElement,
        elementId: id,
      );
    }
    _checkKind(element);
    _checkLinks(element, {...byId, id: element});
    elements.add(element);
    byId[id] = element;
    return element;
  }

  static Map<String, dynamic> _create(
    Map<String, dynamic> op,
    List<Map<String, dynamic>> elements,
    Map<String, Map<String, dynamic>> byId,
  ) {
    final element = op['element'];
    if (element is! Map || element.keys.any((key) => key is! String)) {
      throw const _Invalid('create needs element: a JSON object');
    }
    final stored = _add(
      elements,
      byId,
      _deepCopy(element)! as Map<String, dynamic>,
    );
    return {'op': 'create', 'element': _deepCopy(stored)};
  }

  static Map<String, dynamic> _connect(
    Map<String, dynamic> op,
    List<Map<String, dynamic>> elements,
    Map<String, Map<String, dynamic>> byId,
  ) {
    final edge = <String, dynamic>{
      for (final entry in op.entries)
        if (entry.key != 'op') entry.key: _deepCopy(entry.value),
    };
    edge['kind'] = CanvasKind.edge;
    _add(elements, byId, edge);
    return {
      'op': 'connect',
      for (final entry in edge.entries)
        if (entry.key != 'kind') entry.key: _deepCopy(entry.value),
    };
  }

  static Map<String, dynamic> _update(
    Map<String, dynamic> op,
    Map<String, Map<String, dynamic>> byId,
  ) {
    final element = _target(op, byId);
    final patch = op['patch'];
    if (patch is! Map || patch.keys.any((key) => key is! String)) {
      throw const _Invalid('update needs patch: a JSON object');
    }
    if (patch.containsKey('id') || patch.containsKey('kind')) {
      throw const _Invalid('a patch may not change id or kind');
    }
    for (final entry in patch.entries) {
      if (entry.value == null) {
        element.remove(entry.key);
      } else {
        element[entry.key as String] = _deepCopy(entry.value);
      }
    }
    _checkCommon(element);
    _checkKind(element);
    _checkLinks(element, byId);
    return {'op': 'update', 'id': element['id'], 'patch': _deepCopy(patch)};
  }

  static Map<String, dynamic> _delete(
    Map<String, dynamic> op,
    List<Map<String, dynamic>> elements,
    Map<String, Map<String, dynamic>> byId,
  ) {
    final gone = _target(op, byId)['id'] as String;
    elements.removeWhere(
      (element) =>
          element['id'] == gone ||
          (element['kind'] == CanvasKind.edge &&
              (element['source'] == gone || element['target'] == gone)),
    );
    for (final element in elements) {
      if (element['parent'] == gone) element.remove('parent');
    }
    byId
      ..clear()
      ..addEntries(elements.map((e) => MapEntry(e['id'] as String, e)));
    return {'op': 'delete', 'id': gone};
  }
}

const _plurals = {
  'node': 'nodes',
  'note': 'notes',
  'image': 'images',
  'group': 'groups',
  'card': 'cards',
  'edge': 'edges',
};

/// A short plain-text account of a canvas: the text the gateway writes as
/// `fallback_text` after an edit (`canvas.py::summary`). A patch never
/// carries the fallback text, so the app writes the same sentence for its
/// own copy.
String canvasSummary(String title, CanvasDocument document) {
  final elements = document.elements;
  if (elements.isEmpty) return 'Canvas "$title": empty.';
  final counts = <String, int>{};
  for (final element in elements) {
    final kind = element.isKnownKind ? element.kind : 'other';
    counts[kind] = (counts[kind] ?? 0) + 1;
  }
  final parts = [
    for (final kind in CanvasKind.known)
      if (counts[kind] case final count?)
        '$count ${count == 1 ? kind : _plurals[kind]}',
    if (counts['other'] case final other?) '$other other',
  ];
  final labels = <String>[];
  for (final element in elements) {
    if (element.isEdge || element.label.trim().isEmpty) continue;
    final flat = element.label.trim().split(RegExp(r'\s+')).join(' ');
    final runes = flat.runes.toList();
    labels.add(runes.length > 60 ? String.fromCharCodes(runes.take(60)) : flat);
    if (labels.length == 10) break;
  }
  final text = 'Canvas "$title": ${parts.join(', ')}.';
  return labels.isEmpty ? text : '$text Labels: ${labels.join('; ')}.';
}

/// The facts of a canvas payload by card id. Entries are replaced whole,
/// never merged field by field.
Map<String, dynamic> canvasFactsOfPayload(Map<String, dynamic>? payload) {
  final facts = payload?['facts'];
  if (facts is! Map) return const {};
  return {
    for (final entry in facts.entries)
      if (entry.key is String) entry.key as String: entry.value,
  };
}
