import 'package:material_ui/material_ui.dart';
import 'package:hermes_android/core/surfaces/chat_surfaces_binding.dart';
import 'package:hermes_android/core/surfaces/surface_renderer.dart';
import 'package:hermes_android/core/surfaces/surface_renderers.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';
import 'package:hermes_android/core/services/ws_client.dart';
import 'package:hermes_android/core/trusted_host/trust_tier.dart';

const fakeSurfaceId = 's_9f2c41a07b3e';

/// The app's tier table plus the test renderer id `fake`, drawn as native.
const fakeRendererTiers = {...surfaceRendererTiers, 'fake': TrustTier.t0};

/// A registry of [renderers] in which the test renderer id `fake` has a
/// tier, so it is drawn.
SurfaceRendererRegistry fakeRegistry(Iterable<SurfaceRenderer> renderers) =>
    SurfaceRendererRegistry.withTiers(renderers, fakeRendererTiers);

/// An envelope with the given fields; the payload is whatever the test's
/// renderer wants to see.
SurfaceEnvelope fakeEnvelope({
  String surfaceId = fakeSurfaceId,
  String renderer = 'fake',
  String rendererVersion = '1',
  int revision = 1,
  String title = 'Option comparison',
  String fallbackText = 'Three options; B is cheapest. (as of 14:02)',
  SurfaceStatus status = SurfaceStatus.ready,
  List<String> actions = const ['pick_option'],
  Map<String, dynamic>? payload = const {'body': 'drawn'},
}) => SurfaceEnvelope(
  surfaceId: surfaceId,
  name: 'option_compare',
  renderer: renderer,
  rendererVersion: rendererVersion,
  revision: revision,
  title: title,
  fallbackText: fallbackText,
  status: status,
  actions: actions,
  payload: payload,
);

/// A renderer whose behaviour a test picks: draw a themed card, report a
/// failure, throw in build, or throw in a descendant's build.
class FakeSurfaceRenderer implements SurfaceRenderer {
  FakeSurfaceRenderer({this.mode = FakeRenderMode.draw});

  FakeRenderMode mode;
  final List<SurfaceRenderRequest> requests = [];

  @override
  String get id => 'fake';

  @override
  bool supportsVersion(String version) => version == '1';

  @override
  Widget build(BuildContext context, SurfaceRenderRequest request) {
    requests.add(request);
    switch (mode) {
      case FakeRenderMode.throwInBuild:
        throw StateError('renderer build failed');
      case FakeRenderMode.reportFailure:
        request.onFailure('unknown_component');
        return const SizedBox.shrink();
      case FakeRenderMode.throwInChild:
        return const _ThrowingChild();
      case FakeRenderMode.draw:
        return Card(
          key: const Key('fake-surface-body'),
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${request.envelope.payload?['body']}'),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: request.onAction == null
                      ? null
                      : () => request.onAction!('pick_option', {'option': 'B'}),
                  child: const Text('Pick B'),
                ),
              ],
            ),
          ),
        );
    }
  }
}

enum FakeRenderMode { draw, reportFailure, throwInBuild, throwInChild }

class _ThrowingChild extends StatelessWidget {
  const _ThrowingChild();

  @override
  Widget build(BuildContext context) =>
      throw StateError('a component failed to build');
}

/// A scripted [SurfacesGateway].
class FakeSurfacesGateway extends ChangeNotifier
    implements SurfacesGateway, SurfacesGatewayReads {
  // ignore: prefer_initializing_formals
  FakeSurfacesGateway({bool supported = true}) : _supported = supported;

  bool _supported;
  final Map<String, SurfaceEnvelope> surfaces = {};
  final List<String> reads = [];
  final List<Map<String, dynamic>> actions = [];

  /// Called for each action; returns the result or throws the refusal.
  SurfaceActionResult Function(Map<String, dynamic> params)? onAction;

  @override
  bool get supported => _supported;
  set supported(bool value) {
    _supported = value;
    notifyListeners();
  }

  @override
  Listenable get supportChanges => this;

  String? _replayEpoch;

  @override
  String? get replayEpoch => _replayEpoch;
  set replayEpoch(String? value) {
    _replayEpoch = value;
    notifyListeners();
  }

  /// The ids `ui.surface.list` reports as waiting for an answer.
  final List<String> openAsks = [];
  int lists = 0;

  @override
  Future<SurfaceListResult> listSurfaces() async {
    lists++;
    return SurfaceListResult(
      surfaces: [
        for (final surface in surfaces.values)
          surface.copyWith(payload: const {}),
      ],
      openAsks: List.of(openAsks),
    );
  }

  @override
  Future<SurfaceEnvelope> getSurface(String surfaceId) async {
    reads.add(surfaceId);
    final surface = surfaces[surfaceId];
    if (surface == null) {
      throw surfaceRefusalError(SurfaceRpc.get, 'unknown_surface');
    }
    return surface;
  }

  @override
  Future<SurfaceActionResult> sendAction({
    required String surfaceId,
    required int revision,
    required String action,
    required String requestId,
    required Map<String, dynamic> context,
  }) async {
    final params = SurfaceActionWire.params(
      sessionId: 'live',
      surfaceId: surfaceId,
      revision: revision,
      action: action,
      requestId: requestId,
      context: context,
    );
    actions.add(params);
    final handler = onAction;
    if (handler == null) {
      return SurfaceActionResult(kind: 'follow_up', revision: revision);
    }
    return handler(params);
  }
}

/// The error a refused surface call throws.
JsonRpcError surfaceRefusalError(
  String method,
  String reason, [
  Map<String, dynamic> extra = const {},
]) => JsonRpcError(
  method,
  'refused: $reason',
  code: 4030,
  reason: reason,
  data: {'reason': reason, ...extra},
);
