import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/a2ui/a2ui_surface_renderer.dart';
import 'package:hermes_android/core/surfaces/surface_renderer.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';
import 'package:hermes_android/core/widgets/surface_card.dart';

import '../support/a2ui_payloads.dart';
import 'golden_harness.dart';

/// surface-streaming 3.2 (board 4): a card while its parts stream in (rows
/// drawn, the button shown but inert, the footer saying so), the same card
/// once committed, and what a card that could not be finished leaves.
Map<String, dynamic> _row(String id, String label, String detail) => {
  'id': id,
  'component': 'StatusRow',
  'label': label,
  'status': 'ok',
  'detail': detail,
};

List<Map<String, dynamic>> _messages(String id) => a2uiMessages([
  a2uiCard('root', 'col'),
  a2uiColumn('col', ['mac', 'vm', 'laptop', 'use']),
  _row('mac', 'Mac Studio at home', 'Always on, no extra cost'),
  _row('vm', 'Cloud VM', 'Always on, monthly cost'),
  _row('laptop', 'Laptop', 'Only while open'),
  a2uiButton('use', 'use_label', {
    'event': {'name': 'use', 'context': <String, dynamic>{}},
  }),
  a2uiText('use_label', 'Use Mac Studio'),
], surfaceId: id);

Widget _card(String id, SurfaceStatus status, {String title = ''}) {
  final envelope = a2uiEnvelope(
    _messages(id),
    surfaceId: id,
    title: title,
    status: status,
    actions: const ['use'],
  );
  return SurfaceCard(
    surfaceId: id,
    title: title,
    fallbackText: envelope.fallbackText,
    status: status,
    registry: SurfaceRendererRegistry([A2uiSurfaceRenderer()]),
    envelope: envelope,
    onAction: (_, _) {},
    streamHasControls: status == SurfaceStatus.streaming,
  );
}

void main() {
  for (final variant in goldenMatrix) {
    testWidgets('surface streaming states ${variant.name}', (tester) async {
      await pumpGolden(
        tester,
        Scaffold(
          appBar: AppBar(title: const Text('Streaming card')),
          body: ListView(
            padding: const EdgeInsets.symmetric(vertical: 8),
            children: [
              // A new card's title arrives with its commit.
              _card('s_streaming', SurfaceStatus.streaming),
              _card(
                's_committed',
                SurfaceStatus.ready,
                title: 'Gateway hosting options',
              ),
              const SurfaceStreamFailedNote(surfaceId: 's_failed'),
            ],
          ),
        ),
        variant: variant,
        settle: false,
      );
      await matchGolden(
        tester,
        'surfaces/surface_streaming_${variant.name}.png',
      );
    });
  }
}
