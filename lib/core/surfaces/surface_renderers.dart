import '../trusted_host/trust_tier.dart';
import 'a2ui/a2ui_surface_renderer.dart';
import 'canvas/canvas_surface_renderer.dart';
import 'canvas/canvas_wire.dart';
import 'mcp_app/mcp_app_surface_renderer.dart';
import 'mcp_app/mcp_app_wire.dart';
import 'mock/mock_surface_renderer.dart';
import 'mock/mock_wire.dart';
import 'surface_renderer.dart';
import 'surface_wire.dart';
import 'vega_lite/vega_lite_surface_renderer.dart';
import 'vega_lite/vega_lite_wire.dart';

/// The renderers this build draws surfaces with. What
/// `SurfaceClientCapabilities.advertisement` tells the gateway must match
/// what is registered here.
SurfaceRendererRegistry defaultSurfaceRenderers() => SurfaceRendererRegistry([
  A2uiSurfaceRenderer(),
  CanvasSurfaceRenderer(),
  MockSurfaceRenderer(),
  VegaLiteSurfaceRenderer(),
  // Always registered, so an app surface stored for the Mac still draws its
  // text and "Open on the Mac"; advertised only for opted-in servers
  // (openspec `mcp-apps-host`, design M3).
  McpAppSurfaceRenderer(),
]);

/// The trust tier of each envelope renderer (openspec `surface-trust-tiers`,
/// design GB-D1; gateway contract section 13). This is the one place a tier
/// is decided: by the renderer, never by anything in the payload. A renderer
/// missing here has no tier and is never drawn: its surface shows the
/// fallback text ([SurfaceRendererRegistry.lookup]).
const Map<String, TrustTier> surfaceRendererTiers = {
  SurfaceRendererId.a2ui: TrustTier.t0,
  CanvasRenderer.id: TrustTier.t1,
  // Hermes's bundled Studio page draws the gateway's sanitized node tree.
  MockRenderer.id: TrustTier.t1,
  // Hermes's bundled Vega-Lite page draws the gateway-checked spec, with
  // vega-interpreter and no eval (hermes-catalog-v1-1 C3-D9a).
  VegaLiteRenderer.id: TrustTier.t1,
  // Third-party MCP App views: a fresh WebView each, never shared (W3).
  McpAppRenderer.id: TrustTier.t3,
};

/// A `MEDIA:` line naming an `.html` file (an Open Design export, or any
/// HTML the agent sends) is not an envelope, but it is a surface too: the
/// model wrote its code, so it is T2.
const TrustTier mediaHtmlTrustTier = TrustTier.t2;
