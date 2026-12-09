import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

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

/// Items and sections of a menu on an [ExpressiveMenuSurface], opened with
/// [showExpressiveMenu]. Items are inset from the surface edge so the
/// selected item's filled pill floats with corners concentric to the
/// surface's.
abstract final class ExpressiveMenu {
  /// Padding between the surface edge and its items.
  static const double inset = 8;

  /// Item height.
  static const double itemHeight = 48;

  /// Corner of an item's highlight and the selected pill: concentric with
  /// the surface ([ExpressiveMenuSurface.radius] minus [inset]).
  static const double itemRadius = ExpressiveMenuSurface.radius - inset;

  /// Space between sections: plain surface, no divider line.
  static const double sectionGap = 8;

  /// M3 menu width limits; a menu sizes to its widest item between them.
  static const double minWidth = 112;
  static const double maxWidth = 280;

  /// Space between the trigger and the menu.
  static const double anchorGap = 4;

  /// Opening is quick and settles without overshoot; closing is quicker.
  static const Duration openDuration = Duration(milliseconds: 200);
  static const Duration closeDuration = Duration(milliseconds: 120);

  /// Style for a [MenuItemButton] in an Expressive menu. [selected] fills it
  /// with the secondary container, text on-container at full strength: the
  /// app's selection colour (navigation indicator, segmented buttons). The
  /// M3E menu spec names tertiaryContainer, which against this app's blue
  /// schemes reads as a foreign pink; recorded deviation (real-menu-dock).
  static ButtonStyle itemStyle(BuildContext context, {bool selected = false}) {
    final scheme = Theme.of(context).colorScheme;
    return MenuItemButton.styleFrom(
      minimumSize: const Size(0, itemHeight),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(itemRadius)),
      ),
      backgroundColor: selected ? scheme.secondaryContainer : null,
      foregroundColor: selected
          ? scheme.onSecondaryContainer
          : scheme.onSurface,
      iconColor: selected
          ? scheme.onSecondaryContainer
          : scheme.onSurfaceVariant,
    );
  }
}

/// Builds a menu's sections; call [close] before acting on a choice.
typedef ExpressiveMenuBuilder =
    List<List<Widget>> Function(BuildContext context, VoidCallback close);

/// Opens an Expressive menu under [trigger] (the button's context), its end
/// edge on the trigger's end edge, or above it when there is no room below.
/// It is the app's one menu, as in the thread picker and the Copy pill: one
/// [ExpressiveMenuSurface] that unfolds from the trigger
/// ([ExpressiveMenuTransition]). Any touch outside it, Back or Esc closes it.
Future<void> showExpressiveMenu(
  BuildContext trigger, {
  required ExpressiveMenuBuilder sections,
  Key? menuKey,
}) {
  final navigator = Navigator.of(trigger, rootNavigator: true);
  final overlay = navigator.overlay!.context.findRenderObject()! as RenderBox;
  final box = trigger.findRenderObject()! as RenderBox;
  return navigator.push(
    _ExpressiveMenuRoute(
      anchor: box.localToGlobal(Offset.zero, ancestor: overlay) & box.size,
      sections: sections,
      menuKey: menuKey,
      textDirection: Directionality.of(trigger),
      barrierLabel: MaterialLocalizations.of(trigger).modalBarrierDismissLabel,
      reducedMotion: MediaQuery.disableAnimationsOf(trigger),
    ),
  );
}

class _ExpressiveMenuRoute extends PopupRoute<void> {
  _ExpressiveMenuRoute({
    required this.anchor,
    required this.sections,
    required this.menuKey,
    required this.textDirection,
    required this.barrierLabel,
    required this.reducedMotion,
  });

  final Rect anchor;
  final ExpressiveMenuBuilder sections;
  final Key? menuKey;
  final TextDirection textDirection;
  final bool reducedMotion;

  @override
  final String barrierLabel;

  @override
  Color? get barrierColor => null;

  @override
  bool get barrierDismissible => true;

  @override
  Duration get transitionDuration =>
      reducedMotion ? Duration.zero : ExpressiveMenu.openDuration;

  @override
  Duration get reverseTransitionDuration =>
      reducedMotion ? Duration.zero : ExpressiveMenu.closeDuration;

  void _close() {
    if (isCurrent) navigator?.pop();
  }

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    final padding = MediaQuery.paddingOf(context);
    final groups = sections(context, _close);
    final rtl = textDirection == TextDirection.rtl;
    // Items are a fixed height, so the menu's height is known up front.
    final itemCount = groups.fold<int>(0, (n, g) => n + g.length);
    final height =
        2 * ExpressiveMenu.inset +
        itemCount * ExpressiveMenu.itemHeight +
        (groups.length - 1) * ExpressiveMenu.sectionGap;
    final below =
        anchor.bottom + ExpressiveMenu.anchorGap + height <=
        MediaQuery.sizeOf(context).height - padding.bottom;
    return CustomSingleChildLayout(
      delegate: _MenuLayout(
        anchor: anchor,
        padding: padding,
        rtl: rtl,
        below: below,
      ),
      child: Builder(
        builder: (context) {
          return ExpressiveMenuTransition(
            animation: animation,
            reducedMotion: reducedMotion,
            curve: Easing.emphasizedDecelerate,
            reverseCurve: Easing.emphasizedAccelerate,
            alignment: switch ((below, rtl)) {
              (true, false) => Alignment.topRight,
              (true, true) => Alignment.topLeft,
              (false, false) => Alignment.bottomRight,
              (false, true) => Alignment.bottomLeft,
            },
            beginScaleY: 0.8,
            // Sized to the widest item, within the M3 width limits.
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minWidth: ExpressiveMenu.minWidth,
                maxWidth: ExpressiveMenu.maxWidth,
              ),
              child: IntrinsicWidth(
                child: ExpressiveMenuSurface(
                  key: menuKey,
                  child: Padding(
                    padding: const EdgeInsets.all(ExpressiveMenu.inset),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < groups.length; i++) ...[
                          if (i > 0)
                            const SizedBox(height: ExpressiveMenu.sectionGap),
                          ...groups[i],
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _MenuLayout extends SingleChildLayoutDelegate {
  _MenuLayout({
    required this.anchor,
    required this.padding,
    required this.rtl,
    required this.below,
  });

  final Rect anchor;
  final EdgeInsets padding;
  final bool rtl;
  final bool below;

  static const double _margin = 8;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints.loose(
        constraints.biggest,
      ).deflate(padding + const EdgeInsets.all(_margin));

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final minX = padding.left + _margin;
    final maxX = math.max(
      minX,
      size.width - padding.right - _margin - childSize.width,
    );
    final x = (rtl ? anchor.left : anchor.right - childSize.width).clamp(
      minX,
      maxX,
    );
    final y = below
        ? anchor.bottom + ExpressiveMenu.anchorGap
        : math.max(
            padding.top + _margin,
            anchor.top - ExpressiveMenu.anchorGap - childSize.height,
          );
    return Offset(x, y);
  }

  @override
  bool shouldRelayout(_MenuLayout old) =>
      old.anchor != anchor ||
      old.padding != padding ||
      old.rtl != rtl ||
      old.below != below;
}
