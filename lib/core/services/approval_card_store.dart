import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/approval_card_record.dart';

/// Keeps a chat's approval cards on this device (hmy-ksqj.1, design D5) so a
/// reopened chat redraws each request in its place with its outcome.
///
/// Records hold display facts only and never the command text (see
/// [ApprovalCardRecord]). Nothing here can revive a control: a restored card
/// answers nothing until a live `approval.request` with the same id arrives
/// in that chat. The key scheme matches `ConnectionCardStore` (connection
/// identity and chat, base64url-encoded so gateway URLs never appear in
/// preference keys). Records are not synced; another device shows none.
class ApprovalCardStore {
  static const keyPrefix = 'approval_cards.v1.';

  /// Cards kept per chat; the oldest are dropped first.
  static const maxPerChat = 24;

  ApprovalCardStore(this._preferences);

  final SharedPreferences _preferences;

  static Future<ApprovalCardStore> open() async =>
      ApprovalCardStore(await SharedPreferences.getInstance());

  List<ApprovalCardRecord> read({
    required String connectionIdentity,
    required String sessionId,
  }) {
    final raw = _preferences.getString(
      storageKey(connectionIdentity, sessionId),
    );
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return [for (final entry in decoded) ?ApprovalCardRecord.fromJson(entry)];
    } on FormatException {
      return const [];
    }
  }

  Future<void> save({
    required String connectionIdentity,
    required String sessionId,
    required Iterable<ApprovalCardRecord> records,
  }) async {
    final sorted = records.toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    final kept = sorted.length > maxPerChat
        ? sorted.sublist(sorted.length - maxPerChat)
        : sorted;
    await _preferences.setString(
      storageKey(connectionIdentity, sessionId),
      jsonEncode([for (final record in kept) record.toJson()]),
    );
  }

  static String storageKey(String connectionIdentity, String sessionId) {
    final namespace = base64Url
        .encode(utf8.encode('$connectionIdentity\u0000$sessionId'))
        .replaceAll('=', '');
    return '$keyPrefix$namespace';
  }
}
