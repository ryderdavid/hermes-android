import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/a2ui/a2ui_surface_renderer.dart';
import 'package:hermes_android/core/surfaces/surface_renderer.dart';
import 'package:hermes_android/core/surfaces/vega_lite/vega_lite_surface_renderer.dart';
import 'package:hermes_android/core/widgets/surface_card.dart';

import '../support/a2ui_harness.dart';
import '../support/a2ui_payloads.dart';
import '../support/catalog_payloads.dart';
import '../support/fake_html_posters.dart';
import '../vega_lite/vega_lite_support.dart';
import 'golden_harness.dart';

/// A Vega-Lite view in the transcript (hermes-catalog-v1-1 task 7.4, C3-D9b)
/// under a native catalog Chart of the same numbers, so the Hermes theme's
/// match is visible: the poster card (the page's real poster in this
/// variant's theme, test/fixtures/vega_lite/posters/), its source chip and
/// the card's Expand, in every variant of the matrix.
void main() {
  final native = honestSurface('s_native_weeks', 'Median time by week', [
    a2uiCard('root', 'chart'),
    {
      ...chartComponent(
        'chart',
        'line',
        [
          chartSeries('render', [(1, 120), (2, 112), (3, 104), (4, 98)]),
          chartSeries('sync', [(1, 80), (2, 76), (3, 71), (4, 69)]),
        ],
        summary: 'render fell from 120 to 98 ms; sync from 80 to 69 ms.',
      ),
      ...honesty('measured', unit: 'ms', asOf: 'bench, 2026-12-07'),
    },
  ]);

  for (final variant in goldenMatrix) {
    testWidgets('vega_lite poster ${variant.name}', (tester) async {
      final posters = fakePosterService(
        capturer: FakePosterCapturer(png: simpleVegaLitePoster(variant.name)),
      );
      final vega = simpleVegaLiteEnvelope();
      await pumpGolden(
        tester,
        Scaffold(
          appBar: AppBar(title: const Text('Chart and Vega-Lite')),
          body: ListView(
            padding: const EdgeInsets.symmetric(vertical: 8),
            children: [
              a2uiSurfaceCard(native),
              SurfaceCard(
                surfaceId: vega.surfaceId,
                title: vega.title,
                fallbackText: vega.fallbackText,
                status: vega.status,
                envelope: vega,
                registry: SurfaceRendererRegistry([
                  A2uiSurfaceRenderer(),
                  VegaLiteSurfaceRenderer(posterService: posters),
                ]),
                onExpand: () {},
              ),
            ],
          ),
        ),
        variant: variant,
      );
      await tester.runAsync(() async {
        for (final element in find.byType(Image).evaluate()) {
          final image = element.widget as Image;
          await precacheImage(image.image, element);
        }
      });
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('surface-card-fallback')), findsNothing);
      expect(tester.takeException(), isNull);
      await matchGolden(
        tester,
        'surfaces/vega_lite_poster_${variant.name}.png',
      );
    });
  }
}
