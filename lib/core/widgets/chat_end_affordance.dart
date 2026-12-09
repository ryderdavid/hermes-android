import 'dart:ui' show lerpDouble;

import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/physics.dart';

import '../expressive/springs.dart';

import 'package:hermes_android/core/l10n/l10n.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

/// Accessible floating action that returns a chat to its current end.
///
/// material_3_expressive's small (56dp) extended FAB in the primary
/// container colour, with an arrow_downward icon. Its label says what is
/// below: "N new" for messages, "New activity" for anything else that
/// arrived while the owner read above it (hmy-cf2g), else "Latest".
class ChatEndAffordance extends StatelessWidget {
  static const buttonKey = Key('chat-go-to-end');

  /// The extended floating action button's height: the library's small
  /// extended FAB.
  static const height = 56.0;

  final int newMessageCount;
  final bool newActivity;
  final VoidCallback onPressed;

  const ChatEndAffordance({
    required this.newMessageCount,
    this.newActivity = false,
    required this.onPressed,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final hasNewMessages = newMessageCount > 0;
    final indicatorText = hasNewMessages
        ? l10n.new_count_indicator(newMessageCount)
        : newActivity
        ? l10n.new_activity_label
        : l10n.latest_label;
    final semanticsValue = switch (newMessageCount) {
      0 when newActivity => l10n.new_activity_label,
      0 => l10n.no_new_messages,
      _ => l10n.new_messages(newMessageCount),
    };

    return Semantics(
      label: l10n.go_to_end,
      value: semanticsValue,
      button: true,
      excludeSemantics: true,
      onTap: onPressed,
      // The button's width follows its label on the kit's shape spring
      // ("Latest" → "1 new"), not in one jump: the library's extended FAB
      // resizes to a new label at once.
      child: AnimatedSize(
        duration: (MediaQuery.maybeDisableAnimationsOf(context) ?? false)
            ? Duration.zero
            : HermesSprings.shapeDuration,
        curve: HermesSprings.shape,
        // Keep the FAB's shadow.
        clipBehavior: Clip.none,
        child: M3EExtendedFab(
          key: buttonKey,
          onPressed: onPressed,
          icon: const Icon(HermesIcons.arrowDownward),
          label: indicatorText,
        ),
      ),
    );
  }
}

/// Brings [child] (the end button) in and out with M3 Expressive spring
/// motion, the way Compose's `Modifier.animateFloatingActionButton` does
/// (compose-material3 `FabVisibleNode`, androidx-main):
///
/// - scale from [hiddenScale] (Compose `ShowHideTargetScale`, 0.2) to 1 on
///   the fast spatial spring (`motionScheme.fastSpatialSpec`; expressive
///   damping 0.6, stiffness 800), which may overshoot a little;
/// - opacity from 0 to 1 on the fast effects spring
///   (`motionScheme.fastEffectsSpec`; damping 1, stiffness 3800), which
///   never overshoots;
/// - both pivot on the button's centre.
///
/// A change of [visible] mid-flight retargets each spring from its current
/// value and velocity rather than restarting. Hidden, it takes no taps or
/// semantics, and once fully faded it builds nothing (Compose lays out at
/// zero size at alpha 0). Reduced motion swaps it at once.
class ChatEndAffordanceMotion extends StatefulWidget {
  const ChatEndAffordanceMotion({
    required this.visible,
    required this.child,
    super.key,
  });

  /// Compose `FloatingActionButtonDefaults.ShowHideTargetScale`.
  static const hiddenScale = 0.2;

  /// Scale: fast spatial.
  static const scaleSpring = HermesSprings.spatialFast;

  /// Opacity: fast effects.
  static const fadeSpring = HermesSprings.effectsFast;

  final bool visible;
  final Widget child;

  @override
  State<ChatEndAffordanceMotion> createState() =>
      _ChatEndAffordanceMotionState();
}

class _ChatEndAffordanceMotionState extends State<ChatEndAffordanceMotion>
    with TickerProviderStateMixin {
  late final AnimationController _scale;
  late final AnimationController _fade;
  late bool _built;

  @override
  void initState() {
    super.initState();
    final start = widget.visible ? 1.0 : 0.0;
    // Unbounded: the spatial spring overshoots 1 on the way in.
    _scale = AnimationController.unbounded(vsync: this, value: start);
    _fade = AnimationController(vsync: this, value: start)
      ..addListener(_onFade);
    _built = widget.visible;
  }

  void _onFade() {
    final built = widget.visible || _fade.value > 0;
    if (built != _built) setState(() => _built = built);
  }

  @override
  void didUpdateWidget(ChatEndAffordanceMotion oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.visible == widget.visible) return;
    final target = widget.visible ? 1.0 : 0.0;
    final reduced = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (widget.visible) _built = true;
    if (reduced) {
      _scale.value = target;
      _fade.value = target;
      return;
    }
    _springTo(_scale, ChatEndAffordanceMotion.scaleSpring, target);
    _springTo(_fade, ChatEndAffordanceMotion.fadeSpring, target);
  }

  /// Starts [spring] from where [controller] is now, carrying its velocity,
  /// and lands exactly on [target].
  static void _springTo(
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

  @override
  void dispose() {
    _scale.dispose();
    _fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_built) return const SizedBox.shrink();
    return IgnorePointer(
      ignoring: !widget.visible,
      child: ExcludeSemantics(
        excluding: !widget.visible,
        child: FadeTransition(
          opacity: _fade,
          // A screen reader finds it as soon as it is shown, not once the
          // fade has started.
          alwaysIncludeSemantics: true,
          child: AnimatedBuilder(
            animation: _scale,
            builder: (context, child) => Transform.scale(
              scale: lerpDouble(
                ChatEndAffordanceMotion.hiddenScale,
                1,
                _scale.value,
              )!,
              child: child,
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
