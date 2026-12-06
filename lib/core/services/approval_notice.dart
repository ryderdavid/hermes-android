/// The app-wide "Approval waiting" notice (hmy-jd3k), which also points at
/// waiting questions and secret prompts (hmy-v3iy).
///
/// A request the gateway is waiting on is answered only on its chat's
/// inline card. When that chat is the screen the user is looking at, the
/// card is already in view and no notice is shown. Elsewhere the app shows
/// one pill under the page header that points at the chat; it never holds
/// or sends a choice.
///
/// [VisibleChatTracker] is how the app knows which chat is on screen: each
/// open chat reports whether its route is the one in front (see
/// `VisibleChatReporter`). [ApprovalNoticeController] combines that with
/// the waiting requests (the gateway's approvals inbox and notification
/// taps left for a chat to answer) and decides what the notice shows.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';

import 'pending_approval_inbox.dart';
import 'turn_notification_service.dart';

/// One chat screen as it reports itself.
@immutable
class VisibleChat {
  const VisibleChat({
    required this.connectionId,
    required this.sessionIds,
    this.title,
    this.headerExtent,
  });

  final String connectionId;

  /// Every id the chat answers to (its local id and, once stored, the
  /// gateway's session id).
  final Set<String> sessionIds;
  final String? title;

  /// The height of the chat's header below the status bar, when known.
  final double? headerExtent;

  bool shows(String connectionId, String sessionId) =>
      this.connectionId == connectionId && sessionIds.contains(sessionId);

  @override
  bool operator ==(Object other) =>
      other is VisibleChat &&
      other.connectionId == connectionId &&
      setEquals(other.sessionIds, sessionIds) &&
      other.title == title &&
      other.headerExtent == headerExtent;

  @override
  int get hashCode => Object.hash(
    connectionId,
    Object.hashAllUnordered(sessionIds),
    title,
    headerExtent,
  );
}

/// Which chat, if any, is the screen in front; and the titles of chats seen
/// this run, so a notice can name the chat it points at.
class VisibleChatTracker extends ChangeNotifier {
  final Map<Object, (VisibleChat, bool)> _reports = {};
  final Map<String, String> _titles = {};

  /// Records what [owner] (one mounted chat screen) shows and whether its
  /// route is the one in front.
  void report(Object owner, VisibleChat chat, {required bool visible}) {
    final title = chat.title?.trim();
    if (title != null && title.isNotEmpty) {
      for (final id in chat.sessionIds) {
        _titles['${chat.connectionId}|$id'] = title;
      }
    }
    final previous = _reports[owner];
    if (previous != null && previous.$1 == chat && previous.$2 == visible) {
      return;
    }
    _reports[owner] = (chat, visible);
    notifyListeners();
  }

  /// [owner] left (its chat screen was disposed).
  void remove(Object owner) {
    if (_reports.remove(owner) != null) notifyListeners();
  }

  /// The chat in front, or `null` when the screen in front is not a chat.
  VisibleChat? get visible {
    for (final (chat, shown) in _reports.values) {
      if (shown) return chat;
    }
    return null;
  }

  /// Whether the chat [sessionId] on [connectionId] is the screen in front.
  bool isVisible(String connectionId, String sessionId) =>
      visible?.shows(connectionId, sessionId) ?? false;

  /// The last title a chat reported for [sessionId], when one did.
  String? titleOf(String connectionId, String sessionId) =>
      _titles['$connectionId|$sessionId'];
}

/// The app's one tracker.
final VisibleChatTracker visibleChats = VisibleChatTracker();

/// What kind of request a chat's inline card is waiting on.
enum PendingInputKind { question, secret }

/// A question or secret card that waits on the owner in an open chat
/// (hmy-v3iy). It exists only while that chat is open: the chat publishes
/// its waiting cards and withdraws them when they settle or it closes.
@immutable
class PendingInputRequest {
  const PendingInputRequest({
    required this.connectionId,
    required this.sessionId,
    required this.requestKey,
    required this.kind,
    this.detail,
    this.open,
  });

  final String connectionId;
  final String sessionId;

  /// The card's key in its chat (what a reveal scrolls to).
  final String requestKey;
  final PendingInputKind kind;

  /// The question, or the secret's name. Never a value.
  final String? detail;

  /// Brings the chat (open underneath whatever covers it) back to the
  /// front.
  final VoidCallback? open;
}

