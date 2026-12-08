import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../services/desktop_gateway_client.dart';
import '../../services/ws_client.dart' show JsonRpcError;
import 'mcp_app_wire.dart';

/// The gateway calls an MCP App host makes for one chat (hermes-agent
/// `docs/ui-surfaces.md` §14a). [DesktopMcpAppsGateway] is the real one;
/// tests pass a fake. A refusal is a `JsonRpcError` with the gateway's code.
abstract class McpAppsGateway {
  /// The gateway advertised `ui.mcp_apps` on this connection.
  bool get mcpAppsSupported;

  /// Notifies when [mcpAppsSupported] may have changed.
  Listenable? get supportChanges;

  /// `ui.mcp.resource`: the view document, or why the text is shown.
  Future<McpResourceResult> resource(String surfaceId);

  /// `ui.mcp.message`: a message the view posted, exactly as posted, with
  /// the time since the last real gesture in that view.
  Future<McpViewDecision> message({
    required String surfaceId,
    required Map<String, dynamic> message,
    required double? gestureAgeMs,
    required Map<String, dynamic> hostContext,
  });

  /// `ui.mcp.hosts`: whether `Hermes.app` is attached.
  Future<bool> desktopAttached();

  /// `ui.mcp.open_on_desktop`. Throws 4090 when no desktop host is
  /// attached, 4004 when the surface is not this session's.
  Future<void> openOnDesktop(String surfaceId);
}

/// [McpAppsGateway] over a chat's [DesktopGatewayClient].
class DesktopMcpAppsGateway implements McpAppsGateway {
  DesktopMcpAppsGateway(this._client, {required this.sessionId});

  final DesktopGatewayClient _client;
  final String sessionId;

  /// A view's tool call can wait for the owner's approval this long.
  static const messageTimeout = Duration(minutes: 10);

  @override
  bool get mcpAppsSupported => _client.capabilities.uiMcpApps;

  @override
  Listenable get supportChanges => _client.capabilities;

  @override
  Future<McpResourceResult> resource(String surfaceId) async =>
      McpResourceResult.parse(
        await _client.mcpAppCall(sessionId, McpAppRpc.resource, {
          'surface_id': surfaceId,
        }),
      );

  @override
  Future<McpViewDecision> message({
    required String surfaceId,
    required Map<String, dynamic> message,
    required double? gestureAgeMs,
    required Map<String, dynamic> hostContext,
  }) async => McpViewDecision.parse(
    await _client.mcpAppCall(sessionId, McpAppRpc.message, {
      'surface_id': surfaceId,
      'message': message,
      'gesture_age_ms': gestureAgeMs,
      'host_context': hostContext,
    }, timeout: messageTimeout),
  );

  @override
  Future<bool> desktopAttached() async {
    final result = await _client.mcpAppCall(sessionId, McpAppRpc.hosts, {});
    return result['desktop_attached'] == true;
  }

  @override
  Future<void> openOnDesktop(String surfaceId) async {
    await _client.mcpAppCall(sessionId, McpAppRpc.openOnDesktop, {
      'surface_id': surfaceId,
    });
  }
}

/// How "Open on the Mac" ended.
enum McpOpenOnDesktopOutcome {
  /// The gateway pushed the view to `Hermes.app`.
  sent,

  /// No desktop host was attached when the request arrived.
  noDesktop,

  /// Refused for another reason, or no answer came back.
  failed,
}

/// The chat's MCP App views (openspec `mcp-apps-host`, design M3, M8, M9):
/// whether a desktop host is attached, the views on screen, and "Open on
/// the Mac". It holds no policy: every view message is the mediator's.
class ChatMcpAppBinding extends ChangeNotifier {
  ChatMcpAppBinding({DateTime Function()? now}) : _now = now ?? DateTime.now;

  final DateTime Function() _now;

  McpAppsGateway? _gateway;
  McpAppsGateway? get gateway => _gateway;
  set gateway(McpAppsGateway? value) {
    if (identical(value, _gateway)) return;
    _gateway?.supportChanges?.removeListener(_onSupport);
    _gateway = value;
    value?.supportChanges?.addListener(_onSupport);
    _desktopCheckedAt = null;
    _desktopAttached = false;
    _onSupport();
  }

