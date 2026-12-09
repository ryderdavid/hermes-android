import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';

import '../support/a2ui_harness.dart';
import '../support/chart_table_payloads.dart';
import 'golden_harness.dart';

/// Charts that do not fit fail closed to a table (openspec
/// `hermes-catalog-v1-1`, task 3.1): the values as the catalog Table, the
/// one-line reason under it and the source chip, across the theme matrix.
Widget _page(SurfaceEnvelope surface) => Scaffold(
  appBar: AppBar(title: const Text('Shown as a table')),
  body: ListView(
    padding: const EdgeInsets.symmetric(vertical: 8),
    children: [a2uiSurfaceCard(surface)],
  ),
);

final _pages = <String, SurfaceEnvelope Function()>{
  // A two-column table of a 20-slice pie (top rows in view).
  'pie': twentySlicePieSurface,
  // A line whose x values mix numbers and text, with an estimate chip.
  'mixed_x': mixedXLineSurface,
};

void main() {
  for (final variant in goldenMatrix) {
    for (final entry in _pages.entries) {
      testWidgets('chart_table ${entry.key} ${variant.name}', (tester) async {
        await pumpGolden(
          tester,
          _page(entry.value()),
          variant: variant,
          size: goldenPhoneSize,
        );
        expect(find.byKey(const Key('surface-chart-table')), findsOneWidget);
        expect(tester.takeException(), isNull);
        await matchGolden(
          tester,
          'surfaces/chart_table_${entry.key}_${variant.name}.png',
        );
      });
    }
  }
}
