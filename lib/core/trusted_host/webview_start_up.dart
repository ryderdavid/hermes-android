import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// How a request to start the WebView provider ended.
enum WebViewStartUpResult {
  /// The provider was started in the background
  /// (`WebViewCompat.startUpWebView`).
  started,

  /// This device's WebView cannot start in the background. Nothing was
  /// done: the first WebView is created the ordinary way when it opens.
  unsupported,

  /// Start-up was asked for and failed. As for [unsupported], the first
  /// WebView is created the ordinary way.
  failed,
}

/// Starts the WebView provider once per process, off the UI thread, when a
/// surface whose workspace is a WebView first becomes visible (placement
/// rule W2, transcript-placement-and-streaming task 2.2). Nothing calls it
/// at launch, so an app that never shows such a surface never pays for it.
///
/// The native side is `android/.../trustedhost/WebViewStartUp.kt`. It
/// creates no WebView: the chat list still holds none (W1).
class WebViewStartUp {
  WebViewStartUp({MethodChannel? channel, bool? supportedPlatform})
    : _channel = channel ?? defaultChannel,
      // ignore: prefer_initializing_formals
      _supportedPlatform = supportedPlatform;

  static const MethodChannel defaultChannel = MethodChannel(
    'com.hermesagent.hermes_android/webview_startup',
  );

  /// The app's one instance. Tests replace it.
  static WebViewStartUp instance = WebViewStartUp();

  final MethodChannel _channel;
  final bool? _supportedPlatform;
  Future<WebViewStartUpResult>? _request;

  /// Whether start-up was asked for in this process.
  bool get requested => _request != null;

  /// Asks for start-up the first time; later calls return the same answer
  /// and send nothing.
  Future<WebViewStartUpResult> ensureStarted() => _request ??= _startUp();

  Future<WebViewStartUpResult> _startUp() async {
    final android =
        _supportedPlatform ?? defaultTargetPlatform == TargetPlatform.android;
    if (!android) return WebViewStartUpResult.unsupported;
    try {
      final answer = await _channel.invokeMethod<String>('startUp');
      return switch (answer) {
        'started' => WebViewStartUpResult.started,
        'unsupported' => WebViewStartUpResult.unsupported,
        _ => WebViewStartUpResult.failed,
      };
    } on MissingPluginException {
      // No native side (widget tests): nothing to warm.
      return WebViewStartUpResult.unsupported;
    } on PlatformException {
      return WebViewStartUpResult.failed;
    }
  }
}

/// Wraps the transcript preview of a surface whose workspace is a WebView.
/// After the frame that first lays it out, it asks [WebViewStartUp] to warm
/// the provider, so the page is quicker to open when the owner taps.
class WebViewWarmUp extends StatefulWidget {
  const WebViewWarmUp({required this.child, this.startUp, super.key});

  final Widget child;

  /// Defaults to [WebViewStartUp.instance].
  final WebViewStartUp? startUp;

  @override
  State<WebViewWarmUp> createState() => _WebViewWarmUpState();
}

class _WebViewWarmUpState extends State<WebViewWarmUp> {
  @override
  void initState() {
    super.initState();
    final startUp = widget.startUp ?? WebViewStartUp.instance;
    if (startUp.requested) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(startUp.ensureStarted());
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
