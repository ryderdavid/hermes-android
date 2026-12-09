import 'package:material_ui/material_ui.dart';

import 'spring_widgets.dart';
import 'springs.dart';

/// Opens a dialog as [showDialog] does, but it fades in and out on the
/// default effects spring (material-expressive-design "Spring motion")
/// instead of the dialog route's fixed-duration ease. Under reduced motion
/// it opens and closes at once ([reducedMotionRouteStyle]).
Future<T?> showSpringDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) {
  final navigator = Navigator.of(context, rootNavigator: true);
  final theme = Theme.of(context);
  return navigator.push(
    SpringDialogRoute<T>(
      context: context,
      builder: builder,
      themes: InheritedTheme.capture(from: context, to: navigator.context),
      // showDialog's barrier: the dialog theme's, else black at 54%.
      barrierColor:
          DialogTheme.of(context).barrierColor ??
          theme.dialogTheme.barrierColor ??
          theme.colorScheme.scrim.withValues(alpha: 0.54),
      animationStyle:
          reducedMotionRouteStyle(context) ??
          // Long enough for the spring to settle; the route stays until
          // its fade-out has.
          const AnimationStyle(duration: HermesSprings.effectDuration),
    ),
  );
}

/// A [DialogRoute] whose page fades on [HermesSprings.effectsDefault]. The
/// spring follows the route's direction and turns around from its current
/// value and velocity when the dialog is closed while still opening.
class SpringDialogRoute<T> extends DialogRoute<T> {
  SpringDialogRoute({
    required super.context,
    required super.builder,
    super.themes,
    super.barrierColor,
    super.animationStyle,
  });

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => _SpringFade(
    route: animation,
    // No route animation (reduced motion when it was opened): no spring.
    still: transitionDuration == Duration.zero,
    child: child,
  );
}

class _SpringFade extends StatefulWidget {
  const _SpringFade({
    required this.route,
    required this.still,
    required this.child,
  });

  /// The route's own animation: only its direction is used.
  final Animation<double> route;

  /// Follows the route at once instead of on the spring.
  final bool still;
  final Widget child;

  @override
  State<_SpringFade> createState() => _SpringFadeState();
}

class _SpringFadeState extends State<_SpringFade>
    with SingleTickerProviderStateMixin {
  late final AnimationController _opacity;
  double? _target;

  @override
  void initState() {
    super.initState();
    _opacity = AnimationController(vsync: this, value: widget.route.value);
    widget.route.addStatusListener(_follow);
    // The route is already moving when first built (the push).
    _follow(widget.route.status);
  }

  @override
  void didUpdateWidget(_SpringFade oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.route == widget.route) return;
    oldWidget.route.removeStatusListener(_follow);
    widget.route.addStatusListener(_follow);
    _follow(widget.route.status);
  }

  void _follow(AnimationStatus status) {
    final target = status.isForwardOrCompleted ? 1.0 : 0.0;
    if (widget.still) {
      _opacity.value = target;
    } else if (target != _target && _opacity.value != target) {
      springTo(_opacity, HermesSprings.effectsDefault, target);
    }
    _target = target;
  }

  @override
  void dispose() {
    widget.route.removeStatusListener(_follow);
    _opacity.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    key: const Key('spring-dialog-fade'),
    opacity: _opacity,
    child: widget.child,
  );
}
