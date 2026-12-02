import '../../services/reply_branch.dart';
import '../../utils/message_content.dart';

/// The completed replies of a conversation, in order: for each run of rows
/// between two user rows (a hidden follow-up marker counts as a user row),
/// the last assistant message with text that is no longer streaming. While
/// the chat is [busy], the last run is not counted yet.
///
/// Unlike the reply-footer rule, a hidden marker ends a run, so the reply
/// to a canvas Ask is its own entry and never replaces the reply before it.
List<Map<String, dynamic>> canvasConversationReplies(
  List<Map<String, dynamic>> messages, {
  required bool busy,
}) {
  final replies = <Map<String, dynamic>>[];
  Map<String, dynamic>? candidate;
  for (final message in messages) {
    final role = message['role'];
    if (role == 'user') {
      if (candidate != null) replies.add(candidate);
      candidate = null;
    } else if (role == 'assistant' &&
        message['_gateway_pending_response'] != true &&
        stripToolResultText(
          messageContentToText(message['content']),
        ).trim().isNotEmpty) {
      candidate = message;
    }
  }
  if (candidate != null && !busy) replies.add(candidate);
  return replies;
}

/// What a sync changed, for the drawer's handle and announcements.
class CanvasReplySync {
  const CanvasReplySync({this.arrived = 0, this.arrivedUnread = 0});

  /// Replies that completed since the previous sync.
  final int arrived;

  /// Of those, the ones that were not already on screen.
  final int arrivedUnread;

  bool get any => arrived > 0;
}

/// Tracks the replies to what the owner asked from a canvas: whether one is
/// awaited, which arrived, and which have been seen.
///
/// Each reply is identified by its position after an anchor (the last
/// completed reply when the owner asked), never by its text. Two replies
/// with the same words are two replies. The position survives the live row
/// being replaced by its stored row after a history read, and older history
/// being put in front of the transcript.
class CanvasReplyTracker {
  bool _active = false;
  bool _hasAnchor = false;
  int? _anchorRowId;
  Map<String, dynamic>? _anchorObject;
  int _anchorIndex = -1;

  bool _awaiting = false;
  bool _sawBusy = false;
  int _arrived = 0;
  final Set<int> _read = {};
  List<Map<String, dynamic>> _current = const [];

  /// A reply is awaited: something was asked and nothing has come back.
  bool get pending => _awaiting;

  /// Replies that came and have not been seen in the drawer.
  int get unread {
    var count = 0;
    for (var i = 0; i < _arrived; i++) {
      if (!_read.contains(i)) count++;
    }
    return count;
  }

  /// The unread replies as they are in the transcript now, oldest first.
  List<Map<String, dynamic>> get unreadReplies => [
    for (var i = 0; i < _arrived && i < _current.length; i++)
      if (!_read.contains(i)) _current[i],
  ];

  /// The oldest unread reply, if any.
  Map<String, dynamic>? get firstUnread {
    final all = unreadReplies;
    return all.isEmpty ? null : all.first;
  }

  /// Where the oldest unread reply is among the replies after the anchor.
  int? get firstUnreadIndex {
    for (var i = 0; i < _arrived; i++) {
      if (!_read.contains(i)) return i;
    }
    return null;
  }

  /// The reply at [index] after the anchor in [messages] as they are now:
  /// a reply keeps its place when its live row is replaced by the stored
  /// one (design D6).
  Map<String, dynamic>? replyAt(
    List<Map<String, dynamic>> messages, {
    required bool busy,
    required int index,
  }) {
    if (!_active) return null;
    final replies = canvasConversationReplies(messages, busy: busy);
    final start = _anchorPosition(replies);
    if (start == null) return null;
    final at = start + index;
    return at >= 0 && at < replies.length ? replies[at] : null;
  }

  bool get _outstanding => _awaiting || unread > 0;

  /// The owner asked (a canvas Ask was accepted, or a message was sent from
  /// the drawer). [messages] is the transcript as it is now.
  ///
  /// While a reply is still awaited or unread, the anchor stays where it
  /// was, so nothing already counted is forgotten.
  void expect(List<Map<String, dynamic>> messages, {required bool busy}) {
    if (!_active || !_outstanding) {
      // Everything already written counts as before the ask, including the
      // last run while a turn is busy: the reply has not begun yet.
      final replies = canvasConversationReplies(messages, busy: false);
      _active = true;
      _hasAnchor = replies.isNotEmpty;
      _anchorObject = _hasAnchor ? replies.last : null;
      _anchorRowId = _hasAnchor ? storedReplyRowId(replies.last) : null;
      _anchorIndex = replies.length - 1;
      _arrived = 0;
      _read.clear();
      _current = const [];
    }
    _awaiting = true;
    _sawBusy = busy;
  }

  /// Reads the transcript again. [busy] is whether a turn that could still
  /// produce the reply is running. [visible] says whether a reply is on
  /// screen in the drawer right now.
  CanvasReplySync sync(
    List<Map<String, dynamic>> messages, {
    required bool busy,
    required bool Function(Map<String, dynamic> reply) visible,
  }) {
    if (!_active) return const CanvasReplySync();
    final replies = canvasConversationReplies(messages, busy: busy);
    final start = _anchorPosition(replies);
    if (start == null) {
      // The anchor cannot be found: claim nothing new.
      return const CanvasReplySync();
    }
    _current = replies.sublist(start);
    final before = _arrived;
    var arrivedUnread = 0;
    if (_current.length > _arrived) {
      for (var i = _arrived; i < _current.length; i++) {
        if (visible(_current[i])) {
          _read.add(i);
        } else {
          arrivedUnread++;
        }
      }
      _arrived = _current.length;
    }
    if (busy) _sawBusy = true;
    if (_arrived > before) {
      _awaiting = false;
    } else if (_awaiting && _sawBusy && !busy) {
      // The turn ended without a reply (failed or stopped).
      _awaiting = false;
    }
    markVisible(visible);
    return CanvasReplySync(
      arrived: _arrived - before,
      arrivedUnread: arrivedUnread,
    );
  }

  /// Marks every arrived reply that is on screen as read. Returns whether
  /// anything changed.
  bool markVisible(bool Function(Map<String, dynamic> reply) visible) {
    var changed = false;
    for (var i = 0; i < _arrived && i < _current.length; i++) {
      if (_read.contains(i)) continue;
      if (visible(_current[i])) {
        _read.add(i);
        changed = true;
      }
    }
    return changed;
  }

  /// Forgets everything (the canvas was closed).
  void reset() {
    _active = false;
    _hasAnchor = false;
    _anchorRowId = null;
    _anchorObject = null;
    _anchorIndex = -1;
    _awaiting = false;
    _sawBusy = false;
    _arrived = 0;
    _read.clear();
    _current = const [];
  }

  /// Where the replies after the anchor begin in [replies], or `null` when
  /// the anchor is gone.
  int? _anchorPosition(List<Map<String, dynamic>> replies) {
    if (!_hasAnchor) return 0;
    final rowId = _anchorRowId;
    if (rowId != null) {
      for (var i = replies.length - 1; i >= 0; i--) {
        if (storedReplyRowId(replies[i]) == rowId) return i + 1;
      }
    }
    final object = _anchorObject;
    for (var i = replies.length - 1; i >= 0; i--) {
      if (identical(replies[i], object)) return i + 1;
    }
    // The live anchor was replaced by its stored row: same place.
    if (rowId == null && _anchorIndex >= 0 && _anchorIndex < replies.length) {
      return _anchorIndex + 1;
    }
    return null;
  }
}
