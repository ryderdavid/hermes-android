// The ui.mock.* calls, the ui.mock capability, the advertisement and the
// comment context on prompt.submit, against a fake gateway over a real
// loopback socket. No widget binding: real WS traffic cannot share a suite
// with it.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/services/desktop_gateway_client.dart';
import 'package:hermes_android/core/surfaces/canvas/canvas_wire.dart';
import 'package:hermes_android/core/surfaces/mock/mock_binding.dart';
import 'package:hermes_android/core/surfaces/mock/mock_wire.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';
import 'package:hermes_android/core/surfaces/surfaces_preference.dart';

import '../support/fake_thread_gateway.dart';

const _mobileId = 'mobile-1';

Future<(FakeThreadGateway, DesktopGatewayClient)> _connect(
  List<String> capabilities,
) async {
  final gateway = await FakeThreadGateway.start();
  addTearDown(gateway.stop);
  gateway.sessionInfo = {'capabilities': capabilities};
  final client = DesktopGatewayClient.fromConnection(gateway.connection());
  addTearDown(client.close);
  await client.ensureSession(_mobileId);
  return (gateway, client);
}

const _comments = {
  'surface_id': 's_m0c4d1e5f6a7',
  'revision': 2,
  'comments': [
    {'n': 1, 'element_id': 'row_2', 'label': 'Rotate the key'},
  ],
};

