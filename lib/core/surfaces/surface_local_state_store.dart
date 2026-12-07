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
/// payload, the state saved for the old one is not applied to it. State from
/// before the app was recreated for a revision the gateway has since moved
/// past is dropped, and [localChangeNotKept] says so. Entries are
/// bounded in size and number, are not part of a config backup, and are
/// never logged.
class SurfaceLocalStateStore implements SurfaceLocalState {
  SurfaceLocalStateStore({
    required String scope,
    Future<SharedPreferences>? preferences,
    this.debounce = const Duration(milliseconds: 400),
  }) : _prefix = _prefixOf(scope),
       _injected = preferences;

  /// Every key this store writes starts with this.
  static const keyPrefix = 'surface_local_state.';

  /// The largest state kept for one surface, in bytes of JSON.
  static const maxEntryBytes = 32768;

  /// The most surfaces kept per connection; the oldest go first.
  static const maxEntries = 40;

  /// The most bytes kept per connection, over all its surfaces.
  static const maxScopeBytes = 262144;

  /// The most entries kept over every connection. A connection whose
  /// address was edited leaves its old entries behind; this bounds them.
  static const maxEntriesOverall = 120;

  static String _prefixOf(String scope) =>
      '$keyPrefix${base64Url.encode(utf8.encode(scope)).replaceAll('=', '')}.';

  /// The scope of a connection's entries: the identity a chat gives its
  /// surfaces binding.
  static String scopeOf({
    required String baseUrl,
    String? gatewayPrefix,
    String? desktopGatewayUrl,
  }) => '$baseUrl|${gatewayPrefix ?? ''}|${desktopGatewayUrl ?? ''}';

  /// Removes every entry of every connection: the owner turned interactive
  /// cards off.
  static Future<void> clearAll(SharedPreferences preferences) async {
    for (final key in preferences.getKeys().toList()) {
      if (key.startsWith(keyPrefix)) await preferences.remove(key);
    }
  }

  /// Removes the entries of one connection: it was deleted.
  static Future<void> clearScope(
    SharedPreferences preferences,
    String scope,
  ) async {
    final prefix = _prefixOf(scope);
    for (final key in preferences.getKeys().toList()) {
      if (key.startsWith(prefix)) await preferences.remove(key);
    }
  }

  final String _prefix;
  final Future<SharedPreferences>? _injected;

  /// Asked for on first use, so a chat without surfaces never touches it.
  late final Future<SharedPreferences> _preferences =
      _injected ?? SharedPreferences.getInstance();
  final Duration debounce;
  final Map<String, _Saved> _memory = {};

  /// Surfaces whose stored state was dropped in this run, and the revision
  /// that replaced it.
  final Map<String, int> _notKept = {};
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
      final saved = _Saved.decode(preferences.getString(key), restored: true);
      if (saved == null) {
        await preferences.remove(key);
      } else {
        _memory[surfaceId] = saved;
      }
    }
    _loaded = true;
  }

  /// Whether the owner's state on [surfaceId] from before the app was
  /// recreated was dropped because the surface is now at [revision], a newer
  /// one (openspec transcript-placement-and-streaming 8.3). The first call
  /// that finds it drops it; the answer stays true for this run until the
  /// surface gets new state.
  bool localChangeNotKept(String surfaceId, int revision) {
    final saved = _memory[surfaceId];
    if (saved != null && saved.restored && saved.revision < revision) {
      _memory.remove(surfaceId);
      _notKept[surfaceId] = revision;
      _dirty.add(surfaceId);
      _timer?.cancel();
      _timer = Timer(debounce, () => unawaited(flush()));
    }
    return _notKept[surfaceId] == revision;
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
    _notKept.remove(surfaceId);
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

  /// Forgets what was entered on [surfaceId]: the surface was answered,
  /// closed or removed, so there is nothing left to restore it into.
  void remove(String surfaceId) {
    // Marked dirty even when nothing is in memory: a copy stored by an
    // earlier run has to go too.
    _memory.remove(surfaceId);
    _dirty.add(surfaceId);
    _timer?.cancel();
    _timer = Timer(debounce, () => unawaited(flush()));
  }

  /// Forgets everything of this connection, in memory and in storage.
  Future<void> clear() async {
    _timer?.cancel();
    _timer = null;
    _memory.clear();
    _dirty.clear();
    final preferences = await _preferences;
    for (final key in preferences.getKeys().toList()) {
      if (key.startsWith(_prefix)) await preferences.remove(key);
    }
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
    final oldestFirst = _memory.entries.toList()
      ..sort((a, b) => a.value.savedAt.compareTo(b.value.savedAt));
    var count = oldestFirst.length;
    var bytes = oldestFirst.fold<int>(
      0,
      (sum, entry) => sum + entry.value.json.length,
    );
    for (final entry in oldestFirst) {
      if (count <= maxEntries && bytes <= maxScopeBytes) break;
      _memory.remove(entry.key);
      await preferences.remove('$_prefix${entry.key}');
      count--;
      bytes -= entry.value.json.length;
    }
    await _pruneOverall(preferences);
  }

  /// Bounds what every connection together keeps: the oldest entries of
  /// other connections go first.
  Future<void> _pruneOverall(SharedPreferences preferences) async {
    final keys = [
      for (final key in preferences.getKeys())
        if (key.startsWith(keyPrefix)) key,
    ];
    if (keys.length <= maxEntriesOverall) return;
    final dated = <(String, int)>[];
    for (final key in keys) {
      final saved = _Saved.decode(preferences.getString(key));
      if (saved == null) {
        await preferences.remove(key);
      } else {
        dated.add((key, saved.savedAt.millisecondsSinceEpoch));
      }
    }
    dated.sort((a, b) => a.$2.compareTo(b.$2));
    for (final (key, _) in dated.take(
      dated.length > maxEntriesOverall ? dated.length - maxEntriesOverall : 0,
    )) {
      await preferences.remove(key);
      if (key.startsWith(_prefix)) {
        _memory.remove(key.substring(_prefix.length));
      }
    }
  }

  /// Flushes and stops the timer.
  Future<void> dispose() => flush();
}

class _Saved {
  const _Saved(this.revision, this.json, this.savedAt, {this.restored = false});

  final int revision;

  /// Read from storage: written before the app was recreated.
  final bool restored;

  /// The state as JSON text.
  final String json;
  final DateTime savedAt;

  String encode() => jsonEncode({
    'r': revision,
    't': savedAt.millisecondsSinceEpoch,
    'd': json,
  });

  static _Saved? decode(String? raw, {bool restored = false}) {
    if (raw == null) return null;
    try {
      final map = jsonDecode(raw);
      if (map is! Map) return null;
      final revision = map['r'];
      final json = map['d'];
      final at = map['t'];
      if (revision is! int || json is! String || at is! int) return null;
      if (jsonDecode(json) is! Map<String, dynamic>) return null;
      return _Saved(
        revision,
        json,
        DateTime.fromMillisecondsSinceEpoch(at),
        restored: restored,
      );
    } catch (_) {
      return null;
    }
  }
}
