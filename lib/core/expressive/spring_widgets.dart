import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/physics.dart';

import 'springs.dart';

/// Spring-driven widgets for M3 Expressive motion (hmy-3ylg).
///
/// Unlike an implicit animation played on a curve, each of these keeps a
/// controller running on a [SpringSimulation] of one of material_ui's
/// [Springs] (through the [HermesSprings] aliases). A new target mid-flight
/// starts a new spring from the current value and velocity, as Compose's
/// `Animatable.animateTo` does, so reversing is smooth. Under reduced
/// motion they jump to the target.
///
/// material_ui ships the spring tokens but no widgets that animate a value,
/// a colour, a reveal or a switch on them, so these stay as small wrappers
/// over [AnimationController.animateWith].

/// Starts [spring] on [controller] from where it is now, carrying its
/// velocity, landing exactly on [target].
void springTo(
  AnimationController controller,
  SpringDescription spring,
  double target,
) {
  controller.animateWith(
    SpringSimulation(
      spring,
      controller.value,
      target,
      controller.velocity,
      snapToEnd: true,
    ),
  );
}

bool _reducedMotion(BuildContext context) =>
    MediaQuery.maybeDisableAnimationsOf(context) ?? false;

/// The route animation for a dialog or sheet opened from [context]: none
/// under reduced motion (the system Remove animations setting), otherwise
/// the route's default. Pass it as `animationStyle` or
/// `sheetAnimationStyle`.
AnimationStyle? reducedMotionRouteStyle(BuildContext context) =>
    _reducedMotion(context) ? AnimationStyle.noAnimation : null;

/// Builds with a double that follows [value] on [spring].
///
/// A spatial spring may overshoot the target; callers lerp their own
/// properties with it (corner radius, padding, a morph's progress).
class SpringValueBuilder extends StatefulWidget {
  const SpringValueBuilder({
    required this.value,
    required this.builder,
    this.spring = HermesSprings.spatialFast,
    this.child,
    super.key,
  });

  final double value;
  final SpringDescription spring;
  final ValueWidgetBuilder<double> builder;
  final Widget? child;

  @override
  State<SpringValueBuilder> createState() => _SpringValueBuilderState();
}

class _SpringValueBuilderState extends State<SpringValueBuilder>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController.unbounded(
      vsync: this,
      value: widget.value,
    );
  }

  @override
  void didUpdateWidget(SpringValueBuilder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value == widget.value) return;
    if (_reducedMotion(context)) {
      _controller.value = widget.value;
    } else {
      springTo(_controller, widget.spring, widget.value);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, child) =>
        widget.builder(context, _controller.value, child),
    child: widget.child,
  );
}

/// Builds with a colour that follows [color] on [spring] (an effects
/// spring by default, which never overshoots). Each channel runs its own
/// spring, so a change mid-flight turns smoothly toward the new colour.
class SpringColorBuilder extends StatefulWidget {
  const SpringColorBuilder({
    required this.color,
    required this.builder,
    this.spring = HermesSprings.effectsDefault,
    this.child,
    super.key,
  });

  final Color color;
  final SpringDescription spring;
  final ValueWidgetBuilder<Color> builder;
  final Widget? child;

  @override
  State<SpringColorBuilder> createState() => _SpringColorBuilderState();
}

class _SpringColorBuilderState extends State<SpringColorBuilder>
    with TickerProviderStateMixin {
  late final List<AnimationController> _channels;
  late final Listenable _merged;

  @override
  void initState() {
    super.initState();
    _channels = [
      for (final v in _split(widget.color))
        AnimationController.unbounded(vsync: this, value: v),
    ];
    _merged = Listenable.merge(_channels);
  }

  static List<double> _split(Color c) => [c.a, c.r, c.g, c.b];

  Color get _current {
    double at(int i) => _channels[i].value.clamp(0.0, 1.0);
    return Color.from(alpha: at(0), red: at(1), green: at(2), blue: at(3));
  }

  @override
  void didUpdateWidget(SpringColorBuilder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.color == widget.color) return;
    final target = _split(widget.color);
    final reduced = _reducedMotion(context);
    for (var i = 0; i < 4; i++) {
      if (reduced) {
        _channels[i].value = target[i];
      } else {
        springTo(_channels[i], widget.spring, target[i]);
      }
    }
  }

  @override
  void dispose() {
    for (final c in _channels) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _merged,
    builder: (context, child) => widget.builder(context, _current, child),
    child: widget.child,
  );
}

/// Shows [child] when [open], growing its height from [alignment] on
/// [spring] (default spatial); closing shrinks it to nothing and then stops
/// building it. Replaces `AnimatedSize` around content that comes and goes.
class SpringReveal extends StatefulWidget {
  const SpringReveal({
    required this.open,
    required this.child,
    this.spring = HermesSprings.spatialDefault,
    this.alignment = Alignment.topCenter,
    super.key,
  });

  final bool open;
  final Widget child;
  final SpringDescription spring;
  final AlignmentGeometry alignment;

  @override
  State<SpringReveal> createState() => _SpringRevealState();
}

