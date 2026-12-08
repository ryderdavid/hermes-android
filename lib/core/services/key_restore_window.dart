/// Slots whose replacement failed its test, and until when "Restore previous
/// key" is offered (openspec keys-settings Risks; `keys.restore_previous`
/// works for 10 minutes after a `keys.set` that replaced a value).
///
/// The sheet records a failed replace here so the detail page can still
/// offer the restore after the sheet is closed. In memory only; it holds
/// slot ids and times, never a key.
class KeyRestoreWindows {
  KeyRestoreWindows({
    DateTime Function()? clock,
    this.length = const Duration(minutes: 10),
  }) : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;
  final Duration length;
  final _until = <String, DateTime>{};

  /// A replacement of [id] just failed its test.
  void open(String id) => _until[id] = _clock().add(length);

  /// The previous key was restored, a later key worked, or the gateway
  /// has nothing to restore.
  void close(String id) => _until.remove(id);

  /// Time left to restore [id]'s previous key; null when none.
  Duration? remaining(String id) {
    final until = _until[id];
    if (until == null) return null;
    final left = until.difference(_clock());
    if (left > Duration.zero) return left;
    _until.remove(id);
    return null;
  }
}

/// The app's one registry.
final keyRestoreWindows = KeyRestoreWindows();
