import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/widgets/text_only_turn_mark.dart';

import 'golden_harness.dart';

/// The text-only mark (surface-guardrails-and-baseline 2.3) under a reply,
/// light and dark.
Widget _page() => Scaffold(
  body: ListView(
    padding: const EdgeInsets.symmetric(vertical: 8),
    children: const [
      Padding(
        padding: EdgeInsets.fromLTRB(32, 12, 32, 4),
        child: Text('B is the cheapest of the three, at 12 a month.'),
      ),
      TextOnlyTurnMark(inset: 32),
    ],
  ),
);

void main() {
  for (final variant in goldenMatrix.where(
    (v) => v.name == 'light_blue' || v.name == 'dark_blue',
  )) {
    testWidgets('text-only mark ${variant.name}', (tester) async {
      await pumpGolden(
        tester,
        _page(),
        variant: variant,
        size: const Size(412, 120),
      );
      await matchGolden(
        tester,
        'text_only/text_only_turn_mark_${variant.name}.png',
      );
    });
  }
}
