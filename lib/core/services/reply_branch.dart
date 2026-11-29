/// Branch in new chat from one completed assistant reply.
///
/// The boundary is the reply's stored row id from the gateway's history
/// (`id` on a `/api/sessions/{id}/messages` row), never a bubble count, an
/// index or the reply's text. A live reply has no row id until history is
/// read again; it is reported as not saved yet rather than guessed.
library;

import 'dart:math';

import 'desktop_gateway_client.dart';
import 'ws_client.dart';

/// Sends one exact branch request. [idempotencyKey] is reused only when an
/// earlier attempt for the same reply ended with an unknown outcome.
typedef ReplyBranchRequest =
    Future<Map<String, dynamic>> Function({
      required int throughMessageId,
      required String idempotencyKey,
    });

/// Why a branch from a reply did not open a new chat.
enum ReplyBranchFailure {
  /// The gateway does not offer exact branching (or no gateway is bound).
  unsupported,

  /// The reply has no stored row id yet.
  notSaved,

  /// The gateway refused this reply as a branch point.
  refused,

  /// Anything else; [ReplyBranchException.cause] has the detail.
  failed,
}

class ReplyBranchException implements Exception {
  const ReplyBranchException(this.failure, [this.cause]);

  final ReplyBranchFailure failure;
  final Object? cause;

  @override
  String toString() => 'ReplyBranchException($failure, $cause)';
}

/// The new stored chat a branch created.
class ReplyBranchResult {
  const ReplyBranchResult({required this.storedSessionId, required this.title});

  final String storedSessionId;
  final String title;
}

/// The stored row id of a completed assistant [message] from gateway history,
/// or null when it has none (a live or pending reply, a local placeholder).
int? storedReplyRowId(Map<String, dynamic> message) {
  if (message['role'] != 'assistant' ||
      message['_gateway_pending_response'] == true) {
    return null;
  }
  final raw = message['id'];
  final id = raw is int
      ? raw
      : raw is double && raw.isFinite && raw == raw.truncateToDouble()
      ? raw.toInt()
      : null;
  return id != null && id > 0 ? id : null;
}

/// Runs branch requests for one chat: one request per reply at a time, and a
/// retry after an unknown outcome reuses that attempt's idempotency key so
/// the gateway answers with the child it already made.
class ReplyBranchController {
  ReplyBranchController({String Function()? newIdempotencyKey})
    : _newKey = newIdempotencyKey ?? _randomKey;

  final String Function() _newKey;
  final Map<int, String> _unsettledKeys = {};
  final Set<int> _inFlight = {};

  static final Random _random = Random.secure();

  static String _randomKey() {
    final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return 'reply-branch-$hex';
  }

  /// Whether a request for the reply with row id [rowId] is running.
  bool isBranching(int rowId) => _inFlight.contains(rowId);

  /// Branches at [message]. Returns null when a request for the same reply is
  /// already running (a second tap never makes a second branch).
  Future<ReplyBranchResult?> branch(
    Map<String, dynamic> message,
    ReplyBranchRequest? request,
  ) async {
    final rowId = storedReplyRowId(message);
    if (request == null) {
      throw const ReplyBranchException(ReplyBranchFailure.unsupported);
    }
    if (rowId == null) {
      throw const ReplyBranchException(ReplyBranchFailure.notSaved);
    }
    if (!_inFlight.add(rowId)) return null;
    final key = _unsettledKeys.putIfAbsent(rowId, _newKey);
    try {
      final result = await request(
        throughMessageId: rowId,
        idempotencyKey: key,
      );
      _unsettledKeys.remove(rowId);
      final stored = result['stored_session_id'];
      if (stored is! String || stored.trim().isEmpty) {
        throw const ReplyBranchException(ReplyBranchFailure.failed);
      }
      return ReplyBranchResult(
        storedSessionId: stored,
        title: result['title']?.toString() ?? '',
      );
    } on BranchThroughReplyUnsupported {
      _unsettledKeys.remove(rowId);
      throw const ReplyBranchException(ReplyBranchFailure.unsupported);
    } on JsonRpcError catch (error) {
      // A gateway answer is a settled outcome: no child exists for this key.
      _unsettledKeys.remove(rowId);
      if (error.code == -32601) {
        throw ReplyBranchException(ReplyBranchFailure.unsupported, error);
      }
      if (error.code == 4008) {
        throw ReplyBranchException(ReplyBranchFailure.refused, error);
      }
      throw ReplyBranchException(ReplyBranchFailure.failed, error);
    } on ReplyBranchException {
      rethrow;
    } catch (error) {
      // Timeout or dropped socket: the gateway may have made the child. Keep
      // the key so a retry returns that child instead of a duplicate.
      throw ReplyBranchException(ReplyBranchFailure.failed, error);
    } finally {
      _inFlight.remove(rowId);
    }
  }
}