/// Every open chat's waiting question and secret cards.
final ValueNotifier<List<PendingInputRequest>> pendingInputRequests =
    ValueNotifier(const []);

final Map<Object, List<PendingInputRequest>> _inputsByOwner = {};

/// Replaces what [owner] (one chat screen) has waiting; an empty list
/// withdraws it.
void publishPendingInputRequests(
  Object owner,
  List<PendingInputRequest> requests,
) {
  if (requests.isEmpty) {
    if (_inputsByOwner.remove(owner) == null) return;
  } else {
    final previous = _inputsByOwner[owner];
    if (previous != null &&
        previous.length == requests.length &&
        [
          for (final (i, item) in previous.indexed)
            item.requestKey == requests[i].requestKey &&
                item.detail == requests[i].detail,
        ].every((same) => same)) {
      return;
    }
    _inputsByOwner[owner] = List.unmodifiable(requests);
  }
  pendingInputRequests.value = List.unmodifiable([
    for (final list in _inputsByOwner.values) ...list,
  ]);
}

/// What a notice item stands for.
enum ApprovalNoticeKind { approval, question, secret }

/// A request the notice can point at.
@immutable
class ApprovalNoticeItem {
  const ApprovalNoticeItem({
    required this.key,
    required this.connectionId,
    required this.sessionId,
    required this.requestId,
    this.gatewayRequestId,
    this.detail,
    this.kind = ApprovalNoticeKind.approval,
    this.open,
  });

  final ApprovalNoticeKind kind;

  /// Brings the waiting card's chat to the front, when the chat is open
  /// underneath (question and secret cards).
  final VoidCallback? open;

  /// Stable per request: connection, chat and the request's id.
  final String key;
  final String connectionId;

  /// The app's chat id (the chat whose card answers it).
  final String sessionId;

  /// The request id the chat's card is revealed by.
  final String requestId;

  /// The gateway's approval id, when known (stable across reconnects).
  final String? gatewayRequestId;

  /// A short description of what asked (never the command text).
  final String? detail;
}

/// What the notice shows right now.
@immutable
class ApprovalNoticeState {
  const ApprovalNoticeState({
    required this.item,
    required this.waitingElsewhere,
    this.chatTitle,
    this.onlyApprovals = true,
  });

  /// Whether everything waiting elsewhere is a command approval (the list
  /// Review opens when several wait holds approvals only).
  final bool onlyApprovals;

  /// The newest request to point at.
  final ApprovalNoticeItem item;

  /// How many requests wait outside the chat in front (at least one).
  final int waitingElsewhere;

  /// The title of [item]'s chat, when known.
  final String? chatTitle;
}

/// Decides whether the notice shows, and for which request.
///
/// Shown for the newest waiting request whose chat is not the screen in
/// front, unless the user dismissed it, opened it from the notice, or has
/// already seen its chat (opening the chat by any means counts). A request
/// that ends (answered, expired, withdrawn) leaves on its own.
class ApprovalNoticeController extends ChangeNotifier {
  ApprovalNoticeController({
    ValueListenable<List<PendingApprovalItem>>? inbox,
    ValueListenable<List<PendingNotificationApproval>>? notificationTaps,
    ValueListenable<List<PendingInputRequest>>? inputs,
    VisibleChatTracker? chats,
  }) : _inbox = inbox ?? pendingApprovalInbox,
       _taps = notificationTaps ?? pendingNotificationApprovals,
       _inputs = inputs ?? pendingInputRequests,
       _chats = chats ?? visibleChats {
    _inbox.addListener(_recompute);
    _taps.addListener(_recompute);
    _inputs.addListener(_recompute);
    _chats.addListener(_recompute);
    _recompute();
  }

  final ValueListenable<List<PendingApprovalItem>> _inbox;
  final ValueListenable<List<PendingNotificationApproval>> _taps;
  final ValueListenable<List<PendingInputRequest>> _inputs;
  final VisibleChatTracker _chats;

  /// Requests the user dismissed, reviewed, or saw in their chat.
  final Set<String> _settled = {};
  ApprovalNoticeState? _state;

  ApprovalNoticeState? get state => _state;

