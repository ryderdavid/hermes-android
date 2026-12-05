import 'package:flutter/material.dart';

import 'package:hermes_android/core/l10n/l10n.dart';

/// Accessible floating action that returns a chat to its current end.
///
/// An M3 extended FAB with an arrow_downward icon. Its label says what is
/// below: "N new" for messages, "New activity" for anything else that
/// arrived while the owner read above it (hmy-cf2g), else "Latest".
class ChatEndAffordance extends StatelessWidget {
  static const buttonKey = Key('chat-go-to-end');
  static const countKey = Key('chat-new-message-count');

  /// The extended floating action button's height.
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
      child: FloatingActionButton.extended(
        key: buttonKey,
        heroTag: null,
        onPressed: onPressed,
        icon: const Icon(Icons.arrow_downward_rounded),
        label: Text(indicatorText, key: countKey),
      ),
    );
  }
}

/// Brings [child] (the end button) in and out with the M3 FAB motion: it
/// scales up from its centre and fades in on the emphasized-decelerate
/// easing over 400 ms (Durations.medium4), and leaves on
/// emphasized-accelerate over 200 ms (Durations.short4). Hidden, it takes
/// no taps or semantics and builds nothing. Reduced motion swaps it at
/// once.
class ChatEndAffordanceMotion extends StatefulWidget {
  const ChatEndAffordanceMotion({
    required this.visible,
    required this.child,
    super.key,
  });

  final bool visible;
  final Widget child;

  @override
  State<ChatEndAffordanceMotion> createState() =>
      _ChatEndAffordanceMotionState();
}

class _ChatEndAffordanceMotionState extends State<ChatEndAffordanceMotion>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: Durations.medium4,
    reverseDuration: Durations.short4,
    value: widget.visible ? 1 : 0,
  )..addStatusListener((_) => setState(() {}));

  late final Animation<double> _curve = CurvedAnimation(
    parent: _controller,
    curve: Easing.emphasizedDecelerate,
    reverseCurve: Easing.emphasizedAccelerate.flipped,
  );

  @override
  void didUpdateWidget(ChatEndAffordanceMotion oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.visible == widget.visible) return;
    final reduced = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduced) {
      _controller.value = widget.visible ? 1 : 0;
    } else if (widget.visible) {
      _controller.forward();
    } else {
      _controller.reverse();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_controller.isDismissed) return const SizedBox.shrink();
    return IgnorePointer(
      ignoring: !widget.visible,
      child: ExcludeSemantics(
        excluding: !widget.visible,
        child: FadeTransition(
          opacity: _curve,
          // A screen reader finds it as soon as it is shown, not once the
          // fade has started.
          alwaysIncludeSemantics: true,
          child: ScaleTransition(scale: _curve, child: widget.child),
        ),
      ),
    );
  }
}
