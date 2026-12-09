// hermes-catalog-v1-1 task 7.4 (C3-D9a): a Vega-Lite view is renderer
// `vega_lite`, T1, advertised as versions ["5"]. In the chat it is a poster
// captured on the device from the bundled page, with the source chip a
// catalog chart has; a tap opens the live page in the workspace, drawn in
// the Hermes theme and again when the theme changes. A spec the page
// refuses, or a poster that cannot be made, shows the fallback text.
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/artifacts/html_poster.dart';
import 'package:hermes_android/core/surfaces/chat_surfaces_binding.dart';
import 'package:hermes_android/core/surfaces/surface_local_state_store.dart';
import 'package:hermes_android/core/surfaces/surface_renderer.dart';
import 'package:hermes_android/core/surfaces/surface_renderers.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';
import 'package:hermes_android/core/surfaces/surfaces_preference.dart';
import 'package:hermes_android/core/surfaces/vega_lite/vega_lite_poster_card.dart';
import 'package:hermes_android/core/surfaces/vega_lite/vega_lite_protocol.dart';
import 'package:hermes_android/core/surfaces/vega_lite/vega_lite_surface_renderer.dart';
import 'package:hermes_android/core/surfaces/vega_lite/vega_lite_theme.dart';
import 'package:hermes_android/core/surfaces/vega_lite/vega_lite_workspace_view.dart';
import 'package:hermes_android/core/surfaces/workspace/surface_workspace.dart';
import 'package:hermes_android/core/trusted_host/trust_tier.dart';
import 'package:hermes_android/core/trusted_host/trusted_host_controller.dart';
import 'package:hermes_android/core/trusted_host/webview_reclaim.dart';
import 'package:hermes_android/core/utils/chat_display_items.dart';
import 'package:hermes_android/core/widgets/surface_card.dart';
import 'package:hermes_android/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../goldens/golden_harness.dart' show goldenMatrix;
import '../support/fake_html_posters.dart';
import 'vega_lite_support.dart';

class _Harness {
  final List<FakeVegaPage> pages = [];
  final SurfaceWorkspaceController workspace = SurfaceWorkspaceController();
  late final ChatSurfacesBinding binding;
  late final FakePosterCapturer capturer;
}

final ValueNotifier<ThemeData> _theme = ValueNotifier(goldenMatrix[0].theme);

