// Surface negotiation against a fake gateway over a real loopback socket:
// what `client.capabilities` carries with the setting on and off, and which
// `ui.*` keys the registry learns. No widget binding: real WS traffic cannot
// share a suite with it.
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/services/desktop_gateway_client.dart';
import 'package:hermes_android/core/services/thread_wire.dart';
import 'package:hermes_android/core/surfaces/mock/mock_wire.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';
import 'package:hermes_android/core/surfaces/surfaces_preference.dart';

import 'support/fake_thread_gateway.dart';

const _mobileId = 'mobile-1';

List<Map<String, dynamic>> _capabilityFrames(FakeThreadGateway gateway) => [
  for (final request in gateway.requestsFor('client.capabilities'))
    Map<String, dynamic>.from(request['params'] as Map),
];

Future<(FakeThreadGateway, DesktopGatewayClient)> _connect({
  Map<String, dynamic>? sessionInfo,
}) async {
  final gateway = await FakeThreadGateway.start();
  addTearDown(gateway.stop);
  gateway.sessionInfo = sessionInfo;
  final client = DesktopGatewayClient.fromConnection(gateway.connection());
  addTearDown(client.close);
  await client.ensureSession(_mobileId);
  await waitFor(() => gateway.requestsFor('session.create').isNotEmpty);
  return (gateway, client);
}

