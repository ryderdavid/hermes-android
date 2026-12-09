import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';
import 'package:hermes_android/core/widgets/surface_card.dart';

import '../support/a2ui_harness.dart';
import 'golden_harness.dart';

/// A rung 1 card Hermes drew from Fastmail's calendar search, with the chip
/// that names the server (openspec mcp-apps-host, task 1.3). The card is the
/// gateway's own fixture.
SurfaceEnvelope _calendar() {
  final fixture =
      jsonDecode(
            File(
              'test/fixtures/ui_surfaces/gateway/mcp/fastmail_search_events.json',
            ).readAsStringSync(),
          )
          as Map<String, dynamic>;
  return SurfaceEnvelope.parse(
    (fixture['expect'] as Map<String, dynamic>)['surface'],
  )!;
}

void main() {
  for (final variant in goldenMatrix) {
    testWidgets('surface source chip ${variant.name}', (tester) async {
      await pumpGolden(
        tester,
        Scaffold(
          appBar: AppBar(title: const Text('Fastmail')),
          body: ListView(
            padding: const EdgeInsets.symmetric(vertical: 8),
            children: [a2uiSurfaceCard(_calendar())],
          ),
        ),
        variant: variant,
      );
      expect(find.byKey(SurfaceSourceChip.chipKey), findsOneWidget);
      await matchGolden(
        tester,
        'surfaces/surface_source_chip_${variant.name}.png',
      );
    });
  }
}
