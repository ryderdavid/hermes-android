import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:hermes_android/core/services/ws_client.dart' show JsonRpcError;
import 'package:hermes_android/core/surfaces/mcp_app/mcp_app_binding.dart';
import 'package:hermes_android/core/surfaces/mcp_app/mcp_app_relay.dart';
import 'package:hermes_android/core/surfaces/mcp_app/mcp_app_view_backend.dart';
import 'package:hermes_android/core/surfaces/mcp_app/mcp_app_wire.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';

/// An `mcp_app` envelope as the gateway stores it (contract §14a).
SurfaceEnvelope mcpAppEnvelope({
  String surfaceId = 's_mcp0a1b2c3d',
  String server = 'weather',
  String fallbackText =
      'Oslo, next three days: Monday 4 °C and rain, Tuesday 2 °C and '
      'cloudy, Wednesday −1 °C with light snow in the evening.',
}) => SurfaceEnvelope.parse({
  'schema': 1,
  'surface_id': surfaceId,
  'name': 'mcp:mcp__weather__forecast:0a1b2c3d',
  'revision': 1,
  'actions': <Object>[],
  'created_at': '2026-12-08T08:00:00Z',
  'updated_at': '2026-12-08T08:00:00Z',
  'renderer': 'mcp_app',
  'renderer_version': '1',
  'status': 'ready',
  'title': 'weather · forecast',
  'fallback_text': fallbackText,
  'payload': {
    'source': {
      'kind': 'mcp',
      'server': server,
      'label': server,
      'tool': 'forecast',
      'via': 'app',
    },
    'server': server,
    'tool': 'forecast',
    'resource_uri': 'ui://$server/forecast.html',
    'content_hash': null,
    'tool_input': {'city': 'Oslo'},
    'tool_result': {
      'content': [
        {'type': 'text', 'text': fallbackText},
      ],
    },
    'model_context': null,
    'display_mode': 'inline',
  },
})!;

/// A scripted [McpAppsGateway] that records every call.
class FakeMcpAppsGateway implements McpAppsGateway {
  FakeMcpAppsGateway({this.attached = false});

  bool supported = true;
  bool attached;

  /// What `ui.mcp.resource` answers.
  McpResourceResult resourceResult = const McpResourceResult(
    status: McpResourceStatus.ok,
    fallbackText: 'text',
    html: '<!doctype html><p>view</p>',
    csp: McpAppCsp(connectDomains: ['https://api.weather.example']),
  );

  /// What `ui.mcp.message` answers, per call.
  McpViewDecision Function(Map<String, dynamic> message)? decide;

  /// The error `ui.mcp.open_on_desktop` throws, if any.
  Object? openError;

  final List<String> resourceCalls = [];
  final List<Map<String, dynamic>> messages = [];
  final List<double?> gestureAges = [];
  final List<String> opened = [];
  int hostsCalls = 0;

  @override
  bool get mcpAppsSupported => supported;

  @override
  Listenable? get supportChanges => null;

  @override
  Future<McpResourceResult> resource(String surfaceId) async {
    resourceCalls.add(surfaceId);
    return resourceResult;
  }

  @override
  Future<McpViewDecision> message({
    required String surfaceId,
    required Map<String, dynamic> message,
    required double? gestureAgeMs,
    required Map<String, dynamic> hostContext,
  }) async {
    messages.add(message);
    gestureAges.add(gestureAgeMs);
    return decide?.call(message) ??
        const McpViewDecision(decision: 'dropped', reason: 'unknown_method');
  }

  @override
  Future<bool> desktopAttached() async {
    hostsCalls++;
    return attached;
  }

  @override
  Future<void> openOnDesktop(String surfaceId) async {
    final error = openError;
    if (error != null) throw error;
    opened.add(surfaceId);
  }

  static JsonRpcError noDesktop() => JsonRpcError(
    McpAppRpc.openOnDesktop,
    'no desktop host',
    code: McpAppRpc.noDesktopHost,
    reason: 'no_desktop_host',
  );
}

/// A native view stand-in: records what was loaded and posted, and lets a
/// test play messages from the host page.
class FakeMcpAppViewBackend implements McpAppViewBackend {
  final StreamController<McpFrameMessage> _messages =
      StreamController<McpFrameMessage>.broadcast();
  final StreamController<void> _gone = StreamController<void>.broadcast();

  String? loadedHtml;
  McpAppCsp? loadedCsp;
  final List<String> posted = [];
  bool disposed = false;

  void emit(McpFrameMessage message) => _messages.add(message);

  @override
  Widget buildView(BuildContext context) =>
      const SizedBox.expand(key: Key('fake-mcp-app-view'));

  @override
  Future<bool> load({
    required String html,
    required McpAppCsp csp,
    required String channelId,
  }) async {
    loadedHtml = html;
    loadedCsp = csp;
    return true;
  }

  @override
  Future<bool> post(String json) async {
    posted.add(json);
    return true;
  }

  @override
  Stream<McpFrameMessage> get messages => _messages.stream;

  @override
  Stream<void> get gone => _gone.stream;

  @override
  Future<void> dispose() async {
    disposed = true;
    await _messages.close();
    await _gone.close();
  }
}
