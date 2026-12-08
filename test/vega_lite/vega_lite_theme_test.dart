// The Hermes Vega-Lite theme (hermes-catalog-v1-1 C3-D9b): a view draws
// like a catalog Chart unless its spec says otherwise. The config comes
// from the app's theme in all six golden variants, and the page's tests
// draw with the same configs (web/vega_lite/e2e/themes/, written here with
// UPDATE_VEGA_THEMES=1).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/a2ui/hermes_support.dart';
import 'package:hermes_android/core/surfaces/vega_lite/vega_lite_theme.dart';

import '../goldens/golden_harness.dart' show goldenMatrix;

const _themes = 'web/vega_lite/e2e/themes';

void main() {
  for (final variant in goldenMatrix) {
    group(variant.name, () {
      final theme = variant.theme;
      final scheme = theme.colorScheme;
      final built = vegaLiteTheme(theme);
      final config = built['config'] as Map<String, dynamic>;

      test('the series palette is the catalog chart\'s, in order', () {
        final range = config['range'] as Map<String, dynamic>;
        final category = range['category'] as List;
        final native = hermesSeriesColorsOf(theme).map(vegaLiteHex).toList();
        expect(category.take(native.length), native);
        expect(category, hasLength(vegaLiteCategoryColors));
        expect((config['mark'] as Map)['color'], native.first);
      });

      test('axes, legend and background follow the colour roles', () {
        final axis = config['axis'] as Map<String, dynamic>;
        expect(axis['labelColor'], vegaLiteHex(scheme.onSurfaceVariant));
        expect(axis['titleColor'], vegaLiteHex(scheme.onSurfaceVariant));
        expect(axis['tickColor'], vegaLiteHex(scheme.onSurfaceVariant));
        expect(axis['gridColor'], vegaLiteHex(scheme.outlineVariant));
        expect(axis['domainColor'], vegaLiteHex(scheme.outlineVariant));
        expect(config['background'], vegaLiteHex(theme.cardTheme.color!));
        // As the native chart: horizontal gridlines only, no frame.
        expect((config['axisX'] as Map)['grid'], false);
        expect((config['view'] as Map)['stroke'], isNull);
        final legend = config['legend'] as Map<String, dynamic>;
        expect(legend['labelColor'], vegaLiteHex(scheme.onSurface));
        // The catalog chart's text styles, as Theme.of localizes them.
        final text = theme.typography.englishLike.merge(theme.textTheme);
        expect(legend['labelFontSize'], text.labelMedium!.fontSize);
        expect(axis['labelFontSize'], text.labelSmall!.fontSize);
        expect(axis['labelFontWeight'], text.labelSmall!.fontWeight!.value);
        expect(built['dark'], variant.brightness.name == 'dark');
      });

      test('the page tests draw with this config', () {
        final file = File('$_themes/${variant.name}.json');
        final text = '${const JsonEncoder.withIndent('  ').convert(built)}\n';
        if (Platform.environment['UPDATE_VEGA_THEMES'] == '1') {
          file
            ..createSync(recursive: true)
            ..writeAsStringSync(text);
        }
        expect(file.readAsStringSync(), text);
      });
    });
  }

  test('pure black and the seeds give their own configs', () {
    final configs = {
      for (final variant in goldenMatrix)
        jsonEncode(vegaLiteTheme(variant.theme)),
    };
    expect(configs, hasLength(goldenMatrix.length));
  });
}
