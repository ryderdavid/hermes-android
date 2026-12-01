import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../utils/posted_attachments.dart';

/// Remembers this device's own attachment turns (hmy-nl9e) so a refreshed
/// or reopened chat shows the typed caption and the sent thumbnails instead
/// of the gateway's expanded `@file:` / Attached Context text.
///
/// Records hold the exact wire prompt and the `file.attach` receipt paths
/// only; no image bytes. Keyed per connection (the wire prompt already
/// contains gateway-minted, unique attachment refs, so it also survives a
/// local draft binding to a server session id). Keys encode the connection
/// like `ConnectionCardStore`, so gateway URLs do not leak into key names.
class PostedAttachmentStore {
  static const keyPrefix = 'posted_attachments.v1.';

  /// Records kept per connection; the oldest are dropped first.
  static const maxPerConnection = 200;

  PostedAttachmentStore(this._preferences);

  final SharedPreferences _preferences;

  static Future<PostedAttachmentStore> open() async =>
      PostedAttachmentStore(await SharedPreferences.getInstance());

  List<PostedAttachmentRecord> read({required String connectionIdentity}) {
    final raw = _preferences.getString(_key(connectionIdentity));
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return [
        for (final entry in decoded) ?PostedAttachmentRecord.fromJson(entry),
      ];
    } on FormatException {
      return const [];
    }
  }

  Future<void> add({
    required String connectionIdentity,
    required PostedAttachmentRecord record,
  }) async {
    final records = [...read(connectionIdentity: connectionIdentity), record]
      ..sort((a, b) => a.createdAtMs.compareTo(b.createdAtMs));
    final kept = records.length > maxPerConnection
        ? records.sublist(records.length - maxPerConnection)
        : records;
    await _preferences.setString(
      _key(connectionIdentity),
      jsonEncode([for (final entry in kept) entry.toJson()]),
    );
  }

  static String _key(String connectionIdentity) {
    final namespace = base64Url
        .encode(utf8.encode(connectionIdentity))
        .replaceAll('=', '');
    return '$keyPrefix$namespace';
  }
}
