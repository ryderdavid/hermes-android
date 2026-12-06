import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/gateway_insight.dart';

/// Keeps a chat's Hermes review and background notices (hmy-ksqj.7) so a
/// reopened chat, after the app restarted too, draws each one once in the
/// slot it arrived in. The gateway sends these frames live only; its
/// transcript never stores them.
///
/// Records hold the gateway's text, the anchor and the arrival time only
/// (see [GatewayNotice.toJson]). Keys encode the connection and chat like
/// `ConnectionCardStore`, so gateway URLs do not leak into preference keys.
class GatewayNoticeStore {
  static const keyPrefix = 'gateway_notices.v1.';

  /// Notices kept per chat; the oldest are dropped first.
  static const maxPerChat = 20;

  GatewayNoticeStore(this._preferences);

  final SharedPreferences _preferences;

  static Future<GatewayNoticeStore> open() async =>
      GatewayNoticeStore(await SharedPreferences.getInstance());

  List<GatewayNotice> read({
    required String connectionIdentity,
    required String sessionId,
  }) {
    final raw = _preferences.getString(_key(connectionIdentity, sessionId));
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return [for (final entry in decoded) ?GatewayNotice.fromJson(entry)];
    } on FormatException {
      return const [];
    }
  }

  /// Saves [notices] in arrival order, keeping the newest [maxPerChat].
  Future<void> save({
    required String connectionIdentity,
    required String sessionId,
    required List<GatewayNotice> notices,
  }) async {
    final kept = notices.length > maxPerChat
        ? notices.sublist(notices.length - maxPerChat)
        : notices;
    await _preferences.setString(
      _key(connectionIdentity, sessionId),
      jsonEncode([for (final notice in kept) notice.toJson()]),
    );
  }

  static String _key(String connectionIdentity, String sessionId) {
    final namespace = base64Url
        .encode(utf8.encode('$connectionIdentity\u0000$sessionId'))
        .replaceAll('=', '');
    return '$keyPrefix$namespace';
  }
}
