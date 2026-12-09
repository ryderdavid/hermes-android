import 'package:material_ui/material_ui.dart';
import 'package:material_3_expressive/material_3_expressive.dart';

/// Where a row sits in a segmented group; decides its corners.
enum SegmentPosition {
  only,
  first,
  middle,
  last;

  static SegmentPosition of(int index, int count) {
    if (count <= 1) return only;
    if (index == 0) return first;
    if (index == count - 1) return last;
    return middle;
  }

  /// Outer corners [outer], inner corners [inner] (Material 3 Expressive
  /// segmented lists: 24 and 4). The same rule the library's M3E list uses
  /// for its rows ([calculateCardRadius]).
  BorderRadius radius({
    double outer = SegmentedListGroup.outerRadius,
    double inner = SegmentedListGroup.innerRadius,
  }) {
    return calculateCardRadius(
      position: switch (this) {
        only => M3ECardPosition.single,
        first => M3ECardPosition.first,
        middle => M3ECardPosition.middle,
        last => M3ECardPosition.last,
      },
      outerRadius: outer,
      innerRadius: inner,
    );
  }
}

/// Tells a row inside a [SegmentedListGroup] where it sits, so rows built
/// elsewhere (cards, tiles) take the group's corners.
class SegmentScope extends InheritedWidget {
  const SegmentScope({required this.position, required super.child, super.key});

  final SegmentPosition position;

  static SegmentPosition? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SegmentScope>()?.position;

  @override
  bool updateShouldNotify(SegmentScope old) => old.position != position;
}

/// A Material 3 Expressive segmented list: the library's [M3EList], rows
/// separated by 2dp with 24dp outer and 4dp inner corners, under an optional
/// [title] in the primary colour.
///
/// Rows paint their own container: [SegmentedTile] is the library's list
/// row, and the app's other rows (cards, settings rows) read their corners
/// from [SegmentScope]. The list's own row container stays clear so it never
/// shows behind them; it gives the rows their corners, gaps and the list's
/// arrow-key navigation.
class SegmentedListGroup extends StatelessWidget {
  /// Outer corner radius of the group (the library default is 16).
  static const double outerRadius = 24;

  /// Inner corner radius between rows.
  static const double innerRadius = 4;

  const SegmentedListGroup({
    required this.children,
    this.title,
    this.trailing,
    this.gap = 2,
    this.padding = EdgeInsets.zero,
    super.key,
  });

  final List<Widget> children;
  final String? title;

  /// Shown at the end of the title row (a "See all" button, a count).
  final Widget? trailing;
  final double gap;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final clear = theme.colorScheme.surface.withAlpha(0);
    return Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          // The M3E list has no group header of its own.
          if (title != null || trailing != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 0, 8),
              child: Row(
                children: [
                  if (title != null)
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          title!,
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ?trailing,
                ],
              ),
            ),
          if (children.isNotEmpty)
            M3EList(
              itemCount: children.length,
              outerRadius: outerRadius,
              innerRadius: innerRadius,
              gap: gap,
              colorBuilder: (_) => clear,
              itemBuilder: (context, index) => SegmentScope(
                position: SegmentPosition.of(index, children.length),
                child: children[index],
              ),
            ),
        ],
      ),
    );
  }
}

/// A row in a segmented list: the library's [M3EListItem] (optional
/// [leading], [title], [subtitle], [trailing]) on its list-row surface, with
/// a tap target that fills the row and the M3E pressed-shape response.
///
/// Inside a [SegmentedListGroup] it takes the group's corners; on its own it
/// is a one-row M3E list with full 24dp corners.
class SegmentedTile extends StatelessWidget {
  const SegmentedTile({
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
    this.onLongPress,
    this.color,
    this.minHeight = 72,
    this.subtitleMaxLines = 1,
    super.key,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final Color? color;
  final double minHeight;

  /// Kept for call sites. The M3E list item shows its title on one line and
  /// up to two supporting lines, whatever this asks for.
  final int subtitleMaxLines;

  @override
  Widget build(BuildContext context) {
    final position = SegmentScope.maybeOf(context);
    if (position == null) {
      final clear = Theme.of(context).colorScheme.surface.withAlpha(0);
      return M3EList(
        itemCount: 1,
        outerRadius: SegmentedListGroup.outerRadius,
        innerRadius: SegmentedListGroup.innerRadius,
        colorBuilder: (_) => clear,
        itemBuilder: (_, _) =>
            SegmentScope(position: SegmentPosition.only, child: this),
      );
    }
    final hasSubtitle = subtitle != null && subtitle!.isNotEmpty;
    final item = M3EListItem(
      headline: title,
      supportingText: hasSubtitle ? subtitle : null,
      leading: leading,
      trailing: trailing,
      onTap: onTap,
    );
    return M3EListRowSurface(
      radius: position.radius(),
      color: color ?? Theme.of(context).colorScheme.surfaceContainerLow,
      onTap: onTap,
      onLongPress: onLongPress,
      minHeight: minHeight,
      semanticLabel: item.spokenLabel,
      semanticButton: onTap != null,
      // One announcement from the row surface, which also owns the tap.
      child: ExcludeSemantics(child: item),
    );
  }
}

/// A 40dp circle in a container role holding an icon: the leading element of
/// settings rows. The library's M3E list avatar, holding an icon.
class TonalIcon extends StatelessWidget {
  const TonalIcon(this.icon, {this.tone, this.size = 40, super.key});

  final IconData icon;

  /// `(container, onContainer)`; defaults to the primary container pair.
  final (Color, Color)? tone;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (fill, ink) =
        tone ?? (scheme.primaryContainer, scheme.onPrimaryContainer);
    final base = M3ETheme.of(context);
    final list = base.listTheme;
    return ExcludeSemantics(
      child: M3ETheme(
        data: base.copyWith(
          listTheme: list.copyWith(
            item: list.item.copyWith(avatarSize: size, avatarColor: fill),
          ),
        ),
        child: M3EListAvatar(
          child: Icon(icon, size: size * 0.55, color: ink),
        ),
      ),
    );
  }
}
