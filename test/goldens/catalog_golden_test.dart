import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';

import '../support/a2ui_harness.dart';
import '../support/catalog_payloads.dart';
import 'golden_harness.dart';

/// The rest of the Hermes catalog (design D11), drawn by the real renderer
/// inside the surface card, across the theme matrix.
Widget _page(List<SurfaceEnvelope> surfaces) => Scaffold(
  appBar: AppBar(title: const Text('Hermes catalog')),
  body: ListView(
    padding: const EdgeInsets.symmetric(vertical: 8),
    children: [for (final surface in surfaces) a2uiSurfaceCard(surface)],
  ),
);

final _pages = <String, (Size, List<SurfaceEnvelope> Function())>{
  'data': (
    goldenPhoneSize,
    () => [tableSurface(), barListSurface(), sparklineSurface()],
  ),
  'chart_line_bar': (
    goldenPhoneSize,
    () => [lineChartSurface(), barChartSurface()],
  ),
  'chart_scatter_pie': (
    goldenPhoneSize,
    () => [scatterChartSurface(), pieChartSurface()],
  ),
  'diagram': (goldenPhoneSize, () => [diagramSurface()]),
  'diagram_large': (goldenPhoneSize, () => [largeDiagramSurface()]),
  'option_compare': (goldenPhoneSize, () => [optionCompareSurface()]),
  'option_compare_wide': (const Size(900, 620), () => [optionCompareSurface()]),
  'decision_card': (goldenPhoneSize, () => [decisionCardSurface()]),
  'content': (goldenPhoneSize, () => [contentSurface()]),
  'inputs': (goldenPhoneSize, () => [inputsSurface(), tabsSurface()]),
};

/// Pages drawn with the largest text size a phone offers, at a narrow
/// phone's width: the surface must wrap, not overflow.
final _largeText = <String, List<SurfaceEnvelope> Function()>{
  'decision_card': () => [decisionCardSurface()],
  'inputs': () => [inputsSurface()],
};

void main() {
  for (final variant in goldenMatrix) {
    for (final entry in _pages.entries) {
      testWidgets('catalog ${entry.key} ${variant.name}', (tester) async {
        await pumpGolden(
          tester,
          _page(entry.value.$2()),
          variant: variant,
          size: entry.value.$1,
        );
        expect(find.byKey(const Key('surface-card-fallback')), findsNothing);
        expect(tester.takeException(), isNull);
        await matchGolden(
          tester,
          'surfaces/catalog_${entry.key}_${variant.name}.png',
        );
      });
    }
    for (final entry in _largeText.entries) {
      testWidgets('catalog ${entry.key} at 200% text ${variant.name}', (
        tester,
      ) async {
        await pumpGolden(
          tester,
          _page(entry.value()),
          variant: variant,
          size: const Size(360, 1400),
          textScale: 2,
        );
        expect(find.byKey(const Key('surface-card-fallback')), findsNothing);
        expect(tester.takeException(), isNull);
        await matchGolden(
          tester,
          'surfaces/catalog_${entry.key}_large_text_${variant.name}.png',
        );
      });
    }
  }
}
