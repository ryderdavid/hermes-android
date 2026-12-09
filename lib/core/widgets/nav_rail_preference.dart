import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Whether the expressive rail on wide windows is expanded (openspec
/// `expressive-navigation` EN6). Starts expanded; the choice is kept per
/// device.
class NavRailPreferences {
  NavRailPreferences(this._preferences);

  static const expandedKey = 'nav_rail_expanded';

  final SharedPreferences _preferences;

  /// Reads the stored choice and broadcasts it on [navRailExpanded].
  bool read() {
    final expanded = _preferences.getBool(expandedKey) ?? true;
    navRailExpanded.value = expanded;
    return expanded;
  }

  Future<void> setExpanded(bool expanded) async {
    navRailExpanded.value = expanded;
    await _preferences.setBool(expandedKey, expanded);
  }

  /// Applies [expanded] at once and stores it when preferences are
  /// available. A store failure keeps the choice for this run.
  static Future<void> save(bool expanded) async {
    navRailExpanded.value = expanded;
    try {
      await NavRailPreferences(
        await SharedPreferences.getInstance(),
      ).setExpanded(expanded);
    } on Object catch (error) {
      debugPrint('nav rail preference not saved: $error');
    }
  }
}

/// The live rail choice. The shell listens to it.
final ValueNotifier<bool> navRailExpanded = ValueNotifier(true);
