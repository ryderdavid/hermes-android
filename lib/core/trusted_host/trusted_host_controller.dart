import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'trust_tier.dart';
import 'trusted_host_messages.dart';

/// The native side of one trusted host view. Injectable, so widget tests
/// run without a platform view.
abstract class TrustedHostBackend {
  /// The widget that shows the page. Removing it from the tree releases the
  /// native view.
  Widget buildView(BuildContext context);

  /// Loads the bundled page. `false` when the device cannot host it (no
  /// origin-scoped messaging) or the arguments were refused.
  Future<bool> load({
    required String assetPath,
    required String channelId,
    required List<String> allowedTypes,
    required Map<String, String> query,
  });

  /// Posts [json] to the page. `false` when the page is not listening yet.
  Future<bool> send(String json);

  /// Message texts from the page that passed the native gate.
  Stream<String> get rawMessages;

  /// One event per message the native gate dropped.
  Stream<void> get nativeDrops;

  /// The page's process ended; the view shows nothing more.
  Stream<void> get gone;

  Future<void> dispose();
}

/// Owns one trusted host page: which bundled page it is, its channel id, and
/// the validated messages in both directions.
///
/// Create one per host page and keep it above anything that rebuilds on a
/// layout change; a T1 page is shared and kept by `T1HostPool`. [dispose]
/// tears the native view down.
class TrustedHostController {
  TrustedHostController({
    TrustedHostBackend? backend,
    String? channelId,
    this.protocol = const CanvasPageProtocol(),
  }) : backend = backend ?? PlatformTrustedHostBackend(),
       channelId = channelId ?? newChannelId() {
    _validator = TrustedHostMessageValidator(
      channelId: this.channelId,
      protocol: protocol,
    );
    _rawSub = this.backend.rawMessages.listen(_onRaw);
    _dropSub = this.backend.nativeDrops.listen(
      (_) => _validator.noteNativeDrop(),
    );
    _goneSub = this.backend.gone.listen((_) {
      _failed = true;
      _gone = true;
      _notify();
    });
  }

  final TrustedHostBackend backend;

  /// The message types the page may send, and their fields. The native view
  /// is given the same type list.
  final TrustedHostPageProtocol protocol;

  // Not disposed with the controller: a view may still be listening when
  // the controller goes, and has to learn that it went.
  final ValueNotifier<int> _changes = ValueNotifier<int>(0);

  /// Notifies when [failed] or [isDisposed] changes.
  Listenable get changes => _changes;

  void _notify() => _changes.value++;

  /// This document's channel: 256 random bits, base64url. A message without
  /// it is dropped on both sides.
  final String channelId;

  late final TrustedHostMessageValidator _validator;
  late final StreamSubscription<String> _rawSub;
  late final StreamSubscription<void> _dropSub;
  late final StreamSubscription<void> _goneSub;
  final StreamController<TrustedHostMessage> _messages =
      StreamController<TrustedHostMessage>.broadcast();
  bool _disposed = false;
  bool _failed = false;
  bool _loadStarted = false;

  /// Validated messages from the page. Dropped ones never appear.
  Stream<TrustedHostMessage> get messages => _messages.stream;

  /// Dropped inbound messages by reason (debugging and tests).
  Map<TrustedHostDropReason, int> get droppedMessages =>
      Map.unmodifiable(_validator.dropped);

  bool get isDisposed => _disposed;

  /// The page could not be loaded, or its process ended.
  bool get failed => _failed;

  /// The page's renderer process ended (it crashed, or the system took it).
  /// The view shows nothing more; a new controller can load the page again.
  bool get gone => _gone;
  bool _gone = false;

  /// The page has said `ready`. A page kept for reuse (placement rule W3)
  /// does not say it again, so its next user starts at once.
  bool get ready => _ready;
  bool _ready = false;

  static String newChannelId() {
    final random = Random.secure();
    final bytes = List<int>.generate(32, (_) => random.nextInt(256));
    return base64UrlEncode(bytes).replaceAll('=', '');
  }

  /// Loads the bundled page at [assetPath] (a Flutter asset key such as
  /// `assets/canvas/index.html`). [channelId] must be this controller's; it
  /// is a parameter so a call site states which channel it is opening.
  /// [queryParameters] are added to the page URL; `channel` is always set by
  /// the host.
  Future<bool> load(
    String assetPath, {
    required String channelId,
    Map<String, String> queryParameters = const {},
  }) async {
    if (_disposed || _loadStarted || channelId != this.channelId) return false;
    _loadStarted = true;
    var ok = false;
    try {
      ok = await backend.load(
        assetPath: assetPath,
        channelId: channelId,
        allowedTypes: protocol.pageTypes,
        query: Map.of(queryParameters)..remove('channel'),
      );
    } catch (_) {
      ok = false;
    }
    if (!ok && !_disposed) {
      _failed = true;
      _notify();
    }
    return ok;
  }

