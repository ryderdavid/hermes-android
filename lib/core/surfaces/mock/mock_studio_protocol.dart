import '../../trusted_host/trusted_host_messages.dart';
import 'mock_wire.dart';

/// The Studio page's messages to the app (`web/mock_studio/CONTRACT.md`),
/// checked again in Dart after the native view's type gate.
class MockStudioPageProtocol extends TrustedHostPageProtocol {
  const MockStudioPageProtocol();

  /// Keep in step with the page's `src/bridge.ts`.
  static const List<String> types = ['ready', 'rendered', 'pick', 'error'];

  static final RegExp _mid = RegExp(r'^[a-z][a-z0-9_-]{0,47}$');
  static const int maxLabel = 200;
  static const int maxParts = 400;

  @override
  List<String> get pageTypes => types;

  @override
  Map<String, dynamic>? fields(String type, Map<String, dynamic> m) {
    switch (type) {
      case 'ready':
        final engine = m['engine'];
        final version = m['engine_version'];
        if (engine != 'mock_studio' || !_short(version)) return null;
        return {'engine': engine, 'engine_version': version};
      case 'rendered':
        final surface = m['surface_id'];
        final revision = m['revision'];
        final path = m['path'];
        final parts = m['parts'];
        if (!_short(surface) || revision is! int || revision < 1) return null;
        if (path != 'adopted' && path != 'inline') return null;
        if (parts is! List || parts.length > maxParts) return null;
        final checked = <Map<String, String>>[];
        for (final part in parts) {
          if (part is! Map) return null;
          final mid = part['mid'];
          final label = part['label'];
          if (!_isMid(mid) || !_label(label)) return null;
          checked.add({'mid': mid as String, 'label': label as String});
        }
        return {
          'surface_id': surface,
          'revision': revision,
          'path': path,
          'parts': checked,
        };
      case 'pick':
        final surface = m['surface_id'];
        final mid = m['mid'];
        final label = m['label'];
        final box = m['box'];
        if (!_short(surface) || !_isMid(mid) || !_label(label)) return null;
        if (box is! Map) return null;
        final x = box['x'], y = box['y'], w = box['w'], h = box['h'];
        if (![x, y, w, h].every((v) => v is num && v.isFinite)) return null;
        // On the artboard the page names the frame tapped (design MS8b).
        final rawFrame = m['frame'];
        final frame = MockFrame.fromWire(rawFrame);
        if (rawFrame != null && frame == null) return null;
        return {
          'surface_id': surface,
          'mid': mid,
          'label': label,
          'box': {'x': x, 'y': y, 'w': w, 'h': h},
          'frame': ?frame?.toWire(),
        };
      case 'error':
        final message = m['message'];
        if (!_short(message)) return null;
        return {'message': message};
    }
    return null;
  }

  static bool _isMid(Object? v) => v is String && _mid.hasMatch(v);

  static bool _label(Object? v) => v is String && v.length <= maxLabel;

  static bool _short(Object? v) =>
      v is String && v.isNotEmpty && v.length <= 128;
}
