import 'dart:convert';

/// The `vega_lite` renderer's wire format (hermes-agent `docs/ui-surfaces.md`,
/// "Vega-Lite"; openspec `hermes-catalog-v1-1`, C3-D9a). The payload is the
/// Hermes wrapper `{provenance, unit, as_of, spec}`: a Vega-Lite spec with
/// inlined data, which the gateway checked. The app only passes it to the
/// bundled Vega-Lite page.
abstract final class VegaLiteRenderer {
  static const String id = 'vega_lite';

  /// The Vega-Lite major this build draws.
  static const Set<String> versions = {'5'};

  /// The `renderers` entry of `client.capabilities.surfaces`: versions only,
  /// no catalogs.
  static Map<String, dynamic> advertisement() => {
    'versions': versions.toList(),
  };
}

/// The gateway's capability key for Vega-Lite views
/// (`session.info.capabilities`).
const vegaLiteCapabilityKey = 'ui.vega_lite';

/// One Vega-Lite view as the gateway sent it.
class VegaLitePayload {
  const VegaLitePayload({
    required this.provenance,
    required this.unit,
    required this.asOf,
    required this.spec,
    required this.raw,
  });

  /// `measured`, `estimated` or `illustrative`.
  final String provenance;
  final String unit;
  final String asOf;
  final Map<String, dynamic> spec;

  /// The wrapper as received, sent to the page unchanged.
  final Map<String, dynamic> raw;

  static const _provenance = {'measured', 'estimated', 'illustrative'};

  /// The payload, or `null` when it is not a Hermes wrapper.
  static VegaLitePayload? parse(Map<String, dynamic> raw) {
    final provenance = raw['provenance'];
    final unit = raw['unit'];
    final asOf = raw['as_of'];
    final spec = raw['spec'];
    if (provenance is! String || !_provenance.contains(provenance)) {
      return null;
    }
    if (unit is! String || unit.isEmpty || unit.length > 24) return null;
    if (asOf is! String || asOf.isEmpty || asOf.length > 40) return null;
    if (spec is! Map<String, dynamic>) return null;
    return VegaLitePayload(
      provenance: provenance,
      unit: unit,
      asOf: asOf,
      spec: spec,
      raw: raw,
    );
  }

  /// Width over height of the poster: the top view's own size when it
  /// gives numbers, else [fallback] (the envelope's size hint), else 3:2.
  /// Kept between 0.75 and 3, so a poster is never a sliver in the card.
  double aspect({double? fallback}) {
    final width = spec['width'];
    final height = spec['height'];
    final own = width is num && height is num && width > 0 && height > 0
        ? width / height
        : null;
    return (own ?? fallback ?? 1.5).clamp(0.75, 3.0).toDouble();
  }

  /// A stable text of the wrapper, for the poster's cache key.
  String get canonical => jsonEncode(raw);
}
