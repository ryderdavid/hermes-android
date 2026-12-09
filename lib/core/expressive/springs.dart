import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';

/// Material 3 Expressive motion: springs instead of fixed-duration easing.
///
/// The springs are material_ui's [Springs], the expressive motion scheme of
/// the Material spring tokens. Spatial springs move position, size and shape
/// and may overshoot; effects springs change colour and opacity and never
/// overshoot. The names here are short aliases the app has always used.
abstract final class HermesSprings {
  static const spatialFast = Springs.expressiveFastSpatial;
  static const spatialDefault = Springs.expressiveDefaultSpatial;
  static const spatialSlow = Springs.expressiveSlowSpatial;
  static const effectsFast = Springs.expressiveFastEffects;
  static const effectsDefault = Springs.expressiveDefaultEffects;
  static const effectsSlow = Springs.expressiveSlowEffects;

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
/// material_ui gives the spring tokens ([Springs]) but no curve form of them,
/// and implicit animations only take a curve; this is that adapter.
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