  bool _disposed = false;

  /// The gateway mediates MCP App views on this connection.
  bool get supported => _gateway?.mcpAppsSupported ?? false;

  bool _desktopAttached = false;

  /// `Hermes.app` was attached when last asked. "Open on the Mac" shows
  /// only while it is (owner decision 2026-12-06).
  bool get desktopAttached => supported && _desktopAttached;

  DateTime? _desktopCheckedAt;
  Future<void>? _desktopCheck;

  /// How long an answer to `ui.mcp.hosts` is trusted before a card asks
  /// again.
  static const desktopRecheck = Duration(seconds: 20);

  void _onSupport() {
    if (supported) unawaited(refreshDesktop(force: true));
    _notify();
  }

  /// Asks the gateway whether a desktop host is attached, unless it was
  /// asked within [desktopRecheck] ([force] asks anyway). A failure counts
  /// as not attached: the text stays primary.
  Future<void> refreshDesktop({bool force = false}) {
    final gateway = _gateway;
    if (gateway == null || !supported || _disposed) return Future.value();
    final checked = _desktopCheckedAt;
    if (!force &&
        checked != null &&
        _now().difference(checked) < desktopRecheck) {
      return Future.value();
    }
    return _desktopCheck ??= () async {
      bool attached;
      try {
        attached = await gateway.desktopAttached();
      } catch (_) {
        attached = false;
      }
      _desktopCheck = null;
      _desktopCheckedAt = _now();
      if (_disposed || !identical(gateway, _gateway)) return;
      if (attached != _desktopAttached) {
        _desktopAttached = attached;
        _notify();
      }
    }();
  }

  /// The chat bound its session again: a reconnect may have changed which
  /// hosts are attached.
  void onSessionBound() => unawaited(refreshDesktop(force: true));

  /// Sends [surfaceId] to `Hermes.app` through the gateway (design M9).
  Future<McpOpenOnDesktopOutcome> openOnDesktop(String surfaceId) async {
    final gateway = _gateway;
    if (gateway == null || !supported) return McpOpenOnDesktopOutcome.failed;
    try {
      await gateway.openOnDesktop(surfaceId);
      return McpOpenOnDesktopOutcome.sent;
    } on JsonRpcError catch (error) {
      if (error.code == McpAppRpc.noDesktopHost) {
        // Detached in between: the action goes until a host is back.
        _desktopAttached = false;
        _desktopCheckedAt = _now();
        _notify();
        return McpOpenOnDesktopOutcome.noDesktop;
      }
      return McpOpenOnDesktopOutcome.failed;
    } catch (_) {
      return McpOpenOnDesktopOutcome.failed;
    }
  }

  final List<String> _displayed = [];

  /// The app surfaces whose live view is on screen, newest last: their model
  /// context goes with the next message (`mcp_app_context`).
  List<String> get displayedSurfaceIds => List.unmodifiable(_displayed);

  void noteDisplayed(String surfaceId) {
    _displayed
      ..remove(surfaceId)
      ..add(surfaceId);
  }

  void noteHidden(String surfaceId) => _displayed.remove(surfaceId);

  /// The ids for `prompt.submit`'s `mcp_app_context`: at most
  /// [McpAppRpc.maxContextSurfaces], the most recently shown first kept.
  List<String> contextSurfaceIds() {
    final ids = _displayed.reversed.take(McpAppRpc.maxContextSurfaces).toList();
    return ids.reversed.toList();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _gateway?.supportChanges?.removeListener(_onSupport);
    _displayed.clear();
    super.dispose();
  }
}

/// Gives the `mcp_app` renderer its chat's [ChatMcpAppBinding].
class McpAppScope extends InheritedNotifier<ChatMcpAppBinding> {
  const McpAppScope({
    required ChatMcpAppBinding binding,
    required super.child,
    super.key,
  }) : super(notifier: binding);

  static ChatMcpAppBinding? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<McpAppScope>()?.notifier;
}
