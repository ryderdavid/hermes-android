import 'a2ui/a2ui_surface_renderer.dart';
import 'canvas/canvas_surface_renderer.dart';
import 'surface_renderer.dart';

/// The renderers this build draws surfaces with. What
/// `SurfaceClientCapabilities.advertisement` tells the gateway must match
/// what is registered here.
SurfaceRendererRegistry defaultSurfaceRenderers() =>
    SurfaceRendererRegistry([A2uiSurfaceRenderer(), CanvasSurfaceRenderer()]);
