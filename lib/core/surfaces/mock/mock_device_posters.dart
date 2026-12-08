import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import 'mock_wire.dart';

/// Posters a mock's card draws on the phone when the Mac's are missing
/// (openspec `mock-studio` MS8a). The Mac's posters stay primary: the phone
/// draws its own strip only when `ui.mock.posters` has not said `ready`
/// within [kMockPosterWait], when the gateway says posters are unavailable,
/// or when a poster cannot be fetched. It renders the mock off screen in the
/// bundled Studio poster page (the page the Mac's worker loads), keeps the
/// strip on the device and never sends it to the gateway.

/// How long a card waits for the Mac's posters before drawing its own. The
/// Mac's worker renders the first pack's three posters one after another
/// in a few seconds once a revision is stored; ten seconds covers that with
/// room to spare, and is short enough that the owner is not left reading
/// the text fallback.
const Duration kMockPosterWait = Duration(seconds: 10);

/// The poster states, in the strip's order.
const List<String> mockPosterStates = ['populated', 'empty', 'error'];

/// The Mac poster's size in CSS px (hermes-agent `mock_posters.py`).
const double mockPosterWidth = 412;
const double mockPosterHeight = 892;

/// The page the strip is drawn from, beside its generated data.
const mockPosterPageAsset = 'assets/mock_studio/poster.html';
const mockPosterDataFile = 'poster-data.js';

/// Draws a mock's strip: one PNG per [mockPosterStates] of [pack] at
/// compact width, or `null` when any of them failed.
abstract interface class MockPosterCapturer {
  Future<List<Uint8List>?> captureStrip({
    required List<dynamic> tree,
    required List<dynamic> rules,
    required String pack,
  });
}

/// The `poster-data.js` the page reads: JSON, never markup, with every
/// non-ASCII character escaped as the Mac's worker writes it.
String mockPosterData({
  required List<dynamic> tree,
  required List<dynamic> rules,
  required String pack,
  required String state,
}) {
  final json = jsonEncode({
    'tree': tree,
    'rules': rules,
    'pack': pack,
    'state': state,
    'width_class': 'compact',
  });
  final ascii = StringBuffer();
  for (final unit in json.codeUnits) {
    ascii.write(
      unit < 0x80
          ? String.fromCharCode(unit)
          : '\\u${unit.toRadixString(16).padLeft(4, '0')}',
    );
  }
  return 'window.HERMES_MOCK_POSTER = $ascii;\n';
}

/// The Android capture (`HtmlPosterCapture.kt`, `captureStudio`).
class PlatformMockPosterCapturer implements MockPosterCapturer {
  const PlatformMockPosterCapturer();

  static const _channel = MethodChannel(
    'com.hermesagent.hermes_android/html_poster',
  );

  /// The native side enforces this per poster and destroys its WebView.
  static const _timeout = Duration(seconds: 6);

  @override
  Future<List<Uint8List>?> captureStrip({
    required List<dynamic> tree,
    required List<dynamic> rules,
    required String pack,
  }) async {
    final strip = <Uint8List>[];
    for (final state in mockPosterStates) {
      final png = await _capture(
        mockPosterData(tree: tree, rules: rules, pack: pack, state: state),
      );
      if (png == null || png.isEmpty) return null;
      strip.add(png);
    }
    return strip;
  }

  Future<Uint8List?> _capture(String data) async {
    // The capture draws one page at a time; an HTML artifact's poster may
    // hold it for a moment.
    for (var attempt = 0; attempt < 20; attempt++) {
      try {
        return await _channel
            .invokeMethod<Uint8List>('captureStudio', {
              'page': mockPosterPageAsset,
              'files': {mockPosterDataFile: data},
              'width': mockPosterWidth,
              'height': mockPosterHeight,
              'pixelRatio': 1.0,
              // The page is transparent; the Mac's screenshot is on white.
              'background': 0xFFFFFFFF,
              'timeoutMs': _timeout.inMilliseconds,
            })
            .timeout(_timeout * 2, onTimeout: () => null);
      } on PlatformException catch (e) {
        if (e.code != 'busy') return null;
        await Future<void>.delayed(const Duration(milliseconds: 300));
      } on Exception {
        // No platform capture (tests, other platforms).
        return null;
      }
    }
    return null;
  }
}

/// Which strip: one fragment in one pack at one pack version, compact
/// width, keyed like the Mac's posters, so each mock revision has its own.
String mockPosterStripKey({
  required List<dynamic> tree,
  required List<dynamic> rules,
  required String pack,
}) {
  final key = jsonEncode([
    tree,
    rules,
    pack,
    mockPackVersions[pack],
    'compact',
  ]);
  return sha256.convert(utf8.encode(key)).toString();
}

/// Where captured strips are kept between runs. A derived cache: losing it
/// costs only another capture.
abstract interface class MockPosterStripStore {
  Future<List<Uint8List>?> read(String key);
  Future<void> write(String key, List<Uint8List> strip);
}

/// PNG files under the app cache directory, one per state.
class FileMockPosterStripStore implements MockPosterStripStore {
  FileMockPosterStripStore({Future<Directory> Function()? root})
    : _root = root ?? getTemporaryDirectory;

  final Future<Directory> Function() _root;
  Future<Directory>? _dir;

  Future<Directory> get _directory => _dir ??= () async {
    final dir = Directory('${(await _root()).path}/mock_posters');
    await dir.create(recursive: true);
    return dir;
  }();