  /// Sends [message] to the page with `v` and `channel` set. `false` when it
  /// was not sent: no `type`, over the size limit, the page has not said
  /// `ready` yet, or the view is gone.
  Future<bool> send(Map<String, dynamic> message) async {
    if (_disposed || _failed) return false;
    if (message['type'] is! String) return false;
    final String json;
    try {
      json = jsonEncode({
        ...message,
        'v': trustedHostProtocolVersion,
        'channel': channelId,
      });
    } catch (_) {
      return false;
    }
    if (!TrustedHostMessageValidator.withinLimit(json)) return false;
    try {
      return await backend.send(json);
    } catch (_) {
      return false;
    }
  }

  void _onRaw(String raw) {
    if (_disposed) return;
    final message = _validator.validate(raw);
    if (message == null) return;
    if (message.type == 'ready') _ready = true;
    _messages.add(message);
  }

  /// Releases the native view and closes [messages]. The widget showing this
  /// controller stops building the view.
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _notify();
    unawaited(_rawSub.cancel());
    unawaited(_dropSub.cancel());
    unawaited(_goneSub.cancel());
    unawaited(_messages.close());
    unawaited(backend.dispose().catchError((_) {}));
  }
}

/// The Android platform view `hermes/trusted_host_view`
/// (`android/.../trustedhost/TrustedHostWebView.kt`). [dispose] asks the
/// native side to `release` its WebView at once.
class PlatformTrustedHostBackend implements TrustedHostBackend {
  PlatformTrustedHostBackend({this.tier = TrustTier.t1})
    : assert(!tier.isNative, 'T0 is drawn natively and has no WebView');

  static const String viewType = 'hermes/trusted_host_view';

  /// The tier of the pages this view hosts; it chooses the native view's
  /// storage profile (W4). The bundled canvas is T1.
  final TrustTier tier;

  /// What the native view is created with.
  Map<String, Object?> get creationParams => {
    'tier': tier.wire,
    'profile': tier.profileName,
  };

  final Completer<MethodChannel> _channel = Completer<MethodChannel>();
  final StreamController<String> _raw = StreamController<String>.broadcast();
  final StreamController<void> _drops = StreamController<void>.broadcast();
  final StreamController<void> _gone = StreamController<void>.broadcast();
  bool _disposed = false;

  @override
  Stream<String> get rawMessages => _raw.stream;

  @override
  Stream<void> get nativeDrops => _drops.stream;

  @override
  Stream<void> get gone => _gone.stream;

  @override
  Widget buildView(BuildContext context) {
    if (defaultTargetPlatform != TargetPlatform.android) {
      return const SizedBox.shrink();
    }
    return AndroidView(
      viewType: viewType,
      creationParams: creationParams,
      creationParamsCodec: const StandardMessageCodec(),
      onPlatformViewCreated: _onCreated,
      // The page pans, pinches and drags; no ancestor scroll view may take
      // those gestures from it.
      gestureRecognizers: const <Factory<OneSequenceGestureRecognizer>>{
        Factory<OneSequenceGestureRecognizer>(EagerGestureRecognizer.new),
      },
    );
  }

  void _onCreated(int id) {
    if (_channel.isCompleted || _disposed) return;
    final channel = MethodChannel('$viewType/$id');
    channel.setMethodCallHandler((call) async {
      if (_disposed) return;
      switch (call.method) {
        case 'message':
          final text = call.arguments;
          if (text is String) _raw.add(text);
        case 'dropped':
          _drops.add(null);
        case 'gone':
          _gone.add(null);
      }
    });
    _channel.complete(channel);
  }

  @override
  Future<bool> load({
    required String assetPath,
    required String channelId,
    required List<String> allowedTypes,
    required Map<String, String> query,
  }) async {
    final channel = await _channel.future;
    if (_disposed) return false;
    return await channel.invokeMethod<bool>('load', {
          'assetPath': assetPath,
          'channelId': channelId,
          'allowedTypes': allowedTypes,
          'query': query,
        }) ??
        false;
  }

  @override
  Future<bool> send(String json) async {
    if (!_channel.isCompleted || _disposed) return false;
    final channel = await _channel.future;
    return await channel.invokeMethod<bool>('send', {'json': json}) ?? false;
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    if (_channel.isCompleted) {
      final channel = await _channel.future;
      channel.setMethodCallHandler(null);
      // Destroys the WebView now. The platform view itself goes when its
      // widget leaves the tree, which waits for a frame, and no frame is
      // drawn while the app is in the background (W5).
      unawaited(
        channel
            .invokeMethod<bool>('release')
            .then<void>((_) {}, onError: (Object _) {}),
      );
    }
    await _raw.close();
    await _drops.close();
    await _gone.close();
  }
}
