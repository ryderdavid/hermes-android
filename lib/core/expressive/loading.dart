import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/hermes_theme.dart';
import 'shapes.dart';

/// The Material 3 Expressive loading indicator, to androidx
/// `LoadingIndicator.kt` ([LoadingMotion]): a 38 dp shape in a 48 dp box
/// (scaled with [size]) morphing through seven shapes on a spring, a quarter
/// turn per morph on top of a steady turn, optionally on a container.
/// Reduced motion holds it still.
///
/// Use it for indeterminate waits shorter than a few seconds (a turn
/// starting, a reply streaming); use [WavyProgressIndicator] when progress
/// is known.
class ExpressiveLoadingIndicator extends StatefulWidget {
  const ExpressiveLoadingIndicator({
    this.size = 48,
    this.contained = true,
    this.color,
    this.containerColor,
    this.semanticsLabel,
    super.key,
  });

  final double size;

  /// Draws the shape on a circular container, as the M3E "contained" variant.
  final bool contained;
  final Color? color;
  final Color? containerColor;
  final String? semanticsLabel;

  static const sequence = ExpressiveShape.morphSequence;

  @override
  State<ExpressiveLoadingIndicator> createState() =>
      _ExpressiveLoadingIndicatorState();
}

class _ExpressiveLoadingIndicatorState extends State<ExpressiveLoadingIndicator>
    with SingleTickerProviderStateMixin, LoadingClock {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Reduced motion holds the first shape still.
    runLoadingClock(!(MediaQuery.maybeDisableAnimationsOf(context) ?? false));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // The M3E pairs (hmy-5bvf): primary alone, or on-primary-container on
    // primary container when contained.
    final color =
        widget.color ??
        (widget.contained
            ? HermesProgressRoles.containedIndicator(scheme)
            : HermesProgressRoles.indicator(scheme));
    final container =
        widget.containerColor ?? HermesProgressRoles.container(scheme);
    final indicator = RepaintBoundary(
      child: CustomPaint(
        painter: ExpressiveMorphPainter(
          clock: loadingClock,
          color: color,
          scale: LoadingMotion.activeScale,
        ),
      ),
    );
    return Semantics(
      label: widget.semanticsLabel,
      child: SizedBox.square(
        dimension: widget.size,
        child: widget.contained
            ? DecoratedBox(
                decoration: BoxDecoration(
                  color: container,
                  shape: BoxShape.circle,
                ),
                child: indicator,
              )
            : indicator,
      ),
    );
  }
}

/// A Material 3 Expressive linear progress indicator whose filled part is a
/// wave. [value] null animates the wave along an indeterminate track.
class WavyProgressIndicator extends StatefulWidget {
  const WavyProgressIndicator({
    this.value,
    this.color,
    this.trackColor,
    this.height = 12,
    this.semanticsLabel,
    this.animate = true,
    super.key,
  });

  final double? value;

  /// Indeterminate waves travel along the track; false draws a still wave
  /// (for list rows, where many moving indicators would distract).
  final bool animate;
  final Color? color;
  final Color? trackColor;
  final double height;
  final String? semanticsLabel;

  @override
  State<WavyProgressIndicator> createState() => _WavyProgressIndicatorState();
}

class _WavyProgressIndicatorState extends State<WavyProgressIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _phase = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(WavyProgressIndicator old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    if (widget.value == null && widget.animate) {
      if (!_phase.isAnimating) _phase.repeat();
    } else {
      _phase.stop();
    }
  }

  @override
  void dispose() {
    _phase.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final value = widget.value;
    return Semantics(
      label: widget.semanticsLabel,
      value: value == null ? null : '${(value * 100).round()}%',
      child: SizedBox(
        height: widget.height,
        width: double.infinity,
        child: RepaintBoundary(
          child: AnimatedBuilder(
            animation: _phase,
            builder: (context, _) => CustomPaint(
              painter: WavePainter(
                // A still indeterminate wave shows a fixed stretch of wave.
                value: value ?? (widget.animate ? null : 0.6),
                phase: _phase.value,
                color: widget.color ?? scheme.primary,
                track: widget.trackColor ?? scheme.secondaryContainer,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

@visibleForTesting
class WavePainter extends CustomPainter {
  WavePainter({
    required this.value,
    required this.phase,
    required this.color,
    required this.track,
  });

  final double? value;
  final double phase;
  final Color color;
  final Color track;

  static const stroke = 4.0;
  static const wavelength = 24.0;
  static const gap = 6.0;

  /// Over this length at each end the wave eases into the centre line.
  static const taper = wavelength / 2;

  /// The wave from [from] to [to]. It starts and ends on [mid], easing in and
  /// out over [taper], so the round caps meet the track cleanly. It used to
  /// start with a vertical jump from [mid] to the wave, a hook at the start,
  /// and end at whatever height the last whole pixel had.
  @visibleForTesting
  static Path wavePath({
    required double from,
    required double to,
    required double mid,
    required double amplitude,
    required double phase,
  }) {
    double yAt(double x) {
      final t = math.min(1.0, math.min(x - from, to - x) / taper);
      final ease = t * t * (3 - 2 * t); // smoothstep: no kink where it starts
      return mid +
          amplitude * ease * math.sin((x / wavelength + phase) * 2 * math.pi);
    }

    final wave = Path()..moveTo(from, yAt(from));
    for (var x = from.floorToDouble() + 1; x < to; x += 1) {
      wave.lineTo(x, yAt(x));
    }
    return wave..lineTo(to, yAt(to));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final mid = size.height / 2;
    final amplitude = (size.height - stroke) / 2 * 0.8;
    final start = stroke / 2;
    final end = size.width - stroke / 2;
    final paint = Paint()
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    // Indeterminate: a wave segment travelling along the track.
    final v = value;
    final double from;
    final double to;
    if (v == null) {
      final span = (end - start) * 0.4;
      final head = start + (end - start + span) * phase;
      from = (head - span).clamp(start, end);
      to = head.clamp(start, end);
    } else {
      from = start;
      to = start + (end - start) * v.clamp(0.0, 1.0);
    }

    final trackPaint = paint..color = track;
    if (from - gap > start) {
      canvas.drawLine(Offset(start, mid), Offset(from - gap, mid), trackPaint);
    }
    if (to + gap < end) {
      canvas.drawLine(Offset(to + gap, mid), Offset(end, mid), trackPaint);
    }
    if (to <= from) return;
    canvas.drawPath(
      wavePath(
        from: from,
        to: to,
        mid: mid,
        amplitude: amplitude,
        phase: phase,
      ),
      Paint()
        ..color = color
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(WavePainter old) =>
      old.value != value ||
      old.phase != phase ||
      old.color != color ||
      old.track != track;
}
