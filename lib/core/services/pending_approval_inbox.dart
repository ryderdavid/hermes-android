/// App-wide inbox of approvals the gateway is waiting on (hmy-esin).
///
/// The inbox only points: it lists what is pending and opens the originating
/// chat, where the native card is the one place a choice can be made. It
/// never holds or sends a choice, and never holds the command text: just the
/// gateway's description, the tool and the thread that asked.
///
/// Entries are keyed by connection + chat + the gateway's own approval id
/// (`request_id`), which is stable across reconnects and replays, so a
/// re-delivered request updates its entry instead of adding a second one.
library;

import 'package:flutter/foundation.dart';

import '../models/gateway_approval.dart';

/// What the inbox can truthfully say about one request.
enum PendingApprovalState {
  /// The gateway has the request open and this device can reach its card.
  waiting,

  /// The socket that carried it dropped; the gateway still holds it and the
  /// card comes back when the chat reconnects.
  reconnecting,
}

@immutable
class PendingApprovalItem {
  const PendingApprovalItem({
    required this.connectionId,
    required this.sessionId,
    required this.gatewayRequestId,
    required this.description,
    required this.state,
    this.toolName,
    this.threadName,
    this.expiresAt,
    this.cardOnly = false,
  });

  final String connectionId;

  /// The app's chat id (the chat that shows the card).
  final String sessionId;
  final String gatewayRequestId;
  final String description;
  final String? toolName;

  /// The worker/thread that asked, when one did.
  final String? threadName;
  final DateTime? expiresAt;
  final bool cardOnly;
  final PendingApprovalState state;

  String get key => '$connectionId|$sessionId|$gatewayRequestId';

  PendingApprovalItem copyWith({PendingApprovalState? state}) =>
      PendingApprovalItem(
        connectionId: connectionId,
        sessionId: sessionId,
        gatewayRequestId: gatewayRequestId,
        description: description,
        toolName: toolName,
        threadName: threadName,
        expiresAt: expiresAt,
        cardOnly: cardOnly,
        state: state ?? this.state,
      );
}

class PendingApprovalInbox extends ValueNotifier<List<PendingApprovalItem>> {
  PendingApprovalInbox() : super(const []);

  /// Records (or refreshes) a pending approval delivered for [sessionId].
  /// A request without the gateway's id cannot be deduplicated and is not
  /// listed.
  void upsert({
    required String connectionId,
    required String sessionId,
    required GatewayApprovalRequest request,
  }) {
    final gatewayId = request.gatewayRequestId;
    if (gatewayId == null || sessionId.isEmpty) return;
    final item = PendingApprovalItem(
      connectionId: connectionId,
      sessionId: sessionId,
      gatewayRequestId: gatewayId,
      description: request.description,
      toolName: request.toolName,
      threadName: request.thread?.goal,
      expiresAt: request.expiresAt,
      cardOnly: request.cardOnly,
      state: PendingApprovalState.waiting,
    );
    final next = [...value];
    final index = next.indexWhere((existing) => existing.key == item.key);
    if (index >= 0) {
      next[index] = item;
    } else {
      next.add(item);
    }
    value = List.unmodifiable(next);
  }

  /// The socket for these requests dropped; they stay listed as reconnecting.
  void markReconnecting(String connectionId, Iterable<String> gatewayIds) {
    final ids = gatewayIds.toSet();
    if (ids.isEmpty) return;
    var changed = false;
    final next = [
      for (final item in value)
        if (item.connectionId == connectionId &&
            ids.contains(item.gatewayRequestId) &&
            item.state != PendingApprovalState.reconnecting)
          () {
            changed = true;
            return item.copyWith(state: PendingApprovalState.reconnecting);
          }()
        else
          item,
    ];
    if (changed) value = List.unmodifiable(next);
  }

  /// The request ended (answered, expired, withdrawn): it leaves the inbox.
  void remove(String connectionId, String gatewayRequestId) {
    final next = [
      for (final item in value)
        if (item.connectionId != connectionId ||
            item.gatewayRequestId != gatewayRequestId)
          item,
    ];
    if (next.length != value.length) value = List.unmodifiable(next);
  }

  /// Drops entries whose gateway deadline has passed: the gateway stopped
  /// waiting, so listing them would claim a card that can no longer answer.
  void pruneExpired(DateTime now) {
    final next = [
      for (final item in value)
        if (item.expiresAt == null || item.expiresAt!.isAfter(now)) item,
    ];
    if (next.length != value.length) value = List.unmodifiable(next);
  }
}

/// The app's one inbox.
final PendingApprovalInbox pendingApprovalInbox = PendingApprovalInbox();
