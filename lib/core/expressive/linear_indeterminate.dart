import 'package:material_ui/material_ui.dart';

import '../theme/hermes_theme.dart';

/// The Material 3 indeterminate linear progress indicator (the "worm"),
/// flat, slowed down (hmy-h1vj): material_ui's [LinearProgressIndicator]
/// in its 2024 look (`year2023: false`: fully rounded ends, a 4 dp gap
/// between indicator and track, MDC-Android's segment timing), driven by a
/// controller whose cycle is [baseCycle] times [durationScale]
/// (MDC `indeterminateAnimatorDurationScale`).
///
/// The library's own controller has a fixed 1800 ms cycle and
/// material_3_expressive's linear indicator a fixed 1750 ms one; the
/// controller here is the only reason this widget exists.
///
/// Under reduced motion it is not built at all (the caller shows a still
/// line).
class IndeterminateLinearIndicator extends StatefulWidget {
  const IndeterminateLinearIndicator({
    this.durationScale = defaultDurationScale,
    this.thickness = trackThickness,
    this.color,
    this.trackColor,
    super.key,
  });

  /// MDC `TOTAL_DURATION_IN_MS`.
  static const baseCycle = Duration(milliseconds: 1800);

  /// MDC `trackThickness` for M3 (and Compose `TrackThickness`).
  static const trackThickness = 4.0;

  /// MDC `indicatorTrackGapSize` (Compose `TrackActiveSpace`).
  static const trackGap = 4.0;

  /// Slower and gentler than the spec's default of 1: one cycle in 3.6 s.
  static const defaultDurationScale = 2.0;

  final double durationScale;
  final double thickness;
  final Color? color;
  final Color? trackColor;

  @override
  State<IndeterminateLinearIndicator> createState() =>
      _IndeterminateLinearIndicatorState();
}

class _IndeterminateLinearIndicatorState
    extends State<IndeterminateLinearIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _cycle,
  )..repeat();

  Duration get _cycle =>
      IndeterminateLinearIndicator.baseCycle * widget.durationScale;

  @override
  void didUpdateWidget(IndeterminateLinearIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.durationScale != widget.durationScale) {
      _controller
        ..duration = _cycle
        ..repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final thickness = widget.thickness;
    // Its own layer: the list around it never repaints per frame.
    return RepaintBoundary(
      child: SizedBox(
        height: thickness,
        width: double.infinity,
        child: LinearProgressIndicator(
          controller: _controller,
          // ignore: deprecated_member_use
          year2023: false,
          minHeight: thickness,
          borderRadius: BorderRadius.circular(thickness / 2),
          trackGap: IndeterminateLinearIndicator.trackGap,
          color: widget.color ?? HermesProgressRoles.linearIndicator(scheme),
          backgroundColor:
              widget.trackColor ?? HermesProgressRoles.linearTrack(scheme),
        ),
      ),
    );
  }
}
