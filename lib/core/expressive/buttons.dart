import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

/// One choice in a [ConnectedButtonGroup].
@immutable
class ConnectedButton<T> {
  const ConnectedButton({
    required this.value,
    required this.label,
    this.icon,
    this.key,
  });

  final T value;
  final String label;
  final IconData? icon;
  final Key? key;
}

/// A Material 3 Expressive connected button group: single-select toggle
/// buttons 2dp apart, each a material_3_expressive [M3EButton] in its
/// connected-group mode (tonal toggle colours; the selected button springs
/// to fully round, the others keep small inner corners and morph on press).
///
/// The segments are laid out here rather than by `M3EButtonGroup`: that
/// group clamps every segment's hit area to its visual height (40dp for the
/// small size), below the app's 48dp touch targets, and always stretches a
/// connected group across a bounded row. Each segment here keeps a 48dp
/// target around the library's 40dp button.
class ConnectedButtonGroup<T> extends StatelessWidget {
  const ConnectedButtonGroup({
    required this.buttons,
    required this.selected,
    required this.onSelected,
    this.height = 40,
    this.expand = false,
    this.iconOnly = false,
    this.semanticsLabel,
    super.key,
  });

  final List<ConnectedButton<T>> buttons;
  final T selected;
  final ValueChanged<T> onSelected;

  /// Visual height; the touch target is never less than 48dp.
  final double height;

  /// Share the full width equally instead of sizing to labels.
  final bool expand;

  /// Show each segment's icon without its label: 48dp wide, the label read
  /// by TalkBack and shown on long-press. Every button needs an icon.
  final bool iconOnly;
  final String? semanticsLabel;

  /// The library's size token for the small button, at [height].
  static M3EButtonSize sizeFor(double height) => height == 40
      ? M3EButtonSize.sm
      : M3EButtonSize.sm.copyWith(height: height);

  /// The width a group of [buttons] lays out at, measured from the
  /// library button's padding, icon and label type; lets a caller choose
  /// labels, icons or a menu before building.
  static double naturalWidth<T>(
    BuildContext context,
    List<ConnectedButton<T>> buttons, {
    bool iconOnly = false,
  }) {
    final m3e = M3ETheme.of(context);
    final gaps = m3e.buttonGroupTheme.connectedGap * (buttons.length - 1);
    final floor = m3e.buttonTheme.minWidthFloor;
    if (iconOnly) {
      return (floor > kMinInteractiveDimension
                  ? floor
                  : kMinInteractiveDimension) *
              buttons.length +
          gaps;
    }
    final m = m3e.buttonTheme.measurements(M3EButtonSize.sm);
    final style = m3e.typeScale.labelMedium;
    var width = gaps;
    for (final button in buttons) {
      final painter = TextPainter(
        text: TextSpan(text: button.label, style: style),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: 1,
      )..layout();
      var segment = painter.maxIntrinsicWidth.ceilToDouble() + 2 * m.hPadding;
      if (button.icon != null) segment += m.iconSize + m.iconGap;
      width += segment < floor ? floor : segment;
      painter.dispose();
    }
    return width;
  }

  @override
  Widget build(BuildContext context) {
    final gap = M3ETheme.of(context).buttonGroupTheme.connectedGap;
    final children = <Widget>[];
    for (var i = 0; i < buttons.length; i++) {
      if (i > 0) children.add(SizedBox(width: gap));
      final button = ConnectedButtonView(
        key: buttons[i].key,
        label: buttons[i].label,
        icon: buttons[i].icon,
        selected: buttons[i].value == selected,
        first: i == 0,
        last: i == buttons.length - 1,
        height: height,
        expand: expand,
        iconOnly: iconOnly,
        onTap: () => onSelected(buttons[i].value),
      );
      children.add(expand ? Expanded(child: button) : button);
    }
    return Semantics(
      label: semanticsLabel,
      container: semanticsLabel != null,
      child: FocusTraversalGroup(
        child: Row(
          mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
          children: children,
        ),
      ),
    );
  }
}

