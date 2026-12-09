import 'dart:async';
import 'dart:math' as math;

import 'package:material_3_expressive/material_3_expressive.dart'
    show
        M3EMenuAnchorPosition,
        M3EMenuGroup,
        M3EMenuNode,
        M3EMenuPopup,
        M3EMenuSelectable,
        M3EMenuToggleable,
        M3EMenuTheme,
        M3ETheme,
        M3EThemeData,
        m3eOverlayRectFor;
import 'package:material_ui/material_ui.dart';

import '../theme/hermes_icons.dart';

// The menu model and row of material_3_expressive, so a screen that builds a
// menu needs only the kit.
export 'package:material_3_expressive/material_3_expressive.dart'
    show
        M3EMenuAnchorPosition,
        M3EMenuDivider,
        M3EMenuEntry,
        M3EMenuGroup,
        M3EMenuItem,
        M3EMenuNode,
        M3EMenuPopup,
        M3EMenuSelectable,
        M3EMenuSubmenu,
        M3EMenuToggleable;

/// The Copy pill's surface: a `surfaceContainerHigh` container at elevation
/// 3 with the 28dp extra-large corner. A content 56dp tall or less reads as
/// a pill.
///
/// Menus use material_3_expressive's own menu ([showExpressiveMenu],
/// [ExpressiveMenuButton]); this surface stays for the Copy pill, a
/// one-action popup placed over a chat bubble rather than an anchored menu.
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

/// Leading slots for the entries of an Expressive menu.
///
/// An `M3EMenuEntry` takes no key, so a key that tests or callers use to
/// find an entry rides on its leading widget, inside the entry's tap target.
abstract final class ExpressiveMenu {
  /// Size of a vertical menu's leading icon.
  static const double iconSize = 20;

  /// [icon] as an entry's leading widget, carrying [key].
  static Widget icon(IconData icon, {Key? key, Color? color}) =>
      Icon(icon, key: key, color: color);

  /// The leading slot of a single-select entry: a check when [selected],
  /// otherwise the same space left empty so the labels stay aligned. The
  /// library's own check is a Material glyph; the app's icons are Phosphor.
  static Widget check({required bool selected, Key? key}) => selected
      ? Icon(HermesIcons.check, key: key)
      : SizedBox.square(key: key, dimension: iconSize);

  /// The leading slot of a toggle entry: a checked or empty box.
  static Widget checkbox({required bool checked, Key? key}) => Icon(
    checked ? HermesIcons.checkBoxFill : HermesIcons.checkBoxOutlineBlank,
    key: key,
  );
}

/// The menu's colours and motion for [context]: the library's vertical
/// menu, with two app choices.
///
/// - The selected entry is filled with secondaryContainer, not the spec's
///   tertiaryContainer, which against the app's blue schemes reads as a
///   foreign pink (recorded deviation, openspec real-menu-dock). The library
///   reads the selected fill from the tertiary container roles, so those two
///   roles are remapped inside the menu only.
/// - Under reduced motion the menu opens and closes without its spring.
/// - On a screen narrower than the menu's 112dp minimum plus its margins,
///   the minimum gives way (the library would otherwise fail to place it).
/// The widest a menu can be on [context]'s screen, inside the library's
/// screen-edge margins.
double _menuRoom(BuildContext context, M3EMenuTheme metrics) => math.max(
  0,
  MediaQuery.sizeOf(context).width - 2 * metrics.screenEdgePadding,
);

M3EThemeData _menuTheme(BuildContext context, {double? maxHeight}) {
  final base = M3ETheme.of(context);
  final scheme = base.colorScheme;
  final room = _menuRoom(context, base.menuTheme);
  return base.copyWith(
    colorScheme: scheme.copyWith(
      tertiaryContainer: scheme.secondaryContainer,
      onTertiaryContainer: scheme.onSecondaryContainer,
    ),
    menuTheme: base.menuTheme.copyWith(
      minWidth: math.min(base.menuTheme.minWidth, room),
      maxHeight: maxHeight,
      openInstantly: MediaQuery.disableAnimationsOf(context) ? true : null,
    ),
  );
}

