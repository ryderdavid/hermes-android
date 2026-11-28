import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'surface_renderer.dart';

/// Keeps each surface's local state (what the owner typed or picked) by
/// surface id.
///
/// It is held above the transcript, so a surface that scrolls out of view,
/// or is rebuilt by a rotation or a fold, gets its state back from memory.
/// Each change is also written to `SharedPreferences`, so the state returns
/// after the system recreates the app.
///
/// State belongs to one revision of a surface: when the gateway sends a new
/// payload, the state saved for the old one is not applied to it. Entries are
/// bounded in size and number, are not part of a config backup, and are
/// never logged.
class SurfaceLocalStateStore implements SurfaceLocalState {
  SurfaceLocalStateStore({
    required String scope,
    Future<SharedPreferences>? preferences,
    this.debounce = const Duration(milliseconds: 400),
  }) : _prefix =
           '$keyPrefix${base64Url.encode(utf8.encode(scope)).replaceAll('=', '')}.',
       _injected = preferences;

  /// Every key this store writes starts with this.
  static const keyPrefix = 'surface_local_state.';

  /// The largest state kept for one surface, in bytes of JSON.
  static const maxEntryBytes = 32768;

  /// The most surfaces kept per connection; the oldest go first.
  static const maxEntries = 40;

  final String _prefix;
  final Future<SharedPreferences>? _injected;

  /// Asked for on first use, so a chat without surfaces never touches it.
  late final Future<SharedPreferences> _preferences =
      _injected ?? SharedPreferences.getInstance();
  final Duration debounce;
  final Map<String, _Saved> _memory = {};
  final Set<String> _dirty = {};
  Timer? _timer;
  bool _loaded = false;

  /// The stored entries have been read. Until then [read] only knows what
  /// was written in this run.
  bool get isLoaded => _loaded;

  /// Reads the stored entries of this connection into memory. An entry
  /// written before it finishes is the newer one and is kept.
  Future<void> load() async {
    final preferences = await _preferences;
    for (final key in preferences.getKeys()) {
      if (!key.startsWith(_prefix)) continue;
      final surfaceId = key.substring(_prefix.length);
      if (_memory.containsKey(surfaceId)) continue;
      final saved = _Saved.decode(preferences.getString(key));
      if (saved == null) {
        await preferences.remove(key);
      } else {
        _memory[surfaceId] = saved;
      }
    }
    _loaded = true;
  }

  @override
  Map<String, dynamic>? read(String surfaceId, int revision) {
    final saved = _memory[surfaceId];
    if (saved == null || saved.revision != revision) return null;
    // A copy: the renderer owns what it is given.
    return jsonDecode(saved.json) as Map<String, dynamic>;
  }

  @override
  void write(String surfaceId, int revision, Map<String, dynamic> state) {
    final String json;
    try {
      json = jsonEncode(state);
    } catch (_) {
      // Not JSON: nothing this store can keep.
      return;
    }
    final previous = _memory[surfaceId];
    if (previous != null &&
        previous.revision == revision &&
        previous.json == json) {
      return;
    }
    if (utf8.encode(json).length > maxEntryBytes) {
      // Too large to keep: forget it instead of restoring a stale copy.
      _memory.remove(surfaceId);
    } else {
      _memory[surfaceId] = _Saved(revision, json, DateTime.now());
    }
    _dirty.add(surfaceId);
    _timer?.cancel();
    _timer = Timer(debounce, () => unawaited(flush()));
  }

  /// Writes pending changes now.
  Future<void> flush() async {
    _timer?.cancel();
    _timer = null;
    if (_dirty.isEmpty) return;
    final dirty = _dirty.toList();
    _dirty.clear();
    final preferences = await _preferences;
    for (final surfaceId in dirty) {
      final saved = _memory[surfaceId];
      if (saved == null) {
        await preferences.remove('$_prefix$surfaceId');
      } else {
        await preferences.setString('$_prefix$surfaceId', saved.encode());
      }
    }
    await _prune(preferences);
  }

  Future<void> _prune(SharedPreferences preferences) async {
    if (_memory.length <= maxEntries) return;
    final oldestFirst = _memory.entries.toList()
      ..sort((a, b) => a.value.savedAt.compareTo(b.value.savedAt));
    for (final entry in oldestFirst.take(_memory.length - maxEntries)) {
      _memory.remove(entry.key);
      await preferences.remove('$_prefix${entry.key}');
    }
  }

  /// Flushes and stops the timer.
  Future<void> dispose() => flush();
}

class _Saved {
  const _Saved(this.revision, this.json, this.savedAt);

  final int revision;

  /// The state as JSON text.
  final String json;
  final DateTime savedAt;

  String encode() => jsonEncode({
    'r': revision,
    't': savedAt.millisecondsSinceEpoch,
    'd': json,
  });

  static _Saved? decode(String? raw) {
    if (raw == null) return null;
    try {
      final map = jsonDecode(raw);
      if (map is! Map) return null;
      final revision = map['r'];
      final json = map['d'];
      final at = map['t'];
      if (revision is! int || json is! String || at is! int) return null;
      if (jsonDecode(json) is! Map<String, dynamic>) return null;
      return _Saved(revision, json, DateTime.fromMillisecondsSinceEpoch(at));
    } catch (_) {
      return null;
    }
  }
}
