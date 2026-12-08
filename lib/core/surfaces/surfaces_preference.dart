import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'mcp_app/mcp_app_preference.dart';
import 'surface_local_state_store.dart';
import 'surface_wire.dart';

/// "Let Hermes show interactive cards": whether the app tells the gateway it
/// can draw UI surfaces. Off by default.
///
/// The value is read when a socket is opened, so a change takes effect on the
/// next connection. While it is off the app advertises nothing and every
/// surface code path stays idle.
class SurfacesPreferenceStore {
  SurfacesPreferenceStore(this._preferences);

  static const preferenceKey = 'ui_surfaces_enabled';

  final SharedPreferences _preferences;

  static Future<SurfacesPreferenceStore> open() async =>
      SurfacesPreferenceStore(await SharedPreferences.getInstance());

  /// Reads the stored value and broadcasts it on [surfacesEnabled].
  bool read() {
    final enabled = _preferences.getBool(preferenceKey) ?? false;
    surfacesEnabled.value = enabled;
    return enabled;
  }

  Future<void> save(bool enabled) async {
    await _preferences.setBool(preferenceKey, enabled);
    surfacesEnabled.value = enabled;
    // Turned off: what was typed into cards and forms is not kept.
    if (!enabled) await SurfaceLocalStateStore.clearAll(_preferences);
  }
}

/// The live setting. Sockets read it when they connect; the Settings switch
/// and an open chat listen to it.
final ValueNotifier<bool> surfacesEnabled = ValueNotifier(false);

/// The `surfaces` value for `client.capabilities` while the setting is on,
/// otherwise `null`: the app then sends exactly the frames it sent before
/// surfaces existed. MCP App servers the owner opted in are listed as the
/// `mcp_app` renderer's `servers`.
Map<String, dynamic>? currentSurfaceCapabilities() => surfacesEnabled.value
    ? SurfaceClientCapabilities.advertisement(
        mcpAppServers: mcpAppServers.value,
      )
    : null;

/// The developer setting "Surface inspector": a long-press on a card opens
/// its id, revision, validation state and payload. Off by default.
class SurfaceInspectorPreferenceStore {
  SurfaceInspectorPreferenceStore(this._preferences);

  static const preferenceKey = 'ui_surface_inspector_enabled';

  final SharedPreferences _preferences;

  static Future<SurfaceInspectorPreferenceStore> open() async =>
      SurfaceInspectorPreferenceStore(await SharedPreferences.getInstance());

  /// Reads the stored value and broadcasts it on [surfaceInspectorEnabled].
  bool read() {
    final enabled = _preferences.getBool(preferenceKey) ?? false;
    surfaceInspectorEnabled.value = enabled;
    return enabled;
  }

  Future<void> save(bool enabled) async {
    await _preferences.setBool(preferenceKey, enabled);
    surfaceInspectorEnabled.value = enabled;
  }
}

/// The live developer setting. Cards listen to it.
final ValueNotifier<bool> surfaceInspectorEnabled = ValueNotifier(false);
