import 'package:flutter/material.dart';

import '../expressive/shapes.dart';
import '../l10n/l10n.dart';
import '../models/connection.dart';
import '../theme/hermes_icons.dart';

/// Identifies the server avatar in a [HermesPageHeader].
const Key kHermesServerAvatarKey = Key('hermes-server-avatar');

/// The one header every main tab draws (OpenSpec app-shell-polish, "Shared
/// main-tab header"): the tab title left-aligned in the emphasized headline
/// style, the tab's own actions, then the server avatar. No back arrow: the
/// main tabs are the top of the app.
class HermesPageHeader extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      bottom: false,
      child: SizedBox(
        height: 64,
        child: Padding(
          padding: const EdgeInsetsDirectional.only(start: 20, end: 8),
          child: Row(
            children: [
              Expanded(
                child: Semantics(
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
              ),
              ...actions,
              ?avatar,
            ],
          ),
        ),
      ),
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
    final scheme = Theme.of(context).colorScheme;
    return MenuAnchor(
      alignmentOffset: const Offset(-160, 4),
      menuChildren: [
        for (final server in servers)
          MenuItemButton(
            leadingIcon: ShapeMark(
              style: MarkStyle.forKey(server.id),
              label: server.label,
              size: 28,
            ),
            trailingIcon: server.id == connection.id
                ? Icon(HermesIcons.check, color: scheme.primary)
                : null,
            onPressed: server.id == connection.id
                ? null
                : () => onSwitch(server),
            child: Text(server.label),
          ),
        MenuItemButton(
          leadingIcon: const Icon(HermesIcons.dns),
          onPressed: onAllServers,
          child: Text(l10n.all_servers),
        ),
        const Divider(height: 1),
        MenuItemButton(
          leadingIcon: const Icon(HermesIcons.settings),
          onPressed: onSettings,
          child: Text(l10n.settings),
        ),
      ],
      builder: (context, controller, _) => IconButton(
        key: kHermesServerAvatarKey,
        tooltip: l10n.server_menu(connection.label),
        onPressed: () =>
            controller.isOpen ? controller.close() : controller.open(),
        icon: ShapeMark(
          style: MarkStyle.forKey(connection.id),
          label: connection.label,
          size: 36,
        ),
      ),
    );
  }
}
