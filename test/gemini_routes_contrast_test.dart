// Contrast of the Gemini routes UI (openspec gemini-chat-routes, Material
// Expressive conformance): text at least 4.5:1, the budget meter at least
// 3:1 against the tile it sits on, under hermesTheme in light, dark and pure
// black, blue seed and Hermes gold. Values are recorded in the change's
// design.md.
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/gemini_routes.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/widgets/route_labels.dart';

import 'goldens/golden_harness.dart' show goldenMatrix;

void main() {
  for (final variant in goldenMatrix) {
    group(variant.name, () {
      final scheme = variant.theme.colorScheme;
      // Settings tiles and the model sheet's headers both sit on this role.
      final tile = scheme.surfaceContainerLow;

      test('route labels: text on their fill meets 4.5:1', () {
        for (final label in RouteLabel.values) {
          final (fill, ink, _) = routeLabelColors(scheme, label);
          expect(
            contrastRatio(ink, fill),
            greaterThanOrEqualTo(4.5),
            reason: label.name,
          );
        }
      });

      test('Experimental outline is visible on the tile (3:1)', () {
        final (_, _, outline) = routeLabelColors(
          scheme,
          RouteLabel.experimental,
        );
        expect(contrastRatio(outline!, tile), greaterThanOrEqualTo(3));
      });

      test('budget meter indicator meets 3:1 on the tile at every level', () {
        for (final level in BudgetLevel.values) {
          expect(
            contrastRatio(budgetIndicatorColor(scheme, level), tile),
            greaterThanOrEqualTo(3),
            reason: level.name,
          );
        }
      });

      test('budget warning and reached text meet 4.5:1 on the tile', () {
        expect(contrastRatio(scheme.tertiary, tile), greaterThanOrEqualTo(4.5));
        expect(contrastRatio(scheme.error, tile), greaterThanOrEqualTo(4.5));
        expect(
          contrastRatio(scheme.onSurfaceVariant, tile),
          greaterThanOrEqualTo(4.5),
        );
      });

      test('chat error row: text and buttons on errorContainer meet 4.5:1', () {
        expect(
          contrastRatio(scheme.onErrorContainer, scheme.errorContainer),
          greaterThanOrEqualTo(4.5),
        );
      });

      test('unavailable model rows: reason text on the sheet meets 4.5:1', () {
        final sheet =
            variant.theme.bottomSheetTheme.backgroundColor ??
            scheme.surfaceContainerLow;
        expect(
          contrastRatio(scheme.onSurfaceVariant, sheet),
          greaterThanOrEqualTo(4.5),
        );
      });
    });
  }
}
