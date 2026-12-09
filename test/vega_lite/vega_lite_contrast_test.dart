// Contrast of a Vega-Lite view and its card (hermes-catalog-v1-1 task 7.4,
// C3-D9b), as test/catalog_v1_1_contrast_test.dart measures the catalog:
// the Material Expressive floors under hermesTheme, 4.5:1 for text and 3:1
// for needed graphics, in light, dark and pure black, blue seed and Hermes
// gold. The Hermes Vega-Lite theme's text (axis labels and titles, legend,
// headers, titles) and its six series colours are measured against the
// background it draws on; the card's own text (the source chip and the
// fallback text) as rendered. Colours seven to twelve (the series colours
// mixed toward the surface, as a pie's slices) are recorded, not held: a
// view with more than six categories is told apart by its legend too.
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/surface_renderer.dart';
import 'package:hermes_android/core/surfaces/vega_lite/vega_lite_surface_renderer.dart';
import 'package:hermes_android/core/surfaces/vega_lite/vega_lite_theme.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/widgets/surface_card.dart';
import 'package:hermes_android/l10n/app_localizations.dart';

import '../goldens/golden_harness.dart' show GoldenVariant, goldenMatrix;
import '../support/fake_html_posters.dart';
import '../vega_lite/vega_lite_support.dart';

final Map<String, double> _lowest = {};

void _record(String key, double ratio) {
  final seen = _lowest[key];
  if (seen == null || ratio < seen) _lowest[key] = ratio;
}

String _mode(GoldenVariant variant) =>
    '${variant.brightness == Brightness.light ? 'light' : 'dark'} '
    '${variant.name.split('_').last}';

Color _hex(Object? value) {
  final text = value! as String;
  return Color(0xFF000000 | int.parse(text.substring(1), radix: 16));
}

void main() {
  tearDownAll(() {
    final keys = _lowest.keys.toList()..sort();
    for (final key in keys) {
      debugPrint('contrast $key: ${_lowest[key]!.toStringAsFixed(2)}');
    }
  });

  test('the Hermes theme\'s text and series against its background', () {
    for (final variant in goldenMatrix) {
      final built = vegaLiteTheme(variant.theme);
      final config = built['config'] as Map<String, dynamic>;
      final background = _hex(config['background']);
      final mode = _mode(variant);
      Map<String, dynamic> part(String key) =>
          config[key] as Map<String, dynamic>;
      final texts = {
        'axis label': part('axis')['labelColor'],
        'axis title': part('axis')['titleColor'],
        'legend label': part('legend')['labelColor'],
        'legend title': part('legend')['titleColor'],
        'header label': part('header')['labelColor'],
        'title': part('title')['color'],
        'subtitle': part('title')['subtitleColor'],
        'text mark': part('text')['color'],
      };
      for (final MapEntry(:key, :value) in texts.entries) {
        final ratio = contrastRatio(_hex(value), background);
        _record('vega $key · text · $mode', ratio);
        expect(
          ratio,
          greaterThanOrEqualTo(4.5),
          reason: '${variant.name} $key',
        );
      }
      final category = (part('range')['category'] as List).cast<String>();
      for (final (index, colour) in category.indexed) {
        final ratio = contrastRatio(_hex(colour), background);
        _record('vega series ${index + 1} · graphic · $mode', ratio);
        if (index < 6) {
          expect(
            ratio,
            greaterThanOrEqualTo(3),
            reason: '${variant.name} series ${index + 1}',
          );
        }
      }
      // Gridlines are guides, as on the native chart: recorded.
      _record(
        'vega gridline · guide · $mode',
        contrastRatio(_hex(part('axis')['gridColor']), background),
      );
    }
  });

  for (final variant in goldenMatrix) {
    testWidgets('the card text ${variant.name}', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(412, 892);
      addTearDown(tester.view.reset);
      final theme = variant.theme;
      final envelope = simpleVegaLiteEnvelope();
      for (final posterFails in [false, true]) {
        final posters = fakePosterService(
          capturer: FakePosterCapturer(fail: posterFails),
        );
        await tester.pumpWidget(
          MaterialApp(
            key: ValueKey(posterFails),
            theme: theme,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: ListView(
                children: [
                  SurfaceCard(
                    surfaceId: envelope.surfaceId,
                    title: envelope.title,
                    fallbackText: envelope.fallbackText,
                    status: envelope.status,
                    envelope: envelope,
                    registry: SurfaceRendererRegistry([
                      VegaLiteSurfaceRenderer(posterService: posters),
                    ]),
                    onExpand: () {},
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final card = theme.cardTheme.color!;
        final scheme = theme.colorScheme;
        final mode = _mode(variant);
        Color ink(Finder text) =>
            tester.renderObject<RenderParagraph>(text).text.style!.color!;
        if (!posterFails) {
          // The chip: its label on surfaceContainerHigh, on the card.
          final chip = find.descendant(
            of: find.byKey(const Key('surface-source-chip')),
            matching: find.byType(RichText),
          );
          final ratio = contrastRatio(ink(chip), scheme.surfaceContainerHigh);
          _record('vega chip · text · $mode', ratio);
          expect(ratio, greaterThanOrEqualTo(4.5), reason: variant.name);
        } else {
          // The fallback text is selectable: its colour is the field's.
          final fallback = tester.widget<EditableText>(
            find.byWidgetPredicate(
              (w) =>
                  w is EditableText &&
                  w.controller.text == envelope.fallbackText,
            ),
          );
          final ratio = contrastRatio(fallback.style.color!, card);
          _record('vega fallback · text · $mode', ratio);
          expect(ratio, greaterThanOrEqualTo(4.5), reason: variant.name);
        }
        final title = find.descendant(
          of: find.byKey(const Key('surface-card-title')),
          matching: find.byType(RichText),
        );
        final ratio = contrastRatio(ink(title), card);
        _record('vega card title · text · $mode', ratio);
        expect(ratio, greaterThanOrEqualTo(4.5), reason: variant.name);
      }
    });
  }
}
