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

/// Where an [ExpressiveMenuGroup] sits in a grouped menu: its outer corners
/// are the container's, the corners facing a neighbour the group's.
enum ExpressiveMenuGroupPosition { standalone, first, middle, last }

/// How an Expressive vertical menu separates its sections.
enum ExpressiveMenuSeparator {
  /// Separate rounded segments with a 2dp gap (M3E "vertical menu with gap").
  gap,

  /// One container with a divider between sections (M3E "vertical menu with
  /// divider").
  divider,
}

/// The Material 3 Expressive vertical menu (m3.material.io, Menus, specs),
/// for a [MenuAnchor]. Flutter 3.44 has none (the `m3e_menu` package needs
/// Flutter 3.47 and `material_ui`), so this is the app's one shared
/// definition. Values are the published "Menus - Common" tokens: standard
/// colours (surfaceContainerLow; the selected item tertiaryContainer with
/// onTertiaryContainer), container 16dp, group 8dp, gap 2dp, item 44dp with
/// 16dp leading/trailing space, 12dp between, 20dp icons, item 4dp and
/// selected item 12dp. The container elevation token is not published as
/// text; 3 follows the menu default.
abstract final class ExpressiveMenu {
  /// Menu container corner (the outer corners).
  static const double outerRadius = 16;

  /// Group corner, used where a group faces its neighbour across the gap.
  static const double innerRadius = 8;

  /// Space between groups.
  static const double groupGap = 2;

  /// Corner of an item's hover and press highlight.
  static const double itemRadius = 4;

  /// Corner of the selected item's filled container.
  static const double selectedItemRadius = 12;

  /// Item height.
  static const double itemHeight = 44;

  /// Inset of items from the container edge, so the selected pill floats.
  static const double itemInset = 4;

  /// Leading and trailing space from the container edge to content.
  static const double contentSpace = 16;

  /// Leading and trailing icon size.
  static const double iconSize = 20;

  /// Container elevation.
  static const double elevation = 3;

  /// Default menu width (M3 menus run 112 to 280dp).
  static const double width = 224;

  /// The [MenuAnchor] style for an Expressive menu: the anchor draws nothing
  /// of its own, the groups are the surfaces. The menu opens at the
  /// trigger's end-bottom corner; see [anchorOffset].
  static MenuStyle anchorStyle() => const MenuStyle(
    backgroundColor: WidgetStatePropertyAll(Colors.transparent),
    surfaceTintColor: WidgetStatePropertyAll(Colors.transparent),
    shadowColor: WidgetStatePropertyAll(Colors.transparent),
    elevation: WidgetStatePropertyAll(0),
    padding: WidgetStatePropertyAll(EdgeInsets.zero),
    alignment: AlignmentDirectional.bottomEnd,
  );

  /// Offset that puts a [menuWidth] menu's end edge on its trigger's end
  /// edge, 4dp below it.
  static Offset anchorOffset({double menuWidth = width}) =>
      Offset(-menuWidth, 4);

  /// Style for a [MenuItemButton] in an Expressive menu. [selected] fills it
  /// with the tertiary container, text on-container at full strength.
  static ButtonStyle itemStyle(BuildContext context, {bool selected = false}) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return MenuItemButton.styleFrom(
      minimumSize: const Size(0, itemHeight),
      padding: const EdgeInsets.symmetric(horizontal: contentSpace - itemInset),
      iconSize: iconSize,
      textStyle: theme.textTheme.labelLarge,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(
          Radius.circular(selected ? selectedItemRadius : itemRadius),
        ),
      ),
      backgroundColor: selected ? scheme.tertiaryContainer : null,
      foregroundColor: selected ? scheme.onTertiaryContainer : scheme.onSurface,
      iconColor: selected
          ? scheme.onTertiaryContainer
          : scheme.onSurfaceVariant,
    );
  }
}

/// One section of an Expressive vertical menu with gaps: its own rounded
/// surface, items inset inside it.
class ExpressiveMenuGroup extends StatelessWidget {
  const ExpressiveMenuGroup({
    super.key,
    required this.position,
    required this.children,
    this.elevation = ExpressiveMenu.elevation,
  });

  final ExpressiveMenuGroupPosition position;
  final List<Widget> children;
  final double elevation;

  /// The group's shape for [position].
  static RoundedRectangleBorder shapeFor(ExpressiveMenuGroupPosition position) {
    const outer = Radius.circular(ExpressiveMenu.outerRadius);
    const inner = Radius.circular(ExpressiveMenu.innerRadius);
    final (top, bottom) = switch (position) {
      ExpressiveMenuGroupPosition.standalone => (outer, outer),
      ExpressiveMenuGroupPosition.first => (outer, inner),
      ExpressiveMenuGroupPosition.middle => (inner, inner),
      ExpressiveMenuGroupPosition.last => (inner, outer),
    };
    return RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: top, bottom: bottom),
    );
  }

  /// Positions for [count] groups in order.
  static List<ExpressiveMenuGroupPosition> positionsFor(int count) => [
    for (var i = 0; i < count; i++)
      count == 1
          ? ExpressiveMenuGroupPosition.standalone
          : i == 0
          ? ExpressiveMenuGroupPosition.first
          : i == count - 1
          ? ExpressiveMenuGroupPosition.last
          : ExpressiveMenuGroupPosition.middle,
  ];

  /// [groups] as menu children, [width] wide, separated per [separator]:
  /// with gaps, each group is its own surface casting its own shadow and the
  /// gap shows what is behind the menu; with a divider, one container.
  static List<Widget> layout(
    List<List<Widget>> groups, {
    double width = ExpressiveMenu.width,
    ExpressiveMenuSeparator separator = ExpressiveMenuSeparator.gap,
  }) {
    if (separator == ExpressiveMenuSeparator.divider) {
      return [
        SizedBox(
          width: width,
          child: ExpressiveMenuGroup(
            position: ExpressiveMenuGroupPosition.standalone,
            children: [
              for (var i = 0; i < groups.length; i++) ...[
                if (i > 0) const Divider(height: 17, thickness: 1),
                ...groups[i],
              ],
            ],
          ),
        ),
      ];
    }
    final positions = positionsFor(groups.length);
    return [
      for (var i = 0; i < groups.length; i++) ...[
        if (i > 0) const SizedBox(height: ExpressiveMenu.groupGap),
        SizedBox(
          width: width,
          child: ExpressiveMenuGroup(
            position: positions[i],
            children: groups[i],
          ),
        ),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) => Material(
    color: Theme.of(context).colorScheme.surfaceContainerLow,
    elevation: elevation,
    shape: shapeFor(position),
    clipBehavior: Clip.antiAlias,
    child: Padding(
      padding: const EdgeInsets.all(ExpressiveMenu.itemInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    ),
  );
}
