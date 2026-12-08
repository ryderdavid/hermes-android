import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/canvas/canvas_binding.dart';
import 'package:hermes_android/core/surfaces/surface_store.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';

import '../support/a2ui_harness.dart';
import '../support/fake_canvas.dart';
import 'golden_harness.dart';

/// The poster that stands for a Diagram over 40 nodes (openspec
/// `hermes-catalog-v1-1` C3-D8, task 7.2): the gateway's 41-node fixture
/// in the surface card on a 412dp phone, across the theme matrix. The
/// first card is in a chat that serves canvases; the second in one that
/// does not, so its button is disabled with the reason under it.
SurfaceEnvelope _fortyOne() => SurfaceEnvelope.parse(
  (jsonDecode(
        File(
          'test/fixtures/ui_surfaces/gateway/render/valid_diagram_41_nodes_v1_1.json',
        ).readAsStringSync(),
      )
      as Map<String, dynamic>)['envelope'],
)!;

void main() {
  for (final variant in goldenMatrix) {
    testWidgets('diagram poster ${variant.name}', (tester) async {
      final binding = ChatCanvasBinding(
        store: SurfaceStore(),
        gateway: FakeCanvasGateway(document: pageSampleDocument())
          ..canCreateCanvas = true,
      );
      addTearDown(binding.dispose);
      await pumpGolden(
        tester,
        Scaffold(
          appBar: AppBar(title: const Text('Diagram poster')),
          body: ListView(
            padding: const EdgeInsets.symmetric(vertical: 8),
            children: [
              CanvasScope(
                binding: binding,
                child: a2uiSurfaceCard(_fortyOne()),
              ),
              a2uiSurfaceCard(_fortyOne()),
            ],
          ),
        ),
        variant: variant,
        size: const Size(412, 760),
      );
      expect(find.byKey(const Key('diagram-poster')), findsNWidgets(2));
      expect(tester.takeException(), isNull);
      await matchGolden(tester, 'surfaces/diagram_poster_${variant.name}.png');
    });
  }
}
