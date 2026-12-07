import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:hermes_android/core/artifacts/html_poster.dart';

/// A valid 1x1 PNG: what a fake capture returns.
final Uint8List kFakePosterPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
);

/// Stands in for the platform capture: counts the capture WebViews it
/// would hold, and the most that ever existed at once.
class FakePosterCapturer implements HtmlPosterCapturer {
  FakePosterCapturer({this.png, this.fail = false, this.hold});

  /// What a capture returns; [kFakePosterPng] when null.
  final Uint8List? png;

  /// Every capture fails (returns null).
  bool fail;

  /// When set, each capture waits for it to complete.
  Completer<void>? hold;

  final List<HtmlPosterRequest> requests = [];
  int live = 0;
  int maxLive = 0;

  @override
  Future<Uint8List?> capture(HtmlPosterRequest request) async {
    requests.add(request);
    live++;
    if (live > maxLive) maxLive = live;
    try {
      final wait = hold;
      if (wait != null) await wait.future;
      return fail ? null : (png ?? kFakePosterPng);
    } finally {
      live--;
    }
  }
}

/// Posters kept in memory, as the file store keeps them on disk.
class MemoryPosterStore implements HtmlPosterStore {
  final Map<String, Uint8List> files = {};

  @override
  Future<Uint8List?> read(HtmlPosterKey key) async => files[key.fileName];

  @override
  Future<void> write(HtmlPosterKey key, Uint8List png) async {
    files[key.fileName] = png;
  }
}

/// A poster service over [capturer] and [store] (fresh ones by default).
HtmlPosterService fakePosterService({
  FakePosterCapturer? capturer,
  HtmlPosterStore? store,
}) => HtmlPosterService(
  capturer: capturer ?? FakePosterCapturer(),
  store: store ?? MemoryPosterStore(),
);
