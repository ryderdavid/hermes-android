import 'dart:convert';

/// The bridge protocol between the app and a trusted host page, as fixed in
/// the canvas contract (section 4, "Bridge messages").
const int trustedHostProtocolVersion = 1;

/// The largest message either side accepts, in UTF-8 bytes.
const int trustedHostMaxMessageBytes = 524288;

/// Why an inbound message was dropped.
enum TrustedHostDropReason {
  oversize,
  malformed,
  version,
  channel,
  unknownType,
  schema,

  /// Dropped by the native view before it reached Dart.
  native,
}

/// A message from the page that passed every check.
class TrustedHostMessage {
  const TrustedHostMessage(this.type, this.fields);

  /// One of [TrustedHostMessageValidator.pageTypes].
  final String type;

  /// The fields the contract defines for [type], and nothing else. `v`,
  /// `channel` and `type` are not repeated here.
  final Map<String, dynamic> fields;

  @override
  String toString() => 'TrustedHostMessage($type)';
}

/// The message types a bundled page may send and the fields of each. The
/// canvas page's is [CanvasPageProtocol]; the MockStudio page has its own.
/// The same type list is given to the native view, which drops any other
/// type before it reaches Dart.
abstract class TrustedHostPageProtocol {
  const TrustedHostPageProtocol();

  /// The page-to-app message types.
  List<String> get pageTypes;

  /// The fields [type] defines, checked, and nothing else; `null` when one
  /// is missing or has the wrong shape.
  Map<String, dynamic>? fields(String type, Map<String, dynamic> message);
}

/// The canvas page's messages (canvas contract, section 4).
class CanvasPageProtocol extends TrustedHostPageProtocol {
  const CanvasPageProtocol();

  @override
  List<String> get pageTypes => TrustedHostMessageValidator.pageTypes;

  @override
  Map<String, dynamic>? fields(String type, Map<String, dynamic> message) =>
      TrustedHostMessageValidator._fields(type, message);
}

/// Checks messages from the page against the contract. Pure Dart.
///
/// A message is delivered only when it is a JSON object of at most
/// [trustedHostMaxMessageBytes] with `v` 1, this document's [channelId], a
/// known `type`, and every field of that type present with the right shape.
/// Fields the contract does not name are removed.
class TrustedHostMessageValidator {
  TrustedHostMessageValidator({
    required this.channelId,
    this.protocol = const CanvasPageProtocol(),
  });

  final String channelId;

  /// Which page this checks messages for.
  final TrustedHostPageProtocol protocol;

  /// How many messages were dropped, by reason. For debugging and tests.
  final Map<TrustedHostDropReason, int> dropped = {};

  int get droppedTotal => dropped.values.fold(0, (a, b) => a + b);

  /// The canvas page's page-to-app message types.
  static const List<String> pageTypes = [
    'ready',
    'ops',
    'selection',
    'action',
    'viewport',
    'export_result',
    'ref_options_request',
    'ui_state',
    'error',
  ];

  static const _actionNames = {'open_ref', 'start_thread', 'ask_about'};
  static const _opNames = {
    'create',
    'update',
    'delete',
    'connect',
    'select',
    'set_viewport',
  };

  void noteNativeDrop() => _drop(TrustedHostDropReason.native);

  /// The validated message, or `null` when [raw] was dropped (and counted).
  TrustedHostMessage? validate(String raw) {
    if (!withinLimit(raw)) return _drop(TrustedHostDropReason.oversize);
    final Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } catch (_) {
      return _drop(TrustedHostDropReason.malformed);
    }
    if (decoded is! Map<String, dynamic>) {
      return _drop(TrustedHostDropReason.malformed);
    }
    final v = decoded['v'];
    if (v is! int || v != trustedHostProtocolVersion) {
      return _drop(TrustedHostDropReason.version);
    }
    if (decoded['channel'] != channelId) {
      return _drop(TrustedHostDropReason.channel);
    }
    final type = decoded['type'];
    if (type is! String || !protocol.pageTypes.contains(type)) {
      return _drop(TrustedHostDropReason.unknownType);
    }
    final fields = protocol.fields(type, decoded);
    if (fields == null) return _drop(TrustedHostDropReason.schema);
    return TrustedHostMessage(type, fields);
  }

  Null _drop(TrustedHostDropReason reason) {
    dropped[reason] = (dropped[reason] ?? 0) + 1;
    return null;
  }

  static Map<String, dynamic>? _fields(String type, Map<String, dynamic> m) {
    switch (type) {
      case 'ready':
        final engine = m['engine'];
        final version = m['engine_version'];
        if (!_shortText(engine) || !_shortText(version)) return null;
        return {'engine': engine, 'engine_version': version};
      case 'ops':
        final ops = m['ops'];
        final seq = m['local_seq'];
        final base = m['base_revision'];
        if (ops is! List || ops.isEmpty || !ops.every(_isOp)) return null;
        if (!_count(seq) || !_count(base)) return null;
        return {'ops': ops, 'local_seq': seq, 'base_revision': base};
      case 'selection':
        final ids = m['ids'];
        final labels = m['labels'];
        if (ids is! List || labels is! List) return null;
        if (ids.length != labels.length) return null;
        if (!ids.every(_id) || !labels.every((l) => l is String)) return null;
        return {
          'ids': List<String>.from(ids),
          'labels': List<String>.from(labels),
        };
      case 'action':
        final name = m['name'];
        final element = m['element_id'];
        if (!_actionNames.contains(name) || !_id(element)) return null;
        return {'name': name, 'element_id': element};
      case 'viewport':
        final x = m['x'], y = m['y'], zoom = m['zoom'];
        if (!_finite(x) || !_finite(y) || !_finite(zoom)) return null;
        if ((zoom as num) <= 0) return null;
        return {'x': x, 'y': y, 'zoom': zoom};
      case 'export_result':
        final id = m['id'];
        final png = m['png_data_url'];
        if (!_shortText(id)) return null;
        if (png is! String || !png.startsWith('data:image/png;base64,')) {
          return null;
        }
        return {'id': id, 'png_data_url': png};
      case 'ref_options_request':
        final id = m['id'];
        if (!_shortText(id)) return null;
        return {'id': id};
      case 'ui_state':
        // Whether a page dialog is open, so system Back can close it first
        // (openspec android-canvas-chat-drawer, D9).
        final dialog = m['dialog'];
        if (dialog is! bool) return null;
        return {'dialog': dialog};
      case 'error':
        final message = m['message'];
        if (message is! String) return null;
        return {'message': message};
    }
    return null;
  }

  static bool _isOp(Object? op) =>
      op is Map<String, dynamic> && _opNames.contains(op['op']);

  static bool _id(Object? value) =>
      value is String && value.isNotEmpty && value.length <= 256;

  static bool _shortText(Object? value) =>
      value is String && value.isNotEmpty && value.length <= 128;

  static bool _count(Object? value) => value is int && value >= 0;

  static bool _finite(Object? value) => value is num && value.isFinite;

  /// Whether [text] is at most [trustedHostMaxMessageBytes] as UTF-8.
  static bool withinLimit(String text) {
    if (text.length > trustedHostMaxMessageBytes) return false;
    if (text.length * 3 <= trustedHostMaxMessageBytes) return true;
    return utf8.encode(text).length <= trustedHostMaxMessageBytes;
  }
}