void main() {
  setUp(() => surfacesEnabled.value = false);
  tearDown(() => surfacesEnabled.value = false);

  test('setting off: the frame is the one sent before surfaces', () async {
    final (gateway, client) = await _connect();
    await waitFor(() => _capabilityFrames(gateway).isNotEmpty);
    // Let any second frame arrive before asserting there is none.
    await Future<void>.delayed(const Duration(milliseconds: 100));

    expect(_capabilityFrames(gateway), [
      {'server_requests': true},
    ]);
    expect(client.capabilities.uiSurfaces, isFalse);
  });

  test('setting on: surfaces are advertised per the contract', () async {
    surfacesEnabled.value = true;
    final (gateway, _) = await _connect();
    await waitFor(() => _capabilityFrames(gateway).length == 2);

    final frames = _capabilityFrames(gateway);
    // The frame every gateway accepts goes first, so a gateway that rejects
    // the unknown key still has server requests switched on.
    expect(frames.first, {'server_requests': true});
    expect(frames.last, {
      'server_requests': true,
      'surfaces': {
        'schema': 1,
        'renderers': {
          'a2ui': {
            'versions': ['1.0'],
            'catalogs': hermesCatalogIds,
          },
          'canvas': {
            'versions': ['1'],
          },
          // mock-studio: renderer mock with the bundled packs (M1).
          'mock': {
            'versions': ['1'],
            'packs': mockPackVersions,
          },
          // hermes-catalog-v1-1 C3-D9a: Vega-Lite views by the Vega-Lite
          // major, with no catalogs.
          'vega_lite': {
            'versions': ['5'],
          },
        },
        'max_payload_bytes': 262144,
        // surface-streaming 3.4: inside `surfaces`, where an older gateway
        // ignores it.
        'capabilities': ['ui.surface.stream'],
      },
    });
  });

  test('a session is opened only after the surfaces advert is answered, '
      'even when gateway.ready comes late', () async {
    // Found on the emulator: the gateway gives an agent its surface and
    // canvas tools once, when session.resume or session.create builds it.
    // The socket opened, the chat resumed at once, and client.capabilities
    // followed on gateway.ready, so the reopened chat had no canvas_edit.
    surfacesEnabled.value = true;
    final gateway = await FakeThreadGateway.start();
    addTearDown(gateway.stop);
    gateway.gatewayReadyDelay = const Duration(milliseconds: 300);
    final client = DesktopGatewayClient.fromConnection(gateway.connection());
    addTearDown(client.close);
    await client.ensureSession(_mobileId);
    await waitFor(() => gateway.requestsFor('session.create').isNotEmpty);

    final order = [for (final r in gateway.requests) r['method']];
    final advert = gateway.requests.lastIndexWhere(
      (r) =>
          r['method'] == 'client.capabilities' &&
          (r['params'] as Map).containsKey('surfaces'),
    );
    expect(advert, isNonNegative, reason: '$order');
    expect(
      advert,
      lessThan(order.indexOf('session.create')),
      reason:
          'surfaces must be advertised before the session is built: '
          '$order',
    );
  });

  test('a gateway that rejects the surfaces key keeps working', () async {
    surfacesEnabled.value = true;
    final gateway = await FakeThreadGateway.start();
    addTearDown(gateway.stop);
    // A stock gateway forbids unknown keys in client.capabilities.
    gateway.handlers['client.capabilities'] = (params) =>
        params.containsKey('surfaces')
        ? rpcError(4000, 'unknown key: surfaces')
        : rpcResult({'ok': true});
    final client = DesktopGatewayClient.fromConnection(gateway.connection());
    addTearDown(client.close);

    await client.ensureSession(_mobileId);
    await waitFor(() => _capabilityFrames(gateway).length == 2);

    expect(_capabilityFrames(gateway).first, {'server_requests': true});
    expect(client.capabilities.uiSurfaces, isFalse);
    expect(client.capabilities.uiA2ui, isFalse);
    // The session is bound and usable.
    expect(gateway.lastRuntimeSessionId, isNotNull);
  });

  test('toggling the setting takes effect on the next connection', () async {
    final (gateway, client) = await _connect();
    await waitFor(() => _capabilityFrames(gateway).isNotEmpty);

    surfacesEnabled.value = true;
    await Future<void>.delayed(const Duration(milliseconds: 100));
    // The open socket advertised once and is left alone.
    expect(_capabilityFrames(gateway), [
      {'server_requests': true},
    ]);

    await gateway.dropSockets();
    await waitFor(() => gateway.connectionCount == 2);
    await waitFor(() => _capabilityFrames(gateway).length == 3);
    expect(_capabilityFrames(gateway).last.containsKey('surfaces'), isTrue);

    // And off again: the connection after that advertises none.
    surfacesEnabled.value = false;
    await gateway.dropSockets();
    await waitFor(() => gateway.connectionCount == 3);
    await waitFor(() => _capabilityFrames(gateway).length == 4);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(_capabilityFrames(gateway), hasLength(4));
    expect(_capabilityFrames(gateway).last, {'server_requests': true});
    expect(client.capabilities.uiSurfaces, isFalse);
  });

  test('ui.* session capability keys are read into the registry', () async {
    surfacesEnabled.value = true;
    final (_, client) = await _connect(
      sessionInfo: {
        'capabilities': [
          ...ThreadCapabilityKey.all,
          SurfaceCapabilityKey.surfaces,
          SurfaceCapabilityKey.a2ui,
        ],
      },
    );
    await waitFor(() => client.capabilities.uiSurfaces);

    expect(client.capabilities.uiA2ui, isTrue);
    // Thread keys in the same list are unaffected.
    expect(client.capabilities.threadsMessages, isTrue);
  });

  test('a stock gateway advertises no ui.* key', () async {
    surfacesEnabled.value = true;
    final (_, client) = await _connect(
      sessionInfo: {'capabilities': ThreadCapabilityKey.all.toList()},
    );
    await waitFor(() => client.capabilities.threadsMessages);

    expect(client.capabilities.uiSurfaces, isFalse);
    expect(client.capabilities.uiA2ui, isFalse);
  });

  test('a gateway with ui.surfaces but no ui.a2ui is told apart', () async {
    final (_, client) = await _connect(
      sessionInfo: {
        'capabilities': [SurfaceCapabilityKey.surfaces],
      },
    );
    await waitFor(() => client.capabilities.uiSurfaces);
    expect(client.capabilities.uiA2ui, isFalse);
  });
}
