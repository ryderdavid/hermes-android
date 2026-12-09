/// The workspace navigation widgets (openspec `expressive-navigation`):
/// a floating bar with a docked new-chat button on narrow windows and an
/// expressive rail on wide ones.
///
/// Flutter 3.44 ships no Material 3 Expressive navigation widgets, so these
/// are built from `Material`, `InkWell`, `Badge` and the Expressive kit's
/// spring builders, and reproduce the stock widgets' semantics (EN2, EN9).
library;

import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import '../expressive/spring_widgets.dart';
import '../expressive/springs.dart';
import '../theme/hermes_icons.dart';

/// Key of the floating navigation bar.
const Key kHermesNavBarKey = Key('hermes-nav-bar');

/// Key of the expressive rail.
const Key kHermesNavRailKey = Key('hermes-nav-rail');

/// Key of the rail's collapse/expand menu button.
const Key kHermesNavRailMenuKey = Key('hermes-nav-rail-menu');

/// One destination as the navigation widgets draw it.
@immutable
class HermesNavItem {
  const HermesNavItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    this.badge,
    this.key,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;

  /// Badge text ("3", "99+"), or null for no badge.
  final String? badge;
  final Key? key;
}

/// Labels never grow past this text scale, as in Flutter's NavigationBar.
const double _labelMaxScale = 1.3;

TextScaler _labelScaler(BuildContext context) =>
    MediaQuery.textScalerOf(context).clamp(maxScaleFactor: _labelMaxScale);

/// The `wdth` axis value (100 = normal, down to 75) at which every label
/// fits [maxWidth] in [style], or null when even 75 does not fit.
///
/// Google Sans Flex runs wide, so a long translation narrows along the
/// font's width axis before the bar gives up its labels (EN3, EN5).
double? hermesNavLabelWidthAxis(
  BuildContext context,
  List<String> labels,
  TextStyle style,
  double maxWidth,
) {
  final scaler = _labelScaler(context);
  bool fits(double axis) {
    final narrowed = _withWidthAxis(style, axis);
    for (final label in labels) {
      final painter = TextPainter(
        text: TextSpan(text: label, style: narrowed),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      final overflows = painter.width > maxWidth;
      painter.dispose();
      if (overflows) return false;
    }
    return true;
  }

  for (final axis in const [100.0, 95.0, 90.0, 85.0, 80.0, 75.0]) {
    if (fits(axis)) return axis;
  }
  return null;
}

/// The widest of [labels] in [style] at the clamped text scale.
double _widestLabel(
  BuildContext context,
  List<String> labels,
  TextStyle style,
) {
  final scaler = _labelScaler(context);
  var widest = 0.0;
  for (final label in labels) {
    final painter = TextPainter(
      text: TextSpan(text: label, style: style),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
      maxLines: 1,
    )..layout();
    widest = math.max(widest, painter.width);
    painter.dispose();
  }
  return widest;
}

/// [style] at the `wdth` axis value [axis]. The weight goes in as `wght`
/// too, because an explicit variation list replaces Flutter's FontWeight
/// mapping onto the variable font.
TextStyle _withWidthAxis(TextStyle style, double axis) {
  if (axis == 100) return style;
  final weight = (style.fontWeight ?? FontWeight.w400).value.toDouble();
  return style.copyWith(
    fontVariations: [
      FontVariation('wght', weight),
      FontVariation('wdth', axis),
    ],
  );
}

/// The floating bar's label style: 11sp medium.
TextStyle hermesNavBarLabelStyle(BuildContext context) =>
    (Theme.of(context).textTheme.labelSmall ?? const TextStyle()).copyWith(
      fontSize: 11,
      fontWeight: FontWeight.w500,
    );

/// One semantics node per destination: label first, then the badge, then
/// "Tab n of 5", with the selected state and a tap action (EN9).
class _DestinationSemantics extends StatelessWidget {
  const _DestinationSemantics({
    required this.item,
    required this.index,
    required this.count,
    required this.selected,
    required this.onTap,
    required this.child,
  });

  final HermesNavItem item;
  final int index;
  final int count;
  final bool selected;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final tab = MaterialLocalizations.of(
      context,
    ).tabLabel(tabIndex: index + 1, tabCount: count);
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: [item.label, if (item.badge != null) item.badge!, tab].join('\n'),
      onTap: onTap,
      excludeSemantics: true,
      child: child,
    );
  }
}

