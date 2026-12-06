import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/expressive/loading.dart';

/// The wavy bar's ends (Ryder's Fold8, hmy-3rpb): the wave started with a
/// vertical jump from the centre line to the wave, a hook at its start, and
/// ended at whatever height its last whole pixel had.
void main() {
  Offset point(Path path, double t) {
    final metric = path.computeMetrics().single;
    return metric.getTangentForOffset(metric.length * t)!.position;
  }

  for (final phase in [0.0, 0.13, 0.5, 0.87]) {
    test('both ends sit on the centre line (phase $phase)', () {
      final path = WavePainter.wavePath(
        from: 3.4,
        to: 117.8,
        mid: 6,
        amplitude: 3.2,
        phase: phase,
      );
      final start = point(path, 0);
      final end = point(path, 1);
      expect(start.dx, closeTo(3.4, 1e-3));
      expect(start.dy, closeTo(6, 1e-3));
      expect(end.dx, closeTo(117.8, 1e-3));
      expect(end.dy, closeTo(6, 1e-3));
    });
  }

  test('no vertical step at the start: the path never goes back on x', () {
    final path = WavePainter.wavePath(
      from: 10.5,
      to: 80.25,
      mid: 6,
      amplitude: 3.2,
      phase: 0.3,
    );
    final metric = path.computeMetrics().single;
    var lastX = double.negativeInfinity;
    for (var i = 0; i <= 400; i++) {
      final x = metric
          .getTangentForOffset(metric.length * i / 400)!
          .position
          .dx;
      expect(x, greaterThanOrEqualTo(lastX - 1e-6));
      // A vertical hook would hold x still while y moves by the amplitude.
      lastX = x;
    }
    // The first pixel rises gently, not by the full amplitude.
    final early = metric.getTangentForOffset(1)!.position;
    expect((early.dy - 6).abs(), lessThan(1.0));
  });

  test('the middle of the wave keeps its full height', () {
    final path = WavePainter.wavePath(
      from: 0,
      to: 96,
      mid: 6,
      amplitude: 3.2,
      phase: 0,
    );
    final bounds = path.getBounds();
    expect(bounds.top, closeTo(6 - 3.2, 0.05));
    expect(bounds.bottom, closeTo(6 + 3.2, 0.05));
  });
}
