import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../trusted_host/trust_tier.dart';
import 'mcp_app_relay.dart';
import 'mcp_app_wire.dart';

/// The native side of one MCP App view (`McpAppWebView.kt`). Injectable,
/// so widget tests run without a platform view.
abstract class McpAppViewBackend {
  /// The widget that shows the view. Removing it from the tree releases the
  /// native view.
  Widget buildView(BuildContext context);

  /// Loads [html] (from `ui.mcp.resource`) into the view's isolated frame
  /// under [csp]. `false` when the device cannot host it.
  Future<bool> load({
    required String html,
    required McpAppCsp csp,
    required String channelId,
  });

  /// Posts one JSON-RPC message (as JSON text) into the view's frame.
  Future<bool> post(String json);

  /// What the host page passed on, after the native gate.
  Stream<McpFrameMessage> get messages;

  /// The view's process ended; it shows nothing more.
  Stream<void> get gone;

  Future<void> dispose();
}

/// A fresh channel id: 256 random bits, base64url.
String newMcpAppChannelId() {
  final random = Random.secure();
  return base64UrlEncode(
    List<int>.generate(32, (_) => random.nextInt(256)),
  ).replaceAll('=', '');
}

/// The Android platform view `hermes/mcp_app_view`: a fresh WebView per
/// view in the T3 storage profile (placement rules W3, W4), never reused.
/// [dispose] asks the native side to destroy it at once.
class PlatformMcpAppViewBackend implements McpAppViewBackend {
  PlatformMcpAppViewBackend();

  static const String viewType = 'hermes/mcp_app_view';

  /// MCP App views are third-party code.
  static const TrustTier tier = TrustTier.t3;

  final Completer<MethodChannel> _channel = Completer<MethodChannel>();
  final StreamController<McpFrameMessage> _messages =
      StreamController<McpFrameMessage>.broadcast();
  final StreamController<void> _gone = StreamController<void>.broadcast();
  bool _disposed = false;

  @override
  Stream<McpFrameMessage> get messages => _messages.stream;

  @override
  Stream<void> get gone => _gone.stream;

  @override
  Widget buildView(BuildContext context) {
    if (defaultTargetPlatform != TargetPlatform.android) {
      return const SizedBox.shrink();
    }
    return AndroidView(
      viewType: viewType,
      creationParams: {'tier': tier.wire, 'profile': tier.profileName},
      creationParamsCodec: const StandardMessageCodec(),
      onPlatformViewCreated: _onCreated,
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
          final args = call.arguments;
          if (args is! Map) return;
          final text = args['text'];
          final age = args['gestureAgeMs'];
          if (text is! String) return;
          _messages.add(
            McpFrameMessage(
              fromView: args['fromView'] == true,
              text: text,
              gestureAgeMs: age is num ? age.toDouble() : null,
            ),
          );
        case 'gone':
          _gone.add(null);
      }
    });
    _channel.complete(channel);
  }

  @override
  Future<bool> load({
    required String html,
    required McpAppCsp csp,
    required String channelId,
  }) async {
    final channel = await _channel.future;
    if (_disposed) return false;
    return await channel.invokeMethod<bool>('load', {
          'html': html,
          'csp': csp.toJson(),
          'channelId': channelId,
        }) ??
        false;
  }

  @override
  Future<bool> post(String json) async {
    if (!_channel.isCompleted || _disposed) return false;
    final channel = await _channel.future;
    return await channel.invokeMethod<bool>('post', {'json': json}) ?? false;
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    if (_channel.isCompleted) {
      final channel = await _channel.future;
      channel.setMethodCallHandler(null);
      unawaited(
        channel
            .invokeMethod<bool>('release')
            .then<void>((_) {}, onError: (Object _) {}),
      );
    }
    await _messages.close();
    await _gone.close();
  }
}