/// The destination glyph: Phosphor fill when selected, regular otherwise,
/// with its badge when it has one.
Widget _navIcon(
  BuildContext context,
  HermesNavItem item,
  bool selected,
  Color color,
) {
  final icon = Icon(
    selected ? item.selectedIcon : item.icon,
    color: color,
    size: 24,
  );
  final badge = item.badge;
  if (badge == null) return icon;
  return MediaQuery.withClampedTextScaling(
    maxScaleFactor: _labelMaxScale,
    child: Badge(label: Text(badge), child: icon),
  );
}

/// The selection pill: its width springs from 60 % to full on the default
/// spatial spring while its fill fades in on the default effects spring.
class _SelectionPill extends StatelessWidget {
  const _SelectionPill({required this.selected, required this.radius});

  final bool selected;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final fill = Theme.of(context).colorScheme.secondaryContainer;
    return SpringValueBuilder(
      value: selected ? 1 : 0,
      spring: HermesSprings.spatialDefault,
      builder: (context, t, _) => SpringColorBuilder(
        color: selected ? fill : fill.withValues(alpha: 0),
        builder: (context, color, _) => Center(
          child: FractionallySizedBox(
            widthFactor: lerpDouble(0.6, 1, t.clamp(0.0, 1.2)),
            child: Container(
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(radius),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The floating stadium bar (EN3, EN5). With [labelWidthAxis] null the bar
/// is compact: icon-only items with the label in a tooltip.
class HermesFloatingNavBar extends StatelessWidget {
  const HermesFloatingNavBar({
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
    required this.itemWidth,
    this.labelWidthAxis,
    super.key,
  });

  static const double labelledHeight = 72;
  static const double compactHeight = 64;
  static const double labelledPadding = 6;
  static const double compactPadding = 8;

  /// Labelled item width unless a label needs more (see [HermesNavDock]).
  static const double labelledItemMaxWidth = 64;
  static const double compactItemMaxWidth = 48;

  final List<HermesNavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final double itemWidth;
  final double? labelWidthAxis;

  bool get compact => labelWidthAxis == null;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    return Material(
      // Dark and pure black lift the bar one container step so it stays
      // visible on a black surface.
      color: dark ? scheme.surfaceContainerHigh : scheme.surfaceContainer,
      elevation: 3,
      shadowColor: scheme.shadow,
      shape: const StadiumBorder(),
      child: Padding(
        padding: EdgeInsets.all(compact ? compactPadding : labelledPadding),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < items.length; i++)
              _BarItem(
                key: items[i].key,
                item: items[i],
                index: i,
                count: items.length,
                selected: i == selectedIndex,
                width: itemWidth,
                labelWidthAxis: labelWidthAxis,
                onTap: () => onSelected(i),
              ),
          ],
        ),
      ),
    );
  }
}

class _BarItem extends StatelessWidget {
  const _BarItem({
    required this.item,
    required this.index,
    required this.count,
    required this.selected,
    required this.width,
    required this.labelWidthAxis,
    required this.onTap,
    super.key,
  });

  final HermesNavItem item;
  final int index;
  final int count;
  final bool selected;
  final double width;
  final double? labelWidthAxis;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final compact = labelWidthAxis == null;
    final radius = compact ? 24.0 : 20.0;
    final foreground = selected
        ? scheme.onSecondaryContainer
        : scheme.onSurfaceVariant;

    Widget body = SizedBox(
      width: width,
      height: compact ? 48 : 60,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(radius),
          child: Stack(
            fit: StackFit.expand,
            children: [
              _SelectionPill(selected: selected, radius: radius),
              SpringColorBuilder(
                color: foreground,
                builder: (context, color, _) {
                  final icon = _navIcon(context, item, selected, color);
                  if (compact) return Center(child: icon);
                  return Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      icon,
                      const SizedBox(height: 4),
                      Text(
                        item.label,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.clip,
                        textScaler: _labelScaler(context),
                        style: _withWidthAxis(
                          hermesNavBarLabelStyle(context),
                          labelWidthAxis!,
                        ).copyWith(color: color),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
    if (compact) {
      body = Tooltip(
        message: item.label,
        excludeFromSemantics: true,
        child: body,
      );
    }
    return _DestinationSemantics(
      item: item,
      index: index,
      count: count,
      selected: selected,
      onTap: onTap,
      child: body,
    );
  }
}

/// The floating bar with the new-chat button docked beside it, centred,
/// 12dp from the sides and 16dp above the bottom system inset (EN4, EN5,
/// EN7). Lays itself out for the width it is given.
class HermesNavDock extends StatelessWidget {
  const HermesNavDock({
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
    this.onNewChat,
    this.newChatKey,
    this.newChatTooltip,
    super.key,
  });

  static const double sideMargin = 12;
  static const double buttonGap = 12;
  static const double buttonSize = 56;
  static const double bottomGap = 16;

  /// Below this window width the bar is compact (EN5).
  static const double labelledMinWidth = 390;

  final List<HermesNavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final VoidCallback? onNewChat;
  final Key? newChatKey;
  final String? newChatTooltip;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final button = onNewChat == null ? 0.0 : buttonSize + buttonGap;
        final space = width - 2 * sideMargin - button;
        final labels = [for (final item in items) item.label];
        final style = hermesNavBarLabelStyle(context);
        // Items are 64dp, wider only when a label needs it and the window
        // has room (a long translation on a wide split-screen window).
        final labelledItem = math.min(
          math.max(
            HermesFloatingNavBar.labelledItemMaxWidth,
            _widestLabel(context, labels, style) + 8,
          ),
          (space - 2 * HermesFloatingNavBar.labelledPadding) / items.length,
        );
        final axis = width >= labelledMinWidth
            ? hermesNavLabelWidthAxis(context, labels, style, labelledItem - 8)
            : null;
        final itemWidth = axis != null
            ? labelledItem
            : math.max(
                32.0,
                math.min(
                  HermesFloatingNavBar.compactItemMaxWidth,
                  (space - 2 * HermesFloatingNavBar.compactPadding) /
                      items.length,
                ),
              );
        return Padding(
          padding: EdgeInsets.fromLTRB(
            sideMargin,
            0,
            sideMargin,
            MediaQuery.viewPaddingOf(context).bottom + bottomGap,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              HermesFloatingNavBar(
                key: kHermesNavBarKey,
                items: items,
                selectedIndex: selectedIndex,
                onSelected: onSelected,
                itemWidth: itemWidth,
                labelWidthAxis: axis,
              ),
              if (onNewChat != null) ...[
                const SizedBox(width: buttonGap),
                FloatingActionButton(
                  key: newChatKey,
                  heroTag: null,
                  tooltip: newChatTooltip,
                  onPressed: onNewChat,
                  elevation: 3,
                  backgroundColor: scheme.tertiaryContainer,
                  foregroundColor: scheme.onTertiaryContainer,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(HermesIcons.add),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// The expressive rail (EN6): menu toggle, "New chat" at the top, then the
/// destinations as pills. Width, pill shape and labels follow one default
/// spatial spring (EN10).
class HermesExpressiveRail extends StatelessWidget {
  const HermesExpressiveRail({
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
    required this.expanded,
    required this.onToggle,
    required this.toggleLabel,
    this.onNewChat,
    this.newChatKey,
    this.newChatLabel,
    super.key,
  });

  static const double expandedWidth = 220;
  static const double collapsedWidth = 96;
  static const double padding = 20;

  final List<HermesNavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final bool expanded;
  final VoidCallback onToggle;

  /// "Collapse navigation" or "Expand navigation" for the current state.
  final String toggleLabel;
  final VoidCallback? onNewChat;
  final Key? newChatKey;
  final String? newChatLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SpringValueBuilder(
      value: expanded ? 1 : 0,
      spring: HermesSprings.spatialDefault,
      builder: (context, t, _) {
        // The width may overshoot when expanding; it never dips under the
        // collapsed width, whose content has no slack.
        final width = math.max(
          collapsedWidth,
          lerpDouble(collapsedWidth, expandedWidth, t)!,
        );
        final f = t.clamp(0.0, 1.0);
        final inner = expandedWidth - 2 * padding;
        return Material(
          key: kHermesNavRailKey,
          color: scheme.surface,
          child: SizedBox(
            width: width,
            child: ClipRect(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  padding,
                  padding,
                  padding,
                  padding + MediaQuery.viewPaddingOf(context).bottom,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(left: 4, bottom: 8),
                      child: IconButton(
                        key: kHermesNavRailMenuKey,
                        tooltip: toggleLabel,
                        onPressed: onToggle,
                        icon: const Icon(HermesIcons.menu),
                      ),
                    ),
                    if (onNewChat != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 28),
                        child: _RailNewChat(
                          key: newChatKey,
                          label: newChatLabel ?? '',
                          reveal: f,
                          maxLabelWidth: inner - 72,
                          onTap: onNewChat!,
                        ),
                      ),
                    for (var i = 0; i < items.length; i++)
                      Padding(
                        padding: EdgeInsets.only(
                          bottom: i == items.length - 1 ? 0 : 4,
                        ),
                        child: _RailItem(
                          key: items[i].key,
                          item: items[i],
                          index: i,
                          count: items.length,
                          selected: i == selectedIndex,
                          reveal: f,
                          maxLabelWidth: inner - 72,
                          onTap: () => onSelected(i),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// A label that opens beside an icon as [reveal] goes from 0 to 1. Fully
/// closed, it is not built, so the collapsed rail holds one copy of each
/// label.
Widget _besideLabel(
  BuildContext context,
  String label,
  double reveal,
  double maxWidth,
  TextStyle style,
) => reveal <= 0
    ? const SizedBox.shrink()
    : ClipRect(
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          widthFactor: reveal,
          child: Opacity(
            opacity: reveal,
            child: Padding(
              padding: const EdgeInsetsDirectional.only(start: 12, end: 4),
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxWidth),
                child: Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  textScaler: _labelScaler(context),
                  style: style,
                ),
              ),
            ),
          ),
        ),
      );

class _RailNewChat extends StatelessWidget {
  const _RailNewChat({
    required this.label,
    required this.reveal,
    required this.maxLabelWidth,
    required this.onTap,
    super.key,
  });

  final String label;
  final double reveal;
  final double maxLabelWidth;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    Widget button = Material(
      color: scheme.tertiaryContainer,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 56,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(width: 16),
              Icon(HermesIcons.add, color: scheme.onTertiaryContainer),
              _besideLabel(
                context,
                label,
                reveal,
                maxLabelWidth,
                (theme.textTheme.titleMedium ?? const TextStyle()).copyWith(
                  color: scheme.onTertiaryContainer,
                ),
              ),
              const SizedBox(width: 16),
            ],
          ),
        ),
      ),
    );
    if (reveal < 0.5) {
      button = Tooltip(
        message: label,
        excludeFromSemantics: true,
        child: button,
      );
    }
    return Semantics(
      button: true,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: button,
    );
  }
}

class _RailItem extends StatelessWidget {
  const _RailItem({
    required this.item,
    required this.index,
    required this.count,
    required this.selected,
    required this.reveal,
    required this.maxLabelWidth,
    required this.onTap,
    super.key,
  });

  final HermesNavItem item;
  final int index;
  final int count;
  final bool selected;

  /// 0 collapsed, 1 expanded.
  final double reveal;
  final double maxLabelWidth;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final pillHeight = lerpDouble(32, 56, reveal)!;
    final radius = pillHeight / 2;
    final fill = scheme.secondaryContainer;
    final foreground = selected
        ? scheme.onSecondaryContainer
        : scheme.onSurfaceVariant;
    final below = 1 - reveal;

    return _DestinationSemantics(
      item: item,
      index: index,
      count: count,
      selected: selected,
      onTap: onTap,
      child: SizedBox(
        width: double.infinity,
        height: lerpDouble(64, 56, reveal),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(radius),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SpringColorBuilder(
                  color: selected ? fill : fill.withValues(alpha: 0),
                  builder: (context, pill, _) => SpringColorBuilder(
                    color: foreground,
                    builder: (context, color, _) => Container(
                      height: pillHeight,
                      decoration: BoxDecoration(
                        color: pill,
                        borderRadius: BorderRadius.circular(radius),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SizedBox(width: 16),
                          _navIcon(context, item, selected, color),
                          _besideLabel(
                            context,
                            item.label,
                            reveal,
                            maxLabelWidth,
                            (theme.textTheme.labelLarge ?? const TextStyle())
                                .copyWith(color: color),
                          ),
                          const SizedBox(width: 16),
                        ],
                      ),
                    ),
                  ),
                ),
                if (below > 0)
                  ClipRect(
                    child: Align(
                      alignment: Alignment.topCenter,
                      heightFactor: below,
                      child: Opacity(
                        opacity: below,
                        child: SizedBox(
                          width: 56,
                          child: Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                item.label,
                                maxLines: 1,
                                softWrap: false,
                                textScaler: _labelScaler(context),
                                style:
                                    (theme.textTheme.labelMedium ??
                                            const TextStyle())
                                        .copyWith(
                                          color: selected
                                              ? scheme.onSurface
                                              : scheme.onSurfaceVariant,
                                        ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
