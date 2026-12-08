/// One credential slot from the gateway's `keys.list` / `keys.get`
/// (openspec keys-settings D2, D3). Every wire field name is read here and
/// nowhere else, so a rename on the gateway is a one-line change.
///
/// A slot never carries a key value: only [last4] (Resolved Q3). Any other
/// field the gateway sends is ignored, so a value sent by mistake is never
/// held by the app.
library;

/// `kind`: a pasted key or an OAuth sign-in.
enum KeyKind { key, signIn }

/// `source`: where the gateway found the value.
enum KeySource { onePassword, dotenv, missing }

/// `status` (D3). [unknown] covers a value this app does not know yet.
enum KeyStatus { working, failing, missing, needsSignIn, setUntested, unknown }

/// `owner_kind`: decides the group a slot is listed in.
enum KeyOwnerKind { mcp, plugin, provider }

class KeySlot {
  const KeySlot({
    required this.id,
    required this.name,
    required this.owner,
    required this.ownerKind,
    required this.kind,
    required this.status,
    required this.source,
    this.last4,
    this.lastUsed,
    this.lastChecked,
    this.errorClass,
    this.addedAt,
    this.addedFrom,
    this.itemTitle,
    this.vault,
    this.toolCount,
  });

  final String id;

  /// `display_name`.
  final String name;

  /// The server or provider that uses the key.
  final String owner;
  final KeyOwnerKind ownerKind;
  final KeyKind kind;
  final KeyStatus status;
  final KeySource source;

  /// The last four characters, keys only.
  final String? last4;
  final DateTime? lastUsed;
  final DateTime? lastChecked;

  /// `last_error_class` (gateway name; `error_class` also read), e.g. `http_401`; never the message body.
  final String? errorClass;

  // Detail-only fields (`keys.get`), shown when present.
  final DateTime? addedAt;
  final String? addedFrom;
  final String? itemTitle;
  final String? vault;
  final int? toolCount;

  bool get needsAttention => status == KeyStatus.failing;

  /// The HTTP status in [errorClass] (`http_401` → `401`), if there is one.
  String? get errorCode => errorClass == null
      ? null
      : RegExp(r'\b([1-5]\d\d)\b|_([1-5]\d\d)$')
            .firstMatch(errorClass!)
            ?.groups([1, 2])
            .whereType<String>()
            .firstOrNull;

  static KeySlot? fromJson(Object? json) {
    if (json is! Map) return null;
    final id = _string(json['id']);
    if (id == null) return null;
    final last4 = _string(json['last4']);
    return KeySlot(
      id: id,
      name: _string(json['display_name']) ?? _string(json['name']) ?? id,
      owner: _string(json['owner']) ?? '',
      ownerKind: switch (json['owner_kind']) {
        'provider' => KeyOwnerKind.provider,
        'plugin' => KeyOwnerKind.plugin,
        _ => KeyOwnerKind.mcp,
      },
      kind: json['kind'] == 'sign_in' ? KeyKind.signIn : KeyKind.key,
      status: switch (json['status']) {
        'working' => KeyStatus.working,
        'failing' => KeyStatus.failing,
        'missing' => KeyStatus.missing,
        'needs_sign_in' => KeyStatus.needsSignIn,
        'set_untested' => KeyStatus.setUntested,
        _ => KeyStatus.unknown,
      },
      source: switch (json['source']) {
        '1password' => KeySource.onePassword,
        'dotenv' => KeySource.dotenv,
        _ => KeySource.missing,
      },
      // Never more than four characters, whatever arrives.
      last4: last4 == null || last4.length > 4 ? null : last4,
      lastUsed: _time(json['last_used']),
      lastChecked: _time(json['last_checked']),
      errorClass:
          _string(json['last_error_class']) ?? _string(json['error_class']),
      addedAt: _time(json['added_at']),
      addedFrom: _string(json['added_from']),
      itemTitle: _string(json['item_title']),
      vault: _string(json['vault']),
      toolCount: json['tool_count'] is int ? json['tool_count'] as int : null,
    );
  }

  /// `keys.list`: `{"slots": [...], "vault": "..."}`.
  static KeyList listFromJson(Map<String, dynamic> json) {
    final slots = json['slots'];
    return KeyList(
      slots: [
        if (slots is List)
          for (final raw in slots) ?KeySlot.fromJson(raw),
      ],
      vault: _string(json['vault']),
    );
  }

  /// `keys.get` / `keys.test`: the slot, bare or under `slot`.
  static KeySlot? singleFromJson(Map<String, dynamic> json) =>
      KeySlot.fromJson(json['slot'] is Map ? json['slot'] : json);

  static String? _string(Object? value) =>
      value is String && value.isNotEmpty ? value : null;

  /// ISO 8601 text or seconds since the epoch.
  static DateTime? _time(Object? value) {
    if (value is num) {
      return DateTime.fromMillisecondsSinceEpoch((value * 1000).round());
    }
    if (value is String) return DateTime.tryParse(value)?.toLocal();
    return null;
  }
}

/// `outcome` of a write (keys-write contract): the gateway tests after
/// `keys.set` / `keys.restore_previous` when it can; `keys.move_to_1password`
/// answers `moved` or `undone`.
enum KeyWriteOutcome { working, failing, setUntested, moved, undone, unknown }

/// The answer to a write: the updated slot and what happened. Never a value.
class KeyWriteResult {
  const KeyWriteResult({required this.outcome, this.slot, this.message});

  final KeyWriteOutcome outcome;
  final KeySlot? slot;

  /// `message` (move only): why a move was undone, in the gateway's words.
  final String? message;

  static KeyWriteResult fromJson(Map<String, dynamic> json) => KeyWriteResult(
    outcome: switch (json['outcome']) {
      'working' => KeyWriteOutcome.working,
      'failing' => KeyWriteOutcome.failing,
      'set_untested' => KeyWriteOutcome.setUntested,
      'moved' => KeyWriteOutcome.moved,
      'undone' => KeyWriteOutcome.undone,
      _ => KeyWriteOutcome.unknown,
    },
    slot: KeySlot.fromJson(json['slot']),
    message: KeySlot._string(json['message']),
  );
}

/// The answer to `keys.sign_in` (gateway task 2.4, not built yet; the
/// shape is a guess): the slot when it changed, and a page to open when
/// the sign-in needs this device's browser.
class KeySignIn {
  const KeySignIn({this.slot, this.url});

  final KeySlot? slot;
  final Uri? url;

  static KeySignIn fromJson(Map<String, dynamic> json) {
    final url = Uri.tryParse(KeySlot._string(json['url']) ?? '');
    return KeySignIn(
      slot: json['slot'] is Map ? KeySlot.fromJson(json['slot']) : null,
      url: url != null && (url.scheme == 'https' || url.scheme == 'http')
          ? url
          : null,
    );
  }
}

class KeyList {
  const KeyList({required this.slots, this.vault});

  final List<KeySlot> slots;

  /// The vault name for the page footer.
  final String? vault;
}
