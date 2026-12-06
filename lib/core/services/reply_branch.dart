/// Branch in new chat from one completed assistant reply.
///
/// The boundary is the reply's stored row id from the gateway's history
/// (`id` on a `/api/sessions/{id}/messages` row), never a bubble count, an
/// index or the reply's text. A live reply has no row id until history is
/// read again; it is reported as not saved yet rather than guessed.
library;

import 'dart:math';

import 'package:flutter/foundation.dart';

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

  /// The outcome is unknown: the request timed out, the connection closed,
  /// the reply was unusable, or the gateway says the same branch is still
  /// being made. A child may exist, so the retry key is kept and the next
  /// attempt asks for that same child.
  uncertain,

  /// The gateway answered with a terminal error; nothing was created.
  failed,
}

/// `session.branch` error code for an attempt whose key another attempt is
/// still running: retry with the same key.
const branchPendingErrorCode = 5014;

/// `error.data.reason` that goes with [branchPendingErrorCode].
const branchPendingReason = 'branch_pending';

/// Gateway error codes that prove no child exists for the key: unknown
/// method, rejected params and refused boundaries are all answered before
/// the gateway writes anything. Every other outcome may have made a child.
const _settledErrorCodes = {-32601, -32602, 4000, 4008};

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
///
/// A key is kept until an outcome is proven: a confirmed child, or a gateway
/// refusal sent before anything was written. Timeouts, a closed connection,
/// a pending answer and an unusable reply all keep it. Keys are held per
/// [scope] (the connection and parent chat), so a key is never sent for
/// another chat or gateway.
class ReplyBranchController {
  ReplyBranchController({String Function()? newIdempotencyKey})
    : _newKey = newIdempotencyKey ?? _randomKey;

  final String Function() _newKey;
  final Map<(String, int), String> _unsettledKeys = {};
  final Set<(String, int)> _inFlight = {};

  static final Random _random = Random.secure();

  static String _randomKey() {
    final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return 'reply-branch-$hex';
  }

  /// Whether a request for the reply with row id [rowId] is running.
  bool isBranching(int rowId, {String scope = ''}) =>
      _inFlight.contains((scope, rowId));

  /// The key a retry for [rowId] would reuse, or null when none is pending.
  @visibleForTesting
  String? unsettledKey(int rowId, {String scope = ''}) =>
      _unsettledKeys[(scope, rowId)];

  /// Branches at [message]. Returns null when a request for the same reply is
  /// already running (a second tap never makes a second branch).
  Future<ReplyBranchResult?> branch(
    Map<String, dynamic> message,
    ReplyBranchRequest? request, {
    String scope = '',
  }) async {
    final rowId = storedReplyRowId(message);
    if (request == null) {
      throw const ReplyBranchException(ReplyBranchFailure.unsupported);
    }
    if (rowId == null) {
      throw const ReplyBranchException(ReplyBranchFailure.notSaved);
    }
    final slot = (scope, rowId);
    if (!_inFlight.add(slot)) return null;
    final key = _unsettledKeys.putIfAbsent(slot, _newKey);
    try {
      final Map<String, dynamic> result;
      try {
        result = await request(throughMessageId: rowId, idempotencyKey: key);
      } on BranchThroughReplyUnsupported {
        // Refused locally: nothing was sent.
        _unsettledKeys.remove(slot);
        throw const ReplyBranchException(ReplyBranchFailure.unsupported);
      } on JsonRpcError catch (error) {
        final code = error.code;
        if (code == null || !_settledErrorCodes.contains(code)) {
          // Transport timeout or close (no gateway code), a pending answer,
          // an unusable reply, or a failure after the write began.
          throw ReplyBranchException(ReplyBranchFailure.uncertain, error);
        }
        _unsettledKeys.remove(slot);
        throw ReplyBranchException(switch (code) {
          -32601 => ReplyBranchFailure.unsupported,
          4008 => ReplyBranchFailure.refused,
          _ => ReplyBranchFailure.failed,
        }, error);
      } catch (error) {
        throw ReplyBranchException(ReplyBranchFailure.uncertain, error);
      }
      final stored = result['stored_session_id'];
      if (stored is! String || stored.trim().isEmpty) {
        // A reply without the child: it may still exist. Keep the key.
        throw const ReplyBranchException(ReplyBranchFailure.uncertain);
      }
      _unsettledKeys.remove(slot);
      return ReplyBranchResult(
        storedSessionId: stored,
        title: result['title']?.toString() ?? '',
      );
    } finally {
      _inFlight.remove(slot);
    }
  }
}
