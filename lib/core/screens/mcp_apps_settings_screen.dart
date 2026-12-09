import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../expressive/expressive.dart';
import '../l10n/l10n.dart';
import '../services/connection_manager.dart' show DashboardClient;
import '../surfaces/mcp_app/mcp_app_preference.dart';
import '../theme/hermes_theme.dart';
import '../widgets/settings_group.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

/// Where the Settings page reads the gateway's MCP server names.
abstract class McpServerNamesSource {
  Future<List<String>> serverNames();
}

/// [McpServerNamesSource] over the dashboard's `GET /api/mcp/servers`.
class DashboardMcpServerNamesSource implements McpServerNamesSource {
  DashboardMcpServerNamesSource(this._dashboard);

  final DashboardClient _dashboard;

  @override
  Future<List<String>> serverNames() async {
    final result = await _dashboard.apiGet('mcp/servers');
    final servers = result['servers'];
    return [
      if (servers is List)
        for (final server in servers)
          if (server is Map && server['name'] is String) server['name'],
    ];
  }
}

/// Settings → MCP Apps on this phone (openspec `mcp-apps-host`, task 3.2):
/// one switch per MCP server, all off by default. Turning one on first
/// states the open-channel risk in a dialog; turning it off takes effect at
/// once.
class McpAppsSettingsScreen extends StatefulWidget {
  const McpAppsSettingsScreen({required this.source, super.key});

  final McpServerNamesSource source;

  static Key switchKey(String server) => Key('mcp-app-opt-in-$server');
  static const confirmKey = Key('mcp-app-opt-in-confirm');
  static const riskKey = Key('mcp-app-opt-in-risk');

  @override
  State<McpAppsSettingsScreen> createState() => _McpAppsSettingsScreenState();
}

class _McpAppsSettingsScreenState extends State<McpAppsSettingsScreen> {
  McpAppOptInStore? _store;
  List<String>? _servers;
  bool _loading = true;
  bool _loadFailed = false;

  @override
  void initState() {
    super.initState();
    unawaited(_open());
    unawaited(_load());
  }

  Future<void> _open() async {
    final store = await McpAppOptInStore.open();
    store.read();
    if (mounted) setState(() => _store = store);
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadFailed = false;
    });
    try {
      final names = await widget.source.serverNames();
      if (!mounted) return;
      setState(() {
        _servers = names;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadFailed = true;
      });
    }
  }

  Future<void> _toggle(String server, bool on) async {
    final store = _store;
    if (store == null) return;
    if (on && !await _confirm(server)) return;
    await store.setEnabled(server, on);
  }

  /// The risk, stated before the opt-in takes effect. The confirm action is
  /// a text button, not a filled one: it lowers a safety default (design
  /// "Material Expressive conformance").
  Future<bool> _confirm(String server) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(HermesIcons.warning),
        title: Text(l10n.mcp_apps_confirm_title(server)),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l10n.mcp_apps_risk),
              const SizedBox(height: HermesSpacing.md),
              Text(l10n.mcp_apps_confirm_scope(server)),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            key: McpAppsSettingsScreen.confirmKey,
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.mcp_apps_confirm_action),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            icon: const Icon(HermesIcons.refresh),
            onPressed: _loading ? null : _load,
            tooltip: l10n.refresh,
          ),
        ],
      ),
      body: ValueListenableBuilder<Set<String>>(
        valueListenable: mcpAppServers,
        builder: (context, optedIn, _) {
          // Servers turned on stay listed, so they can be turned off even
          // when the gateway cannot be read.
          final names = {...?_servers, ...optedIn}.toList()..sort();
          return ListView(
            padding: const EdgeInsets.fromLTRB(
              HermesSpacing.lg,
              0,
              HermesSpacing.lg,
              HermesSpacing.xl,
            ),
            children: [
              LargeHeader(
                title: l10n.mcp_apps_setting_title,
                padding: const EdgeInsets.fromLTRB(4, 0, 4, HermesSpacing.md),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 0, 4, HermesSpacing.lg),
                child: Text(
                  l10n.mcp_apps_risk,
                  key: McpAppsSettingsScreen.riskKey,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              if (_loading && names.isEmpty)
                const Center(child: ExpressiveLoadingIndicator())
              else ...[
                if (_loadFailed)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      4,
                      0,
                      4,
                      HermesSpacing.md,
                    ),
                    child: Text(
                      l10n.mcp_apps_load_failed,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.error,
                      ),
                    ),
                  ),
                if (names.isEmpty && !_loadFailed)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text(
                      l10n.mcp_apps_no_servers,
                      style: theme.textTheme.bodyMedium,
                    ),
                  )
                else if (names.isNotEmpty)
                  SettingsGroup(
                    title: l10n.mcp_apps_servers,
                    children: [
                      for (final name in names)
                        SwitchListTile(
                          key: McpAppsSettingsScreen.switchKey(name),
                          secondary: const TonalIcon(HermesIcons.widgets),
                          title: Text(name),
                          value: optedIn.contains(name),
                          onChanged: _store == null
                              ? null
                              : (on) => unawaited(_toggle(name, on)),
                        ),
                    ],
                  ),
              ],
            ],
          );
        },
      ),
    );
  }
}

/// The Settings row that opens [McpAppsSettingsScreen], with how many
/// servers are on.
class McpAppsSettingTile extends StatefulWidget {
  const McpAppsSettingTile({required this.source, super.key});

  /// Made when the page opens, so a test can pass a fake.
  final McpServerNamesSource Function() source;

  static const tileKey = Key('settings-mcp-apps');

  @override
  State<McpAppsSettingTile> createState() => _McpAppsSettingTileState();
}

class _McpAppsSettingTileState extends State<McpAppsSettingTile> {
  @override
  void initState() {
    super.initState();
    unawaited(McpAppOptInStore.open().then((store) => store.read()));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ValueListenableBuilder<Set<String>>(
      valueListenable: mcpAppServers,
      builder: (context, servers, _) => ListTile(
        key: McpAppsSettingTile.tileKey,
        minTileHeight: 72,
        leading: const TonalIcon(HermesIcons.widgets),
        title: Text(l10n.mcp_apps_setting_title),
        subtitle: Text(
          servers.isEmpty
              ? l10n.mcp_apps_setting_off
              : l10n.mcp_apps_setting_on(servers.length),
        ),
        trailing: const Icon(HermesIcons.chevronRight),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => McpAppsSettingsScreen(source: widget.source()),
          ),
        ),
      ),
    );
  }
}
