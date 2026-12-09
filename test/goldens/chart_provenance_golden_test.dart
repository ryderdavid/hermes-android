import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';

import '../support/a2ui_harness.dart';
import '../support/catalog_payloads.dart';
import 'golden_harness.dart';

/// Honest numbers (openspec `hermes-catalog-v1-1`, tasks 2.2-2.3): the
/// source chip, dashed estimates and interval bands, drawn by the real
/// renderer inside the surface card, across the theme matrix.
Widget _page(List<SurfaceEnvelope> surfaces) => Scaffold(
  appBar: AppBar(title: const Text('Honest numbers')),
  body: ListView(
    padding: const EdgeInsets.symmetric(vertical: 8),
    children: [for (final surface in surfaces) a2uiSurfaceCard(surface)],
  ),
);

final _pages = <String, List<SurfaceEnvelope> Function()>{
  // A measured history and an estimated forecast with a 90% band.
  'forecast': () => [forecastChartSurface()],
  // Made-up bars, and a version 1 chart that states no source.
  'illustrative_and_v1': () => [illustrativeBarSurface(), pieChartSurface()],
  // The chip on Metric and Sparkline.
  'metric_sparkline': () => [honestMetricsSurface()],
};

void main() {
  for (final variant in goldenMatrix) {
    for (final entry in _pages.entries) {
      testWidgets('chart_provenance ${entry.key} ${variant.name}', (
        tester,
      ) async {
        await pumpGolden(
          tester,
          _page(entry.value()),
          variant: variant,
          size: goldenPhoneSize,
        );
        expect(find.byKey(const Key('surface-card-fallback')), findsNothing);
        expect(tester.takeException(), isNull);
        await matchGolden(
          tester,
          'surfaces/chart_provenance_${entry.key}_${variant.name}.png',
        );
      });
    }
  }
}
