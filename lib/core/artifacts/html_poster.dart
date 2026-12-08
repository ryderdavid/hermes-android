import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import '../utils/html_artifact_preview.dart';

/// Static posters of HTML artifacts for the transcript (openspec
/// `transcript-placement-and-streaming` P1, placement rule W1): the chat
/// list shows a picture of a document's first screen and holds no live
/// WebView. A poster is captured once, in an offscreen WebView with the
/// same sandbox and policy as the live view, and cached by the document's
/// content hash, the width it was drawn at and the appearance.

/// Inline widths are rounded up to this step, so a bubble a few dp wider
/// or narrower reuses the poster.
const double kPosterWidthStep = 16;

/// The longest a capture may take, page load included.
const Duration kPosterCaptureTimeout = Duration(seconds: 3);

/// The longest a bundled page's capture may take: the Vega-Lite page parses
/// about 800 KB of script before it draws.
const Duration kTrustedPosterCaptureTimeout = Duration(seconds: 6);

/// [width] rounded up to the poster width bucket.
double posterWidthBucket(double width) =>
    (width / kPosterWidthStep).ceilToDouble() * kPosterWidthStep;

/// The content hash a [HtmlPosterKey] names a document by.
String posterContentHash(Uint8List bytes) => sha256.convert(bytes).toString();

/// Which poster: one document, drawn at one width, in one appearance.
@immutable
class HtmlPosterKey {
  const HtmlPosterKey({
    required this.contentHash,
    required this.width,
    required this.pixelRatio,
    required this.scheme,
  });

  /// [bytes] hashed, at [width] (already bucketed) and [pixelRatio].
  factory HtmlPosterKey.of(
    Uint8List bytes, {
    required double width,
    required double pixelRatio,
    required ArtifactColorScheme scheme,
  }) => HtmlPosterKey(
    contentHash: posterContentHash(bytes),
    width: width.round(),
    pixelRatio: (pixelRatio * 100).round(),
    scheme: scheme,
  );

  final String contentHash;

  /// Bucketed logical width in dp.
  final int width;

  /// Device pixel ratio times 100: a Fold's two screens can differ.
  final int pixelRatio;
  final ArtifactColorScheme scheme;

  /// The cache file name: only hex, digits and a scheme literal.
  String get fileName => '$contentHash-w$width-p$pixelRatio-${scheme.name}.png';

  @override
  bool operator ==(Object other) =>
      other is HtmlPosterKey &&
      other.contentHash == contentHash &&
      other.width == width &&
      other.pixelRatio == pixelRatio &&
      other.scheme == scheme;

  @override
  int get hashCode => Object.hash(contentHash, width, pixelRatio, scheme);
}

/// What one capture draws: the served document, at [width] x [height]
/// logical pixels, over [background].
@immutable
class HtmlPosterRequest {
  const HtmlPosterRequest({
    required this.html,
    required this.width,
    required this.height,
    required this.background,
  }) : trustedPage = null;

  /// A poster of a bundled T1 page (a Vega-Lite view, C3-D9a) instead of a
  /// document: the page is loaded in an offscreen trusted host view, in the
  /// T1 profile, and drawn once it answers [TrustedPosterPage.message] with
  /// `rendered`; an `error` fails the capture.
  const HtmlPosterRequest.trusted({
    required TrustedPosterPage this.trustedPage,
    required this.width,
    required this.height,
    required this.background,
  }) : html = '';

  /// The document exactly as the live view loads it ([serveArtifactHtml]).
  final String html;

  /// Set for a bundled page's poster; [html] is then empty.
  final TrustedPosterPage? trustedPage;
  final double width;
  final double height;
  final Color background;
}

/// Which bundled page a trusted poster loads and what it is told.
@immutable
class TrustedPosterPage {
  const TrustedPosterPage({
    required this.assetPath,
    required this.allowedTypes,
    required this.message,
  });

  /// The page's Flutter asset key, such as `assets/vega_lite/index.html`.
  final String assetPath;

  /// The message types the page may send (its protocol).
  final List<String> allowedTypes;

