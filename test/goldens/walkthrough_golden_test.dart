import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/a2ui_harness.dart';
import '../support/catalog_payloads.dart';
import '../support/sequence_payloads.dart';
import 'golden_harness.dart';

/// Walkthrough frames (openspec `hermes-catalog-v1-1`, task 5.2): the
/// gateway's Diagram and Sequence fixtures on their second frame, drawn by
/// the real renderer inside the surface card on a 412dp phone, across the
/// theme matrix. The frame's parts are highlighted, the rest dimmed, and
/// the stepper sits under each.
Widget _page() => Scaffold(
  appBar: AppBar(title: const Text('Walkthrough')),
  body: ListView(
    padding: const EdgeInsets.symmetric(vertical: 8),
    children: [
      a2uiSurfaceCard(framesDiagramSurface()),
      a2uiSurfaceCard(handshakeSequenceSurface()),
    ],
  ),
);

void main() {
  for (final variant in goldenMatrix) {
    testWidgets('walkthrough second frame ${variant.name}', (tester) async {
      await pumpGolden(
        tester,
        _page(),
        variant: variant,
        size: const Size(412, 1300),
      );
      expect(find.byKey(const Key('surface-card-fallback')), findsNothing);
      for (final next
          in find.byKey(const Key('surface-frames-next')).evaluate().toList()) {
        await tester.tap(find.byWidget(next.widget));
      }
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await matchGolden(
        tester,
        'surfaces/walkthrough_frame2_${variant.name}.png',
      );
    });
  }
}
