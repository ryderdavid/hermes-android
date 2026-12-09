import 'package:material_ui/material_ui.dart';

import '../a2ui/hermes_support.dart';

/// `#rrggbb` of [color]; the page takes opaque colours only.
String vegaLiteHex(Color color) =>
    '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

/// How many categories get their own colour: the six series colours, then
/// the same mixed toward the surface, as a pie's slices are.
const int vegaLiteCategoryColors = 12;

/// The Hermes Vega-Lite theme (hermes-catalog-v1-1 design, C3-D9b): the
/// app's look as a Vega-Lite `config`, so a view draws like a catalog
/// `Chart` unless its spec says otherwise. It is the base config of every
/// view, poster and live; the spec's own `config` and explicit encoding
/// colours merge on top (Vega-Lite's compile does that).
///
/// Built from [theme] alone: the colour scheme, [HermesTokens] through the
/// catalog's series palette ([hermesSeriesColorsOf], in its order), and
/// the text styles the catalog chart uses (`labelSmall` in
/// `onSurfaceVariant` for axis labels and titles, `labelMedium` for legend
/// labels). Like the native chart: horizontal gridlines in `outlineVariant`
/// and no vertical ones, no ticks, no frame, the legend below in square
/// swatches, 2dp lines, filled points, bars with 3dp top corners, over the
/// card's surface.
Map<String, dynamic> vegaLiteTheme(ThemeData theme) {
  final scheme = theme.colorScheme;
  // As Theme.of localizes it: the type scale's sizes under the app's
  // styles, so a theme read from a context and the same theme built
  // directly give one config.
  final text = theme.typography.englishLike.merge(theme.textTheme);
  final card = theme.cardTheme.color ?? scheme.surfaceContainerLow;
  final muted = vegaLiteHex(scheme.onSurfaceVariant);
  final ink = vegaLiteHex(scheme.onSurface);
  final grid = vegaLiteHex(scheme.outlineVariant);
  final series = [
    for (var i = 0; i < vegaLiteCategoryColors; i++)
      vegaLiteHex(hermesSliceColorOf(theme, i)),
  ];
  // The page has no web fonts (its policy loads none): the platform's sans
  // serif, at the catalog chart's sizes and weights.
  const font = 'sans-serif';
  double size(TextStyle? style, double fallback) => style?.fontSize ?? fallback;
  int weight(TextStyle? style) => (style?.fontWeight ?? FontWeight.w500).value;
  final small = text.labelSmall;
  final medium = text.labelMedium;
  final label = {
    'labelColor': muted,
    'labelFont': font,
    'labelFontSize': size(small, 11),
    'labelFontWeight': weight(small),
    'titleColor': muted,
    'titleFont': font,
    'titleFontSize': size(small, 11),
    'titleFontWeight': weight(small),
  };
  return {
    'dark': theme.brightness == Brightness.dark,
    'config': {
      'background': vegaLiteHex(card),
      'font': font,
      'padding': 4,
      'view': {'stroke': null},
      'axis': {
        ...label,
        'domainColor': grid,
        'gridColor': grid,
        'gridWidth': 1,
        'tickColor': muted,
        'ticks': false,
        'labelPadding': 6,
      },
      'axisX': {'grid': false},
      'axisY': {'domain': false},
      'legend': {
        ...label,
        'labelColor': ink,
        'labelFontSize': size(medium, 12),
        'labelFontWeight': weight(medium),
        'orient': 'bottom',
        'direction': 'horizontal',
        'symbolType': 'square',
        'symbolSize': 100,
        'symbolStrokeWidth': 0,
      },
      'header': {
        ...label,
        'labelColor': ink,
        'labelFontSize': size(medium, 12),
      },
      'title': {
        'color': ink,
        'subtitleColor': muted,
        'font': font,
        'fontSize': size(text.titleSmall, 14),
        'fontWeight': weight(text.titleSmall),
        'anchor': 'start',
      },
      'range': {
        'category': series,
        'ramp': [vegaLiteHex(scheme.surfaceContainerHighest), series.first],
        'heatmap': [vegaLiteHex(scheme.surfaceContainerHighest), series.first],
        'diverging': [
          series[5],
          vegaLiteHex(scheme.surfaceContainerHighest),
          series.first,
        ],
      },
      'mark': {'color': series.first},
      'line': {'strokeWidth': 2},
      'point': {'filled': true, 'size': 50},
      'circle': {'size': 50},
      'square': {'size': 50},
      'bar': {'cornerRadiusEnd': 3},
      'text': {'color': ink, 'font': font},
      'rule': {'color': muted},
    },
  };
}
