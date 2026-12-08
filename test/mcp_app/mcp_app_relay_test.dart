// The thin transport between an MCP App view and the gateway mediator
// (openspec mcp-apps-host, design M8): it forwards only what the view's own
// frame posted, posts the reply unchanged, then carries out the apply step.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/mcp_app/mcp_app_relay.dart';
import 'package:hermes_android/core/surfaces/mcp_app/mcp_app_wire.dart';

import '../support/fake_mcp_apps.dart';

void main() {
  late FakeMcpAppsGateway gateway;
  late List<String> events;
  late McpAppRelay relay;

  setUp(() {
    gateway = FakeMcpAppsGateway();
    events = [];
    relay = McpAppRelay(
      gateway: gateway,
      surfaceId: 's1',
      post: (m) async {
        events.add('post ${jsonEncode(m)}');
        return true;
      },
      hostContext: () => {'theme': 'dark', 'platform': 'mobile'},
      openLink: (url) async => events.add('open $url'),
      onResize: (size) => events.add('resize ${size.width}x${size.height}'),
      onDisplayMode: (mode) => events.add('mode $mode'),
    );
  });

  McpFrameMessage fromView(Map<String, dynamic> message, {double? age}) =>
      McpFrameMessage(
        fromView: true,
        text: jsonEncode(message),
        gestureAgeMs: age,
      );

  test('posts the reply, then delivers each message in order', () async {
    gateway.decide = (m) => McpViewDecision.parse({
      'decision': 'allowed',
      'reply': null,
      'apply': {
        'kind': 'deliver',
        'messages': [
          {'jsonrpc': '2.0', 'method': 'ui/notifications/tool-input'},
          {'jsonrpc': '2.0', 'method': 'ui/notifications/tool-result'},
        ],
      },
    });
    await relay.handle(
      fromView({'jsonrpc': '2.0', 'method': 'ui/notifications/initialized'}),
    );
    expect(events, [
      'post {"jsonrpc":"2.0","method":"ui/notifications/tool-input"}',
      'post {"jsonrpc":"2.0","method":"ui/notifications/tool-result"}',
    ]);
  });

  test('the reply goes first, unchanged, then the apply step', () async {
    final reply = {
      'jsonrpc': '2.0',
      'id': 7,
      'result': {'mode': 'fullscreen'},
    };
    gateway.decide = (m) => McpViewDecision.parse({
      'decision': 'allowed',
      'reply': reply,
      'apply': {'kind': 'display_mode', 'mode': 'fullscreen'},
    });
    await relay.handle(
      fromView({
        'jsonrpc': '2.0',
        'id': 7,
        'method': 'ui/request-display-mode',
        'params': {'mode': 'fullscreen'},
      }),
    );
    expect(events, ['post ${jsonEncode(reply)}', 'mode fullscreen']);
  });

  test('open_link and resize are applied as given', () async {
    gateway.decide = (m) => McpViewDecision.parse(switch (m['method']) {
      'ui/open-link' => {
        'decision': 'allowed',
        'reply': {'jsonrpc': '2.0', 'id': 1, 'result': {}},
        'apply': {'kind': 'open_link', 'url': 'https://example.com/a'},
      },
      _ => {
        'decision': 'allowed',
        'reply': null,
        'apply': {'kind': 'resize', 'width': 320, 'height': 480},
      },
    });
    await relay.handle(
      fromView({
        'jsonrpc': '2.0',
        'id': 1,
        'method': 'ui/open-link',
        'params': {'url': 'https://example.com/a'},
      }, age: 400),
    );
    await relay.handle(
      fromView({
        'jsonrpc': '2.0',
        'method': 'ui/notifications/size-changed',
        'params': {'width': 320, 'height': 480},
      }),
    );
    expect(events, [
      'post {"jsonrpc":"2.0","id":1,"result":{}}',
      'open https://example.com/a',
      'resize 320.0x480.0',
    ]);
    // The time since the last gesture is forwarded as measured.
    expect(gateway.gestureAges, [400, null]);
  });

  test('a refusal posts its error reply and applies nothing', () async {
    gateway.decide = (m) => McpViewDecision.parse({
      'decision': 'refused',
      'reason': 'no_gesture',
      'reply': {
        'jsonrpc': '2.0',
        'id': 3,
        'error': {'code': -32000, 'message': 'needs a gesture'},
      },
      'apply': null,
    });
    await relay.handle(
      fromView({
        'jsonrpc': '2.0',
        'id': 3,
        'method': 'ui/message',
        'params': {},
      }),
    );
    expect(events.single, startsWith('post {"jsonrpc":"2.0","id":3,"error"'));
  });

  test('drops a message that did not come from the view frame', () async {
    gateway.decide = (_) => fail('a forged message reached the gateway');
    final decision = await relay.handle(
      McpFrameMessage(
        fromView: false,
        text: jsonEncode({'jsonrpc': '2.0', 'id': 1, 'method': 'ui/message'}),
        gestureAgeMs: 10,
      ),
    );
    expect(decision, isNull);
    expect(gateway.messages, isEmpty);
    expect(events, isEmpty);
    expect(relay.dropped, 1);
  });

  test('drops text that is not a JSON object', () async {
    await relay.handle(const McpFrameMessage(fromView: true, text: '[1,2]'));
    await relay.handle(const McpFrameMessage(fromView: true, text: 'nope'));
    expect(gateway.messages, isEmpty);
    expect(relay.dropped, 2);
  });

  test('a closed relay posts and applies nothing more', () async {
    gateway.decide = (m) => McpViewDecision.parse({
      'decision': 'allowed',
      'reply': {'jsonrpc': '2.0', 'id': 1, 'result': {}},
    });
    relay.close();
    await relay.handle(fromView({'jsonrpc': '2.0', 'id': 1, 'method': 'ping'}));
    expect(events, isEmpty);
  });
}
