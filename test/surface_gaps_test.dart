// Two gaps closed: a new gateway replay epoch reseeds the surfaces, and an
// Image on a card never loads an arbitrary remote URL when it is drawn.
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/services/capability_registry.dart';
import 'package:hermes_android/core/surfaces/a2ui/hermes_image.dart';
import 'package:hermes_android/core/surfaces/chat_surfaces_binding.dart';
import 'package:hermes_android/core/surfaces/surface_local_state_store.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';
import 'package:hermes_android/core/surfaces/surfaces_preference.dart';
import 'package:hermes_android/core/widgets/surface_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/a2ui_harness.dart';
import 'support/a2ui_payloads.dart';
import 'support/fake_surfaces.dart';
import 'support/l10n_test_utils.dart';

// A 1x1 transparent PNG.
const _pixel =
    'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlE'
    'QVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==';

List<Map<String, dynamic>> _imageCard(String url) => a2uiMessages([
  a2uiCard('root', 'col'),
  a2uiColumn('col', ['img', 'text']),
  {'id': 'img', 'component': 'Image', 'url': url, 'description': 'Rack photo'},
  a2uiText('text', 'The rack, this morning.'),
]);

Iterable<Image> _networkImages(WidgetTester tester) => tester
    .widgetList<Image>(find.byType(Image))
    .where((image) => image.image is NetworkImage);

Map<String, dynamic> _ready(String? epoch) => {
  'method': 'event',
  'params': {
    'type': 'gateway.ready',
    'payload': {
      'skin': 'default',
      'change_events': true,
      'replay_epoch': ?epoch,
    },
  },
};

