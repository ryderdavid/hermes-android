import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/scheduler.dart';

/// A Material 3 Expressive shape from the shape library, drawn as a polar
/// curve `r(θ) = (1 + amplitude · cos(lobes · θ)) / (1 + amplitude)`.
///
/// Flutter 3.44 ships no shape library (design D1, D2), so the few shapes the
/// app uses are approximated this way: close enough to read as the M3E shapes
/// at avatar and indicator sizes, and cheap to morph between.
@immutable
class ExpressiveShape {
  const ExpressiveShape(
    this.name,
    this.lobes,
    this.amplitude, [
    this.rotation = 0,
    this.aspect = 1,
    this.squareness = 2,
  ]);

  final String name;
  final int lobes;
  final double amplitude;

  /// Height over width before [rotation]: below 1 squashes the outline into
  /// an oval (with [squareness] 2) or a pill (higher [squareness]).
  final double aspect;

  /// The superellipse exponent squashed outlines follow: 2 is an ellipse,
  /// higher flattens the sides towards a pill.
  final double squareness;

  /// Turn applied to every outline, in radians, so shapes like the 4-sided
  /// cookie sit flat rather than on a point.
  final double rotation;

  static const cookie = ExpressiveShape('cookie', 9, 0.07);
  static const clover = ExpressiveShape('clover', 4, 0.22);
  static const sunny = ExpressiveShape('sunny', 8, 0.05);
  static const burst = ExpressiveShape('burst', 12, 0.08);
  static const flower = ExpressiveShape('flower', 6, 0.14);
  static const soft = ExpressiveShape('soft', 4, 0.06);
  static const cookie6 = ExpressiveShape('cookie6', 6, 0.09);
  static const cookie4 = ExpressiveShape('cookie4', 4, 0.13, math.pi / 4);
  static const clover8 = ExpressiveShape('clover8', 8, 0.15);
  static const pentagon = ExpressiveShape('pentagon', 5, 0.08, -math.pi / 2);
  static const softBurst = ExpressiveShape('softBurst', 10, 0.1);
  static const pill = ExpressiveShape('pill', 0, 0, math.pi / 4, 0.62, 3.2);
  static const oval = ExpressiveShape('oval', 0, 0, -math.pi / 4, 0.64);

  /// Shapes used for project and connection marks, in assignment order.
  static const marks = [cookie, flower, clover, burst, sunny, soft];

  /// Shapes a chat's topic icon may sit in, picked by a hash of its id.
  static const chatMarks = [
    cookie,
    cookie6,
    cookie4,
    clover,
    clover8,
    sunny,
    burst,
    flower,
    pentagon,
  ];

  /// The sequence the M3E loading indicator — and any busy [ShapeMark] —
  /// morphs through, in order: androidx `LoadingIndicator`'s indeterminate
  /// polygons (SoftBurst, Cookie9Sided, Pentagon, Pill, Sunny, Cookie4Sided,
  /// Oval).
  static const morphSequence = [
    softBurst,
    cookie,
    pentagon,
    pill,
    sunny,
    cookie4,
    oval,
  ];

  /// The outline's radius at angle [a] (unturned), as a fraction of the
  /// radius of the box it is drawn in.
  double radiusAt(double a) {
    final lobe = (1 + amplitude * math.cos(lobes * a)) / (1 + amplitude);
    if (aspect == 1) return lobe;
    final c = math.pow(math.cos(a).abs(), squareness);
    final s = math.pow((math.sin(a) / aspect).abs(), squareness);
    return lobe * math.pow(c + s, -1 / squareness).toDouble();
  }

  /// The outline inside [rect], starting at angle 0 and turned by [rotation]
  /// radians.
  Path path(Rect rect, {double rotation = 0}) {
    final center = rect.center;
    final radius = rect.shortestSide / 2;
    final path = Path();
    const steps = 180;
    for (var i = 0; i <= steps; i++) {
      final a = i * 2 * math.pi / steps;
      final r = radius * radiusAt(a);
      final turn = a + rotation + this.rotation;
      final p = center + Offset(math.cos(turn), math.sin(turn)) * r;
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    return path..close();
  }

  @override
  bool operator ==(Object other) =>
      other is ExpressiveShape &&
      other.lobes == lobes &&
      other.amplitude == amplitude &&
      other.rotation == rotation &&
      other.aspect == aspect &&
      other.squareness == squareness;

  @override
  int get hashCode =>
      Object.hash(lobes, amplitude, rotation, aspect, squareness);

  @override
  String toString() => 'ExpressiveShape.$name';
}

/// The Material 3 Expressive loading indicator's motion, to androidx
/// `LoadingIndicator.kt`: every [morphInterval] the outline morphs to the
/// next shape of [ExpressiveShape.morphSequence] on a spring (damping ratio
/// 0.6, stiffness 200) and turns a further quarter on the same spring, while
/// the whole indicator turns once every [rotationPeriod] at a steady speed.
abstract final class LoadingMotion {
  static const morphInterval = Duration(milliseconds: 650);
  static const rotationPeriod = Duration(milliseconds: 4666);
  static const dampingRatio = 0.6;
  static const stiffness = 200.0;

