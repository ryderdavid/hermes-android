import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'mcp_app_binding.dart';
import 'mcp_app_wire.dart';

/// One message the host page passed on from its window, as the native view
/// delivered it.
class McpFrameMessage {
  const McpFrameMessage({
    required this.fromView,
    required this.text,
    this.gestureAgeMs,
  });

  /// The host page saw it come from the view's own frame (`event.source`
  /// was that frame's window). Anything else is dropped.
  final bool fromView;

  /// The message as the view posted it, as JSON text.
  final String text;

  /// Milliseconds since the last real touch in the view, measured natively;
  /// `null` when there has been none.
  final double? gestureAgeMs;
}

/// The thin transport between one MCP App view and the gateway mediator
/// (openspec `mcp-apps-host`, design M8). It forwards what the view posted,
/// then posts the mediator's `reply` unchanged and carries out its `apply`
/// step. It decides nothing itself.
class McpAppRelay {
  McpAppRelay({
    required this.gateway,
    required this.surfaceId,
    required this.post,
    required this.hostContext,
    required this.openLink,
    this.onResize,
    this.onDisplayMode,
  });

  final McpAppsGateway gateway;
  final String surfaceId;

  /// Posts one JSON-RPC message into the view.
  final Future<bool> Function(Map<String, dynamic> message) post;

  /// The host's theme, size, locale and platform, read for each message.
  final Map<String, dynamic> Function() hostContext;

  /// Opens a link the mediator allowed.
  final Future<void> Function(Uri url) openLink;
  final void Function(McpViewResize size)? onResize;
  final void Function(String mode)? onDisplayMode;

  bool _closed = false;

  /// Messages dropped before reaching the gateway (debugging and tests).
  @visibleForTesting
  int dropped = 0;

  /// Forwards [message] and applies the decision. Completes with the
  /// decision, or `null` when the message was dropped here or the call
  /// failed (the view then gets nothing, as for a dropped message).
  Future<McpViewDecision?> handle(McpFrameMessage message) async {
    if (_closed) return null;
    // Only what the view's own frame posted is forwarded (spec "Messages
    // from a view are untrusted", scenario "Forged sender").
    if (!message.fromView) {
      dropped++;
      return null;
    }
    final Object? parsed;
    try {
      parsed = jsonDecode(message.text);
    } catch (_) {
      dropped++;
      return null;
    }
    if (parsed is! Map) {
      dropped++;
      return null;
    }
    final McpViewDecision decision;
    try {
      decision = await gateway.message(
        surfaceId: surfaceId,
        message: Map<String, dynamic>.from(parsed),
        gestureAgeMs: message.gestureAgeMs,
        hostContext: hostContext(),
      );
    } catch (_) {
      return null;
    }
    if (_closed) return decision;
    final reply = decision.reply;
    if (reply != null) await post(reply);
    if (_closed) return decision;
    switch (decision.apply) {
      case McpViewDeliver(:final messages):
        for (final m in messages) {
          if (_closed) break;
          await post(m);
        }
      case McpViewOpenLink(:final url):
        await openLink(url);
      case final McpViewResize size:
        onResize?.call(size);
      case McpViewDisplayMode(:final mode):
        onDisplayMode?.call(mode);
      case null:
        break;
    }
    return decision;
  }

  /// The view is gone: nothing more is posted or applied.
  void close() => _closed = true;
}
