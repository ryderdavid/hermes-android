import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The moving parts of the live step card's rail (hmy-gz1l.1), drawn at
/// Material 3 Expressive's wavy progress sizes: a 4 dp round-capped line, a
/// 3 dp wave amplitude in a 10 dp-tall rail and a 20 dp wavelength. The
/// running segment and the worm share that one wave. Each wave eases down
/// to the rail's centre line at both ends, so its first and last points
/// sit on the rail, never above or below it.
abstract final class WavyRail {
  static const height = 10.0;
  static const stroke = 4.0;
  static const amplitude = 3.0;
  static const wavelength = 20.0;
  static const wormLength = 60.0;

  /// How far in from each end the wave takes to reach full height.
  static const taper = 15.0;

  /// The wave moves one wavelength a second, M3's default speed.
  static const waveCycle = Duration(seconds: 1);

  /// One crawl of the worm, from off the left end to off the right end.
  static const crawlCycle = Duration(milliseconds: 2800);
  static const crawlCurve = Cubic(0.4, 0, 0.6, 1);
}

/// A sine from [from] to [to] whose height eases from zero at both ends to
/// full [WavyRail.amplitude] within [WavyRail.taper] of them, so the path
/// starts and ends on [mid]. [shift] slides the wave along the path.
Path _wave(
  double from,
  double to, {
  required double shift,
  required double mid,
}) {
  final path = Path();
  final reach = math.min(WavyRail.taper, (to - from) / 2);
  for (var x = from; x <= to + 0.001; x += 1) {
    final edge = math.min(x - from, to - x).clamp(0.0, reach) / reach;
    final ease = edge * edge * (3 - 2 * edge);
    final y =
        mid +
        WavyRail.amplitude *
            ease *
            math.sin((x - shift) / WavyRail.wavelength * 2 * math.pi);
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

/// The running call's segment: a wave that slides along inside it, its ends
/// on the rail line where the straight segments beside it meet it.
class RailSquiggle extends StatelessWidget {
  const RailSquiggle({super.key, required this.color, required this.phase});

  final Color color;

  /// 0–1 through one wavelength; a stopped animation holds the wave still.
  final Animation<double> phase;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: WavyRail.height,
    child: CustomPaint(
      size: Size.infinite,
      painter: _SquigglePainter(color, phase),
    ),
  );
}

class _SquigglePainter extends CustomPainter {
  _SquigglePainter(this.color, this.phase) : super(repaint: phase);

  final Color color;
  final Animation<double> phase;

  @override
  void paint(Canvas canvas, Size size) {
    // Inset by the cap's radius so the round ends stay inside the segment,
    // as a straight segment's do.
    const r = WavyRail.stroke / 2;
    canvas.drawPath(
      _wave(
        r,
        size.width - r,
        shift: phase.value * WavyRail.wavelength,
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
/// Its head and tail sit on the track; it fades where the track ends.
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
  Widget build(BuildContext context) {
    // A mask only reads alpha: any opaque colour keeps the worm.
    final keep = Theme.of(context).colorScheme.onSurface.withValues(alpha: 1);
    return SizedBox(
      height: WavyRail.height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(painter: _TrackPainter(trackColor)),
          ClipRect(
            child: ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: (rect) => LinearGradient(
                colors: [Colors.transparent, keep, keep, Colors.transparent],
                stops: const [0, 0.14, 0.86, 1],
              ).createShader(rect),
              child: CustomPaint(painter: _WormPainter(color, crawl)),
            ),
          ),
        ],
      ),
    );
  }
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
      _wave(tail, tail + length, shift: 0, mid: size.height / 2),
      _line(color),
    );
  }

  @override
  bool shouldRepaint(_WormPainter old) =>
      old.color != color || old.crawl != crawl;
}