  /// The active shape's size in its box: 38 dp in 48 dp.
  static const activeScale = 38 / 48;

  /// The spring's position at [seconds] after a morph starts, from 0 to 1
  /// (overshooting a little on the way).
  static double spring(double seconds) {
    final w0 = math.sqrt(stiffness);
    final decay = dampingRatio * w0;
    final wd = w0 * math.sqrt(1 - dampingRatio * dampingRatio);
    return 1 -
        math.exp(-decay * seconds) *
            (math.cos(wd * seconds) + decay / wd * math.sin(wd * seconds));
  }

  /// The shapes to blend, how far between them, and the turn in radians at
  /// [elapsed] since the indicator started.
  static ({ExpressiveShape from, ExpressiveShape to, double t, double turn})
  frame(Duration elapsed) {
    const shapes = ExpressiveShape.morphSequence;
    final ms = elapsed.inMicroseconds / 1000;
    final interval = morphInterval.inMilliseconds;
    final morphs = (ms / interval).floor();
    final local = (ms - morphs * interval) / 1000;
    final t = spring(local);
    final turn =
        ms / rotationPeriod.inMilliseconds * 2 * math.pi +
        (morphs + t) * math.pi / 2;
    return (
      from: shapes[morphs % shapes.length],
      to: shapes[(morphs + 1) % shapes.length],
      t: t,
      turn: turn,
    );
  }
}

/// Paints the Material 3 Expressive loading indicator at the time [clock]
/// holds ([LoadingMotion]), repainting when it ticks without rebuilding the
/// widget. Shared by [ExpressiveLoadingIndicator] and busy [ShapeMark]s.
class ExpressiveMorphPainter extends CustomPainter {
  ExpressiveMorphPainter({
    required this.clock,
    required this.color,
    this.scale = 1,
  }) : super(repaint: clock);

  /// One still frame, [at] that time into the motion.
  ExpressiveMorphPainter.still({
    required Color color,
    Duration at = Duration.zero,
    double scale = 1,
  }) : this(clock: _FixedClock(at), color: color, scale: scale);

  final ValueListenable<Duration> clock;
  final Color color;

  /// The shape's size in the box (see [LoadingMotion.activeScale]).
  final double scale;

  /// Time since the indicator started.
  Duration get elapsed => clock.value;

  @override
  void paint(Canvas canvas, Size size) {
    final frame = LoadingMotion.frame(clock.value);
    final from = frame.from;
    final to = frame.to;
    final t = frame.t;
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2 * scale;
    final path = Path();
    const steps = 144;
    for (var i = 0; i <= steps; i++) {
      final a = i * 2 * math.pi / steps;
      final blend =
          from.radiusAt(a - from.rotation) * (1 - t) +
          to.radiusAt(a - to.rotation) * t;
      final rr = radius * math.max(0.05, blend);
      final turn = a + frame.turn;
      final p = center + Offset(math.cos(turn), math.sin(turn)) * rr;
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    canvas.drawPath(path..close(), Paint()..color = color);
  }

  @override
  bool shouldRepaint(ExpressiveMorphPainter old) =>
      old.clock.value != clock.value ||
      old.clock != clock ||
      old.color != color ||
      old.scale != scale;
}

class _FixedClock implements ValueListenable<Duration> {
  const _FixedClock(this.value);

  @override
  final Duration value;

  @override
  void addListener(VoidCallback listener) {}

