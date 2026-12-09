import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';

import '../support/a2ui_harness.dart';
import '../support/sequence_payloads.dart';
import 'golden_harness.dart';

/// Sequence (openspec `hermes-catalog-v1-1`, task 6.2): the gateway's
/// handshake fixture and a six-actor sequence, drawn by the real renderer
/// inside the surface card, at a 360dp and a 412dp phone and an 884dp
/// unfolded screen, across the theme matrix. Under 600dp the six-actor one
/// shows four columns and a hint.
Widget _page(List<SurfaceEnvelope> surfaces) => Scaffold(
  appBar: AppBar(title: const Text('Sequence')),
  body: ListView(
    padding: const EdgeInsets.symmetric(vertical: 8),
    children: [for (final surface in surfaces) a2uiSurfaceCard(surface)],
  ),
);

const _widths = <String, Size>{
  '360': Size(360, 1100),
  '412': Size(412, 1100),
  '884': Size(884, 1100),
};

void main() {
  for (final variant in goldenMatrix) {
    for (final entry in _widths.entries) {
      testWidgets('sequence ${entry.key} ${variant.name}', (tester) async {
        await pumpGolden(
          tester,
          _page([handshakeSequenceSurface(), wideSequenceSurface()]),
          variant: variant,
          size: entry.value,
        );
        expect(find.byKey(const Key('surface-card-fallback')), findsNothing);
        expect(tester.takeException(), isNull);
        await matchGolden(
          tester,
          'surfaces/sequence_${entry.key}_${variant.name}.png',
        );
      });
    }
  }
}
