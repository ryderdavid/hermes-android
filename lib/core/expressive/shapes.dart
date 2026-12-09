import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/scheduler.dart';

/// A Material 3 Expressive shape from material_ui's shape library
/// ([MaterialShapes]), under the short names the app has always used.
///
/// An enum so marks and borders built from it stay `const`; [polygon] is
/// the library's [RoundedPolygon].
enum ExpressiveShape {
  cookie,
  clover,
  sunny,
  burst,
  flower,
  soft,
  cookie6,
  cookie4,
  clover8,
  pentagon,
  softBurst,
  pill,
  oval;

  /// The library shape this name stands for.
  RoundedPolygon get polygon => switch (this) {
    cookie => MaterialShapes.cookie9Sided,
    clover => MaterialShapes.clover4Leaf,
    sunny => MaterialShapes.sunny,
    burst => MaterialShapes.burst,
    flower => MaterialShapes.flower,
    soft => MaterialShapes.square,
    cookie6 => MaterialShapes.cookie6Sided,
    cookie4 => MaterialShapes.cookie4Sided,
    clover8 => MaterialShapes.clover8Leaf,
    pentagon => MaterialShapes.pentagon,
    softBurst => MaterialShapes.softBurst,
    pill => MaterialShapes.pill,
    oval => MaterialShapes.oval,
  };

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

  /// The outline inside [rect] (centred in its shortest side, as
  /// [MaterialShapeBorder] draws it), turned by [rotation] radians about the
  /// centre.
  Path path(Rect rect, {double rotation = 0}) {
    final path = MaterialShapeBorder(shape: polygon).getOuterPath(rect);
    if (rotation == 0) return path;
    final c = rect.center;
    final turn = Matrix4.identity()
      ..translateByDouble(c.dx, c.dy, 0, 1)
      ..rotateZ(rotation)
      ..translateByDouble(-c.dx, -c.dy, 0, 1);
    return path.transform(turn.storage);
  }
}

/// The Material 3 Expressive loading indicator's motion, to androidx
/// `LoadingIndicator.kt`: every [morphInterval] the outline morphs to the
/// next shape of [ExpressiveShape.morphSequence] on a spring (damping ratio
/// 0.6, stiffness 200) and turns a further quarter on the same spring, while
/// the whole indicator turns once every [rotationPeriod] at a steady speed.
///
/// [ExpressiveLoadingIndicator] is the library's own indicator; this timing
/// drives [ExpressiveMorphPainter], which busy [ShapeMark]s use to morph
/// their fill under a glyph.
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

/// Paints the Material 3 Expressive loading morph at the time [clock] holds
/// ([LoadingMotion]): material_ui's morph between consecutive
/// [MaterialShapes] of [ExpressiveShape.morphSequence] (a lerp of two
/// [MaterialShapeBorder]s), repainting when the clock ticks without
/// rebuilding the widget.
///
/// Kept beside the library's loading indicator because a busy [ShapeMark]
/// needs the morph as a filled background under a still glyph, and some
/// screens need single still frames ([ExpressiveMorphPainter.still]).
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

  static final Map<ExpressiveShape, MaterialShapeBorder> _borders = {
    for (final shape in ExpressiveShape.morphSequence)
      shape: MaterialShapeBorder(shape: shape.polygon),
  };

  /// Shrinks every shape of the sequence alike so each fits the box at any
  /// turn, as androidx `LoadingIndicator` and material_3_expressive do: the
  /// smallest ratio of a shape's bounding box to the circle it sweeps.
  static final double _fit = () {
    const unit = Rect.fromLTWH(0, 0, 1, 1);
    var fit = 1.0;
    for (final border in _borders.values) {
      final path = border.getOuterPath(unit);
      final bounds = path.getBounds();
      var reach = 0.0;
      for (final metric in path.computeMetrics()) {
        for (var d = 0.0; d <= metric.length; d += metric.length / 360) {
          final p = metric.getTangentForOffset(d)!.position;
          reach = math.max(reach, (p - unit.center).distance);
        }
      }
      fit = math.min(fit, math.max(bounds.width, bounds.height) / (2 * reach));
    }
    return fit;
  }();

  @override
  void paint(Canvas canvas, Size size) {
    final frame = LoadingMotion.frame(clock.value);
    final side = size.shortestSide * scale * _fit;
    if (side <= 0) return;
    final center = size.center(Offset.zero);
    // material_ui morphs one MaterialShapeBorder into another when lerped.
    final border = ShapeBorder.lerp(
      _borders[frame.from],
      _borders[frame.to],
      frame.t,
    )!;
    final turn = Matrix4.identity()
      ..translateByDouble(center.dx, center.dy, 0, 1)
      ..rotateZ(frame.turn)
      ..translateByDouble(-center.dx, -center.dy, 0, 1);
    final path = border
        .getOuterPath(
          Rect.fromCenter(center: center, width: side, height: side),
        )
        .transform(turn.storage);
    canvas.drawPath(path, Paint()..color = color);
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
/// and clipping: a `const` name for material_ui's [MaterialShapeBorder],
/// which does the drawing and morphs when two of these are lerped.
class ExpressiveShapeBorder extends OutlinedBorder {
  const ExpressiveShapeBorder(this.shape, {super.side});

  final ExpressiveShape shape;

  /// The library border this stands for.
  MaterialShapeBorder get material =>
      MaterialShapeBorder(shape: shape.polygon, side: side);

  static ShapeBorder? _asMaterial(ShapeBorder? border) =>
      border is ExpressiveShapeBorder ? border.material : border;

  @override
  ExpressiveShapeBorder copyWith({BorderSide? side}) =>
      ExpressiveShapeBorder(shape, side: side ?? this.side);

  @override
  EdgeInsetsGeometry get dimensions => material.dimensions;

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      material.getInnerPath(rect, textDirection: textDirection);

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      material.getOuterPath(rect, textDirection: textDirection);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) =>
      material.paint(canvas, rect, textDirection: textDirection);

  @override
  ShapeBorder scale(double t) =>
      ExpressiveShapeBorder(shape, side: side.scale(t));

  @override
  ShapeBorder? lerpFrom(ShapeBorder? a, double t) {
    if (t == 1) return this;
    return material.lerpFrom(_asMaterial(a), t);
  }

  @override
  ShapeBorder? lerpTo(ShapeBorder? b, double t) {
    if (t == 0) return this;
    return material.lerpTo(_asMaterial(b), t);
  }

  @override
  bool operator ==(Object other) =>
      other is ExpressiveShapeBorder &&
      other.shape == shape &&
      other.side == side;

  @override
  int get hashCode => Object.hash(shape, side);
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