/// Opens material_3_expressive's Material 3 Expressive menu (the
/// [M3EMenuPopup] behind `M3EMenu` and `showM3EMenu`) at [trigger], the
/// button's context: below it with end edges aligned by default, above it
/// when there is no room below. A tap outside, Back or Esc closes it.
///
/// Resolves to the chosen entry's `value` (an `M3EMenuSelectable.value` or
/// `M3EMenuEntry.value`), or null when the menu is dismissed or the value is
/// not a [T]. An entry's own `onPressed` (a toggle's `onChanged`) runs
/// first.
///
/// `showM3EMenu` builds its popup under the root overlay's theme, where the
/// app's menu colours cannot reach it; this inserts the same popup with them
/// ([_menuTheme]). [width] overrides the library's width (the trigger's
/// plus 176dp), within the M3 112-280dp limits. [maxHeight] lifts the
/// library's 320dp cap, past which the menu scrolls; the room on screen
/// still limits it. [menuKey] goes on the open popup.
Future<T?> showExpressiveMenu<T>(
  BuildContext trigger, {
  required List<M3EMenuNode> entries,
  M3EMenuAnchorPosition position = M3EMenuAnchorPosition.bottomEnd,
  T? selectedValue,
  double? width,
  double? maxHeight,
  Key? menuKey,
}) {
  final anchor = m3eOverlayRectFor(trigger);
  if (anchor == null) return Future<T?>.value();
  final completer = Completer<T?>();
  void complete(T? value) {
    if (!completer.isCompleted) completer.complete(value);
  }

  final theme = _menuTheme(trigger, maxHeight: maxHeight);
  // The library's width (the trigger's plus 176dp, within its limits), kept
  // on screen: it clamps the menu between the screen-edge margins and fails
  // when the menu is wider than the room between them.
  final metrics = theme.menuTheme;
  final menuWidth = math.min(
    (width ?? anchor.width + 176).clamp(metrics.minWidth, metrics.maxWidth),
    _menuRoom(trigger, metrics),
  );
  final historyRoute = ModalRoute.of(trigger);
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (context) => M3ETheme(
      data: theme,
      child: KeyedSubtree(
        key: menuKey,
        child: M3EMenuPopup<T>(
          anchor: anchor,
          children: _withStateSemantics(entries, selectedValue),
          position: position,
          selectedValue: selectedValue,
          preferredWidth: menuWidth,
          historyRoute: historyRoute,
          // A toggle entry reports its new state; its own onChanged acts.
          onSelected: (value) => complete(value is T ? value : null),
          onDismiss: () => complete(null),
          onRemove: entry.remove,
        ),
      ),
    ),
  );
  Overlay.of(trigger, rootOverlay: true).insert(entry);
  return completer.future;
}

/// [entries] with each selectable and toggle row's state told to a screen
/// reader. The library's menu row draws the selected fill and check but
/// sets no selected or checked semantics, so the state rides on the row's
/// leading widget, which merges into the row's node.
List<M3EMenuNode> _withStateSemantics(
  List<M3EMenuNode> entries,
  Object? selectedValue,
) => [
  for (final node in entries)
    switch (node) {
      final M3EMenuSelectable n when n.leading != null => M3EMenuSelectable(
        label: n.label,
        value: n.value,
        leading: Semantics(
          selected:
              n.selected || (selectedValue != null && selectedValue == n.value),
          inMutuallyExclusiveGroup: true,
          child: n.leading,
        ),
        trailing: n.trailing,
        trailingText: n.trailingText,
        badge: n.badge,
        supportingText: n.supportingText,
        selected: n.selected,
        onPressed: n.onPressed,
        enabled: n.enabled,
        shape: n.shape,
      ),
      final M3EMenuToggleable n when n.leading != null => M3EMenuToggleable(
        label: n.label,
        checked: n.checked,
        leading: Semantics(checked: n.checked, child: n.leading),
        trailing: n.trailing,
        trailingText: n.trailingText,
        badge: n.badge,
        supportingText: n.supportingText,
        onChanged: n.onChanged,
        enabled: n.enabled,
        shape: n.shape,
      ),
      final M3EMenuGroup n => M3EMenuGroup(
        label: n.label,
        children: _withStateSemantics(n.children, selectedValue),
      ),
      _ => node,
    },
];