  /// Sent once the page says `ready`; the native side adds `v` and the
  /// channel.
  final Map<String, dynamic> message;
}

/// Draws one poster in an offscreen WebView and destroys the WebView;
/// returns PNG bytes, or null when the capture failed or timed out.
abstract interface class HtmlPosterCapturer {
  Future<Uint8List?> capture(HtmlPosterRequest request);
}

/// How often a capture the native side answers `busy` is asked again.
const int kPosterBusyAttempts = 15;

/// The wait between `busy` replies: at most 4.5 s of waiting in all,
/// inside the service's guard.
const Duration kPosterBusyRetryDelay = Duration(milliseconds: 300);

/// The Android capture (`HtmlPosterCapture.kt`).
class PlatformHtmlPosterCapturer implements HtmlPosterCapturer {
  const PlatformHtmlPosterCapturer({
    this.busyRetryDelay = kPosterBusyRetryDelay,
  });

  /// The wait between `busy` replies; tests shorten it.
  final Duration busyRetryDelay;

  static const _channel = MethodChannel(
    'com.hermesagent.hermes_android/html_poster',
  );

  @override
  Future<Uint8List?> capture(HtmlPosterRequest request) async {
    final page = request.trustedPage;
    try {
      if (page != null) {
        return await _invokeWhileBusy('captureTrusted', {
          'assetPath': page.assetPath,
          'allowedTypes': page.allowedTypes,
          'message': jsonEncode(page.message),
          'width': request.width,
          'height': request.height,
          'background': request.background.toARGB32(),
          'timeoutMs': kTrustedPosterCaptureTimeout.inMilliseconds,
        });
      }
      return await _invokeWhileBusy('capture', {
        'html': request.html,
        'width': request.width,
        'height': request.height,
        'background': request.background.toARGB32(),
        'timeoutMs': kPosterCaptureTimeout.inMilliseconds,
      });
    } on Exception {
      // No platform capture (tests, other platforms) or a refused one.
      return null;
    }
  }

  /// The native side draws one page at a time, and a mock's poster strip
  /// (`captureStudio`) holds it outside this service's queue: a `busy`
  /// reply is asked again shortly, as the strip's own capture does. Any
  /// other refusal, or `busy` past [kPosterBusyAttempts], fails the
  /// capture.
  Future<Uint8List?> _invokeWhileBusy(
    String method,
    Map<String, Object?> arguments,
  ) async {
    for (var attempt = 0; attempt < kPosterBusyAttempts; attempt++) {
      try {
        return await _channel.invokeMethod<Uint8List>(method, arguments);
      } on PlatformException catch (e) {
        if (e.code != 'busy') return null;
        await Future<void>.delayed(busyRetryDelay);
      }
    }
    return null;
  }
}

/// Where captured posters are kept between runs. A derived cache: losing
/// it costs only another capture.
abstract interface class HtmlPosterStore {
  Future<Uint8List?> read(HtmlPosterKey key);
  Future<void> write(HtmlPosterKey key, Uint8List png);
}

/// PNG files under the app cache directory.
class FileHtmlPosterStore implements HtmlPosterStore {
  FileHtmlPosterStore({Future<Directory> Function()? root})
    : _root = root ?? getTemporaryDirectory;

  final Future<Directory> Function() _root;
  Future<Directory>? _dir;

  Future<Directory> get _directory => _dir ??= () async {
    final dir = Directory('${(await _root()).path}/html_posters');
    await dir.create(recursive: true);
    return dir;
  }();

