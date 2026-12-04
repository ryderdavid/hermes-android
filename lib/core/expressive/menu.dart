import 'package:flutter/material.dart';

/// The Material 3 Expressive menu surface, first shipped by the chat's
/// thread picker (chat-header-redesign D4): a `surfaceContainerHigh`
/// container at elevation 3 with the 28dp extra-large corner. A content
/// 56dp tall or less reads as a pill.
///
/// The theme has no popup or menu theme, so stock `PopupMenuButton` and
/// `MenuAnchor` menus still draw Flutter's 4dp defaults. Use this surface
/// for new menus instead.
class ExpressiveMenuSurface extends StatelessWidget {
  const ExpressiveMenuSurface({super.key, required this.child});

  /// The Expressive extra-large corner.
  static const double radius = 28;

  final Widget child;

  @override
  Widget build(BuildContext context) => Material(
    color: Theme.of(context).colorScheme.surfaceContainerHigh,
    elevation: 3,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius)),
    clipBehavior: Clip.antiAlias,
    child: child,
  );
}

/// How an [ExpressiveMenuSurface] opens and closes: it fades in while it
/// unfolds from [alignment] (the edge nearest its anchor), scaling
/// vertically from [beginScaleY]. Under reduced motion it only fades; the
/// route gives it a zero duration.
class ExpressiveMenuTransition extends StatelessWidget {
  const ExpressiveMenuTransition({
    super.key,
    required this.animation,
    required this.reducedMotion,
    required this.child,
    this.curve = Curves.easeOutCubic,
    this.reverseCurve,
    this.alignment = Alignment.topCenter,
    this.beginScaleY = 0.96,
  });

  final Animation<double> animation;
  final bool reducedMotion;
  final Curve curve;
  final Curve? reverseCurve;
  final Alignment alignment;
  final double beginScaleY;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (reducedMotion) return FadeTransition(opacity: animation, child: child);
    final curved = CurvedAnimation(
      parent: animation,
      curve: curve,
      reverseCurve: reverseCurve,
    );
    return AnimatedBuilder(
      animation: curved,
      builder: (context, child) => FadeTransition(
        opacity: curved,
        child: Transform.scale(
          scaleY: beginScaleY + (1 - beginScaleY) * curved.value,
          alignment: alignment,
          child: child,
        ),
      ),
      child: child,
    );
  }
}