/// Builds the widget that opens an [ExpressiveMenuAnchor]'s menu. [open]
/// opens it; [isOpen] is true while it is showing.
typedef ExpressiveMenuAnchorBuilder = Widget Function(
  BuildContext context,
  VoidCallback open,
  bool isOpen,
);

/// A widget that opens an Expressive menu ([showExpressiveMenu]): the app's
/// form of material_3_expressive's `M3EMenu`, for a trigger other than an
/// icon button (a chip, a pill).
class ExpressiveMenuAnchor<T> extends StatefulWidget {
  const ExpressiveMenuAnchor({
    super.key,
    required this.entries,
    required this.builder,
    this.onSelected,
    this.selectedValue,
    this.position = M3EMenuAnchorPosition.bottomEnd,
    this.width,
    this.maxHeight,
    this.menuKey,
  });

  /// The menu's entries, built each time it opens.
  final List<M3EMenuNode> Function(BuildContext context) entries;

  final ExpressiveMenuAnchorBuilder builder;

  /// See [showExpressiveMenu].
  final double? width;

  /// See [showExpressiveMenu].
  final double? maxHeight;

  /// Called with the chosen entry's value; not called on dismissal.
  final ValueChanged<T>? onSelected;

  /// The value whose `M3EMenuSelectable` shows as selected.
  final T? selectedValue;

  final M3EMenuAnchorPosition position;

  /// Key on the open menu.
  final Key? menuKey;

  @override
  State<ExpressiveMenuAnchor<T>> createState() =>
      _ExpressiveMenuAnchorState<T>();
}

class _ExpressiveMenuAnchorState<T> extends State<ExpressiveMenuAnchor<T>> {
  bool _open = false;

  Future<void> _openMenu(BuildContext trigger) async {
    if (_open) return;
    setState(() => _open = true);
    final value = await showExpressiveMenu<T>(
      trigger,
      entries: widget.entries(context),
      position: widget.position,
      selectedValue: widget.selectedValue,
      width: widget.width,
      maxHeight: widget.maxHeight,
      menuKey: widget.menuKey,
    );
    if (!mounted) return;
    setState(() => _open = false);
    if (value != null) widget.onSelected?.call(value);
  }

  @override
  Widget build(BuildContext context) => Builder(
    builder: (trigger) =>
        widget.builder(trigger, () => unawaited(_openMenu(trigger)), _open),
  );
}

/// An icon button that opens an Expressive menu: the app's overflow menu
/// (in place of `PopupMenuButton`), on material_3_expressive's menu.
class ExpressiveMenuButton<T> extends StatelessWidget {
  const ExpressiveMenuButton({
    super.key,
    required this.entries,
    this.onSelected,
    this.icon = const Icon(HermesIcons.moreVert),
    this.tooltip,
    this.enabled = true,
    this.selectedValue,
    this.position = M3EMenuAnchorPosition.bottomEnd,
    this.width,
    this.menuKey,
  });

  /// The menu's entries, built each time it opens.
  final List<M3EMenuNode> Function(BuildContext context) entries;

  /// Called with the chosen entry's value; not called on dismissal.
  final ValueChanged<T>? onSelected;

  /// See [showExpressiveMenu].
  final double? width;

  final Widget icon;
  final String? tooltip;
  final bool enabled;

  /// The value whose `M3EMenuSelectable` shows as selected.
  final T? selectedValue;

  final M3EMenuAnchorPosition position;

  /// Key on the open menu.
  final Key? menuKey;

  @override
  Widget build(BuildContext context) => ExpressiveMenuAnchor<T>(
    entries: entries,
    onSelected: onSelected,
    selectedValue: selectedValue,
    position: position,
    width: width,
    menuKey: menuKey,
    builder: (context, open, _) => IconButton(
      icon: icon,
      tooltip: tooltip,
      onPressed: enabled ? open : null,
    ),
  );
}