  @override
  void removeListener(VoidCallback listener) {}
}

/// Drives a [ValueNotifier] of elapsed time from a ticker, for
/// [ExpressiveMorphPainter]. It holds at zero while [running] is false.
mixin LoadingClock<T extends StatefulWidget> on State<T>, TickerProvider {
  final ValueNotifier<Duration> loadingClock = ValueNotifier(Duration.zero);
  late final Ticker _loadingTicker = createTicker(
    (elapsed) => loadingClock.value = elapsed,
  );

  /// Starts or stops the clock; stopped, it shows the first frame.
  void runLoadingClock(bool running) {
    if (running == _loadingTicker.isActive) return;
    if (running) {
      _loadingTicker.start();
    } else {
      _loadingTicker.stop();
      loadingClock.value = Duration.zero;
    }
  }

  @override
  void dispose() {
    _loadingTicker.dispose();
    loadingClock.dispose();
    super.dispose();
  }
}

/// An [ExpressiveShape] as a [ShapeBorder], for `Material`, `ShapeDecoration`
/// and clipping.
class ExpressiveShapeBorder extends OutlinedBorder {
  const ExpressiveShapeBorder(this.shape, {super.side});

  final ExpressiveShape shape;

  @override
  ExpressiveShapeBorder copyWith({BorderSide? side}) =>
      ExpressiveShapeBorder(shape, side: side ?? this.side);

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.all(side.width);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      shape.path(rect.deflate(side.width));

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      shape.path(rect);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (side.style == BorderStyle.none || side.width == 0) return;
    canvas.drawPath(shape.path(rect.deflate(side.width / 2)), side.toPaint());
  }

  @override
  ShapeBorder scale(double t) =>
      ExpressiveShapeBorder(shape, side: side.scale(t));
}

/// A container role pairing used to fill a [ShapeMark].
enum MarkTone { primary, secondary, tertiary }

/// The shape and tone a project, connection or chat group is drawn with.
@immutable
class MarkStyle {
  const MarkStyle(this.shape, this.tone);

  final ExpressiveShape shape;
  final MarkTone tone;

  /// A stable style for [key] (a project id or name), so one project looks
  /// the same on Home, in Chats and in the chat app bar.
  factory MarkStyle.forKey(String key) {
    var hash = 0;
    for (final unit in key.codeUnits) {
      hash = (hash * 31 + unit) & 0x7fffffff;
    }
    final shape = ExpressiveShape.marks[hash % ExpressiveShape.marks.length];
    final tone = MarkTone.values[(hash ~/ 7) % MarkTone.values.length];
    return MarkStyle(shape, tone);
  }

  /// Chats with no project share this mark.
  static const unassigned = MarkStyle(ExpressiveShape.soft, MarkTone.secondary);

  @override
  bool operator ==(Object other) =>
      other is MarkStyle && other.shape == shape && other.tone == tone;

  @override
  int get hashCode => Object.hash(shape, tone);

  (Color, Color) colors(ColorScheme scheme) => switch (tone) {
    MarkTone.primary => (scheme.primaryContainer, scheme.onPrimaryContainer),
    MarkTone.secondary => (
      scheme.secondaryContainer,
      scheme.onSecondaryContainer,
    ),
    MarkTone.tertiary => (scheme.tertiaryContainer, scheme.onTertiaryContainer),
  };
}

/// How a [ShapeMark]'s background moves: still, the M3E loading morph, a
/// fade in and out, or a slow plain turn of its own shape ([turnPeriod]).
enum MarkMotion {
  none,
  morph,
  pulse,
  turn;

  /// One full turn of [MarkMotion.turn]: slow enough to read as alive, not
  /// busy, when many marks turn at once.
  static const turnPeriod = Duration(seconds: 6);
}

/// An expressive shape filled with a container role, holding an [icon] or
/// the first letter of [label].
class ShapeMark extends StatelessWidget {
  const ShapeMark({
    required this.style,
    this.label,
    this.icon,
    this.size = 44,
    this.iconScale = 0.45,
    this.busy = false,
    this.colors,
    this.motion,
    super.key,
  });

  final MarkStyle style;
  final String? label;
  final IconData? icon;
  final double size;

  /// The icon's size as a fraction of [size].
  final double iconScale;

  /// While true, the background morphs and spins through
  /// [ExpressiveShape.morphSequence] (the M3E loading animation); the glyph
  /// on top stays still.
  final bool busy;

  /// Optional fill/glyph override, used by the chat app bar's connection state.
  final (Color fill, Color ink)? colors;

  /// Explicit motion takes precedence over [busy], including [MarkMotion.none].
  final MarkMotion? motion;

