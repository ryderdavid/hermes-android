// A surface that is still arriving: the parts that are complete are drawn
// with a progress line and a caption, and a component whose child has not
// arrived is left out, not drawn empty.
import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/a2ui/a2ui_surface_renderer.dart';
import 'package:hermes_android/core/surfaces/surface_renderer.dart';
import 'package:hermes_android/core/surfaces/surface_store.dart';
import 'package:hermes_android/core/widgets/surface_card.dart';

import 'support/l10n_test_utils.dart';
import 'support/surface_fixtures.dart';
import 'support/either_material.dart';

void main() {
  testWidgets('each stage draws what is complete and no more', (tester) async {
    final fixture = surfaceFixtureMap('streaming_staged.json');
    final surfaceId = fixture['surface_id'] as String;
    final store = SurfaceStore(fetch: (_) async => fail('no read is needed'));
    addTearDown(store.dispose);
    final failures = <String>[];
    final registry = SurfaceRendererRegistry([A2uiSurfaceRenderer()]);
    await tester.pumpWidget(
      testAppWithL10n(
        Scaffold(
          body: ListenableBuilder(
            listenable: store,
            builder: (context, _) {
              final entry = store.entry(surfaceId);
              return ListView(
                children: [
                  if (entry != null)
                    SurfaceCard.entry(
                      entry: entry,
                      registry: registry,
                      onAction: (_, _) {},
                      onRenderFailure: failures.add,
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );

    for (final (index, stage) in (fixture['stages'] as List).indexed) {
      final event = Map<String, dynamic>.from((stage as Map)['event'] as Map);
      final expected = Map<String, dynamic>.from(stage['expect'] as Map);
      store.applyEvent(
        event['type'] as String,
        Map<String, dynamic>.from(event['payload'] as Map),
      );
      // The progress line never settles; advance a fixed frame.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      final reason = 'stage ${index + 1}';

      expect(failures, isEmpty, reason: reason);
      expect(
        find.byKey(const Key('surface-card-fallback')),
        findsNothing,
        reason: reason,
      );
      expect(store.entry(surfaceId)!.status.wire, expected['status']);
      for (final text in expected['shown'] as List) {
        expect(find.text(text as String), findsOneWidget, reason: reason);
      }
      for (final text in expected['absent'] as List) {
        expect(find.text(text as String), findsNothing, reason: reason);
      }
      expect(
        find.byType(LineChart),
        expected['chart'] == true ? findsOneWidget : findsNothing,
        reason: reason,
      );
      // A button whose label has not arrived is not drawn as an empty
      // button.
      expect(
        anyButtonStyleButton,
        expected['button'] == true ? findsOneWidget : findsNothing,
        reason: reason,
      );
      final streaming = expected['progress'] == true;
      expect(
        find.byKey(const Key('surface-card-progress')),
        streaming ? findsOneWidget : findsNothing,
        reason: reason,
      );
      expect(
        find.text('Drawing…'),
        streaming ? findsOneWidget : findsNothing,
        reason: reason,
      );
      if (streaming) {
        // A thin line, at the M3 track thickness.
        expect(
          tester.getSize(find.byKey(const Key('surface-card-progress'))).height,
          4,
        );
      }
      expect(tester.takeException(), isNull, reason: reason);
    }
    // The finished card takes its action, with no ready caption.
    expect(find.byKey(const Key('surface-card-status')), findsNothing);
  });
}
