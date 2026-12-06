/// Pure history and scroll rules shared by [ChatScreen] and its tests.
List<Map<String, dynamic>> buildRestChatHistory(
  Iterable<Map<String, dynamic>> messages,
) {
  return [
    for (final message in messages)
      {'role': message['role'] ?? 'user', 'content': message['content'] ?? ''},
  ];
}

/// A request to align the chat with its current end.
class ChatScrollTarget {
  const ChatScrollTarget.end();
}

/// Owns one-shot opening alignment and sticky streaming auto-follow.
///
/// Opening a chat deliberately has no saved-offset path. The screen may run
/// the returned end alignment over several bounded layout frames, but refresh
/// and completion cannot arm it again.
class ChatScrollCoordinator {
  final double nearEndThreshold;
  bool _initialEndAlignmentConsumed = false;
  bool _streaming = false;
  bool _followStreaming = false;

  ChatScrollCoordinator({this.nearEndThreshold = followThreshold});

  /// How close to its end the transcript counts as at its end, and so keeps
  /// following new content (hmy-cf2g): about two lines. Farther up the
  /// owner is reading, and nothing moves under them.
  static const double followThreshold = 48;

  bool get initialEndAlignmentConsumed => _initialEndAlignmentConsumed;
  bool get shouldFollowStreaming => _streaming && _followStreaming;

  bool isNearEnd({required double pixels, required double maxScrollExtent}) {
    return pixels >= maxScrollExtent - nearEndThreshold;
  }

  /// Arms normal opening-at-end exactly once for this screen instance.
  ChatScrollTarget? consumeInitialEndAlignment() {
    if (_initialEndAlignmentConsumed) return null;
    _initialEndAlignmentConsumed = true;
    return const ChatScrollTarget.end();
  }

  void beginStreaming({required bool isNearEnd}) {
    _streaming = true;
    _followStreaming = isNearEnd;
  }

  /// [beginStreaming] for an update of a turn that may already be
  /// streaming: a turn under way keeps its choice. Every update of a gateway
  /// turn calls this, and content that grew since the last frame (a live
  /// card appearing) must not count as the owner leaving the end
  /// (hmy-cf2g). Only the owner's scroll changes it.
  void continueStreaming({required bool isNearEnd}) {
    if (_streaming) return;
    beginStreaming(isNearEnd: isNearEnd);
  }

  /// The owner asked to go to the end (the end button): follow again.
  void resumeFollowing() {
    if (_streaming) _followStreaming = true;
  }

  /// Only direct user scrolling changes the sticky streaming-follow choice.
  void updateFromUserScroll({required bool isNearEnd}) {
    if (!_streaming) return;
    _followStreaming = isNearEnd;
  }

  ChatScrollTarget? streamingContentChanged() {
    return shouldFollowStreaming ? const ChatScrollTarget.end() : null;
  }

  /// Completes streaming without consulting any historical position.
  ChatScrollTarget? endStreaming() {
    final target = shouldFollowStreaming ? const ChatScrollTarget.end() : null;
    _streaming = false;
    _followStreaming = false;
    return target;
  }

  void cancelStreaming() {
    _streaming = false;
    _followStreaming = false;
  }
}

/// State for the floating end affordance and its new-message indicator.
///
/// The affordance has a generous visibility threshold, while unread state is
/// cleared only at the end (within [endTolerance], the follow threshold:
/// there new content is followed anyway, so the owner has seen it). Merely
/// requesting a jump never clears the indicator; the subsequent position
/// update does.
///
/// While the transcript follows new content to its end (a followed stream,
/// or the end alignment after "go to end" and after a turn), the affordance
/// stays hidden: the follow takes the owner there itself.
///
/// While the owner reads above the end (past [revealThreshold]) and
/// something new arrives below, it shows too, nearer the end than
/// [showThreshold] (hmy-cf2g): a message counts, anything else (streamed
/// text, a tool row) is "new activity".
class ChatEndAffordanceController {
  final double showThreshold;
  final double revealThreshold;
  final double endTolerance;
  bool _isAtEnd = true;
  bool _isVisible = false;
  bool _following = false;
  int _newMessageCount = 0;
  bool _newActivity = false;
  double _distance = 0;

  ChatEndAffordanceController({
    this.showThreshold = 200,
    this.revealThreshold = ChatScrollCoordinator.followThreshold,
    this.endTolerance = ChatScrollCoordinator.followThreshold,
  });

  bool get isAtEnd => _isAtEnd;
  bool get isVisible => _isVisible;
  int get newMessageCount => _newMessageCount;

  /// Something other than a whole message arrived below while the owner
  /// was reading above it.
  bool get hasNewActivity => _newActivity;

  bool _visibleNow() =>
      !_following &&
      (_distance > showThreshold ||
          (_distance > revealThreshold &&
              (_newMessageCount > 0 || _newActivity)));

  /// Returns whether observable affordance state changed.
  ///
  /// [following] says the transcript is being taken to its end by itself
  /// (see the class comment); the affordance hides meanwhile.
  bool updatePosition({
    required double pixels,
    required double maxScrollExtent,
    bool clearUnreadAtEnd = true,
    bool following = false,
  }) {
    _following = following;
    final previousAtEnd = _isAtEnd;
    final previousVisible = _isVisible;
    final previousCount = _newMessageCount;
    final previousActivity = _newActivity;
    _distance = (maxScrollExtent - pixels).clamp(0, double.infinity).toDouble();

    _isAtEnd = _distance <= endTolerance;
    if (_isAtEnd && clearUnreadAtEnd) {
      _newMessageCount = 0;
      _newActivity = false;
    }
    _isVisible = _visibleNow();

    return previousAtEnd != _isAtEnd ||
        previousVisible != _isVisible ||
        previousCount != _newMessageCount ||
        previousActivity != _newActivity;
  }

  /// New content other than a message arrived below. Followed content
  /// reaches the end at once, so it never counts.
  bool registerActivity({required bool willFollow}) {
    if (willFollow || _newActivity || _distance <= revealThreshold) {
      return false;
    }
    _newActivity = true;
    _isVisible = _visibleNow();
    return true;
  }

  /// Registers one newly materialized message, never individual stream deltas.
  ///
  /// Content that is already being followed will reach the end immediately and
  /// therefore does not briefly create unread state.
  bool registerMaterializedMessage({required bool willFollow}) {
    if (willFollow) return false;
    _newMessageCount += 1;
    _isVisible = _visibleNow();
    return true;
  }
}
