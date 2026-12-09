import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/a2ui/a2ui_surface_renderer.dart';
import 'package:hermes_android/core/surfaces/surface_layout_memory.dart';
import 'package:hermes_android/core/surfaces/surface_renderer.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';
import 'package:hermes_android/core/widgets/surface_card.dart';

import 'l10n_test_utils.dart';

/// What a pumped A2UI surface reported back.
class A2uiProbe {
  final List<String> failures = [];
  final List<(String, Map<String, dynamic>)> actions = [];
  final List<Uri> links = [];
}

/// The card for [envelope] with the real A2UI renderer, between two
/// transcript rows.
Widget a2uiSurfaceCard(
  SurfaceEnvelope envelope, {
  A2uiProbe? probe,
  SurfaceLocalState? localState,
  SurfaceLayoutMemory? layouts,
  SurfaceRendererRegistry? registry,
  int? maxPayloadBytes,
  Key? key,
}) => SurfaceCard(
  key: key,
  surfaceId: envelope.surfaceId,
  title: envelope.title,
  fallbackText: envelope.fallbackText,
  status: envelope.status,
  registry: registry ?? SurfaceRendererRegistry([A2uiSurfaceRenderer()]),
  envelope: envelope,
  localState: localState,
  layouts: layouts,
  onAction: probe == null
      ? null
      : (action, context) => probe.actions.add((action, context)),
  onOpenLink: probe?.links.add,
  onRenderFailure: probe?.failures.add,
  maxPayloadBytes: maxPayloadBytes ?? SurfaceClientCapabilities.maxPayloadBytes,
);

Future<A2uiProbe> pumpA2ui(
  WidgetTester tester,
  SurfaceEnvelope envelope, {
  A2uiProbe? probe,
  SurfaceLocalState? localState,
  SurfaceLayoutMemory? layouts,
  SurfaceRendererRegistry? registry,
  int? maxPayloadBytes,
}) async {
  final result = probe ?? A2uiProbe();
  await tester.pumpWidget(
    testAppWithL10n(
      Scaffold(
        body: ListView(
          children: [
            const Text('before the surface'),
            a2uiSurfaceCard(
              envelope,
              probe: result,
              localState: localState,
              layouts: layouts,
              registry: registry,
              maxPayloadBytes: maxPayloadBytes,
            ),
            const Text('after the surface'),
          ],
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
  return result;
}

/// Every piece of text on screen, in tree order.
List<String> visibleTexts(WidgetTester tester) => [
  for (final text in tester.widgetList<Text>(find.byType(Text)))
    text.data ?? text.textSpan?.toPlainText() ?? '',
];