  /// Every request waiting now, oldest first. A notification tap left for
  /// a chat the inbox already lists is the same wait, counted once.
  List<ApprovalNoticeItem> get _waiting {
    final listed = {
      for (final item in _inbox.value) '${item.connectionId}|${item.sessionId}',
    };
    final now = DateTime.now();
    return [
      for (final item in _inbox.value)
        // Past its gateway deadline: the gateway stopped waiting.
        if (item.expiresAt == null || item.expiresAt!.isAfter(now))
          ApprovalNoticeItem(
            key: 'inbox|${item.key}',
            connectionId: item.connectionId,
            sessionId: item.sessionId,
            requestId: item.gatewayRequestId,
            gatewayRequestId: item.gatewayRequestId,
            detail: _detail(item),
          ),
      for (final tap in _taps.value)
        if (!listed.contains('${tap.connectionId}|${tap.sessionId}'))
          ApprovalNoticeItem(
            key:
                'tap|${tap.connectionId}|${tap.sessionId}|${tap.requestId}|'
                '${tap.choice}',
            connectionId: tap.connectionId,
            sessionId: tap.sessionId,
            requestId: tap.requestId,
          ),
      // Questions and secret prompts waiting on an open chat's card.
      for (final input in _inputs.value)
        ApprovalNoticeItem(
          key:
              'input|${input.connectionId}|${input.sessionId}|'
              '${input.requestKey}',
          connectionId: input.connectionId,
          sessionId: input.sessionId,
          requestId: input.requestKey,
          detail: input.detail,
          kind: input.kind == PendingInputKind.question
              ? ApprovalNoticeKind.question
              : ApprovalNoticeKind.secret,
          open: input.open,
        ),
    ];
  }

  static String? _detail(PendingApprovalItem item) {
    final description = item.description.trim().split('\n').first.trim();
    if (description.isNotEmpty) return description;
    final tool = item.toolName?.trim();
    return tool == null || tool.isEmpty ? null : tool;
  }

  Timer? _expiry;

  void _recompute() {
    _scheduleExpiry();
    final waiting = _waiting;
    final present = {for (final item in waiting) item.key};
    // A request that ended no longer needs remembering.
    _settled.retainAll(present);
    final elsewhere = <ApprovalNoticeItem>[];
    for (final item in waiting) {
      if (_chats.isVisible(item.connectionId, item.sessionId)) {
        // Its card is on screen: seen, so it does not come back as a notice
        // when the user leaves the chat.
        _settled.add(item.key);
      } else {
        elsewhere.add(item);
      }
    }
    final candidates = [
      for (final item in elsewhere)
        if (!_settled.contains(item.key)) item,
    ];
    final next = candidates.isEmpty
        ? null
        : ApprovalNoticeState(
            item: candidates.last,
            waitingElsewhere: elsewhere.length,
            onlyApprovals: elsewhere.every(
              (item) => item.kind == ApprovalNoticeKind.approval,
            ),
            chatTitle: _chats.titleOf(
              candidates.last.connectionId,
              candidates.last.sessionId,
            ),
          );
    if (_same(next, _state)) return;
    _state = next;
    notifyListeners();
  }

  static bool _same(ApprovalNoticeState? a, ApprovalNoticeState? b) =>
      a?.item.key == b?.item.key &&
      a?.waitingElsewhere == b?.waitingElsewhere &&
      a?.onlyApprovals == b?.onlyApprovals &&
      a?.chatTitle == b?.chatTitle &&
      a?.item.detail == b?.item.detail;

  /// Re-checks when the soonest gateway deadline passes, so a request the
  /// gateway stopped waiting on leaves the notice on time.
  void _scheduleExpiry() {
    _expiry?.cancel();
    _expiry = null;
    final now = DateTime.now();
    DateTime? soonest;
    for (final item in _inbox.value) {
      final at = item.expiresAt;
      if (at == null || !at.isAfter(now)) continue;
      if (soonest == null || at.isBefore(soonest)) soonest = at;
    }
    if (soonest == null) return;
    _expiry = Timer(
      soonest.difference(now) + const Duration(milliseconds: 50),
      _recompute,
    );
  }

  /// The user closed the notice: every request it stood for stays quiet
  /// until a new one arrives.
  void dismiss() {
    final current = _state;
    if (current == null) return;
    for (final item in _waiting) {
      if (!_chats.isVisible(item.connectionId, item.sessionId)) {
        _settled.add(item.key);
      }
    }
    _recompute();
  }

  @override
  void dispose() {
    _expiry?.cancel();
    _inbox.removeListener(_recompute);
    _taps.removeListener(_recompute);
    _inputs.removeListener(_recompute);
    _chats.removeListener(_recompute);
    super.dispose();
  }
}