  @override
  Future<List<Uint8List>?> read(String key) async {
    try {
      final dir = await _directory;
      final strip = <Uint8List>[];
      for (final state in mockPosterStates) {
        final file = File('${dir.path}/$key-$state.png');
        if (!await file.exists()) return null;
        strip.add(await file.readAsBytes());
      }
      return strip;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> write(String key, List<Uint8List> strip) async {
    try {
      final dir = await _directory;
      for (var i = 0; i < mockPosterStates.length; i++) {
        final name = '${dir.path}/$key-${mockPosterStates[i]}.png';
        final temp = File('$name.part');
        await temp.writeAsBytes(strip[i], flush: true);
        await temp.rename(name);
      }
    } catch (_) {
      // Best effort: the strip stays in memory for this run.
    }
  }
}

/// The phone's own strips for one chat's mocks: when to draw them, and
/// where they are kept.
class MockDevicePosters {
  MockDevicePosters({
    this.capturer = const PlatformMockPosterCapturer(),
    MockPosterStripStore? store,
    this.wait = kMockPosterWait,
  }) : store = store ?? FileMockPosterStripStore();

  final MockPosterCapturer capturer;
  final MockPosterStripStore store;
  final Duration wait;

  /// Runs when a strip became available. Set by the chat's mock binding.
  void Function()? onChanged;

  /// Logs a strip that could not be drawn.
  void Function(String surfaceId)? onFailed;

  final Map<String, List<Uint8List>> _strips = {};

  /// What each mock's card asked for last: its strip key.
  final Map<String, String> _wanted = {};
  final Map<String, ({List<dynamic> tree, List<dynamic> rules, String pack})>
  _fragments = {};

  /// Keys looked up in [store] already, captured or being captured, and
  /// whose capture failed this run (not retried until restart).
  final Set<String> _looked = {};
  final Set<String> _wantCapture = {};
  final Set<String> _capturing = {};
  final Set<String> _failed = {};

  /// Mocks whose Mac poster could not be fetched, by strip key.
  final Set<String> _fetchFailed = {};
  final Map<String, Timer> _timers = {};
  Future<void>? _queue;
  bool _disposed = false;

  /// The phone's strip for [surfaceId] at this fragment, if it has one, and
  /// arms the triggers: a card whose Mac posters are [macStatus] `pending`
  /// waits [wait] for them; `unavailable`, or `ready` without a full strip
  /// ([macStripMissing]), draws at once.
  List<Uint8List>? stripFor({
    required String surfaceId,
    required List<dynamic> tree,
    required List<dynamic> rules,
    required String pack,
    required String macStatus,
    required bool macStripMissing,
  }) {
    final key = mockPosterStripKey(tree: tree, rules: rules, pack: pack);
    if (_wanted[surfaceId] != key) {
      _timers.remove(surfaceId)?.cancel();
      _wanted[surfaceId] = key;
      _fragments[surfaceId] = (tree: tree, rules: rules, pack: pack);
    }
    final have = _strips[key];
    if (have != null) return have;
    final macReady =
        macStatus == 'ready' && !macStripMissing && !_fetchFailed.contains(key);
    if (macReady) {
      // The Mac's posters are here: no capture for this card.
      _timers.remove(surfaceId)?.cancel();
      return null;
    }
    if (macStatus == 'pending' && !_fetchFailed.contains(key)) {
      _lookUp(surfaceId, key);
      _timers.putIfAbsent(
        surfaceId,
        () => Timer(wait, () {
          _timers.remove(surfaceId);
          if (_wanted[surfaceId] == key) _capture(surfaceId, key);
        }),
      );
    } else {
      _capture(surfaceId, key);
    }
    return null;
  }

  /// A Mac poster of [surfaceId] could not be fetched: draw its strip now.
  void macPosterFailed(String surfaceId) {
    final key = _wanted[surfaceId];
    if (key == null) return;
    _fetchFailed.add(key);
    _timers.remove(surfaceId)?.cancel();
    _capture(surfaceId, key);
  }

  void _capture(String surfaceId, String key) {
    _wantCapture.add(key);
    _lookUp(surfaceId, key);
  }

  /// Reads [key]'s strip from [store]; if it is not there and a capture is
  /// wanted by then, draws it. One lookup or capture at a time.
  void _lookUp(String surfaceId, String key) {
    if (_strips.containsKey(key) || _failed.contains(key)) return;
    // A lookup in flight checks [_wantCapture] once it has read the store.
    if (_capturing.contains(key)) return;
    final firstLook = _looked.add(key);
    if (!firstLook && !_wantCapture.contains(key)) return;
    _capturing.add(key);
    final fragment = _fragments[surfaceId]!;
    _queue = (_queue ?? Future<void>.value()).then((_) async {
      try {
        if (_disposed) return;
        var strip = firstLook ? await store.read(key) : null;
        if (strip == null && _wantCapture.contains(key) && !_disposed) {
          strip = await capturer.captureStrip(
            tree: fragment.tree,
            rules: fragment.rules,
            pack: fragment.pack,
          );
          if (strip != null && strip.length == mockPosterStates.length) {
            unawaited(store.write(key, strip));
          } else {
            strip = null;
            _failed.add(key);
            onFailed?.call(surfaceId);
          }
        }
        if (strip != null && !_disposed) {
          _strips[key] = strip;
          onChanged?.call();
        }
      } catch (_) {
        _failed.add(key);
      } finally {
        _capturing.remove(key);
      }
    });
  }

  void dispose() {
    _disposed = true;
    for (final timer in _timers.values) {
      timer.cancel();
    }
    _timers.clear();
  }
}
