import '../../trusted_host/trusted_host_messages.dart';

/// The bundled Vega-Lite page, built from `web/vega_lite` (its CONTRACT.md).
const vegaLitePageAsset = 'assets/vega_lite/index.html';

/// The Vega-Lite page's messages to the app (`web/vega_lite/CONTRACT.md`),
/// checked again in Dart after the native view's type gate.
class VegaLitePageProtocol extends TrustedHostPageProtocol {
  const VegaLitePageProtocol();

  /// Keep in step with the page's `src/bridge.ts`.
  static const List<String> types = ['ready', 'rendered', 'error'];

  @override
  List<String> get pageTypes => types;

  @override
  Map<String, dynamic>? fields(String type, Map<String, dynamic> m) {
    switch (type) {
      case 'ready':
        final engine = m['engine'];
        final version = m['engine_version'];
        if (engine != 'vega_lite' || !_short(version)) return null;
        return {'engine': engine, 'engine_version': version};
      case 'rendered':
        final surface = m['surface_id'];
        final revision = m['revision'];
        final width = m['width'];
        final height = m['height'];
        if (!_short(surface) || revision is! int || revision < 1) return null;
        if (width is! int || height is! int || width < 0 || height < 0) {
          return null;
        }
        return {
          'surface_id': surface,
          'revision': revision,
          'width': width,
          'height': height,
        };
      case 'error':
        final message = m['message'];
        final surface = m['surface_id'];
        if (!_short(message)) return null;
        if (surface != null && !_short(surface)) return null;
        return {'message': message, 'surface_id': ?surface};
    }
    return null;
  }

  static bool _short(Object? v) =>
      v is String && v.isNotEmpty && v.length <= 128;
}

/// The page's `render` message for [surfaceId] at [revision]: the wrapper,
/// the Hermes theme ([vegaLiteTheme]) and whether it is the live view or
/// the inline poster.
Map<String, dynamic> vegaLiteRenderMessage({
  required String surfaceId,
  required int revision,
  required Map<String, dynamic> payload,
  required Map<String, dynamic> theme,
  required bool poster,
}) => {
  'type': 'render',
  'surface_id': surfaceId,
  'revision': revision,
  'mode': poster ? 'poster' : 'live',
  'payload': payload,
  'theme': theme,
};
