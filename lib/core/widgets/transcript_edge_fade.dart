import 'package:material_ui/material_ui.dart';

// Transcript edge fades shared by the chat's two scroll boundaries: the
// navigation backdrop under the floating composer (hmy-qwu) and its mirror
// under the chat header (hmy-sjz.3). Both use one ramp depth and one linear
// opacity curve so the top and bottom edges read as the same treatment.

/// Which transcript edge a [TranscriptEdgeFade] covers.
enum TranscriptEdge { top, bottom }

/// A paint-only transcript boundary: [color] fully opaque over
/// [solidExtent] at [edge], then a linear ramp to transparent over
/// [fadeExtent] towards the transcript.
///
/// It takes no pointers, semantics or layout space of its own; size it with
/// the enclosing [Positioned] (height `solidExtent + fadeExtent`). [opacity]
/// scales the whole fade, so a boundary can come in gradually instead of
/// switching on with a hard edge.
class TranscriptEdgeFade extends StatelessWidget {
  const TranscriptEdgeFade({
    required this.edge,
    required this.color,
    this.solidExtent = 0,
    this.fadeExtent = defaultFadeExtent,
    this.opacity = 1,
    super.key,
  });

  /// Ramp depth shared by every transcript edge: the composer's gap plus a
  /// little behind its rounded bottom, mirrored under the header.
  static const double defaultFadeExtent = 24;

  final TranscriptEdge edge;
  final Color color;
  final double solidExtent;
  final double fadeExtent;
  final double opacity;

  /// Total painted depth.
  double get extent => solidExtent + fadeExtent;

  @override
  Widget build(BuildContext context) {
    final strength = opacity.clamp(0.0, 1.0);
    final solid = color.withValues(alpha: strength);
    final clear = color.withAlpha(0);
    final total = extent;
    final rampEnd = total <= 0 ? 1.0 : fadeExtent / total;
    // The ramp starts transparent on the transcript side and reaches the
    // solid color at the edge-side end of [fadeExtent].
    final transcriptSide = edge == TranscriptEdge.bottom
        ? Alignment.topCenter
        : Alignment.bottomCenter;
    final edgeSide = edge == TranscriptEdge.bottom
        ? Alignment.bottomCenter
        : Alignment.topCenter;
    return IgnorePointer(
      child: ExcludeSemantics(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: transcriptSide,
              end: edgeSide,
              colors: [clear, solid, solid],
              stops: [0, rampEnd, 1],
            ),
          ),
        ),
      ),
    );
  }
}

/// The background an [AppBar] in [context] actually paints, resolved the
/// way [AppBar] resolves it: the widget-state-aware theme color (or the
/// Material 3 default for the state), with the elevation surface tint the
/// bar's [Material] applies on top.
///
/// [scrolledUnder] selects the color the bar wears while content scrolls
/// beneath it, which is when a header fade is visible.
Color effectiveAppBarBackground(
  BuildContext context, {
  required bool scrolledUnder,
}) {
  final theme = Theme.of(context);
  final scheme = theme.colorScheme;
  final appBar = AppBarTheme.of(context);
  final states = <WidgetState>{if (scrolledUnder) WidgetState.scrolledUnder};
  final fallback = theme.useMaterial3
      ? (scrolledUnder ? scheme.surfaceContainer : scheme.surface)
      : (scheme.brightness == Brightness.dark
            ? scheme.surface
            : scheme.primary);
  final color =
      WidgetStateProperty.resolveAs<Color?>(appBar.backgroundColor, states) ??
      fallback;
  if (!theme.useMaterial3) return color.withAlpha(255);
  // Material 3 defaults: elevation 0, scrolled-under elevation 3.
  final elevation = scrolledUnder
      ? appBar.scrolledUnderElevation ?? 3
      : appBar.elevation ?? 0;
  final tint = appBar.surfaceTintColor ?? scheme.surfaceTint;
  return ElevationOverlay.applySurfaceTint(
    color,
    tint,
    elevation,
  ).withAlpha(255);
}

/// The chat header's transcript boundary: the bottom navigation fade
/// mirrored under the header (hmy-sjz.3).
///
/// Place it at the top of the transcript's [Stack], below the [AppBar]
/// rather than over it, so the header's title and controls stay crisp and
/// interactive. Transcript content scrolling under the header blends into
/// the header's effective background over [TranscriptEdgeFade.
/// defaultFadeExtent] instead of meeting a hard edge.
///
/// The fade grows with the distance scrolled from the start of [controller]
/// and is absent at the very start, so the first message (and any short
/// chat that does not scroll) is fully readable.
class ChatHeaderEdgeFade extends StatelessWidget {
  const ChatHeaderEdgeFade({required this.controller, super.key});

  final ScrollController controller;

  /// Key of the painted fade.
  static const Key fadeKey = Key('chat-header-edge-fade');

  /// Fade strength for a scroll offset [pixels] past [minScrollExtent].
  static double strengthFor(double pixels, double minScrollExtent) =>
      ((pixels - minScrollExtent) / TranscriptEdgeFade.defaultFadeExtent).clamp(
        0.0,
        1.0,
      );

  double _strength() {
    if (!controller.hasClients) return 0;
    final position = controller.positions.first;
    if (!position.hasContentDimensions || !position.hasPixels) return 0;
    return strengthFor(position.pixels, position.minScrollExtent);
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 0,
      right: 0,
      top: 0,
      height: TranscriptEdgeFade.defaultFadeExtent,
      child: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final strength = _strength();
          if (strength <= 0) return const SizedBox.shrink();
          return TranscriptEdgeFade(
            key: fadeKey,
            edge: TranscriptEdge.top,
            color: effectiveAppBarBackground(context, scrolledUnder: true),
            opacity: strength,
          );
        },
      ),
    );
  }
}
