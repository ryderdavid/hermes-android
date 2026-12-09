import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/a2ui/a2ui_surface_renderer.dart';
import 'package:hermes_android/core/surfaces/surface_renderer.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';
import 'package:hermes_android/core/widgets/surface_card.dart';

import 'package:hermes_android/core/surfaces/surfaces_preference.dart';

import '../support/a2ui_harness.dart';
import '../support/a2ui_payloads.dart';
import 'golden_harness.dart';

/// The states of a form (ui_ask): waiting, held back by a check, answered,
/// and closed because its turn stopped.
const _actions = ['not_now', 'submit_backup'];

Widget _form(
  String id, {
  required SurfaceStatus status,
  String name = 'Nightly vault backup',
  String? statusReason,
  Map<String, dynamic>? answer,
}) {
  final base = a2uiEnvelope(
    a2uiForm(name: name),
    title: 'Nightly vault backup',
    actions: _actions,
    status: status,
  );
  final envelope = answer == null
      ? base
      : base.copyWith(payload: {...base.payload!, 'answer': answer});
  return SurfaceCard(
    surfaceId: envelope.surfaceId,
    key: ValueKey<String>(id),
    title: envelope.title,
    fallbackText: envelope.fallbackText,
    status: status,
    statusReason: statusReason,
    registry: SurfaceRendererRegistry([A2uiSurfaceRenderer()]),
    envelope: envelope,
    onAction: (_, _) {},
  );
}

final _pages = <String, Widget Function()>{
  'waiting': () => _form('s_waiting', status: SurfaceStatus.waiting),
  'invalid': () => _form('s_invalid', status: SurfaceStatus.waiting, name: ''),
  'answered': () => _form(
    's_answered',
    status: SurfaceStatus.answered,
    answer: {
      'action': 'submit_backup',
      'context': {
        'name': 'Nightly vault backup',
        'time': '02:30',
        'quiet': true,
      },
      'answered_at': '2026-11-28T08:00:09Z',
    },
  ),
  'closed': () => _form(
    's_closed',
    status: SurfaceStatus.error,
    statusReason: SurfaceCloseReason.interrupted,
  ),
};

void main() {
  for (final variant in goldenMatrix) {
    testWidgets('surface inspector ${variant.name}', (tester) async {
      surfaceInspectorEnabled.value = true;
      addTearDown(() => surfaceInspectorEnabled.value = false);
      await pumpGolden(
        tester,
        Scaffold(
          appBar: AppBar(title: const Text('Inspector')),
          body: ListView(
            padding: const EdgeInsets.symmetric(vertical: 8),
            children: [
              a2uiSurfaceCard(
                a2uiEnvelope(a2uiMetricsCard(), title: 'Homelab', revision: 4),
              ),
            ],
          ),
        ),
        variant: variant,
      );
      await tester.longPress(find.text('Homelab'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('surface-inspector')), findsOneWidget);
      await matchGolden(
        tester,
        'surfaces/surface_inspector_${variant.name}.png',
      );
    });
  }
  for (final variant in goldenMatrix) {
    for (final entry in _pages.entries) {
      testWidgets('surface form ${entry.key} ${variant.name}', (tester) async {
        await pumpGolden(
          tester,
          Scaffold(
            appBar: AppBar(title: const Text('Forms')),
            body: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: [entry.value()],
            ),
          ),
          variant: variant,
        );
        expect(find.byKey(const Key('surface-card-fallback')), findsNothing);
        await matchGolden(
          tester,
          'surfaces/surface_form_${entry.key}_${variant.name}.png',
        );
      });
    }
  }
}
