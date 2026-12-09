import 'package:material_ui/material_ui.dart';

import '../../artifacts/html_poster.dart';
import '../../trusted_host/trusted_host_controller.dart';
import '../../trusted_host/webview_start_up.dart';
import '../surface_renderer.dart';
import '../surface_wire.dart';
import 'vega_lite_poster_card.dart';
import 'vega_lite_wire.dart';
import 'vega_lite_workspace_view.dart';

/// Draws renderer `vega_lite` surfaces (openspec `hermes-catalog-v1-1`,
/// C3-D9, C3-D9a), trust tier T1.
///
/// In the transcript: a static poster ([VegaLitePosterCard]), with no
/// WebView (W1). In the workspace: the bundled Vega-Lite page live, with
/// brushing and cross-filter ([VegaLiteWorkspaceView]).
class VegaLiteSurfaceRenderer
    implements SurfaceRenderer, SurfaceWorkspaceRenderer {
  VegaLiteSurfaceRenderer({this.newController, this.posterService});

  /// Makes the live page's controller; tests pass one with a fake backend.
  final TrustedHostController Function()? newController;

  /// Test seam for posters.
  final HtmlPosterService? posterService;

  static final Expando<VegaLitePayload> _payloads = Expando('vega-lite');

  /// The payload of [envelope], or `null` when it is not a Hermes wrapper.
  static VegaLitePayload? payloadOf(SurfaceEnvelope envelope) {
    final raw = envelope.payload;
    if (raw == null) return null;
    return _payloads[raw] ??= VegaLitePayload.parse(raw);
  }

  @override
  String get id => VegaLiteRenderer.id;

  @override
  bool supportsVersion(String version) =>
      VegaLiteRenderer.versions.contains(version);

  @override
  Widget build(BuildContext context, SurfaceRenderRequest request) {
    final envelope = request.envelope;
    final payload = payloadOf(envelope);
    if (payload == null) {
      request.onFailure('vega_lite_payload');
      return const SizedBox.shrink();
    }
    final card = VegaLitePosterCard(
      key: ValueKey<String>('vega-lite:${envelope.surfaceId}'),
      surfaceId: envelope.surfaceId,
      revision: envelope.revision,
      payload: payload,
      fallbackText: envelope.fallbackText,
      aspectHint: _chartAspect(envelope),
      onOpen: request.onOpenWorkspace,
      onFailed: () => request.onFailure('vega_lite_poster'),
      posterService: posterService,
    );
    // The live view that opens from here is a WebView: warm its provider
    // now, before the owner taps (placement rule W2).
    return request.onOpenWorkspace == null ? card : WebViewWarmUp(child: card);
  }

  @override
  Widget buildWorkspace(BuildContext context, SurfaceRenderRequest request) {
    final payload = payloadOf(request.envelope);
    if (payload == null) {
      request.onFailure('vega_lite_payload');
      return const SizedBox.shrink();
    }
    return VegaLiteWorkspaceView(
      key: ValueKey<String>('vega-lite-live:${request.envelope.surfaceId}'),
      envelope: request.envelope,
      payload: payload,
      newController: newController,
    );
  }

  /// The aspect of the size hint's chart block, when the gateway sent one.
  static double? _chartAspect(SurfaceEnvelope envelope) {
    for (final block in envelope.sizeHint?.blocks ?? const []) {
      if (block.kind == SurfaceSizeBlockKind.chart && block.aspect != null) {
        return block.aspect;
      }
    }
    return null;
  }
}