  @override
  Widget build(BuildContext context) {
    final (fill, ink) = colors ?? style.colors(Theme.of(context).colorScheme);
    final resolvedMotion =
        motion ?? (busy ? MarkMotion.morph : MarkMotion.none);
    final text = (label ?? '').trim();
    final glyph = icon != null
        ? Icon(icon, size: size * iconScale, color: ink)
        : Text(
            text.isEmpty ? '' : text.characters.first.toUpperCase(),
            style: TextStyle(
              color: ink,
              fontSize: size * 0.38,
              fontWeight: FontWeight.w700,
              height: 1,
            ),
          );
    return ExcludeSemantics(
      child: switch (resolvedMotion) {
        MarkMotion.morph => _MorphingShapeMark(
          fill: fill,
          size: size,
          child: Center(child: glyph),
        ),
        MarkMotion.turn => _TurningShapeMark(
          fill: fill,
          size: size,
          shape: style.shape,
          child: Center(child: glyph),
        ),
        MarkMotion.pulse => _PulsingShapeMark(
          fill: fill,
          size: size,
          shape: style.shape,
          child: Center(child: glyph),
        ),
        MarkMotion.none => SizedBox.square(
          dimension: size,
          child: DecoratedBox(
            decoration: ShapeDecoration(
              color: fill,
              shape: ExpressiveShapeBorder(style.shape),
            ),
            child: Center(child: glyph),
          ),
        ),
      },
    );
  }
}

class _PulsingShapeMark extends StatefulWidget {
  const _PulsingShapeMark({
    required this.fill,
    required this.size,
    required this.shape,
    required this.child,
  });

  final Color fill;
  final double size;
  final ExpressiveShape shape;
  final Widget child;

  @override
  State<_PulsingShapeMark> createState() => _PulsingShapeMarkState();
}

class _PulsingShapeMarkState extends State<_PulsingShapeMark>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    // 1.0 -> 0.55 -> 1.0 over 1.6s total: one way is 800ms.
    duration: const Duration(milliseconds: 800),
  )..repeat(reverse: true);
  late final Animation<double> _opacity = Tween<double>(
    begin: 1,
    end: 0.55,
  ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: SizedBox.square(
        dimension: widget.size,
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: widget.fill,
            shape: ExpressiveShapeBorder(widget.shape),
          ),
          child: widget.child,
        ),
      ),
    );
  }
}

/// A [ShapeMark] background running the M3E morph, with a still [child] on
/// top. Kept separate from [ShapeMark] so the idle path stays stateless and
/// pixel-identical.
class _MorphingShapeMark extends StatefulWidget {
  const _MorphingShapeMark({
    required this.fill,
    required this.size,
    required this.child,
  });

  final Color fill;
  final double size;
  final Widget child;

  @override
  State<_MorphingShapeMark> createState() => _MorphingShapeMarkState();
}

class _MorphingShapeMarkState extends State<_MorphingShapeMark>
    with SingleTickerProviderStateMixin, LoadingClock {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Reduced motion holds the first shape still.
    runLoadingClock(!(MediaQuery.maybeDisableAnimationsOf(context) ?? false));
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: widget.size,
      child: Stack(
        children: [
          Positioned.fill(
            child: RepaintBoundary(
              child: CustomPaint(
                painter: ExpressiveMorphPainter(
                  clock: loadingClock,
                  color: widget.fill,
                ),
              ),
            ),
          ),
          widget.child,
        ],
      ),
    );
  }
}

/// A [ShapeMark] whose own shape turns slowly ([MarkMotion.turnPeriod]) at
/// a steady speed under a still [child]: a running thread's mark. Reduced
/// motion holds it still.
class _TurningShapeMark extends StatefulWidget {
  const _TurningShapeMark({
    required this.fill,
    required this.size,
    required this.shape,
    required this.child,
  });

  final Color fill;
  final double size;
  final ExpressiveShape shape;
  final Widget child;

  @override
  State<_TurningShapeMark> createState() => _TurningShapeMarkState();
}

class _TurningShapeMarkState extends State<_TurningShapeMark>
    with SingleTickerProviderStateMixin {
  late final AnimationController _turn = AnimationController(
    vsync: this,
    duration: MarkMotion.turnPeriod,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _turn
        ..stop()
        ..value = 0;
    } else if (!_turn.isAnimating) {
      _turn.repeat();
    }
  }

  @override
  void dispose() {
    _turn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: widget.size,
      child: Stack(
        children: [
          Positioned.fill(
            child: RepaintBoundary(
              child: RotationTransition(
                turns: _turn,
                child: DecoratedBox(
                  decoration: ShapeDecoration(
                    color: widget.fill,
                    shape: ExpressiveShapeBorder(widget.shape),
                  ),
                ),
              ),
            ),
          ),
          widget.child,
        ],
      ),
    );
  }
}