Future<_Harness> _pump(WidgetTester tester, {bool posterFails = false}) async {
  final harness = _Harness();
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = const Size(412, 892);
  addTearDown(tester.view.reset);
  harness.capturer = FakePosterCapturer(fail: posterFails);
  final posters = fakePosterService(capturer: harness.capturer);
  final binding = ChatSurfacesBinding(
    gateway: FakeVegaGateway(vegaLiteEnvelopeJson()),
    registry: SurfaceRendererRegistry([
      VegaLiteSurfaceRenderer(
        posterService: posters,
        newController: () {
          final page = FakeVegaPage();
          harness.pages.add(page);
          return TrustedHostController(
            backend: page,
            protocol: const VegaLitePageProtocol(),
          );
        },
      ),
    ]),
    localState: SurfaceLocalStateStore(
      scope: 'vega-test',
      preferences: SharedPreferences.getInstance(),
      debounce: const Duration(milliseconds: 10),
    ),
  )..workspace = harness.workspace;
  harness.binding = binding;
  addTearDown(() {
    binding.dispose();
    harness.workspace.dispose();
  });
  binding.applyEvent(SurfaceEventType.snapshot, {
    'surface': vegaLiteEnvelopeJson(),
  });
  await tester.pumpWidget(
    ValueListenableBuilder<ThemeData>(
      valueListenable: _theme,
      builder: (context, theme, _) => MaterialApp(
        theme: theme,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: SurfaceWorkspaceHost(
          controller: harness.workspace,
          parkedBuilder: binding.t1Hosts.buildParked,
          child: Scaffold(
            body: ListenableBuilder(
              listenable: binding,
              builder: (context, _) => ListView(
                children: [
                  ?binding.buildItem(
                    context,
                    const ChatSurfaceItem(surfaceId: 's_7e6a1c0f2d3b'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return harness;
}

const _fallback =
    'pypy is fastest on every suite: parse 38 ms, render 104 ms, sync 69 ms; '
    'graalpy is slowest (measured 2026-12-07 14:02 UTC).';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    surfacesEnabled.value = true;
    _theme.value = goldenMatrix[0].theme;
    WebViewReclaim.instance = WebViewReclaim();
  });
  tearDown(() => surfacesEnabled.value = false);

  group('the advertisement', () {
    test('names vega_lite with versions ["5"] and no catalogs', () {
      final renderers =
          SurfaceClientCapabilities.advertisement()['renderers'] as Map;
      expect(renderers['vega_lite'], {
        'versions': ['5'],
      });
    });

    test('matches the registry: vega_lite 5 is drawn, T1', () {
      final registry = defaultSurfaceRenderers();
      expect(surfaceRendererTiers['vega_lite'], TrustTier.t1);
      expect(registry.tierOf('vega_lite'), TrustTier.t1);
      expect(registry.lookup('vega_lite', '5'), isA<VegaLiteSurfaceRenderer>());
      expect(registry.lookup('vega_lite', '6'), isNull);
      expect(
        registry.lookup('vega_lite', '5'),
        isA<SurfaceWorkspaceRenderer>(),
      );
    });
  });

  testWidgets('the transcript shows the poster and the source chip', (
    tester,
  ) async {
    final harness = await _pump(tester);
    expect(find.byKey(VegaLitePosterCard.cardKey), findsOneWidget);
    expect(find.byKey(VegaLitePosterCard.imageKey), findsOneWidget);
    // No WebView in the transcript (W1): the poster is a picture.
    expect(find.byKey(const Key('fake-vega-page')), findsNothing);
    expect(harness.pages, isEmpty);
    // Unit and as_of, as under a catalog chart.
    expect(find.textContaining('ms · '), findsOneWidget);

    // Captured from the bundled page, in poster mode, in the Hermes theme.
    final request = harness.capturer.requests.single;
    final page = request.trustedPage!;
    expect(page.assetPath, 'assets/vega_lite/index.html');
    expect(page.allowedTypes, VegaLitePageProtocol.types);
    expect(page.message['type'], 'render');
    expect(page.message['mode'], 'poster');
    expect(page.message['payload'], vegaLiteEnvelopeJson()['payload']);
    expect(page.message['theme'], vegaLiteTheme(_themeOf(tester)));
    // The spec's 300 x 200: 3:2, at the card's bucketed width.
    expect(request.width % kPosterWidthStep, 0);
    expect(request.width / request.height, closeTo(1.5, 0.02));
    expect(request.background, _themeOf(tester).cardTheme.color);
  });

  testWidgets('a tap on the poster opens the live view in the workspace', (
    tester,
  ) async {
    final harness = await _pump(tester);
    await tester.tap(find.byKey(VegaLitePosterCard.cardKey).first);
    await tester.pumpAndSettle();
    expect(harness.workspace.current?.id, 's_7e6a1c0f2d3b');
    expect(find.byType(VegaLiteWorkspaceView), findsOneWidget);
    expect(find.byKey(const Key('fake-vega-page')), findsOneWidget);
    final page = harness.pages.single;
    expect(page.assetPath, vegaLitePageAsset);

    page.ready();
    await tester.pumpAndSettle();
    final render = page.renders.single;
    expect(render['mode'], 'live');
    expect(render['surface_id'], 's_7e6a1c0f2d3b');
    expect(render['revision'], 1);
    expect(render['theme'], vegaLiteTheme(_themeOf(tester)));
    page.say('rendered', {
      'surface_id': 's_7e6a1c0f2d3b',
      'revision': 1,
      'width': 380,
      'height': 260,
    });
    await tester.pumpAndSettle();
    expect(find.byKey(VegaLiteWorkspaceView.failedKey), findsNothing);
    // The workspace has the source chip too.
    expect(
      find.descendant(
        of: find.byType(VegaLiteWorkspaceView),
        matching: find.textContaining('ms · '),
      ),
      findsOneWidget,
    );

    // A new theme draws the live view again in place, in the new theme.
    _theme.value = goldenMatrix[2].theme;
    await tester.pumpAndSettle();
    await tester.pump(vegaLiteThemeSettle);
    // Once, after the theme transition settles; none in between.
    expect(page.renders, hasLength(2));
    expect(page.renders.last['theme'], vegaLiteTheme(goldenMatrix[2].theme));
    expect((page.renders.last['theme'] as Map)['dark'], true);
  });

  testWidgets('the card Expand opens the same live view', (tester) async {
    final harness = await _pump(tester);
    await tester.tap(find.byKey(const Key('surface-card-expand')));
    await tester.pumpAndSettle();
    expect(harness.workspace.current?.id, 's_7e6a1c0f2d3b');
    expect(find.byType(VegaLiteWorkspaceView), findsOneWidget);
  });

  testWidgets('a spec the page refuses shows the fallback text live', (
    tester,
  ) async {
    final harness = await _pump(tester);
    await tester.tap(find.byKey(VegaLitePosterCard.cardKey).first);
    await tester.pumpAndSettle();
    harness.pages.single
      ..ready()
      ..say('error', {
        'surface_id': 's_7e6a1c0f2d3b',
        'message': 'invalid_spec',
      });
    await tester.pumpAndSettle();
    expect(find.byKey(VegaLiteWorkspaceView.failedKey), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(VegaLiteWorkspaceView),
        matching: find.text(_fallback),
      ),
      findsOneWidget,
    );
  });

  testWidgets('no poster: the card shows the fallback text', (tester) async {
    await _pump(tester, posterFails: true);
    expect(find.byKey(VegaLitePosterCard.imageKey), findsNothing);
    expect(find.text(_fallback), findsOneWidget);
  });

  testWidgets('a client without vega_lite shows the fallback text', (
    tester,
  ) async {
    // The gateway's fallback_no_vega_lite_viewer client case.
    final fixture = vegaLiteFixture('fallback_no_vega_lite_viewer');
    final clientCase = fixture['client_case'] as Map<String, dynamic>;
    expect(clientCase['expect'], 'fallback');
    final envelope = SurfaceEnvelope.parse(clientCase['envelope'])!;
    await tester.pumpWidget(
      MaterialApp(
        theme: goldenMatrix[0].theme,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: ListView(
            children: [
              SurfaceCard(
                surfaceId: envelope.surfaceId,
                title: envelope.title,
                fallbackText: envelope.fallbackText,
                status: envelope.status,
                envelope: envelope,
                registry: SurfaceRendererRegistry.empty,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(envelope.fallbackText), findsOneWidget);
    expect(find.byKey(VegaLitePosterCard.cardKey), findsNothing);
  });
}

ThemeData _themeOf(WidgetTester tester) =>
    Theme.of(tester.element(find.byType(Scaffold).first));
