/// Keeps an open chat's header title in step with its saved gateway title.
///
/// Titles reach the chat three ways: a live `session.title` event (the
/// gateway's automatic name, addressed to the stored session key), an
/// authoritative read of the stored session (on open, on every reconnect or
/// rebind, after a turn settles, and when the gateway reports
/// `sessions.changed` after an external rename), and the in-app rename.
///
/// Only a nonempty title for this chat's own session is applied. Repeated
/// echoes of the current title are ignored, and a read that started before
/// a newer title was applied is stale and dropped, so a slow read can never
/// undo a live update or a rename.
class SessionTitleSync {
  SessionTitleSync(this._current);

  String _current;
  int _revision = 0;

  /// The title the header shows.
  String get current => _current;

  /// A live `session.title` event. [eventSessionKey] is the stored key the
  /// event names, when it names one; an event for any other session is
  /// rejected. Returns the title to show, or null to keep the current one.
  String? applyEvent({
    required String? eventSessionKey,
    required Iterable<String> ownKeys,
    required Object? title,
  }) {
    final key = eventSessionKey?.trim() ?? '';
    if (key.isNotEmpty && !_isOwn(key, ownKeys)) return null;
    return _apply(title);
  }

  /// Starts an authoritative read; pass the token to [applyRead].
  int beginRead() => _revision;

  /// The result of a read begun with [token]. [responseSessionId] is the
  /// id the server answered for, which must be this chat's.
  String? applyRead(
    int token, {
    required String? responseSessionId,
    required Iterable<String> ownKeys,
    required Object? title,
  }) {
    if (token != _revision) return null;
    final id = responseSessionId?.trim() ?? '';
    if (id.isEmpty || !_isOwn(id, ownKeys)) return null;
    return _apply(title);
  }

  /// The user renamed the chat in the app and the server saved [title].
  String? applyLocalRename(Object? title) => _apply(title);

  bool _isOwn(String key, Iterable<String> ownKeys) =>
      ownKeys.any((own) => own.trim().isNotEmpty && own.trim() == key);

  String? _apply(Object? title) {
    if (title is! String) return null;
    final trimmed = title.trim();
    if (trimmed.isEmpty || trimmed == _current.trim()) return null;
    _current = trimmed;
    _revision++;
    return trimmed;
  }
}
