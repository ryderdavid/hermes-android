import 'package:flutter/widgets.dart';

import '../trusted_host/trust_tier.dart';
import 'surface_layout_memory.dart';
import 'surface_renderers.dart';
import 'surface_wire.dart';

/// An action the owner took on a surface: its name as the payload defines
/// it, and the resolved context to send.
typedef SurfaceActionCallback =
    void Function(String action, Map<String, dynamic> context);

/// Builds the widget for a file a surface refers to (its path, its kind:
/// `file`, `image` or `artifact`, and an optional display name), through the
/// chat's own file flows. Returns `null` to leave the reference as a plain
/// label.
typedef SurfaceFileRefBuilder =
    Widget? Function(
      BuildContext context,
      String path,
      String kind,
      String? label,
    );

/// A renderer's local state for one surface (for A2UI, its data model as the
/// owner edited it), kept by surface id so it outlives the widget.
abstract class SurfaceLocalState {
  /// The saved state for [surfaceId] at [revision], or `null`. State saved
  /// for another revision is not returned: the payload it belonged to is
  /// gone.
  Map<String, dynamic>? read(String surfaceId, int revision);

  void write(String surfaceId, int revision, Map<String, dynamic> state);
}

/// Everything a renderer gets for one surface.
class SurfaceRenderRequest {
  const SurfaceRenderRequest({
    required this.envelope,
    required this.onFailure,
    this.onAction,
    this.localState,
    this.layouts,
    this.onOpenLink,
    this.actionsEnabled = true,
    this.readOnly = false,
    this.inert = false,
    this.fileRefBuilder,
    this.framed = false,
    this.trustedImageOrigins = const {},
    this.onOpenWorkspace,
  });

  /// The surface to draw. Its payload is present.
  final SurfaceEnvelope envelope;

  /// The renderer cannot draw this payload. The card shows the fallback
  /// text. [reason] is a short code for the log; never payload content.
  final void Function(String reason) onFailure;

  /// `null` when the surface takes no actions (closed, or offline).
  final SurfaceActionCallback? onAction;

  final SurfaceLocalState? localState;

  /// Where the surface's parts were placed in earlier revisions, for a
  /// renderer that keeps them in place (a diagram's nodes).
  final SurfaceLayoutMemory? layouts;

  /// Opens a web link the owner tapped. `null` when links are not offered.
  final void Function(Uri url)? onOpenLink;

  /// Controls that send an action look and act enabled. False while an
  /// action is being sent or its reply is awaited, and on a closed surface.
  final bool actionsEnabled;

  /// The surface is drawn inside a card that already has a container, a
  /// title and padding, so its own outermost card adds none.
  final bool framed;

  /// Origins (`scheme://host:port`) an image may be loaded from when the
  /// surface is drawn: the gateway of this connection. Any other remote
  /// image waits for the owner's tap.
  final Set<String> trustedImageOrigins;

  /// Inputs are shown but cannot be changed (an answered or closed form).
  final bool readOnly;

  /// The surface is still streaming (surface-streaming SS8): no button,
  /// field, slider, toggle or local binding responds, and each control is
  /// shown and announced in the standard disabled state until the
  /// committed snapshot arrives.
  final bool inert;

  /// Opens a file reference the owner tapped: its path and kind (`file`,
  /// `image` or `artifact`). `null` when the chat offers no way to.
  final SurfaceFileRefBuilder? fileRefBuilder;

  /// Opens this surface in the workspace, as the card's Expand does, for a
  /// [SurfaceWorkspaceRenderer] whose body opens it on a tap (a poster).
  /// `null` when no workspace is offered.
  final VoidCallback? onOpenWorkspace;
}

/// Draws the payload of one renderer id. Implementations hide the package
/// that does the drawing.
abstract class SurfaceRenderer {
  /// The envelope's `renderer` value this draws.
  String get id;

  /// Whether this build draws `renderer_version` [version].
  bool supportsVersion(String version);

  /// Builds the surface body. It must lay out inside a scrolling column
  /// without a vertical scroll area of its own. A payload it cannot draw is
  /// reported through [SurfaceRenderRequest.onFailure]; an exception thrown
  /// here, or while its widgets build, also ends in the fallback.
  Widget build(BuildContext context, SurfaceRenderRequest request);
}

/// An optional capability of a [SurfaceRenderer]: its surfaces can also be
/// shown large, in a workspace beside or over the chat. A card whose
/// renderer has it offers Expand.
abstract interface class SurfaceWorkspaceRenderer {
  /// Builds the workspace body for the surface in [request]. Unlike
  /// [SurfaceRenderer.build] it fills the space it is given and may scroll,
  /// pan and zoom.
  Widget buildWorkspace(BuildContext context, SurfaceRenderRequest request);
}

/// An optional addition to a [SurfaceWorkspaceRenderer] whose workspace is
/// offered for some surfaces only: an MCP App view only for a server the
/// owner opted in on this phone.
abstract interface class SurfaceWorkspaceGate {
  /// Whether the card offers Expand for [envelope].
  bool offersWorkspace(SurfaceEnvelope envelope);
}

/// Whether [renderer] shows [envelope] in a workspace.
bool surfaceOffersWorkspace(
  SurfaceRenderer? renderer,
  SurfaceEnvelope envelope,
) =>
    renderer is SurfaceWorkspaceRenderer &&
    (renderer is! SurfaceWorkspaceGate ||
        (renderer as SurfaceWorkspaceGate).offersWorkspace(envelope));

/// The renderers this build has, by id, and the trust tier of each id.
class SurfaceRendererRegistry {
  /// A registry whose tiers are [surfaceRendererTiers].
  SurfaceRendererRegistry([Iterable<SurfaceRenderer> renderers = const []])
    : this.withTiers(renderers, surfaceRendererTiers);

  /// A registry with its own tier table, for a test renderer.
  SurfaceRendererRegistry.withTiers(
    Iterable<SurfaceRenderer> renderers,
    this._tiers,
  ) {
    for (final renderer in renderers) {
      register(renderer);
    }
  }

  /// A registry with no renderer: every surface shows its fallback.
  static final SurfaceRendererRegistry empty = SurfaceRendererRegistry();

  final Map<String, SurfaceRenderer> _renderers = {};
  final Map<String, TrustTier> _tiers;

  void register(SurfaceRenderer renderer) => _renderers[renderer.id] = renderer;

  /// The trust tier of renderer [id], or `null` when it has none.
  TrustTier? tierOf(String id) => _tiers[id];

  /// The renderer for [id] at [version], or `null` when either is
  /// unsupported or [id] has no trust tier: a renderer without a tier is
  /// never drawn, so its surface shows the fallback text.
  SurfaceRenderer? lookup(String id, String version) {
    if (tierOf(id) == null) return null;
    final renderer = _renderers[id];
    return renderer != null && renderer.supportsVersion(version)
        ? renderer
        : null;
  }
}
