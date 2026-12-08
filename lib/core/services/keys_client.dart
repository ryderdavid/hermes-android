import '../models/key_slot.dart';
import 'projects_gateway_client.dart' show GatewayRpcCall;
import 'ws_client.dart';

/// The connected Hermes predates `keys.*` (`-32601`): the Keys page says so
/// instead of showing an error.
class KeysUnsupported implements Exception {
  const KeysUnsupported(this.method);
  final String method;

  @override
  String toString() => 'KeysUnsupported($method)';
}

/// A `keys.*` call the gateway refused or failed.
class KeysError implements Exception {
  const KeysError(this.method, this.code, this.message, {this.reason});
  final String method;
  final int? code;
  final String message;

  /// `data.reason` of a refusal (keys-write contract), e.g.
  /// `nonce_expired`, `write_failed`, `not_hermes_item`, `nothing_to_restore`.
  final String? reason;

  @override
  String toString() => 'KeysError($method, $code): $message';
}

/// What the Keys pages read and do (openspec keys-settings). No method
/// sends or returns a key value; slots carry `last4` only.
abstract class KeysSource {
  Future<KeyList> list();
  Future<KeySlot> get(String id);

  /// Runs the owner's cheapest real call and returns the updated slot.
  Future<KeySlot> test(String id);

  /// Unmaps the slot; the 1Password item is kept (Resolved Q2).
  Future<void> remove(String id);

  /// A one-use, 60-second nonce for the next write (D6). Ask only after a
  /// strong biometric succeeded: the nonce is the proof the gateway checks.
  Future<String> challenge(String id);

  /// Adds or replaces the key. [value] is sent in this one request and
  /// nowhere else; callers drop it as soon as this returns.
  Future<KeyWriteResult> set(String id, String value, String nonce);

  /// Puts back the value a `keys.set` replaced, within 10 minutes of it.
  Future<KeyWriteResult> restorePrevious(String id, String nonce);

  /// Moves a `.env` key into 1Password (D8): `moved`, or `undone` when the
  /// owner failed its check and the `.env` line was kept.
  Future<KeyWriteResult> moveTo1Password(String id, String nonce);

  /// Starts the owner's OAuth sign-in (`keys.sign_in`).
  Future<KeySignIn> signIn(String id);
}

/// [KeysSource] over the gateway's JSON-RPC socket.
class GatewayKeysClient implements KeysSource {
  GatewayKeysClient(this._call);

  static const _unknownMethod = -32601;
  final GatewayRpcCall _call;

  @override
  Future<KeyList> list() async =>
      KeySlot.listFromJson(await _request('keys.list', const {}));

  @override
  Future<KeySlot> get(String id) => _slot('keys.get', id);

  @override
  Future<KeySlot> test(String id) => _slot('keys.test', id);

  @override
  Future<void> remove(String id) => _request('keys.remove', {'id': id});

  @override
  Future<String> challenge(String id) async {
    final nonce = (await _request('keys.challenge', {'id': id}))['nonce'];
    if (nonce is! String || nonce.isEmpty) {
      throw const FormatException('keys.challenge: no nonce');
    }
    return nonce;
  }

  @override
  Future<KeyWriteResult> set(String id, String value, String nonce) async =>
      KeyWriteResult.fromJson(
        await _request('keys.set', {'id': id, 'value': value, 'nonce': nonce}),
      );

  @override
  Future<KeyWriteResult> restorePrevious(String id, String nonce) async =>
      KeyWriteResult.fromJson(
        await _request('keys.restore_previous', {'id': id, 'nonce': nonce}),
      );

  @override
  Future<KeyWriteResult> moveTo1Password(String id, String nonce) async =>
      KeyWriteResult.fromJson(
        await _request('keys.move_to_1password', {'id': id, 'nonce': nonce}),
      );

  @override
  Future<KeySignIn> signIn(String id) async =>
      KeySignIn.fromJson(await _request('keys.sign_in', {'id': id}));

  Future<KeySlot> _slot(String method, String id) async {
    final slot = KeySlot.singleFromJson(await _request(method, {'id': id}));
    if (slot == null) throw FormatException('$method: no slot');
    return slot;
  }

  Future<Map<String, dynamic>> _request(
    String method,
    Map<String, dynamic> params,
  ) async {
    final response = await _call(method, params);
    final error = response['error'];
    if (error != null) {
      final rpc = error is Map
          ? JsonRpcError.fromGateway(
              method,
              error,
              fallbackMessage: 'The keys call failed',
            )
          : JsonRpcError(method, 'The keys call failed');
      if (rpc.code == _unknownMethod) throw KeysUnsupported(method);
      throw KeysError(method, rpc.code, rpc.message, reason: rpc.reason);
    }
    final result = response['result'];
    if (result is! Map) return const {};
    return Map<String, dynamic>.from(result);
  }
}
