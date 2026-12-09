import 'package:material_ui/material_ui.dart';

import '../../expressive/buttons.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

/// How a [MockFitGroup] draws its choices in the room it has.
enum MockFitMode { labels, icons, menu }

/// A Studio switcher (platform, width or state) that keeps its size and the
/// user's text size when its row is too narrow (hmy-b9hc.4.9, design.md
/// conformance): labelled segments when they fit, icon-only segments (48dp,
/// label for TalkBack and on long-press) when they don't, and a single menu
/// button naming the current choice when even the icons don't fit.
///
/// The fit is measured, not guessed from a breakpoint: the row's width from
/// a [LayoutBuilder] against [ConnectedButtonGroup.naturalWidth].
class MockFitGroup<T> extends StatelessWidget {
  const MockFitGroup({
    required this.id,
    required this.semanticsLabel,
    required this.buttons,
    required this.selected,
    required this.onSelected,
    this.trailing,
    super.key,
  });

  /// Keys the group `Key(id)` and the menu button `Key('$id-menu')`.
  final String id;
  final String semanticsLabel;

  /// Every button needs an icon; it is drawn only when labels don't fit.
  final List<ConnectedButton<T>> buttons;
  final T selected;
  final ValueChanged<T> onSelected;

  /// Kept beside the group in every mode; a 48dp icon button.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final room =
            constraints.maxWidth -
            (trailing == null ? 0 : kMinInteractiveDimension);
        final labelled = [
          for (final b in buttons)
            ConnectedButton(value: b.value, label: b.label, key: b.key),
        ];
        final mode =
            ConnectedButtonGroup.naturalWidth(context, labelled) <= room
            ? MockFitMode.labels
            : ConnectedButtonGroup.naturalWidth(
                    context,
                    buttons,
                    iconOnly: true,
                  ) <=
                  room
            ? MockFitMode.icons
            : MockFitMode.menu;
        final group = mode == MockFitMode.menu
            ? _menu(context, room)
            : ConnectedButtonGroup<T>(
                key: Key(id),
                semanticsLabel: semanticsLabel,
                buttons: mode == MockFitMode.labels ? labelled : buttons,
                iconOnly: mode == MockFitMode.icons,
                selected: selected,
                onSelected: onSelected,
              );
        if (trailing == null) return group;
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [group, trailing!],
        );
      },
    );
  }

  Widget _menu(BuildContext context, double room) {
    final current = buttons.firstWhere(
      (b) => b.value == selected,
      orElse: () => buttons.first,
    );
    return Semantics(
      container: true,
      label: semanticsLabel,
      child: MenuAnchor(
        menuChildren: [
          for (final b in buttons)
            MenuItemButton(
              key: b.key,
              leadingIcon: Icon(b.icon),
              trailingIcon: b.value == selected
                  ? const Icon(HermesIcons.check)
                  : null,
              onPressed: () => onSelected(b.value),
              child: Semantics(
                selected: b.value == selected,
                inMutuallyExclusiveGroup: true,
                child: Text(b.label),
              ),
            ),
        ],
        builder: (context, controller, _) => ConstrainedBox(
          constraints: BoxConstraints(maxWidth: room.clamp(0, double.infinity)),
          child: FilledButton.tonal(
            key: Key('$id-menu'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.square(kMinInteractiveDimension),
              padding: const EdgeInsets.symmetric(horizontal: 12),
            ),
            onPressed: () =>
                controller.isOpen ? controller.close() : controller.open(),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(current.icon, size: 18),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    current.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const Icon(HermesIcons.arrowDropDown, size: 18),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
