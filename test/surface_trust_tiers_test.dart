// surface-guardrails-and-baseline task 2.2: each renderer has one trust
// tier, decided in `surface_renderers.dart`; a renderer without a tier is
// never drawn and its surface shows the fallback text.
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/a2ui/a2ui_surface_renderer.dart';
import 'package:hermes_android/core/surfaces/canvas/canvas_surface_renderer.dart';
import 'package:hermes_android/core/surfaces/mock/mock_surface_renderer.dart';
import 'package:hermes_android/core/surfaces/surface_renderer.dart';
import 'package:hermes_android/core/surfaces/surface_renderers.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';
import 'package:hermes_android/core/surfaces/vega_lite/vega_lite_surface_renderer.dart';
import 'package:hermes_android/core/trusted_host/trust_tier.dart';
import 'package:hermes_android/core/widgets/surface_card.dart';

import 'support/fake_surfaces.dart';
import 'support/l10n_test_utils.dart';

const _fallback = 'Three options; B is cheapest. (as of 14:02)';

void main() {
  final registry = defaultSurfaceRenderers();

  test('a2ui is T0 native and is drawn', () {
    expect(surfaceRendererTiers['a2ui'], TrustTier.t0);
    expect(registry.tierOf('a2ui'), TrustTier.t0);
    expect(registry.lookup('a2ui', '1.0'), isA<A2uiSurfaceRenderer>());
  });

  test('canvas is T1 trusted page and is drawn', () {
    expect(surfaceRendererTiers['canvas'], TrustTier.t1);
    expect(registry.tierOf('canvas'), TrustTier.t1);
    expect(registry.lookup('canvas', '1'), isA<CanvasSurfaceRenderer>());
  });

  test('mock is T1 trusted page and is drawn', () {
    expect(registry.tierOf('mock'), TrustTier.t1);
    expect(registry.lookup('mock', '1'), isA<MockSurfaceRenderer>());
    expect(registry.lookup('mock', '2'), isNull);
  });

  test('vega_lite is T1 trusted page and is drawn', () {
    expect(registry.tierOf('vega_lite'), TrustTier.t1);
    expect(registry.lookup('vega_lite', '5'), isA<VegaLiteSurfaceRenderer>());
  });

  test('a MEDIA: HTML preview is T2 model code', () {
    expect(mediaHtmlTrustTier, TrustTier.t2);
  });

  test('every tiered renderer has exactly one tier', () {
    // A map gives one value per key; this also pins the table's keys, so a
    // renderer added without a tier decision fails here.
    expect(surfaceRendererTiers.keys.toSet(), {
      'a2ui',
      'canvas',
      'mock',
      'vega_lite',
      // Third-party MCP App views (openspec mcp-apps-host): T3.
      'mcp_app',
    });
  });

  test('a registered renderer without a tier is not looked up', () {
    final renderer = FakeSurfaceRenderer();
    final untiered = SurfaceRendererRegistry([renderer]);
    expect(untiered.tierOf('fake'), isNull);
    expect(untiered.lookup('fake', '1'), isNull);
    // The same renderer with a tier is drawn.
    expect(fakeRegistry([renderer]).lookup('fake', '1'), same(renderer));
  });

  testWidgets('an unknown renderer shows its fallback text and nothing else', (
    tester,
  ) async {
    final renderer = FakeSurfaceRenderer();
    await tester.pumpWidget(
      testAppWithL10n(
        Scaffold(
          body: ListView(
            children: [
              SurfaceCard(
                surfaceId: fakeSurfaceId,
                title: 'Option comparison',
                fallbackText: _fallback,
                status: SurfaceStatus.ready,
                // Registered, but `fake` has no tier in the app's table.
                registry: SurfaceRendererRegistry([renderer]),
                // The payload claiming a tier changes nothing.
                envelope: fakeEnvelope(
                  payload: const {'body': 'drawn', 'trust_tier': 't0'},
                ),
              ),
            ],
          ),
        ),
      ),
    );
    expect(find.byKey(const Key('surface-card-fallback')), findsOneWidget);
    expect(find.text(_fallback), findsOneWidget);
    expect(find.byKey(const Key('fake-surface-body')), findsNothing);
    expect(renderer.requests, isEmpty);
  });
}
