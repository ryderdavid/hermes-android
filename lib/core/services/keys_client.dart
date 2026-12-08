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
  const KeysError(this.method, this.code, this.message);
  final String method;
  final int? code;
  final String message;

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
      throw KeysError(method, rpc.code, rpc.message);
    }
    final result = response['result'];
    if (result is! Map) return const {};
    return Map<String, dynamic>.from(result);
  }
}
