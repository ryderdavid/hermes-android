import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

import 'spring_widgets.dart';
import 'springs.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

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
/// buttons 2dp apart. The selected button fills and springs to fully round;
/// the others keep small inner corners.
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

  /// The width a group of [buttons] lays out at, with a segment selected
  /// and at rest, measured from the type and padding [ConnectedButtonView]
  /// uses; lets a caller choose labels, icons or a menu before building.
  static double naturalWidth<T>(
    BuildContext context,
    List<ConnectedButton<T>> buttons, {
    bool iconOnly = false,
  }) {
    final gaps = 2.0 * (buttons.length - 1);
    if (iconOnly) return kMinInteractiveDimension * buttons.length + gaps;
    final style = DefaultTextStyle.of(
      context,
    ).style.merge(ConnectedButtonView.labelStyle(Theme.of(context)));
    var width = gaps;
    for (final button in buttons) {
      final painter = TextPainter(
        text: TextSpan(text: button.label, style: style),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: 1,
      )..layout();
      width += painter.maxIntrinsicWidth.ceilToDouble() + 2 * 16;
      if (button.icon != null) width += _iconWidth;
      painter.dispose();
    }
    // The selected segment grows 2dp a side and, without an icon of its
    // own, gains the check.
    width += 2 * 2;
    if (buttons.any((b) => b.icon == null)) width += _iconWidth;
    return width;
  }

  /// An 18dp icon and the 6dp gap after it.
  static const double _iconWidth = 18 + 6;

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[];
    for (var i = 0; i < buttons.length; i++) {
      if (i > 0) children.add(const SizedBox(width: 2));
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
      child: Row(
        mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
        children: children,
      ),
    );
  }
}

/// One button of a [ConnectedButtonGroup]; public so tests can read
/// [selected].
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

  /// The label's type: `labelLarge` w600.
  static TextStyle? labelStyle(ThemeData theme) =>
      theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final full = Radius.circular(height / 2);
    const inner = Radius.circular(8);
    final resting = BorderRadius.horizontal(
      left: first ? full : inner,
      right: last ? full : inner,
    );
    final fg = selected ? scheme.onSecondary : scheme.onSurfaceVariant;
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: _tooltip(
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: SizedBox(
            height: height < 48 ? 48 : height,
            width: iconOnly ? kMinInteractiveDimension : null,
            child: Center(
              // Shape and padding on the fast spatial spring, the fill on the
              // default effects spring; both retarget if tapped mid-way.
              child: SpringValueBuilder(
                value: selected ? 1 : 0,
                spring: HermesSprings.spatialFast,
                builder: (context, t, child) => SpringColorBuilder(
                  color: selected
                      ? scheme.secondary
                      : scheme.surfaceContainerHighest,
                  builder: (context, fill, child) => Container(
                    height: height,
                    width: iconOnly
                        ? kMinInteractiveDimension
                        : (expand ? double.infinity : null),
                    alignment: iconOnly ? Alignment.center : null,
                    padding: iconOnly
                        ? null
                        : EdgeInsets.symmetric(
                            horizontal: lerpDouble(16, 18, t)!,
                          ),
                    decoration: BoxDecoration(
                      color: fill,
                      borderRadius: BorderRadius.lerp(
                        resting,
                        BorderRadius.all(full),
                        t,
                      ),
                    ),
                    child: child,
                  ),
                  child: child,
                ),
                child: iconOnly
                    ? Icon(icon, size: 24, color: fg)
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (selected || icon != null) ...[
                            Icon(
                              selected ? HermesIcons.check : icon,
                              size: 18,
                              color: fg,
                            ),
                            const SizedBox(width: 6),
                          ],
                          Flexible(
                            child: Text(
                              label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: labelStyle(theme)?.copyWith(color: fg),
                            ),
                          ),
                        ],
                      ),
              ),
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
    this.key,
    this.destructive = false,
    this.subtitle,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final Key? key;
  final bool destructive;

  /// A second line saying what the choice does.
  final String? subtitle;
  final IconData? icon;
}

/// A Material 3 Expressive split button: a filled primary action joined to a
/// menu button holding the alternatives.
class SplitButton extends StatelessWidget {
  const SplitButton({
    required this.label,
    required this.onPressed,
    required this.items,
    this.primaryKey,
    this.menuTooltip,
    this.height = 56,
    this.child,
    this.menuKey,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final List<SplitButtonItem> items;
  final Key? primaryKey;
  final String? menuTooltip;
  final double height;

  /// Replaces the label (a progress indicator while submitting).
  final Widget? child;

  /// Key for the menu (trailing) half.
  final Key? menuKey;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final outer = Radius.circular(height / 2);
    const inner = Radius.circular(8);
    final style = FilledButton.styleFrom(
      minimumSize: Size(0, height),
      padding: const EdgeInsets.symmetric(horizontal: 20),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: FilledButton(
            key: primaryKey,
            onPressed: onPressed,
            style: style.copyWith(
              shape: WidgetStatePropertyAll(
                RoundedRectangleBorder(
                  borderRadius: BorderRadius.horizontal(
                    left: outer,
                    right: items.isEmpty ? outer : inner,
                  ),
                ),
              ),
            ),
            child:
                child ??
                Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
        ),
        if (items.isNotEmpty) ...[
          const SizedBox(width: 2),
          MenuAnchor(
            menuChildren: [
              for (final item in items)
                MenuItemButton(
                  key: item.key,
                  onPressed: item.onPressed,
                  leadingIcon: item.icon == null ? null : Icon(item.icon),
                  style: item.destructive
                      ? MenuItemButton.styleFrom(foregroundColor: scheme.error)
                      : null,
                  child: item.subtitle == null
                      ? Text(item.label)
                      : ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 280),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(item.label),
                                Text(
                                  item.subtitle!,
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(
                                        color: scheme.onSurfaceVariant,
                                      ),
                                ),
                              ],
                            ),
                          ),
                        ),
                ),
            ],
            builder: (context, controller, _) => FilledButton(
              key: menuKey,
              onPressed:
                  onPressed == null && items.every((i) => i.onPressed == null)
                  ? null
                  : () => controller.isOpen
                        ? controller.close()
                        : controller.open(),
              style: style.copyWith(
                padding: const WidgetStatePropertyAll(EdgeInsets.zero),
                minimumSize: WidgetStatePropertyAll(Size(height - 4, height)),
                shape: WidgetStatePropertyAll(
                  RoundedRectangleBorder(
                    borderRadius: BorderRadius.horizontal(
                      left: inner,
                      right: outer,
                    ),
                  ),
                ),
              ),
              child: Tooltip(
                message: menuTooltip ?? '',
                excludeFromSemantics: menuTooltip == null,
                child: const Icon(HermesIcons.arrowDropDown),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