void main() {
  group('replay epoch', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      surfacesEnabled.value = true;
    });
    tearDown(() => surfacesEnabled.value = false);

    test(
      'the registry reads it from gateway.ready and keeps it over a reset',
      () {
        final registry = CapabilityRegistry();
        expect(registry.replayEpoch, isNull);
        registry.ingestGatewayReady(_ready('epoch-a'));
        expect(registry.replayEpoch, 'epoch-a');
        registry.reset();
        expect(registry.replayEpoch, 'epoch-a');
        // A stock greeting without one changes nothing.
        registry.ingestGatewayReady(_ready(null));
        expect(registry.replayEpoch, 'epoch-a');
        registry.ingestGatewayReady(_ready('epoch-b'));
        expect(registry.replayEpoch, 'epoch-b');
      },
    );

    test(
      'a new epoch reads every surface again; the same one does not',
      () async {
        final gateway = FakeSurfacesGateway()
          ..surfaces[fakeSurfaceId] = fakeEnvelope();
        final binding = ChatSurfacesBinding(
          gateway: gateway,
          localState: SurfaceLocalStateStore(
            scope: 'epoch-test',
            preferences: SharedPreferences.getInstance(),
          ),
        );
        addTearDown(binding.dispose);
        binding.applyEvent(SurfaceEventType.snapshot, {
          'surface': {
            'schema': 1,
            'surface_id': fakeSurfaceId,
            'name': 'x',
            'renderer': 'fake',
            'renderer_version': '1',
            'revision': 1,
            'title': 'T',
            'fallback_text': 'F',
            'status': 'ready',
            'actions': <String>[],
            'payload': <String, dynamic>{},
          },
        });
        expect(gateway.reads, isEmpty);

        gateway.replayEpoch = 'epoch-a';
        await pumpEventQueue();
        expect(
          gateway.reads,
          isEmpty,
          reason: 'the first epoch seen is no news',
        );

        // A reconnect to the same gateway process.
        gateway.supported = false;
        gateway.supported = true;
        gateway.replayEpoch = 'epoch-a';
        await pumpEventQueue();
        expect(gateway.reads, isEmpty);

        // The gateway restarted: its event ring is gone.
        gateway.replayEpoch = 'epoch-b';
        await pumpEventQueue();
        expect(gateway.reads, [fakeSurfaceId]);
        expect(
          binding.store.diagnostics.map((line) => '$line'),
          contains('reseed (replay_epoch)'),
        );
      },
    );

    test('with the setting off an epoch change reads nothing', () async {
      final gateway = FakeSurfacesGateway()
        ..surfaces[fakeSurfaceId] = fakeEnvelope();
      final binding = ChatSurfacesBinding(
        gateway: gateway,
        localState: SurfaceLocalStateStore(
          scope: 'epoch-off',
          preferences: SharedPreferences.getInstance(),
        ),
      );
      addTearDown(binding.dispose);
      surfacesEnabled.value = false;
      gateway.replayEpoch = 'epoch-a';
      gateway.replayEpoch = 'epoch-b';
      await pumpEventQueue();
      expect(gateway.reads, isEmpty);
      expect(gateway.lists, 0);
    });
  });

  group('Image', () {
    test('sources', () {
      const trusted = {'https://gateway.example:8642'};
      expect(hermesImageSource(_pixel, trusted), HermesImageSource.inline);
      // The gateway documents no image route for surfaces, so an image on
      // the gateway waits for a tap like any other.
      expect(hermesSurfaceImageRoutes, isEmpty);
      expect(
        hermesImageSource('https://gateway.example:8642/media/a.png', trusted),
        HermesImageSource.remote,
      );
      // With a documented route, only that route loads when drawn: not
      // another path, not with a query, not by climbing out of it.
      const routes = ['/media/surfaces/'];
      HermesImageSource at(String path) => hermesImageSource(
        'https://gateway.example:8642$path',
        trusted,
        routes: routes,
      );
      expect(at('/media/surfaces/a.png'), HermesImageSource.trusted);
      expect(at('/api/sessions'), HermesImageSource.remote);
      expect(at('/media/surfaces/a.png?next=/api'), HermesImageSource.remote);
      expect(at('/media/surfaces/../../api/x'), HermesImageSource.remote);
      expect(
        hermesImageSource(
          'https://other.example/media/surfaces/a.png',
          trusted,
          routes: routes,
        ),
        HermesImageSource.remote,
      );
      for (final url in [
        'https://tracker.example/pixel.png',
        // Same host, another port or scheme: another origin.
        'https://gateway.example/media/a.png',
        'http://gateway.example:8642/media/a.png',
        'https://gateway.example.evil.example:8642/a.png',
      ]) {
        expect(hermesImageSource(url, trusted), HermesImageSource.remote);
      }
      for (final url in [
        'file:///sdcard/a.png',
        'content://media/1',
        'data:text/html;base64,PGI+',
        'data:image/svg+xml;base64,PHN2Zz4=',
        'javascript:alert(1)',
        'https://gateway.example:8642.evil.example/a.png',
        'not a url',
      ]) {
        expect(hermesImageSource(url, trusted), HermesImageSource.refused);
      }
    });

    testWidgets('a remote image waits for a tap; nothing is fetched before', (
      tester,
    ) async {
      await pumpA2ui(
        tester,
        a2uiEnvelope(_imageCard('https://tracker.example/pixel.png')),
      );
      expect(_networkImages(tester), isEmpty);
      expect(find.byKey(const Key('surface-image-placeholder')), findsOne);
      expect(find.text('Rack photo'), findsOneWidget);
      expect(find.text('Load image'), findsOneWidget);
      // Rebuilding the card does not load it either.
      await tester.pump(const Duration(seconds: 1));
      expect(_networkImages(tester), isEmpty);

      await tester.tap(find.text('Load image'));
      await tester.pump();
      expect(_networkImages(tester), hasLength(1));
      expect(
        (_networkImages(tester).single.image as NetworkImage).url,
        'https://tracker.example/pixel.png',
      );
      // The test binding answers every request with 400: drain the error.
      await tester.pump();
      tester.takeException();
    });

    testWidgets('a data: image is drawn from its own bytes', (tester) async {
      await pumpA2ui(tester, a2uiEnvelope(_imageCard(_pixel)));
      expect(_networkImages(tester), isEmpty);
      expect(find.byKey(const Key('surface-image-placeholder')), findsNothing);
      final image = tester.widget<Image>(find.byType(Image));
      expect(image.image, isA<MemoryImage>());
      expect(find.text('Load image'), findsNothing);
    });

    testWidgets('an image on this connection\'s gateway waits for a tap too', (
      tester,
    ) async {
      final binding = ChatSurfacesBinding(
        gateway: FakeSurfacesGateway(),
        connectionIdentity: 'https://gateway.example:8642||',
        localState: SurfaceLocalStateStore(
          scope: 'image-test',
          preferences: SharedPreferences.getInstance(),
        ),
      );
      addTearDown(binding.dispose);
      expect(binding.trustedImageOrigins, {'https://gateway.example:8642'});
      await tester.pumpWidget(
        testAppWithL10n(
          Scaffold(
            body: SurfaceCard(
              surfaceId: a2uiSurfaceId,
              title: 'Rack',
              fallbackText: 'A photo of the rack.',
              status: SurfaceStatus.ready,
              registry: binding.registry,
              envelope: a2uiEnvelope(
                _imageCard('https://gateway.example:8642/api/sessions'),
              ),
              trustedImageOrigins: binding.trustedImageOrigins,
            ),
          ),
        ),
      );
      await tester.pump();
      expect(_networkImages(tester), isEmpty);
      expect(find.text('Load image'), findsOneWidget);
    });

    test('a connection identity with ws:// and wss:// parts names origins '
        'without throwing', () {
      expect(
        ChatSurfacesBinding.originsOf(
          'http://10.0.2.2:9119|/gw|ws://10.0.2.2:8642/ws',
        ),
        {'http://10.0.2.2:9119', 'http://10.0.2.2:8642'},
      );
      expect(
        ChatSurfacesBinding.originsOf('wss://gateway.example/ws||not a url'),
        {'https://gateway.example'},
      );
      expect(ChatSurfacesBinding.originsOf('||'), isEmpty);
      // The getter the card reads on every build.
      final binding = ChatSurfacesBinding(
        gateway: FakeSurfacesGateway(),
        connectionIdentity: 'https://gateway.example|/p|wss://gateway.example',
        localState: SurfaceLocalStateStore(
          scope: 'ws-test',
          preferences: SharedPreferences.getInstance(),
        ),
      );
      addTearDown(binding.dispose);
      expect(binding.trustedImageOrigins, {'https://gateway.example'});
    });

    testWidgets('a URL that is not a web or data image is never loaded', (
      tester,
    ) async {
      await pumpA2ui(tester, a2uiEnvelope(_imageCard('file:///sdcard/a.png')));
      expect(find.byType(Image), findsNothing);
      expect(find.text('Load image'), findsNothing);
      expect(find.text('Rack photo'), findsOneWidget);
    });
  });
}
