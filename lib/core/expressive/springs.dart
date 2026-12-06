import 'package:flutter/animation.dart';
import 'package:flutter/physics.dart';

/// Material 3 Expressive motion: springs instead of fixed-duration easing.
///
/// Spatial springs move position, size and shape and may overshoot; effects
/// springs change colour and opacity and never overshoot. Values follow the
/// Expressive motion scheme (damping ratio, stiffness).
abstract final class HermesSprings {
  static const spatialFast = SpringDescription(
    mass: 1,
    stiffness: 800,
    damping: _d * 0.6 * 28.284271247461902,
  );
  static const spatialDefault = SpringDescription(
    mass: 1,
    stiffness: 380,
    damping: _d * 0.8 * 19.493588689617926,
  );
  static const spatialSlow = SpringDescription(
    mass: 1,
    stiffness: 200,
    damping: _d * 0.8 * 14.142135623730951,
  );
  static const effectsFast = SpringDescription(
    mass: 1,
    stiffness: 3800,
    damping: _d * 1.0 * 61.644140029689765,
  );
  static const effectsDefault = SpringDescription(
    mass: 1,
    stiffness: 1600,
    damping: _d * 1.0 * 40,
  );
  static const effectsSlow = SpringDescription(
    mass: 1,
    stiffness: 800,
    damping: _d * 1.0 * 28.284271247461902,
  );

  // damping = ratio · 2 · √(stiffness · mass); √stiffness is precomputed above
  // so the descriptions stay const.
  static const double _d = 2;

  // Implicit animations (AnimatedContainer, AnimatedSize, ensureVisible)
  // take a curve and a duration. Each curve below spans exactly its
  // duration of spring time, so the spring plays at its real speed; the
  // durations are the ones m3.material.io gives for these springs in its
  // "Web: Convert springs to curves" table (motion specs), long enough for
  // the spring to settle within 0.5 %. A curve cannot carry velocity when an
  // implicit animation is interrupted: where that matters, use the
  // spring-driven widgets in spring_widgets.dart (hmy-3ylg).

  /// Fast spatial: shape changes on buttons (Send → Stop, button groups).
  static const Duration shapeDuration = Duration(milliseconds: 350);
  static const Curve shape = SpringCurve(spatialFast, settleSeconds: 0.35);

  /// Default spatial: size and position of larger elements.
  static const Duration spatialDuration = Duration(milliseconds: 500);
  static const Curve spatial = SpringCurve(spatialDefault, settleSeconds: 0.5);

  /// Default effects: colour and opacity.
  static const Duration effectDuration = Duration(milliseconds: 200);
  static const Curve effect = SpringCurve(effectsDefault, settleSeconds: 0.2);

  /// [spring] as a curve over [duration] of real spring time, for an
  /// implicit animation given that [duration].
  static Curve curveOver(SpringDescription spring, Duration duration) =>
      SpringCurve(
        spring,
        settleSeconds: duration.inMicroseconds / Duration.microsecondsPerSecond,
      );
}

/// A [Curve] that follows a unit spring from 0 to 1, for implicit animations.
///
/// The curve's time is normalised: `transform(1)` is pinned to 1 so the
/// animation always lands. [settleSeconds] must equal the duration of the
/// implicit animation that plays the curve, or the spring runs faster or
/// slower than its token; that duration should be long enough for the
/// spring to settle.
class SpringCurve extends Curve {
  const SpringCurve(this.spring, {this.settleSeconds = 0.5});

  final SpringDescription spring;

  /// Real time the curve's 0..1 spans.
  final double settleSeconds;

  @override
  double transformInternal(double t) {
    final simulation = SpringSimulation(spring, 0, 1, 0);
    return simulation.x(t * settleSeconds);
  }
}
