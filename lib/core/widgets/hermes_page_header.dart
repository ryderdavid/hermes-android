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
    // The app's Expressive menu (as in the thread picker and Copy pill):
    // servers, then Settings, on one surface that unfolds from the avatar;
    // the current server a filled pill, not a greyed row.
    return Builder(
      builder: (trigger) => IconButton(
        key: kHermesServerAvatarKey,
        tooltip: l10n.server_menu(connection.label),
        onPressed: () => showExpressiveMenu(
          trigger,
          menuKey: kHermesServerMenuKey,
          sections: (context, close) => [
            [
              for (final server in servers)
                MenuItemButton(
                  key: ValueKey('server-menu-${server.id}'),
                  style: ExpressiveMenu.itemStyle(
                    context,
                    selected: server.id == connection.id,
                  ),
                  leadingIcon: ShapeMark(
                    style: MarkStyle.forKey(server.id),
                    label: server.label,
                    size: 24,
                  ),
                  onPressed: () {
                    close();
                    // Picking the current server just closes the menu.
                    if (server.id != connection.id) onSwitch(server);
                  },
                  child: Text(server.label),
                ),
              MenuItemButton(
                style: ExpressiveMenu.itemStyle(context),
                leadingIcon: const Icon(HermesIcons.dns),
                onPressed: () {
                  close();
                  onAllServers();
                },
                child: Text(l10n.all_servers),
              ),
            ],
            [
              MenuItemButton(
                style: ExpressiveMenu.itemStyle(context),
                leadingIcon: const Icon(HermesIcons.settings),
                onPressed: () {
                  close();
                  onSettings();
                },
                child: Text(l10n.settings),
              ),
            ],
          ],
        ),
        icon: ShapeMark(
          style: MarkStyle.forKey(connection.id),
          label: connection.label,
          size: 36,
        ),
      ),
    );
  }
}
