// A calculator surface works on the device alone: editing its inputs updates
// the result and sends nothing. The surface is wired to a real client over a
// loopback socket to a fake gateway, and the gateway's request log is the
// evidence.
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/services/desktop_gateway_client.dart';
import 'package:hermes_android/core/surfaces/chat_surfaces_binding.dart';
import 'package:hermes_android/core/surfaces/surface_local_state_store.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';
import 'package:hermes_android/core/surfaces/surfaces_preference.dart';
import 'package:hermes_android/core/utils/chat_display_items.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/a2ui_payloads.dart';
import 'support/fake_thread_gateway.dart';
import 'support/l10n_test_utils.dart';
import 'support/either_material.dart';

const _mobileId = 'mobile-1';

Map<String, dynamic> _wireEnvelope() => {
  'schema': 1,
  'surface_id': a2uiSurfaceId,
  'name': 'calculator',
  'renderer': 'a2ui',
  'renderer_version': '1.0',
  'catalog_id': hermesCatalogV1Id,
  'revision': 1,
  'title': 'Calculator',
  'fallback_text': '2 + 3 = 5',
  'status': 'ready',
  'actions': <String>[],
  'payload': {'messages': a2uiCalculator()},
};

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    surfacesEnabled.value = true;
  });
  tearDown(() => surfacesEnabled.value = false);

  testWidgets('editing the inputs updates the result with no request', (
    tester,
  ) async {
    // The widget test binding blocks real HTTP; this test needs a loopback
    // socket.
    final previousOverrides = HttpOverrides.current;
    HttpOverrides.global = null;
    addTearDown(() => HttpOverrides.global = previousOverrides);

    late FakeThreadGateway gateway;
    late DesktopGatewayClient client;
    late ChatSurfacesBinding binding;
    await tester.runAsync(() async {
      gateway = await FakeThreadGateway.start();
      gateway.sessionInfo = {
        'capabilities': [
          SurfaceCapabilityKey.surfaces,
          SurfaceCapabilityKey.a2ui,
        ],
      };
      gateway.handlers[SurfaceRpc.get] = (_) =>
          rpcResult({'surface': _wireEnvelope()});
      client = DesktopGatewayClient.fromConnection(gateway.connection());
      binding = ChatSurfacesBinding(
        gateway: DesktopSurfacesGateway(client, sessionId: _mobileId),
        localState: SurfaceLocalStateStore(
          scope: 'offline-test',
          preferences: SharedPreferences.getInstance(),
          debounce: const Duration(milliseconds: 10),
        ),
      );
      await client.ensureSession(_mobileId);
      await waitFor(() => binding.active && binding.localStateReady);
      // The surface arrives as a live event.
      client.setAsyncEventListener(
        (_, event) => binding.applyEvent(event.type, event.data),
      );
      gateway.sendEvent(SurfaceEventType.snapshot, {
        'surface': _wireEnvelope(),
      });
      // Received; the next frame applies it.
      await waitFor(
        () =>
            binding.hasPendingEvents ||
            binding.store.envelope(a2uiSurfaceId) != null,
      );
    });
    addTearDown(() async {
      binding.dispose();
      client.close();
      await gateway.stop();
    });

    await tester.pumpWidget(
      testAppWithL10n(
        Scaffold(
          body: ListView(
            children: [
              Builder(
                builder: (context) => binding.buildItem(
                  context,
                  const ChatSurfaceItem(surfaceId: a2uiSurfaceId),
                )!,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Sum: 5'), findsOneWidget);

    // Let anything already in flight land, then take the baseline.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 150)),
    );
    final framesBefore = gateway.requests.length;
    // The log is live: connecting and binding the session are in it.
    expect(gateway.requestsFor('session.create'), isNotEmpty);

    await tester.enterText(anyTextField.at(0), '10');
    await tester.pump();
    expect(find.text('Sum: 13'), findsOneWidget);
    expect(find.text('30'), findsOneWidget);

    await tester.enterText(anyTextField.at(1), '2.5');
    await tester.pump();
    expect(find.text('Sum: 12.5'), findsOneWidget);
    expect(find.text('25'), findsOneWidget);

    // Give a stray request every chance to arrive.
    await tester.pump(const Duration(milliseconds: 50));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    expect(
      [
        for (final request in gateway.requests.sublist(framesBefore))
          // The socket's own keep-alive is not the surface's doing.
          if (request['method'] != 'gateway.ping') request['method'],
      ],
      isEmpty,
      reason: 'a local calculation sent a frame to the gateway',
    );
    expect(tester.takeException(), isNull);
  });
}
