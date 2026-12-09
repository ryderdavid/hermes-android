import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/hermes_theme.dart';

/// The Material 3 indeterminate linear progress indicator (the "worm"),
/// flat, with the spec's own knobs (hmy-h1vj).
///
/// Geometry and timing follow MDC-Android, which the M3 Expressive spec
/// points to as reference:
///
/// - `LinearIndeterminateDisjointAnimatorDelegate`: two segments per cycle
///   of [baseCycle] (1800 ms) times [durationScale]
///   (`indeterminateAnimatorDurationScale`, default 1). Each segment end
///   moves on its own delay and duration: line 1 head 0 + 750 ms, line 1
///   tail 333 + 850 ms, line 2 head 1000 + 567 ms, line 2 tail
///   1267 + 533 ms, on the four `linear_indeterminate_line*_interpolator`
///   cubics.
/// - `Widget.Material3.LinearProgressIndicator`: track thickness 4 dp,
///   fully rounded ends, a 4 dp gap between indicator and track
///   (`indicatorTrackGapSize`). The stop indicator is for determinate
///   progress only, so there is none here.
/// - Wave amplitude 0 (flat; the MDC default), so no wavelength or wave
///   speed applies.
///
/// Flutter's own `LinearProgressIndicator(year2023: false)` draws the same
/// geometry but has a fixed 1800 ms cycle and no duration scale, which is
/// the knob this needs to be slower; hence this small painter.
///
/// One controller drives a [CustomPaint] inside a [RepaintBoundary]: the
/// list around it never rebuilds per frame. Under reduced motion it is not
/// built at all (the caller shows a still line).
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
    return RepaintBoundary(
      child: SizedBox(
        height: widget.thickness,
        width: double.infinity,
        child: CustomPaint(
          painter: IndeterminateLinearPainter(
            progress: _controller,
            color: widget.color ?? HermesProgressRoles.linearIndicator(scheme),
            trackColor:
                widget.trackColor ?? HermesProgressRoles.linearTrack(scheme),
          ),
        ),
      ),
    );
  }
}

/// Paints one frame of [IndeterminateLinearIndicator] at [progress]
/// (0–1 through the cycle).
class IndeterminateLinearPainter extends CustomPainter {
  IndeterminateLinearPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
    this.gap = IndeterminateLinearIndicator.trackGap,
  }) : super(repaint: progress);

  final Animation<double> progress;
  final Color color;
  final Color trackColor;
  final double gap;

  static const _total = 1800.0;

  // MDC DELAY_TO_MOVE_SEGMENT_ENDS / DURATION_TO_MOVE_SEGMENT_ENDS, with
  // the linear_indeterminate_line*_interpolator cubics.
  static const line1Head = Interval(
    0 / _total,
    (0 + 750) / _total,
    curve: Cubic(0.2, 0, 0.8, 1),
  );
  static const line1Tail = Interval(
    333 / _total,
    (333 + 850) / _total,
    curve: Cubic(0.4, 0, 1, 1),
  );
  static const line2Head = Interval(
    1000 / _total,
    (1000 + 567) / _total,
    curve: Cubic(0, 0, 0.65, 1),
  );
  static const line2Tail = Interval(
    1267 / _total,
    (1267 + 533) / _total,
    curve: Cubic(0.1, 0, 0.45, 1),
  );

  /// The two indicator segments at [t], as fractions of the width; a
  /// segment that has not started or has left is empty.
  static List<(double, double)> segmentsAt(double t) => [
    (line1Tail.transform(t), line1Head.transform(t)),
    (line2Tail.transform(t), line2Head.transform(t)),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width;
    if (width <= 0) return;
    final thickness = size.height;
    final radius = Radius.circular(thickness / 2);
    final paint = Paint();

    void pill(double from, double to, Color c) {
      final length = to - from;
      if (length <= 0) return;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(from, 0, to, thickness),
          length < thickness ? Radius.circular(length / 2) : radius,
        ),
        paint..color = c,
      );
    }

    final indicators = [
      for (final (tail, head) in segmentsAt(progress.value))
        if (head - tail > 0) (tail * width, head * width),
    ]..sort((a, b) => a.$1.compareTo(b.$1));

    // The track fills what the indicators leave, kept [gap] away from
    // each indicator end (indicatorTrackGapSize).
    var cursor = 0.0;
    for (final (from, to) in indicators) {
      pill(cursor == 0 ? 0 : cursor + gap, math.max(0, from - gap), trackColor);
      cursor = math.max(cursor, to);
    }
    pill(cursor == 0 ? 0 : cursor + gap, width, trackColor);
    for (final (from, to) in indicators) {
      pill(from, to, color);
    }
  }

  @override
  bool shouldRepaint(IndeterminateLinearPainter old) =>
      old.progress != progress ||
      old.color != color ||
      old.trackColor != trackColor ||
      old.gap != gap;
}
