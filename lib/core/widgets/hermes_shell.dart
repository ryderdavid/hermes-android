/// The Hermes Android navigation shell.
///
/// Replaces drawer-hidden navigation with the validated top-level structure
/// Home / Projects / Activity / More, so every capability is one tap away.
/// Adapts to a floating bar with a docked new-chat button on narrow windows
/// and an expressive rail on wide ones (openspec `expressive-navigation`).
/// See `docs/ANDROID_DAILY_DRIVER_ROADMAP.md`.
library;

import 'package:flutter/material.dart';

import 'package:hermes_android/core/l10n/l10n.dart';

import '../theme/hermes_icons.dart';
import '../theme/hermes_theme.dart';
import 'hermes_navigation.dart';
import 'nav_rail_preference.dart';

/// A top-level destination of the Hermes app.
enum HermesDestination {
  /// Attention-first dashboard: what needs you, what is running.
  home,

  /// Every conversation, with recent, unassigned, archived, and search views.
  chats,

  /// Server-owned Projects and their chats, files, assets, and activity.
  projects,

  /// Global operational timeline: running, blocked, completed, failed.
  activity,

  /// Everything else: files, assets, search, cron, skills, settings.
  more;

  String label(AppLocalizations l10n) {
    return switch (this) {
      HermesDestination.home => l10n.nav_home,
      HermesDestination.chats => l10n.chats,
      HermesDestination.projects => l10n.nav_projects,
      HermesDestination.activity => l10n.nav_activity,
      HermesDestination.more => l10n.nav_more,
    };
  }

  /// Unselected glyph: Phosphor regular (openspec `phosphor-icons` D5).
  IconData get icon {
    return switch (this) {
      HermesDestination.home => HermesIcons.home,
      HermesDestination.chats => HermesIcons.chatBubble,
      HermesDestination.projects => HermesIcons.folder,
      HermesDestination.activity => HermesIcons.bolt,
      HermesDestination.more => HermesIcons.moreHoriz,
    };
  }

  /// Selected glyph: the same shape in Phosphor fill, swapped in on the
  /// selected destination of the bar and the rail.
  IconData get selectedIcon {
    return switch (this) {
      HermesDestination.home => HermesIcons.homeFill,
      HermesDestination.chats => HermesIcons.chatBubbleFill,
      HermesDestination.projects => HermesIcons.folderFill,
      HermesDestination.activity => HermesIcons.boltFill,
      HermesDestination.more => HermesIcons.moreHorizFill,
    };
  }
}

/// Builds the pane for one destination.
typedef HermesPaneBuilder =
    Widget Function(BuildContext context, HermesDestination destination);

/// Exposes whether the pane it wraps is the visible destination.
///
/// Panes live in an [IndexedStack] and stay mounted when another tab is
/// selected, so widgets that poll (e.g. the session-list refresh) need this
/// to stop while hidden. Standalone hosts without a shell see `true`.
class HermesPaneVisibility extends InheritedWidget {
  const HermesPaneVisibility({
    required this.active,
    required super.child,
    super.key,
  });

  /// Whether this pane is the selected destination.
  final bool active;

  /// True when the calling pane is the selected destination.
  static bool of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<HermesPaneVisibility>()
          ?.active ??
      true;

  @override
  bool updateShouldNotify(HermesPaneVisibility oldWidget) =>
      oldWidget.active != active;
}

/// The adaptive navigation shell.
///
/// [badges] drives attention counts (for example pending approvals on
/// Activity); a zero or negative count renders nothing so the bar stays calm
/// when there is nothing to report.
class HermesShell extends StatefulWidget {
  /// Below this width the shell uses the floating bar; at or above it, the
  /// expressive rail.
  static const double railBreakpoint = 720;

  static const int maxBadgeCount = 99;

  /// Key of [destination]'s item in the bar or the rail.
  static Key destinationKey(HermesDestination destination) =>
      ValueKey('hermes-nav-${destination.name}');

  final HermesPaneBuilder builder;
  final HermesDestination initialDestination;
  final Map<HermesDestination, int> badges;
  final ValueChanged<HermesDestination>? onDestinationChanged;

