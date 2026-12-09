import 'package:material_3_expressive/material_3_expressive.dart'
    show
        M3ELoadingIndicator,
        M3ELoadingIndicatorTheme,
        M3ELoadingIndicatorVariant,
        M3EProgressIndicator,
        M3EProgressIndicatorSize;
import 'package:material_ui/material_ui.dart';

import '../theme/hermes_theme.dart';

/// The Material 3 Expressive loading indicator: material_3_expressive's
/// [M3ELoadingIndicator] (a 38 dp shape in a 48 dp box, scaled with [size],
/// morphing through the androidx shape sequence on a spring while it turns),
/// optionally on its circular container. Reduced motion holds it still on
/// its first shape.
///
/// Use it for indeterminate waits shorter than a few seconds (a turn
/// starting, a reply streaming); use [WavyProgressIndicator] when progress
/// is known.
class ExpressiveLoadingIndicator extends StatelessWidget {
  const ExpressiveLoadingIndicator({
    this.size = 48,
    this.contained = true,
    this.color,
    this.containerColor,
    this.semanticsLabel,
    super.key,
  });

  /// The outer edge. A smaller box around the indicator shrinks it to fit.
  final double size;

  /// Draws the shape on a circular container, as the M3E "contained" variant.
  final bool contained;
  final Color? color;
  final Color? containerColor;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // The M3E pairs (hmy-5bvf): primary alone, or on-primary-container on
    // primary container when contained.
    final color =
        this.color ??
        (contained
            ? HermesProgressRoles.containedIndicator(scheme)
            : HermesProgressRoles.indicator(scheme));
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return SizedBox.square(
      dimension: size,
      // A smaller box from the caller shrinks the whole indicator to fit,
      // as it always has (rows draw it at 16–20 dp).
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: M3ELoadingIndicator(
          variant: contained
              ? M3ELoadingIndicatorVariant.contained
              : M3ELoadingIndicatorVariant.defaultStyle,
          color: color,
          containerColor: contained
              ? containerColor ?? HermesProgressRoles.container(scheme)
              : null,
          // Explicit constraints rather than `size`, which the library holds
          // to 24–240 dp.
          constraints: BoxConstraints.tight(Size.square(size)),
          indicatorSize: M3ELoadingIndicatorTheme.resolveActiveSize(size),
          // A fixed rotation stops the library's spin, morph and pulse.
          rotationTurns: still ? 0 : null,
          semanticLabel: semanticsLabel,
        ),
      ),
    );
  }
}

/// A Material 3 Expressive linear progress indicator whose filled part is a
/// wave: material_3_expressive's [M3EProgressIndicator.linearWavy] on its
/// small (4 dp) track. [value] null runs the indeterminate wave.
///
/// A determinate wave, an indicator with [animate] false, and any under
/// reduced motion are held still (the library's wave never stops moving on
/// its own), so screens with one still settle.
class WavyProgressIndicator extends StatelessWidget {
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

  /// How much of the track a still indeterminate wave fills.
  static const stillFraction = 0.6;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final reduced = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final moving = value == null && animate && !reduced;
    return SizedBox(
      height: height,
      width: double.infinity,
      child: Center(
        child: TickerMode(
          enabled: moving,
          child: M3EProgressIndicator.linearWavy(
            // A still indeterminate wave shows a fixed stretch of wave.
            value: moving ? null : value ?? stillFraction,
            linearSize: M3EProgressIndicatorSize.s,
            color: color ?? scheme.primary,
            trackColor: trackColor ?? scheme.secondaryContainer,
            semanticsLabel: semanticsLabel,
            // Indeterminate reads as no amount, moving or still.
            semanticsValue: value == null ? '0%' : null,
          ),
        ),
      ),
    );
  }
}
