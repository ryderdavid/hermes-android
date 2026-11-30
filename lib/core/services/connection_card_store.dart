import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/connection_card_record.dart';

/// Keeps a chat's connection cards (hmy-7ps) so a reopened or reloaded
/// chat draws each request in its place with its outcome.
///
/// Records hold display facts only (see [ConnectionCardRecord]); nothing
/// here can revive a control: a restored card answers nothing until a live
/// gateway frame for the same operation arrives in that chat. Keys encode
/// the connection and chat like `CoordinatorModeStore`, so gateway URLs do
/// not leak into preference keys.
class ConnectionCardStore {
  static const keyPrefix = 'connection_cards.v1.';

  /// Cards kept per chat; the oldest are dropped first.
  static const maxPerChat = 24;

  ConnectionCardStore(this._preferences);

  final SharedPreferences _preferences;

  static Future<ConnectionCardStore> open() async =>
      ConnectionCardStore(await SharedPreferences.getInstance());

  List<ConnectionCardRecord> read({
    required String connectionIdentity,
    required String sessionId,
  }) {
    final raw = _preferences.getString(_key(connectionIdentity, sessionId));
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return [
        for (final entry in decoded) ?ConnectionCardRecord.fromJson(entry),
      ];
    } on FormatException {
      return const [];
    }
  }

  Future<void> save({
    required String connectionIdentity,
    required String sessionId,
    required Iterable<ConnectionCardRecord> records,
  }) async {
    final sorted = records.toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    final kept = sorted.length > maxPerChat
        ? sorted.sublist(sorted.length - maxPerChat)
        : sorted;
    await _preferences.setString(
      _key(connectionIdentity, sessionId),
      jsonEncode([for (final record in kept) record.toJson()]),
    );
  }

  static String _key(String connectionIdentity, String sessionId) {
    final namespace = base64Url
        .encode(utf8.encode('$connectionIdentity\u0000$sessionId'))
        .replaceAll('=', '');
    return '$keyPrefix$namespace';
  }
}