  /// Starts a new chat. When set, the shell draws the new-chat button: docked
  /// beside the floating bar, or "New chat" at the top of the rail, on every
  /// destination (EN4). The shell owns it so it never covers navigation.
  final VoidCallback? onNewChat;

  /// Key of the new-chat button in either posture.
  final Key? newChatKey;

  const HermesShell({
    required this.builder,
    this.initialDestination = HermesDestination.home,
    this.badges = const {},
    this.onDestinationChanged,
    this.onNewChat,
    this.newChatKey,
    super.key,
  });

  @override
  State<HermesShell> createState() => _HermesShellState();
}

class _HermesShellState extends State<HermesShell> with WidgetsBindingObserver {
  late HermesDestination _current = widget.initialDestination;
  late final Set<HermesDestination> _visitedDestinations = {
    widget.initialDestination,
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // The host Scaffold strips the keyboard inset from this subtree, so the
  // shell watches the window itself to hide the bar while typing (EN8).
  @override
  void didChangeMetrics() {
    if (mounted) setState(() {});
  }

  void _select(HermesDestination destination) {
    // Re-tapping the active destination is a no-op rather than a rebuild or a
    // duplicate notification: callers use the callback for analytics/state.
    if (destination == _current) return;
    setState(() {
      _current = destination;
      _visitedDestinations.add(destination);
    });
    widget.onDestinationChanged?.call(destination);
  }

  String? _badge(HermesDestination destination) {
    final count = widget.badges[destination] ?? 0;
    if (count <= 0) return null;
    return count > HermesShell.maxBadgeCount
        ? '${HermesShell.maxBadgeCount}+'
        : '$count';
  }

  List<HermesNavItem> _items(BuildContext context) => [
    for (final destination in HermesDestination.values)
      HermesNavItem(
        key: HermesShell.destinationKey(destination),
        label: destination.label(context.l10n),
        icon: destination.icon,
        selectedIcon: destination.selectedIcon,
        badge: _badge(destination),
      ),
  ];

  void _selectIndex(int index) => _select(HermesDestination.values[index]);

  @override
  Widget build(BuildContext context) {
    final tokens = HermesTokens.of(context);
    final useRail =
        MediaQuery.sizeOf(context).width >= HermesShell.railBreakpoint;

    // Keep every visited destination mounted so local UI state (search text,
    // selected filters, scroll position) survives switching away and back.
    // Unvisited panes stay as inert placeholders: building all destinations
    // eagerly would start their network reads before the user opens them.
    final pane = IndexedStack(
      index: _current.index,
      children: [
        for (final destination in HermesDestination.values)
          if (_visitedDestinations.contains(destination))
            KeyedSubtree(
              key: ValueKey(destination),
              child: HermesPaneVisibility(
                active: destination == _current,
                child: widget.builder(context, destination),
              ),
            )
          else
            const SizedBox.shrink(),
      ],
    );

    if (useRail) {
      return Scaffold(
        backgroundColor: tokens.surface,
        body: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ValueListenableBuilder<bool>(
              valueListenable: navRailExpanded,
              builder: (context, expanded, _) => HermesExpressiveRail(
                items: _items(context),
                selectedIndex: _current.index,
                onSelected: _selectIndex,
                expanded: expanded,
                onToggle: () => NavRailPreferences.save(!expanded),
                toggleLabel: expanded
                    ? context.l10n.nav_collapse_navigation
                    : context.l10n.nav_expand_navigation,
                onNewChat: widget.onNewChat,
                newChatKey: widget.newChatKey,
                newChatLabel: context.l10n.new_chat_2,
              ),
            ),
            Expanded(child: pane),
          ],
        ),
      );
    }

    final keyboardOpen = View.of(context).viewInsets.bottom > 0;
    return Scaffold(
      backgroundColor: tokens.surface,
      // The dock floats over the content; panes see its height in
      // MediaQuery.padding and pad their lists by it (EN7).
      extendBody: true,
      body: pane,
      bottomNavigationBar: keyboardOpen
          ? null
          : HermesNavDock(
              items: _items(context),
              selectedIndex: _current.index,
              onSelected: _selectIndex,
              onNewChat: widget.onNewChat,
              newChatKey: widget.newChatKey,
              newChatTooltip: context.l10n.new_chat_2,
            ),
    );
  }
}