/// One button of a [ConnectedButtonGroup]: a connected [M3EButton] inside a
/// 48dp target. Public so tests can read [selected].
class ConnectedButtonView extends StatelessWidget {
  const ConnectedButtonView({
    required this.label,
    required this.selected,
    required this.first,
    required this.last,
    required this.height,
    required this.onTap,
    this.icon,
    this.expand = false,
    this.iconOnly = false,
    super.key,
  }) : assert(!iconOnly || icon != null);

  final String label;
  final IconData? icon;

  /// Only the icon, 48dp wide; the label goes to TalkBack and a tooltip.
  final bool iconOnly;

  /// Fill the width the group gives this button.
  final bool expand;
  final bool selected;
  final bool first;
  final bool last;
  final double height;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: SizedBox(
        height: height < kMinInteractiveDimension
            ? kMinInteractiveDimension
            : height,
        width: expand ? double.infinity : null,
        child: _tooltip(
          M3EButton(
            onPressed: onTap,
            isSelected: selected,
            style: M3EButtonStyle.tonal,
            size: ConnectedButtonGroup.sizeFor(height),
            isGroupConnected: true,
            isFirstInGroup: first,
            isLastInGroup: last,
            icon: icon == null ? null : Icon(icon),
            label: iconOnly ? null : Text(label),
            decoration: const M3EButtonDecoration(
              tapTargetSize: MaterialTapTargetSize.padded,
            ),
          ),
        ),
      ),
    );
  }

  /// Long-press shows the label when only the icon is drawn. TalkBack
  /// already reads the label from the button's own semantics.
  Widget _tooltip(Widget child) => iconOnly
      ? Tooltip(message: label, excludeFromSemantics: true, child: child)
      : child;
}

/// One entry in a [SplitButton]'s menu.
@immutable
class SplitButtonItem {
  const SplitButtonItem({
    required this.label,
    required this.onPressed,
    this.destructive = false,
    this.subtitle,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool destructive;

  /// A second line saying what the choice does.
  final String? subtitle;
  final IconData? icon;
}

/// A Material 3 Expressive split button: material_3_expressive's filled
/// [M3ESplitButton], its primary action joined to a menu of the
/// alternatives. Without [items] it is a plain filled button.
class SplitButton extends StatelessWidget {
  const SplitButton({
    required this.label,
    required this.onPressed,
    required this.items,
    this.icon,
    this.menuTooltip,
    this.size = M3EButtonSize.md,
    super.key,
  });

  final String label;

  /// The primary action; null disables the whole button.
  final VoidCallback? onPressed;
  final List<SplitButtonItem> items;

  /// Leading icon of the primary action.
  final IconData? icon;
  final String? menuTooltip;

  /// The library's size token; 56dp medium by default.
  final M3EButtonSize size;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return M3EButton.filled(
        onPressed: onPressed,
        size: size,
        icon: icon == null ? null : Icon(icon),
        label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
      );
    }
    // The split button's segments centre themselves in whatever height
    // they are offered; hold it to the button's own height (or the touch
    // target) so a loose parent cannot stretch them.
    final splitTheme = M3ETheme.of(context).splitButtonTheme;
    final height = splitTheme.splitHeight(size);
    final maxHeight = height > splitTheme.minTapTarget
        ? height
        : splitTheme.minTapTarget;
    final button = M3ESplitButton<int>.filled(
      label: label,
      leadingIcon: icon,
      size: size,
      enabled: onPressed != null,
      onPressed: onPressed,
      trailingTooltip: menuTooltip,
      items: null,
      m3eMenuBuilder: (context) => [
        for (final item in items)
          M3EMenuEntry(
            label: item.label,
            supportingText: item.subtitle,
            leading: item.icon == null ? null : Icon(item.icon),
            isDestructive: item.destructive,
            enabled: item.onPressed != null,
            onPressed: item.onPressed,
          ),
      ],
    );
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: button,
    );
  }
}
