// The ui.mcp.* wrappers, the mcp_app advertisement and mcp_app_context on
// prompt.submit (hermes-agent docs/ui-surfaces.md §14a) against a fake
// gateway over a real loopback socket. No widget binding: real WS traffic
// cannot share a suite with it.
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/services/desktop_gateway_client.dart';
import 'package:hermes_android/core/surfaces/mcp_app/mcp_app_binding.dart';
import 'package:hermes_android/core/surfaces/mcp_app/mcp_app_preference.dart';
import 'package:hermes_android/core/surfaces/mcp_app/mcp_app_wire.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';
import 'package:hermes_android/core/surfaces/surfaces_preference.dart';

import '../support/fake_thread_gateway.dart';

const _mobileId = 'mobile-1';

Future<(FakeThreadGateway, DesktopGatewayClient)> _connect({
  Map<String, dynamic>? sessionInfo,
}) async {
  final gateway = await FakeThreadGateway.start();
  addTearDown(gateway.stop);
  gateway.sessionInfo = sessionInfo;
  final client = DesktopGatewayClient.fromConnection(gateway.connection());
  addTearDown(client.close);
  await client.ensureSession(_mobileId);
  return (gateway, client);
}

const _caps = {
  'capabilities': [SurfaceCapabilityKey.surfaces, mcpAppsCapabilityKey],
};

void main() {
  setUp(() => surfacesEnabled.value = true);
  tearDown(() {
    surfacesEnabled.value = false;
    mcpAppServers.value = const {};
  });

  test('renderers.mcp_app is advertised only for opted-in servers', () async {
    mcpAppServers.value = const {'weather'};
    final (gateway, client) = await _connect(sessionInfo: _caps);
    await waitFor(() => client.capabilities.uiMcpApps);
    await waitFor(() => gateway.requestsFor('client.capabilities').length == 2);
    final frame = gateway.requestsFor('client.capabilities').last['params'];
    expect(((frame as Map)['surfaces'] as Map)['renderers']['mcp_app'], {
      'versions': ['1'],
      'servers': ['weather'],
    });
  });

  test('without an opt-in no MCP App host is advertised', () async {
    final (gateway, client) = await _connect(sessionInfo: _caps);
    await waitFor(() => client.capabilities.uiMcpApps);
    await waitFor(() => gateway.requestsFor('client.capabilities').length == 2);
    final frame = gateway.requestsFor('client.capabilities').last['params'];
    final renderers = ((frame as Map)['surfaces'] as Map)['renderers'] as Map;
    expect(renderers.containsKey('mcp_app'), isFalse);
  });

  test(
    'mcp_app_context goes with prompt.submit only where it is taken',
    () async {
      final (gateway, client) = await _connect(sessionInfo: _caps);
      await waitFor(() => client.capabilities.uiMcpApps);
      await client.submitPrompt(
        sessionId: _mobileId,
        text: 'Which day is warmest?',
        onEvent: (_) {},
        onSent: () {},
        mcpAppSurfaceIds: [for (var i = 0; i < 10; i++) 's$i'],
      );
      final params = gateway.requestsFor('prompt.submit').single['params'];
      expect((params as Map)['mcp_app_context'], {
        'surface_ids': ['s0', 's1', 's2', 's3', 's4', 's5', 's6', 's7'],
      });
      // No view on screen: nothing is added.
      await client.submitPrompt(
        sessionId: _mobileId,
        text: 'And now?',
        onEvent: (_) {},
        onSent: () {},
      );
      expect(
        (gateway.requestsFor('prompt.submit').last['params'] as Map)
            .containsKey('mcp_app_context'),
        isFalse,
      );
    },
  );

  test('a gateway without ui.mcp_apps is never sent the param', () async {
    final (gateway, client) = await _connect(
      sessionInfo: {
        'capabilities': [SurfaceCapabilityKey.surfaces],
      },
    );
    await waitFor(() => client.capabilities.uiSurfaces);
    await client.submitPrompt(
      sessionId: _mobileId,
      text: 'Hi',
      onEvent: (_) {},
      onSent: () {},
      mcpAppSurfaceIds: const ['s1'],
    );
    expect(
      (gateway.requestsFor('prompt.submit').single['params'] as Map)
          .containsKey('mcp_app_context'),
      isFalse,
    );
  });

  test('the ui.mcp.* calls carry the runtime session and parse', () async {
    final (gateway, client) = await _connect(sessionInfo: _caps);
    await waitFor(() => client.capabilities.uiMcpApps);
    gateway.handlers[McpAppRpc.hosts] = (_) =>
        rpcResult({'desktop_attached': true});
    gateway.handlers[McpAppRpc.resource] = (p) => rpcResult({
      'surface_id': p['surface_id'],
      'uri': 'ui://weather/forecast.html',
      'status': 'ok',
      'fallback_text': 'text',
      'html': '<!doctype html>',
      'content_hash': 'abc',
      'csp': {
        'connectDomains': ['https://api.weather.example'],
      },
      'permissions': <String>[],
      'prefers_border': true,
      'display_mode': 'inline',
    });
    gateway.handlers[McpAppRpc.message] = (p) => rpcResult({
      'decision': 'allowed',
      'reason': null,
      'reply': {'jsonrpc': '2.0', 'id': 1, 'result': {}},
      'apply': null,
    });
    gateway.handlers[McpAppRpc.openOnDesktop] = (_) =>
        rpcError(McpAppRpc.noDesktopHost, 'no desktop host');

    final mcp = DesktopMcpAppsGateway(client, sessionId: _mobileId);
    expect(mcp.mcpAppsSupported, isTrue);
    expect(await mcp.desktopAttached(), isTrue);

    final resource = await mcp.resource('s1');
    expect(resource.hostable, isTrue);
    expect(resource.csp.connectDomains, ['https://api.weather.example']);

    final decision = await mcp.message(
      surfaceId: 's1',
      message: {'jsonrpc': '2.0', 'id': 1, 'method': 'ping'},
      gestureAgeMs: 120,
      hostContext: {'theme': 'dark'},
    );
    expect(decision.reply, {'jsonrpc': '2.0', 'id': 1, 'result': {}});
    final sent = gateway.requestsFor(McpAppRpc.message).single['params'] as Map;
    expect(sent['session_id'], gateway.lastRuntimeSessionId);
    expect(sent['surface_id'], 's1');
    expect(sent['message'], {'jsonrpc': '2.0', 'id': 1, 'method': 'ping'});
    expect(sent['gesture_age_ms'], 120);

    final binding = ChatMcpAppBinding()..gateway = mcp;
    addTearDown(binding.dispose);
    expect(
      await binding.openOnDesktop('s1'),
      McpOpenOnDesktopOutcome.noDesktop,
    );
    expect(binding.desktopAttached, isFalse);
  });
}
