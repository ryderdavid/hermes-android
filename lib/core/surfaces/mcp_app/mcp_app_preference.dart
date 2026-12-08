import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// "MCP Apps on this phone": the MCP servers whose app views the owner let
/// this phone run (openspec `mcp-apps-host`, design M3, task 3.2). Off for
/// every server by default.
///
/// An MCP App is third-party code, and this WebView cannot block WebRTC from
/// a fresh blank frame or `preconnect` (genUI D15), so each server is turned
/// on alone, after the risk is stated, and can be turned off again. The set
/// is read when a socket opens: the advertisement changes from the next
/// connection, while a revoked server's views stop at once (the card then
/// shows the text result only).
class McpAppOptInStore {
  McpAppOptInStore(this._preferences);

  static const preferenceKey = 'mcp_app_servers';

  final SharedPreferences _preferences;

  static Future<McpAppOptInStore> open() async =>
      McpAppOptInStore(await SharedPreferences.getInstance());

  /// Reads the stored servers and broadcasts them on [mcpAppServers].
  Set<String> read() {
    final servers = <String>{
      for (final name in _preferences.getStringList(preferenceKey) ?? const [])
        if (name.trim().isNotEmpty) name.trim(),
    };
    mcpAppServers.value = Set.unmodifiable(servers);
    return servers;
  }

  /// Turns MCP Apps on or off for [server] only.
  Future<void> setEnabled(String server, bool enabled) async {
    final name = server.trim();
    if (name.isEmpty) return;
    final next = {...mcpAppServers.value};
    if (enabled) {
      next.add(name);
    } else {
      next.remove(name);
    }
    await _preferences.setStringList(preferenceKey, next.toList()..sort());
    mcpAppServers.value = Set.unmodifiable(next);
  }
}

/// The live opt-in set. Sockets read it when they connect; the Settings
/// page, cards and open views listen to it.
final ValueNotifier<Set<String>> mcpAppServers = ValueNotifier(const {});

/// Whether this phone may run [server]'s app views now.
bool mcpAppOptedIn(String server) => mcpAppServers.value.contains(server);