  @override
  Future<Uint8List?> read(HtmlPosterKey key) async {
    try {
      final file = File('${(await _directory).path}/${key.fileName}');
      if (!await file.exists()) return null;
      return await file.readAsBytes();
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> write(HtmlPosterKey key, Uint8List png) async {
    try {
      final dir = await _directory;
      final temp = File('${dir.path}/${key.fileName}.part');
      await temp.writeAsBytes(png, flush: true);
      await temp.rename('${dir.path}/${key.fileName}');
    } catch (_) {
      // Best effort: the poster stays in memory for this run.
    }
  }
}

/// Finds or captures posters. Captures run one at a time, in the order
/// they were asked for, so at most one capture WebView exists.
class HtmlPosterService {
  HtmlPosterService({
    this.capturer = const PlatformHtmlPosterCapturer(),
    HtmlPosterStore? store,
    this.memoryEntries = 24,
  }) : _store = store ?? FileHtmlPosterStore();

  /// The app's service. Tests replace it with [debugInstance].
  static HtmlPosterService get instance => _instance ??= HtmlPosterService();
  static HtmlPosterService? _instance;

  @visibleForTesting
  static set debugInstance(HtmlPosterService? service) => _instance = service;

  final HtmlPosterCapturer capturer;
  final HtmlPosterStore _store;
  final int memoryEntries;

  final LinkedHashMap<HtmlPosterKey, Uint8List> _memory = LinkedHashMap();
  final Map<HtmlPosterKey, Future<Uint8List?>> _pending = {};

  /// Who still wants each pending poster; see [poster].
  final Map<HtmlPosterKey, List<bool Function()>> _interest = {};

  /// Keys whose capture failed this run: not retried until restart, so a
  /// page that never draws does not create a WebView each time it scrolls
  /// into view.
  final Set<HtmlPosterKey> _failed = {};

  /// Captures waiting for their turn; [_capturing] while one runs.
  final Queue<Future<void> Function()> _captures = Queue();
  bool _capturing = false;

  /// The poster for [key] if it is already in memory.
  Uint8List? peek(HtmlPosterKey key) {
    final png = _memory.remove(key);
    if (png != null) _memory[key] = png;
    return png;
  }

  /// Whether a capture for [key] already failed this run.
  bool hasFailed(HtmlPosterKey key) => _failed.contains(key);

  /// The poster for [key]: from memory, the store, or a new capture of
  /// [request]. [wanted] is asked again when the capture's turn comes; a
  /// card that went away or changed key no longer needs it, and nothing is
  /// captured. Null when the capture failed or was not wanted any more.
  Future<Uint8List?> poster(
    HtmlPosterKey key, {
    required HtmlPosterRequest Function() request,
    bool Function()? wanted,
  }) {
    final hit = peek(key);
    if (hit != null) return SynchronousFuture(hit);
    if (_failed.contains(key)) return SynchronousFuture(null);
    (_interest[key] ??= []).add(wanted ?? () => true);
    return _pending[key] ??= _find(key, request).whenComplete(() {
      _pending.remove(key);
      _interest.remove(key);
    });
  }

  Future<Uint8List?> _find(
    HtmlPosterKey key,
    HtmlPosterRequest Function() request,
  ) async {
    bool wanted() => _interest[key]?.any((asks) => asks()) ?? false;
    final stored = await _store.read(key);
    if (stored != null && stored.isNotEmpty) return _remember(key, stored);
    final turn = Completer<Uint8List?>();
    _captures.add(() async {
      if (!wanted()) {
        turn.complete(null);
        return;
      }
      Uint8List? png;
      try {
        // The platform side enforces the timeout and destroys its WebView;
        // this only guards against a reply that never comes.
        png = await capturer
            .capture(request())
            .timeout(kTrustedPosterCaptureTimeout * 2, onTimeout: () => null);
      } catch (_) {
        png = null;
      }
      turn.complete(png);
    });
    unawaited(_runCaptures());
    final png = await turn.future;
    if (png == null || png.isEmpty) {
      if (wanted()) _failed.add(key);
      return null;
    }
    unawaited(_store.write(key, png));
    return _remember(key, png);
  }

  /// Runs queued captures one after another.
  Future<void> _runCaptures() async {
    if (_capturing) return;
    _capturing = true;
    try {
      while (_captures.isNotEmpty) {
        await _captures.removeFirst()();
      }
    } finally {
      _capturing = false;
    }
  }

  Uint8List _remember(HtmlPosterKey key, Uint8List png) {
    _memory.remove(key);
    _memory[key] = png;
    while (_memory.length > memoryEntries) {
      _memory.remove(_memory.keys.first);
    }
    return png;
  }
}
