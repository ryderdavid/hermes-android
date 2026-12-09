import 'dart:async';

import 'package:hermes_android/core/models/key_slot.dart';
import 'package:hermes_android/core/services/key_confirmation.dart';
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

/// A key still read from `.env` (D8), outside the list fixture so the list
/// golden keeps the mock's rows.
Map<String, dynamic> keysDotenvSlotJson() => {
  'id': 'OPENWEATHER_API_KEY',
  'display_name': 'OpenWeather',
  'owner': 'OpenWeather',
  'owner_kind': 'mcp',
  'kind': 'key',
  'status': 'working',
  'source': 'dotenv',
  'last4': '77aa',
};

/// `keys.get` for Fastmail (artboard 2): the list fields plus the detail
/// lines.
Map<String, dynamic> keysGetFixture(String id) {
  final slot = Map<String, dynamic>.from(
    [
      ...(keysListFixture()['slots'] as List).cast<Map>(),
      keysDotenvSlotJson(),
    ].firstWhere((s) => s['id'] == id),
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
  FakeKeysSource({
    this.listJson,
    this.unsupported = false,
    this.setOutcome = 'working',
    this.setError,
    this.restoreError,
    this.moveOutcome = 'moved',
    this.moveError,
    this.signInJson,
    this.signInUnsupported = false,
  });

  final Map<String, dynamic>? listJson;
  final bool unsupported;
  final List<String> tested = [];
  final List<String> removed = [];

  /// `outcome` keys.set answers, and the error it throws instead.
  final String setOutcome;
  final Object? setError;
  final Object? restoreError;

  /// `outcome` keys.move_to_1password answers.
  final String moveOutcome;

  /// The error keys.move_to_1password throws instead, when set.
  final Object? moveError;
  final Map<String, dynamic>? signInJson;
  final bool signInUnsupported;

  /// Every nonce handed out, and every write as `method id nonce`.
  final List<String> nonces = [];
  final List<String> writes = [];

  /// Values keys.set received (tests only: proves one request carried it).
  final List<String> setValues = [];

  /// When set, keys.set waits for it (holds the saving state).
  Completer<void>? setGate;
  final List<String> signedIn = [];

  Map<String, dynamic> _slotJson(String id, Map<String, dynamic> changes) =>
      Map<String, dynamic>.from(keysGetFixture(id)['slot'] as Map)
        ..addAll(changes);

  @override
  Future<String> challenge(String id) async {
    final nonce = 'nonce-${nonces.length + 1}';
    nonces.add(nonce);
    return nonce;
  }

  @override
  Future<KeyWriteResult> set(String id, String value, String nonce) async {
    writes.add('keys.set $id $nonce');
    setValues.add(value);
    await setGate?.future;
    if (setError != null) throw setError!;
    return KeyWriteResult.fromJson({
      'outcome': setOutcome,
      'slot': _slotJson(id, {
        'last4': value.substring(value.length - 4),
        'status': setOutcome,
        'source': '1password',
      }),
    });
  }

  @override
  Future<KeyWriteResult> restorePrevious(String id, String nonce) async {
    writes.add('keys.restore_previous $id $nonce');
    if (restoreError != null) throw restoreError!;
    return KeyWriteResult.fromJson({
      'outcome': 'working',
      'slot': _slotJson(id, {}),
    });
  }

  @override
  Future<KeyWriteResult> moveTo1Password(String id, String nonce) async {
    writes.add('keys.move_to_1password $id $nonce');
    if (moveError != null) throw moveError!;
    return KeyWriteResult.fromJson({
      'outcome': moveOutcome,
      'message': moveOutcome == 'undone' ? 'YNAB answered 401.' : '',
      'slot': _slotJson(id, {
        'source': moveOutcome == 'moved' ? '1password' : 'dotenv',
      }),
    });
  }

  @override
  Future<KeySignIn> signIn(String id) async {
    signedIn.add(id);
    if (signInUnsupported) throw const KeysUnsupported('keys.sign_in');
    return KeySignIn.fromJson(signInJson ?? const {});
  }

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

/// A [KeyConfirmer] that answers [result] and counts the prompts.
class FakeKeyConfirmer implements KeyConfirmer {
  FakeKeyConfirmer([this.result = KeyConfirmation.confirmed]);

  KeyConfirmation result;
  int prompts = 0;

  /// When set, the prompt waits for it (holds the confirm step).
  Completer<void>? gate;

  @override
  Future<KeyConfirmation> confirm({required String reason}) async {
    prompts++;
    await gate?.future;
    return result;
  }
}