class _SpringRevealState extends State<SpringReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late bool _built;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController.unbounded(
      vsync: this,
      value: widget.open ? 1 : 0,
    )..addListener(_onTick);
    _built = widget.open;
  }

  void _onTick() {
    final built = widget.open || _controller.value > 0;
    if (built != _built) setState(() => _built = built);
  }

  @override
  void didUpdateWidget(SpringReveal oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.open == widget.open) return;
    final target = widget.open ? 1.0 : 0.0;
    if (widget.open) _built = true;
    if (_reducedMotion(context)) {
      _controller.value = target;
      _built = widget.open;
    } else {
      springTo(_controller, widget.spring, target);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_built) return const SizedBox.shrink();
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) => ClipRect(
        child: Align(
          alignment: widget.alignment,
          heightFactor: math.max(0, _controller.value),
          child: child,
        ),
      ),
      child: widget.child,
    );
  }
}

/// Builds one child of a [SpringSwitcher] from its springs: [size] (spatial;
/// may overshoot 1) and [fade] (effects; stays within 0–1).
typedef SpringSwitcherTransitionBuilder = Widget Function(
  Widget child,
  Animation<double> size,
  Animation<double> fade,
);

/// Like [AnimatedSwitcher], but each child enters and leaves on springs:
/// [sizeSpring] for its size and [fadeSpring] for its opacity. A child that
/// comes back while it is still leaving turns around from where it is,
/// carrying its velocity, instead of starting again. Under reduced motion
/// only the fade runs.
class SpringSwitcher extends StatefulWidget {
  const SpringSwitcher({
    required this.child,
    required this.transitionBuilder,
    this.sizeSpring = HermesSprings.spatialDefault,
    this.fadeSpring = HermesSprings.effectsDefault,
    this.alignment = Alignment.center,
    super.key,
  });

  final Widget child;
  final SpringSwitcherTransitionBuilder transitionBuilder;
  final SpringDescription sizeSpring;
  final SpringDescription fadeSpring;

  /// How children stack while one leaves and another enters.
  final AlignmentGeometry alignment;

  @override
  State<SpringSwitcher> createState() => _SpringSwitcherState();
}

class _SpringEntry {
  _SpringEntry(this.child, this.size, this.fade);

  Widget child;
  final AnimationController size;
  final AnimationController fade;
  final GlobalKey slot = GlobalKey();
  bool leaving = false;

  void dispose() {
    size.dispose();
    fade.dispose();
  }
}

class _SpringSwitcherState extends State<SpringSwitcher>
    with TickerProviderStateMixin {
  late _SpringEntry _current;
  final List<_SpringEntry> _leaving = [];

  @override
  void initState() {
    super.initState();
    _current = _entry(widget.child, shown: true);
  }

  _SpringEntry _entry(Widget child, {required bool shown}) {
    final start = shown ? 1.0 : 0.0;
    late final _SpringEntry entry;
    entry = _SpringEntry(
      child,
      AnimationController.unbounded(vsync: this, value: start),
      AnimationController(vsync: this, value: start)
        ..addListener(() => _onFade(entry)),
    );
    return entry;
  }

  void _onFade(_SpringEntry entry) {
    if (!entry.leaving || entry.fade.value > 0 || entry.fade.isAnimating) {
      return;
    }
    if (!mounted) return;
    setState(() => _leaving.remove(entry));
    WidgetsBinding.instance.addPostFrameCallback((_) => entry.dispose());
  }

  void _show(_SpringEntry entry, bool shown) {
    entry.leaving = !shown;
    final target = shown ? 1.0 : 0.0;
    if (_reducedMotion(context)) {
      entry.size.value = 1;
      springTo(entry.fade, widget.fadeSpring, target);
      return;
    }
    springTo(entry.size, widget.sizeSpring, target);
    springTo(entry.fade, widget.fadeSpring, target);
  }

  @override
  void didUpdateWidget(SpringSwitcher oldWidget) {
    super.didUpdateWidget(oldWidget);
    final next = widget.child;
    if (Widget.canUpdate(_current.child, next)) {
      _current.child = next;
      return;
    }
    _show(_current, false);
    _leaving.add(_current);
    final back = _leaving.where((e) => Widget.canUpdate(e.child, next));
    if (back.isNotEmpty) {
      final entry = back.last;
      _leaving.remove(entry);
      entry.child = next;
      _current = entry;
    } else {
      _current = _entry(next, shown: false);
    }
    _show(_current, true);
  }

  @override
  void dispose() {
    _current.dispose();
    for (final e in _leaving) {
      e.dispose();
    }
    super.dispose();
  }

  Widget _build(_SpringEntry e) => KeyedSubtree(
    key: e.slot,
    child: IgnorePointer(
      ignoring: e.leaving,
      child: ExcludeSemantics(
        excluding: e.leaving,
        child: widget.transitionBuilder(e.child, e.size, e.fade),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Stack(
    alignment: widget.alignment,
    children: [for (final e in _leaving) _build(e), _build(_current)],
  );
}
