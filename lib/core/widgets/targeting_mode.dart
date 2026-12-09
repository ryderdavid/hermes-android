import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

/// Whether targeting is on: choosing an element to point the agent at
/// instead of using it (placement rule G5). MockStudio shows it as Comment
/// mode, the expanded HTML view as Target mode.
class TargetingModeController extends ValueNotifier<bool> {
  TargetingModeController({bool on = false}) : super(on);

  bool get isOn => value;
  void toggle() => value = !value;
}

/// Content whose own controls answer taps, with targeting as a separate
/// mode (placement rule G5).
///
/// While [mode] is off, a tap reaches [child] and keeps its meaning there.
/// While it is on, a tap picks: [onTarget] gets its position in this
/// region and the child's own tap does not run. Drags still reach the child
/// in either mode, so content can be scrolled to the element. With
/// [longPress], a long press also picks while the mode is off, for hosts
/// that show no toggle.
///
/// The child keeps its place in the tree when the mode changes, so a
/// platform view inside it is not recreated.
class TargetingRegion extends StatelessWidget {
  const TargetingRegion({
    required this.mode,
    required this.onTarget,
    required this.child,
    this.longPress = false,
    super.key,
  });

  final ValueListenable<bool> mode;
  final ValueChanged<Offset> onTarget;
  final bool longPress;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: mode,
      child: child,
      builder: (context, on, child) => Stack(
        fit: StackFit.passthrough,
        children: [
          GestureDetector(
            onLongPressStart: longPress && !on
                ? (details) => onTarget(details.localPosition)
                : null,
            child: child,
          ),
          if (on)
            Positioned.fill(
              // Translucent: it joins the gesture arena ahead of the
              // content and wins a tap; a drag that passes the slop goes on
              // to the content.
              child: GestureDetector(
                key: const Key('targeting-layer'),
                behavior: HitTestBehavior.translucent,
                onTapUp: (details) => onTarget(details.localPosition),
              ),
            ),
        ],
      ),
    );
  }
}

/// The toggle that turns targeting on and off: a standard Material 3 toggle
/// icon button (48dp target) that shows its selected icon while on.
class TargetingModeToggle extends StatelessWidget {
  const TargetingModeToggle({
    required this.mode,
    required this.tooltip,
    this.icon = HermesIcons.adsClick,
    this.selectedIcon = HermesIcons.adsClickFill,
    super.key,
  });

  final TargetingModeController mode;

  /// The mode's name, such as Target mode or Comment mode.
  final String tooltip;
  final IconData icon;
  final IconData selectedIcon;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: mode,
      // A toggle icon button reports its selected state to a screen reader.
      builder: (context, on, _) => IconButton(
        key: const Key('targeting-mode-toggle'),
        isSelected: on,
        tooltip: tooltip,
        icon: Icon(icon),
        selectedIcon: Icon(selectedIcon),
        onPressed: mode.toggle,
      ),
    );
  }
}
