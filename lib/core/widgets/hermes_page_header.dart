import 'package:material_ui/material_ui.dart';

import '../expressive/menu.dart';
import '../expressive/shapes.dart';
import '../l10n/l10n.dart';
import '../models/connection.dart';
import '../theme/hermes_icons.dart';

/// Identifies the server avatar in a [HermesPageHeader].
const Key kHermesServerAvatarKey = Key('hermes-server-avatar');

/// Key on the server menu's surface while it is open.
const Key kHermesServerMenuKey = Key('hermes-server-menu');

/// The one header every main tab draws (OpenSpec app-shell-polish, "Shared
/// main-tab header"): the tab title left-aligned in the emphasized headline
/// style, the tab's own actions, then the server avatar. No back arrow: the
/// main tabs are the top of the app.
///
/// An [AppBar] with M3 scroll-under: the page colour at rest,
/// surfaceContainer once content scrolls beneath it, no divider. Use it as a
/// [Scaffold.appBar] so it hears the page's scrolling.
///
/// Scoped to this header rather than the app bar theme: other screens (the
/// canvas, for one) host scrolling panels that are not under their bar.
class HermesPageHeader extends StatelessWidget implements PreferredSizeWidget {
  static const double height = 64;

  final String title;
  final List<Widget> actions;

  /// Usually a [HermesServerAvatar]. Null draws none (tests, previews).
  final Widget? avatar;

  const HermesPageHeader({
    required this.title,
    this.actions = const [],
    this.avatar,
    super.key,
  });

  @override
  Size get preferredSize => const Size.fromHeight(height);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return AppBar(
      automaticallyImplyLeading: false,
      backgroundColor: WidgetStateColor.resolveWith(
        (states) => states.contains(WidgetState.scrolledUnder)
            ? scheme.surfaceContainer
            : theme.scaffoldBackgroundColor,
      ),
      toolbarHeight: height,
      titleSpacing: 20,
      title: Semantics(
        header: true,
        child: Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w600,
            color: theme.colorScheme.onSurface,
          ),
        ),
      ),
      actions: [...actions, ?avatar, const SizedBox(width: 8)],
    );
  }
}

/// The server avatar: the connection's shape mark. Tapping it opens a menu of
/// the saved servers (the current one checked) and Settings.
class HermesServerAvatar extends StatelessWidget {
  final SavedConnection connection;
  final List<SavedConnection> servers;
  final ValueChanged<SavedConnection> onSwitch;
  final VoidCallback onAllServers;
  final VoidCallback onSettings;

  const HermesServerAvatar({
    required this.connection,
    required this.servers,
    required this.onSwitch,
    required this.onAllServers,
    required this.onSettings,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // The app's Expressive menu (material_3_expressive's menu): the servers,
    // then Settings, on two surfaces that spring open from the avatar; the
    // current server a filled pill, not a greyed row or a check.
    return ExpressiveMenuAnchor<Object>(
      menuKey: kHermesServerMenuKey,
      selectedValue: connection.id,
      onSelected: (value) {
        if (value == _allServers) return onAllServers();
        if (value == _settings) return onSettings();
        // Picking the current server just closes the menu.
        if (value == connection.id) return;
        for (final server in servers) {
          if (server.id == value) return onSwitch(server);
        }
      },
      entries: (context) => [
        M3EMenuGroup(
          children: [
            for (final server in servers)
              M3EMenuSelectable(
                label: server.label,
                value: server.id,
                leading: ShapeMark(
                  key: ValueKey('server-menu-${server.id}'),
                  style: MarkStyle.forKey(server.id),
                  label: server.label,
                  size: 24,
                ),
              ),
            M3EMenuEntry(
              label: l10n.all_servers,
              value: _allServers,
              leading: const Icon(HermesIcons.dns),
            ),
          ],
        ),
        M3EMenuGroup(
          children: [
            M3EMenuEntry(
              label: l10n.settings,
              value: _settings,
              leading: const Icon(HermesIcons.settings),
            ),
          ],
        ),
      ],
      builder: (context, open, _) => IconButton(
        key: kHermesServerAvatarKey,
        tooltip: l10n.server_menu(connection.label),
        onPressed: open,
        icon: ShapeMark(
          style: MarkStyle.forKey(connection.id),
          label: connection.label,
          size: 36,
        ),
      ),
    );
  }

  // Menu values for the two fixed entries; servers are chosen by id.
  static const _allServers = #allServers;
  static const _settings = #settings;
}
