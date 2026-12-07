import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';
import '../../theme/hermes_theme.dart';
import '../../trusted_host/trusted_host_controller.dart';
import '../../trusted_host/webview_start_up.dart';
import '../../widgets/trusted_host_view.dart';
import '../surface_renderer.dart';
import '../surface_wire.dart';
import 'mock_binding.dart';
import 'mock_poster_card.dart';
import 'mock_studio_protocol.dart';
import 'mock_studio_session.dart';
import 'mock_wire.dart';

String _hex(Color color) =>
    '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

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
      newController: newController,
    );
  }
}

/// The live Studio of one mock. It owns the page's controller for exactly as
/// long as it is in the tree: created here, released when the workspace
/// closes or the chat is left.
class MockStudioView extends StatefulWidget {
  const MockStudioView({
    required this.envelope,
    required this.payload,
    this.newController,
    super.key,
  });

  final SurfaceEnvelope envelope;
  final MockPayload payload;
  final TrustedHostController Function()? newController;

  @override
  State<MockStudioView> createState() => MockStudioViewState();
}

class MockStudioViewState extends State<MockStudioView> {
  late final MockStudioSession session;

  @override
  void initState() {
    super.initState();
    final controller =
        widget.newController?.call() ??
        TrustedHostController(protocol: const MockStudioPageProtocol());
    session = MockStudioSession(
      controller: controller,
      surfaceId: widget.envelope.surfaceId,
      payload: widget.payload,
      revision: widget.envelope.revision,
      view: MockView(pack: widget.payload.pack),
    );
    session.start();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scheme = Theme.of(context).colorScheme;
    session.setAppearance(
      accent: {
        'primary': _hex(scheme.primary),
        'on_primary': _hex(scheme.onPrimary),
      },
      reducedMotion: MediaQuery.disableAnimationsOf(context),
    );
    session.setView(
      session.view.copyWith(dark: scheme.brightness == Brightness.dark),
    );
  }

  @override
  void didUpdateWidget(MockStudioView oldWidget) {
    super.didUpdateWidget(oldWidget);
    session.update(widget.payload, widget.envelope.revision);
  }

  @override
  void dispose() {
    session.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth.isFinite) {
          session.setView(
            session.view.copyWith(
              widthClass: MockWidthClass.forWidth(constraints.maxWidth),
            ),
          );
        }
        return TrustedHostView(
          controller: session.controller,
          unavailable: _Unavailable(fallback: widget.envelope.fallbackText),
        );
      },
    );
  }
}

class _Unavailable extends StatelessWidget {
  const _Unavailable({required this.fallback});

  final String fallback;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      key: const Key('mock-studio-unavailable'),
      padding: const EdgeInsets.all(HermesSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            liveRegion: true,
            child: Text(context.l10n.mock_studio_unavailable),
          ),
          const SizedBox(height: HermesSpacing.md),
          Text(fallback, style: Theme.of(context).textTheme.bodyMedium),
        ],
      ),
    );
  }
}
