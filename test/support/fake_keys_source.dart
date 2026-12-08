import 'package:hermes_android/core/models/key_slot.dart';
import 'package:hermes_android/core/services/keys_client.dart';

/// The clock the Keys fixture is written against.
final DateTime keysFixtureNow = DateTime(2026, 12, 8, 13, 10);

/// `keys.list` as the approved mock shows it (artboard 1), in the wire
/// shape of openspec keys-settings D2/D3.
Map<String, dynamic> keysListFixture() => {
  'vault': 'HomeAgentic',
  'slots': [
    {
      'id': 'MCP_FASTMAIL_API_KEY',
      'display_name': 'Fastmail',
      'owner': 'Fastmail',
      'owner_kind': 'mcp',
      'kind': 'key',
      'status': 'working',
      'source': '1password',
      'last4': '4f2a',
      'last_used': DateTime(2026, 12, 8, 13, 8).toIso8601String(),
      'last_checked': DateTime(2026, 12, 8, 13, 4).toIso8601String(),
    },
    {
      'id': 'obsidian',
      'display_name': 'Obsidian',
      'owner': 'Obsidian',
      'owner_kind': 'mcp',
      'kind': 'sign_in',
      'status': 'working',
      'source': 'missing',
    },
    {
      'id': 'linear',
      'display_name': 'Linear',
      'owner': 'Linear',
      'owner_kind': 'mcp',
      'kind': 'sign_in',
      'status': 'needs_sign_in',
      'source': 'missing',
    },
    {
      'id': 'YNAB_API_KEY',
      'display_name': 'YNAB',
      'owner': 'YNAB',
      'owner_kind': 'mcp',
      'kind': 'key',
      'status': 'failing',
      'source': '1password',
      'last4': '9c1d',
      'error_class': 'http_401',
      'last_checked': DateTime(2026, 12, 8, 13, 1).toIso8601String(),
    },
    {
      'id': 'GEMINI_API_KEY',
      'display_name': 'Gemini',
      'owner': 'Gemini',
      'owner_kind': 'provider',
      'kind': 'key',
      'status': 'set_untested',
      'source': '1password',
      'last4': 'b7e0',
    },
    {
      'id': 'ELEVENLABS_API_KEY',
      'display_name': 'ElevenLabs',
      'owner': 'ElevenLabs',
      'owner_kind': 'provider',
      'kind': 'key',
      'status': 'missing',
      'source': 'missing',
    },
  ],
};

/// `keys.get` for Fastmail (artboard 2): the list fields plus the detail
/// lines.
Map<String, dynamic> keysGetFixture(String id) {
  final slot = Map<String, dynamic>.from(
    (keysListFixture()['slots'] as List).cast<Map>().firstWhere(
      (s) => s['id'] == id,
    ),
  );
  if (id == 'MCP_FASTMAIL_API_KEY') {
    slot.addAll({
      'tool_count': 33,
      'added_at': DateTime(2026, 12, 8, 9, 30).toIso8601String(),
      'added_from': 'Fold8',
      'item_title': 'Fastmail MCP',
      'vault': 'HomeAgentic',
    });
  }
  return {'slot': slot};
}

/// A [KeysSource] answering from the fixture, recording what was asked.
class FakeKeysSource implements KeysSource {
  FakeKeysSource({this.listJson, this.unsupported = false});

  final Map<String, dynamic>? listJson;
  final bool unsupported;
  final List<String> tested = [];
  final List<String> removed = [];

  @override
  Future<KeyList> list() async {
    if (unsupported) throw const KeysUnsupported('keys.list');
    return KeySlot.listFromJson(listJson ?? keysListFixture());
  }

  @override
  Future<KeySlot> get(String id) async =>
      KeySlot.singleFromJson(keysGetFixture(id))!;

  @override
  Future<KeySlot> test(String id) async {
    tested.add(id);
    final json = keysGetFixture(id);
    (json['slot'] as Map)
      ..['status'] = 'working'
      ..['last_checked'] = keysFixtureNow.toIso8601String();
    return KeySlot.singleFromJson(json)!;
  }

  @override
  Future<void> remove(String id) async => removed.add(id);
}