void main() {
  setUp(() => surfacesEnabled.value = true);
  tearDown(() => surfacesEnabled.value = false);

  test('the bundled packs match the manifest the app advertises', () {
    final manifest =
        jsonDecode(
              File('assets/mock_studio/packs/manifest.json').readAsStringSync(),
            )
            as Map<String, dynamic>;
    expect(mockPackVersions, {
      for (final e in manifest.entries) e.key: (e.value as Map)['version'],
    });
    expect(mockPacks.toSet(), manifest.keys.toSet());
  });

  test(
    'renderer mock is advertised with its packs, and ui.mock is read',
    () async {
      final (gateway, client) = await _connect([
        SurfaceCapabilityKey.surfaces,
        mockCapabilityKey,
      ]);
      await waitFor(() => client.capabilities.uiMock);
      expect(
        DesktopMockGateway(client, sessionId: _mobileId).mockSupported,
        isTrue,
      );
      await waitFor(
        () => gateway.requestsFor('client.capabilities').length == 2,
      );
      final frame = gateway.requestsFor('client.capabilities').last['params'];
      expect(((frame as Map)['surfaces'] as Map)['renderers']['mock'], {
        'versions': ['1'],
        'packs': mockPackVersions,
      });
    },
  );

  test('comments ride prompt.submit on a gateway with ui.mock', () async {
    final (gateway, client) = await _connect([
      SurfaceCapabilityKey.surfaces,
      mockCapabilityKey,
    ]);
    await waitFor(() => client.capabilities.uiMock);
    await client.submitPrompt(
      sessionId: _mobileId,
      text: '1. make this 3nm',
      onEvent: (_) {},
      onSent: () {},
      surfaceContext: _comments,
    );
    expect(gateway.requestsFor('prompt.submit').single['params'], {
      'session_id': gateway.lastRuntimeSessionId,
      'text': '1. make this 3nm',
      'surface_context': _comments,
    });
  });

  // design MS8b: a comment's frame only to a gateway that takes it.
  const framed = {
    'surface_id': 's_m0c4d1e5f6a7',
    'revision': 2,
    'comments': [
      {
        'n': 1,
        'element_id': 'row_2',
        'label': 'Rotate the key',
        'frame': {'state': 'error', 'pack': 'ios-26'},
      },
    ],
  };

  test(
    'a comment keeps its frame on a gateway with ui.mock.comment_frame',
    () async {
      final (gateway, client) = await _connect([
        SurfaceCapabilityKey.surfaces,
        mockCapabilityKey,
        mockCommentFrameCapabilityKey,
      ]);
      await waitFor(() => client.capabilities.uiMockCommentFrame);
      await client.submitPrompt(
        sessionId: _mobileId,
        text: '1. the retry is too small',
        onEvent: (_) {},
        onSent: () {},
        surfaceContext: framed,
      );
      expect(
        (gateway.requestsFor('prompt.submit').single['params']
            as Map)['surface_context'],
        framed,
      );
    },
  );

  test(
    'a gateway without ui.mock.comment_frame gets the comment, no frame',
    () async {
      final (gateway, client) = await _connect([
        SurfaceCapabilityKey.surfaces,
        mockCapabilityKey,
      ]);
      await waitFor(() => client.capabilities.uiMock);
      await client.submitPrompt(
        sessionId: _mobileId,
        text: '1. the retry is too small',
        onEvent: (_) {},
        onSent: () {},
        surfaceContext: framed,
      );
      expect(
        (gateway.requestsFor('prompt.submit').single['params']
            as Map)['surface_context'],
        _comments,
      );
    },
  );

  test(
    'a gateway without ui.mock or ui.canvas.selection gets no context',
    () async {
      final (gateway, client) = await _connect([
        SurfaceCapabilityKey.surfaces,
        CanvasCapabilityKey.canvas,
      ]);
      await waitFor(() => client.capabilities.uiCanvas);
      await client.submitPrompt(
        sessionId: _mobileId,
        text: '1. make this 3nm',
        onEvent: (_) {},
        onSent: () {},
        surfaceContext: _comments,
      );
      expect(
        (gateway.requestsFor('prompt.submit').single['params'] as Map)
            .containsKey('surface_context'),
        isFalse,
      );
    },
  );

  test('the owner calls carry the session and their fields', () async {
    final (gateway, client) = await _connect([
      SurfaceCapabilityKey.surfaces,
      mockCapabilityKey,
    ]);
    final mock = DesktopMockGateway(client, sessionId: _mobileId);
    gateway.handlers[MockRpc.posterGet] = (params) => rpcResult({
      'poster_id': params['poster_id'],
      'content_type': 'image/png',
      'bytes': 3,
      'data_base64': base64Encode([1, 2, 3]),
    });
    gateway.handlers[MockRpc.waive] = (_) => rpcResult({
      'stored': false,
      'failures': [
        {'rule': 'REQ-3', 'text': 'needs a time', 'mids': []},
      ],
    });
    gateway.handlers[MockRpc.unwaive] = (_) => rpcResult({'revision': 5});
    gateway.handlers[MockRpc.targets] = (_) => rpcResult({'revision': 6});
    expect(await mock.getPoster('s_1', 'p_1'), [1, 2, 3]);
    final still = await mock.waive(
      surfaceId: 's_1',
      rule: 'SLOP-01',
      reason: 'the emoji is the brand',
    );
    expect(still.single.rule, 'REQ-3');
    await mock.unwaive(surfaceId: 's_1', rule: 'SLOP-01');
    await mock.setTargets(
      surfaceId: 's_1',
      targets: ['android-m3e', 'macos-26'],
    );
    final runtime = gateway.lastRuntimeSessionId;
    expect(gateway.requestsFor(MockRpc.posterGet).single['params'], {
      'surface_id': 's_1',
      'poster_id': 'p_1',
      'session_id': runtime,
    });
    expect(gateway.requestsFor(MockRpc.waive).single['params'], {
      'surface_id': 's_1',
      'rule': 'SLOP-01',
      'reason': 'the emoji is the brand',
      'session_id': runtime,
    });
    expect(
      (gateway.requestsFor(MockRpc.targets).single['params'] as Map)['targets'],
      ['android-m3e', 'macos-26'],
    );
  });

  // hmy-b9hc.4.6: a refused first render has no surface id; the waiver
  // names the mock, and a stored attempt answers with its new surface id.
  test('a first render is waived by name', () async {
    final (gateway, client) = await _connect([mockCapabilityKey]);
    final mock = DesktopMockGateway(client, sessionId: _mobileId);
    var stored = false;
    gateway.handlers[MockRpc.waive] = (_) => rpcResult(
      stored
          ? {'stored': true, 'revision': 1, 'surface_id': 's_new'}
          : {
              'stored': false,
              'failures': [
                {'rule': 'REQ-3', 'text': 'needs a time', 'mids': []},
              ],
            },
    );
    final still = await mock.waiveFirstRender(
      name: 'threads-screen',
      rule: 'SLOP-01',
      reason: 'the emoji is the brand',
    );
    expect(still.failures.single.rule, 'REQ-3');
    expect(still.surfaceId, isNull);
    stored = true;
    final done = await mock.waiveFirstRender(
      name: 'threads-screen',
      rule: 'REQ-3',
      reason: 'shown in a later state',
    );
    expect(done.failures, isEmpty);
    expect(done.surfaceId, 's_new');
    expect(gateway.requestsFor(MockRpc.waive).first['params'], {
      'name': 'threads-screen',
      'rule': 'SLOP-01',
      'reason': 'the emoji is the brand',
      'session_id': gateway.lastRuntimeSessionId,
    });
  });

  test('a poster the gateway cannot serve is an error', () async {
    final (gateway, client) = await _connect([mockCapabilityKey]);
    gateway.handlers[MockRpc.posterGet] = (_) =>
        rpcError(4004, 'that poster is not available');
    await expectLater(
      DesktopMockGateway(client, sessionId: _mobileId).getPoster('s_1', 'p_1'),
      throwsA(anything),
    );
  });
}
