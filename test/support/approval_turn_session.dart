/// A turn session that owns peer-to-peer approval requests the way the real
/// `DesktopGatewayClient` does, for inline approval card tests (hmy-ksqj.1).
///
/// A request is owned from the moment the test delivers its
/// `approval.request` (see [own]) until an answer is accepted or the test
/// [settle]s it, which is when the real client forgets it. Every answer the
/// chat sends is recorded in [answers].
library;

import 'dart:async';

import 'package:hermes_android/core/services/desktop_gateway_client.dart';

import 'inert_turn_application_session.dart';

class ApprovalTurnSession extends InertTurnApplicationSession {
  final Set<String> _owned = {};

  /// `(sessionId, choice, requestId)` for every answer the chat sent.
  final List<(String, String, String?)> answers = [];

  /// When set, the next answer waits for it (to observe the sending state).
  Completer<void>? hold;

  /// When set, answers throw this instead of being accepted.
  Object? failWith;

  /// Marks [requestId] owned for [sessionId], as delivery does.
  void own(String sessionId, String requestId) =>
      _owned.add('$sessionId|$requestId');

  /// The request was answered elsewhere or ended by the gateway.
  void settle(String sessionId, String requestId) =>
      _owned.remove('$sessionId|$requestId');

  @override
  bool ownsApprovalRequest({
    required String sessionId,
    required String requestId,
  }) => _owned.contains('$sessionId|$requestId');

  @override
  Future<bool> tryRespondToApproval({
    required String sessionId,
    required String choice,
    String? requestId,
  }) async {
    answers.add((sessionId, choice, requestId));
    final pending = hold;
    if (pending != null) {
      hold = null;
      await pending.future;
    }
    final failure = failWith;
    if (failure != null) throw failure;
    if (requestId == null || !_owned.remove('$sessionId|$requestId')) {
      // Not this session's request: the chat falls back to the desktop
      // gateway, which the tests do not mount, and the send fails.
      return false;
    }
    return true;
  }

  @override
  Object setAsyncEventListener(
    String localSessionId,
    DesktopAsyncEventCallback listener,
  ) => Object();
}
