import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The moving parts of the live step card's rail (hmy-gz1l.1), drawn at
/// Material 3 Expressive's wavy progress sizes: a 4 dp round-capped line, a
/// 3 dp wave amplitude in a 10 dp-tall rail, a 40 dp wavelength for the
/// running segment (M3's determinate wave) and 20 dp for the worm (M3's
/// indeterminate wave). Both fade at their ends, so a wave never starts or
/// stops on a hard edge of the straight line beside it.
abstract final class WavyRail {
  static const height = 10.0;
  static const stroke = 4.0;
  static const amplitude = 3.0;
  static const segmentWavelength = 40.0;
  static const wormWavelength = 20.0;
  static const wormLength = 60.0;

  /// The wave moves one wavelength a second, M3's default speed.
  static const waveCycle = Duration(seconds: 1);

  /// One crawl of the worm, from off the left end to off the right end.
  static const crawlCycle = Duration(milliseconds: 2800);
  static const crawlCurve = Cubic(0.4, 0, 0.6, 1);
}

/// Fades a child in over its first and out over its last [edge] of width.
class _EdgeFade extends StatelessWidget {
  const _EdgeFade({required this.edge, required this.child});

  final double edge;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // A mask only reads alpha: any opaque colour keeps the child.
    final keep = Theme.of(context).colorScheme.onSurface.withValues(alpha: 1);
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (rect) => LinearGradient(
        colors: [Colors.transparent, keep, keep, Colors.transparent],
        stops: [0, edge, 1 - edge, 1],
      ).createShader(rect),
      child: child,
    );
  }
}

Path _sine(
  double from,
  double to, {
  required double wavelength,
  required double shift,
  required double mid,
}) {
  final path = Path();
  for (var x = from; x <= to; x += 1) {
    final y =
        mid +
        WavyRail.amplitude * math.sin((x - shift) / wavelength * 2 * math.pi);
    x == from ? path.moveTo(x, y) : path.lineTo(x, y);
  }
  return path;
}

Paint _line(Color color) => Paint()
  ..color = color
  ..style = PaintingStyle.stroke
  ..strokeWidth = WavyRail.stroke
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

/// The running call's segment: a wave that slides along inside it.
class RailSquiggle extends StatelessWidget {
  const RailSquiggle({super.key, required this.color, required this.phase});

  final Color color;

  /// 0–1 through one wavelength; a stopped animation holds the wave still.
  final Animation<double> phase;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: WavyRail.height,
    child: ClipRect(
      child: _EdgeFade(
        edge: 0.18,
        child: CustomPaint(
          size: Size.infinite,
          painter: _SquigglePainter(color, phase),
        ),
      ),
    ),
  );
}

class _SquigglePainter extends CustomPainter {
  _SquigglePainter(this.color, this.phase) : super(repaint: phase);

  final Color color;
  final Animation<double> phase;

  @override
  void paint(Canvas canvas, Size size) {
    const w = WavyRail.segmentWavelength;
    canvas.drawPath(
      _sine(
        -w,
        size.width + w,
        wavelength: w,
        shift: phase.value * w,
        mid: size.height / 2,
      ),
      _line(color),
    );
  }

  @override
  bool shouldRepaint(_SquigglePainter old) =>
      old.color != color || old.phase != phase;
}

/// A step with one call: a short worm crawls along the whole rail over a
/// straight track, coming in past the left end and leaving past the right.
class RailWorm extends StatelessWidget {
  const RailWorm({
    super.key,
    required this.color,
    required this.trackColor,
    required this.crawl,
  });

  final Color color;
  final Color trackColor;

  /// 0–1 through one crawl; a stopped animation holds the worm in place.
  final Animation<double> crawl;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: WavyRail.height,
    child: Stack(
      fit: StackFit.expand,
      children: [
        CustomPaint(painter: _TrackPainter(trackColor)),
        ClipRect(
          child: _EdgeFade(
            edge: 0.14,
            child: CustomPaint(painter: _WormPainter(color, crawl)),
          ),
        ),
      ],
    ),
  );
}

class _TrackPainter extends CustomPainter {
  _TrackPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const r = WavyRail.stroke / 2;
    final mid = size.height / 2;
    canvas.drawLine(Offset(r, mid), Offset(size.width - r, mid), _line(color));
  }

  @override
  bool shouldRepaint(_TrackPainter old) => old.color != color;
}

class _WormPainter extends CustomPainter {
  _WormPainter(this.color, this.crawl) : super(repaint: crawl);

  final Color color;
  final Animation<double> crawl;

  @override
  void paint(Canvas canvas, Size size) {
    const length = WavyRail.wormLength;
    final t = WavyRail.crawlCurve.transform(crawl.value.clamp(0.0, 1.0));
    final tail = -length + t * (size.width + length);
    // The wave stays put on the rail and the worm rides along it, so its
    // shape ripples as it moves.
    canvas.drawPath(
      _sine(
        tail,
        tail + length,
        wavelength: WavyRail.wormWavelength,
        shift: 0,
        mid: size.height / 2,
      ),
      _line(color),
    );
  }

  @override
  bool shouldRepaint(_WormPainter old) =>
      old.color != color || old.crawl != crawl;
}
