import 'package:material_ui/material_ui.dart';

import '../../trusted_host/trusted_host_controller.dart';
import '../../trusted_host/webview_start_up.dart';
import '../surface_renderer.dart';
import '../surface_wire.dart';
import 'mock_binding.dart';
import 'mock_poster_card.dart';
import 'mock_studio_view.dart';
import 'mock_wire.dart';

export 'mock_studio_view.dart' show MockStudioView, MockStudioViewState;

/// Draws renderer `mock` surfaces (openspec `mock-studio`).
///
/// In the transcript: the poster card ([MockPosterCard]), with no WebView
/// (W1). In the workspace: the bundled Studio page in a `TrustedHostView`
/// ([MockStudioView]).
class MockSurfaceRenderer implements SurfaceRenderer, SurfaceWorkspaceRenderer {
  MockSurfaceRenderer({this.newController});

  /// Makes the Studio's controller; tests pass one with a fake backend.
  final TrustedHostController Function()? newController;

  static final Expando<MockPayload> _payloads = Expando('mock-payload');

  /// The payload of [envelope], or `null` when it is not a mock.
  static MockPayload? payloadOf(SurfaceEnvelope envelope) {
    final raw = envelope.payload;
    if (raw == null) return null;
    return _payloads[raw] ??= MockPayload.parse(raw);
  }

  @override
  String get id => MockRenderer.id;

  @override
  bool supportsVersion(String version) =>
      MockRenderer.versions.contains(version);

  @override
  Widget build(BuildContext context, SurfaceRenderRequest request) {
    final envelope = request.envelope;
    final payload = payloadOf(envelope);
    if (payload == null) {
      request.onFailure('mock_payload');
      return const SizedBox.shrink();
    }
    final binding = MockScope.maybeOf(context);
    if (binding == null) {
      return MockPosterCard(
        fallbackText: envelope.fallbackText,
        strip: null,
        load: (_) async => null,
      );
    }
    final card = ListenableBuilder(
      listenable: binding,
      builder: (context, _) {
        final open = binding.openWorkspace;
        return MockPosterCard(
          key: ValueKey<String>('mock:${envelope.surfaceId}'),
          fallbackText: envelope.fallbackText,
          // The first target pack's posters (design MS4a, MS8).
          strip: binding
              .postersOf(envelope, payload)
              .strip(payload.targets.first),
          load: (posterId) => binding.posterBytes(envelope.surfaceId, posterId),
          // The phone's own strip while the Mac's is missing (MS8a).
          captured: binding.deviceStrip(envelope, payload),
          onOpen: open == null ? null : () => open(envelope.surfaceId),
        );
      },
    );
    // The Studio that opens from here is a WebView: warm its provider now,
    // before the owner taps (placement rule W2).
    return binding.openWorkspace == null ? card : WebViewWarmUp(child: card);
  }

  @override
  Widget buildWorkspace(BuildContext context, SurfaceRenderRequest request) {
    final payload = payloadOf(request.envelope);
    if (payload == null) {
      request.onFailure('mock_payload');
      return const SizedBox.shrink();
    }
    return MockStudioView(
      key: ValueKey<String>('mock-studio:${request.envelope.surfaceId}'),
      envelope: request.envelope,
      payload: payload,
      binding: MockScope.maybeOf(context),
      newController: newController,
    );
  }
}
