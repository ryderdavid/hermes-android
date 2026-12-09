import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/mock/mock_binding.dart';
import 'package:hermes_android/core/surfaces/mock/mock_device_posters.dart';
import 'package:hermes_android/core/surfaces/mock/mock_surface_renderer.dart';
import 'package:hermes_android/core/surfaces/surface_renderer.dart';
import 'package:hermes_android/core/surfaces/surface_store.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/l10n_test_utils.dart';
import 'fake_mock_gateway.dart';
import 'fake_studio_page.dart';

/// Draws strips without a WebView and counts how often it was asked.
class FakeCapturer implements MockPosterCapturer {
  final calls = <String>[];
  bool fail = false;

  @override
  Future<List<Uint8List>?> captureStrip({
    required List<dynamic> tree,
    required List<dynamic> rules,
    required String pack,
  }) async {
    calls.add(pack);
    return fail ? null : posterPngs.reversed.toList();
  }
}

/// A [MockPosterStripStore] in memory, shared across bindings like the
/// device's cache directory.
class MemoryStripStore implements MockPosterStripStore {
  final strips = <String, List<Uint8List>>{};

  @override
  Future<List<Uint8List>?> read(String key) async => strips[key];

  @override
  Future<void> write(String key, List<Uint8List> strip) async =>
      strips[key] = strip;
}

void main() {
  late FakeMockGateway gateway;
  late FakeCapturer capturer;
  late MemoryStripStore store;
  late ChatMockBinding binding;

  ChatMockBinding newBinding() =>
      ChatMockBinding(
          store: SurfaceStore(),
          comments: testCommentStore(),
          openWorkspace: (_) {},
        )
        ..gateway = gateway
        ..devicePosters = MockDevicePosters(capturer: capturer, store: store);

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    gateway = FakeMockGateway();
    capturer = FakeCapturer();
    store = MemoryStripStore();
    binding = newBinding();
  });

  tearDown(() => binding.dispose());

  SurfaceEnvelope envelope({String status = 'ready', bool posters = true}) =>
      mockEnvelope(
        payload: {
          ...threadsPayload(),
          if (posters) 'posters': posterRefs(),
          'poster_status': status,
        },
      );

  Widget chat(SurfaceEnvelope envelope) => testAppWithL10n(
    Scaffold(
      body: MockScope(
        binding: binding,
        child: ListView(
          children: [
            Builder(
              builder: (c) => MockSurfaceRenderer().build(
                c,
                SurfaceRenderRequest(envelope: envelope, onFailure: (_) {}),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Finder devicePoster(int i) => find.byKey(ValueKey('mock-device-poster-$i'));
  Finder macPoster(int i) => find.byKey(ValueKey('mock-poster-$i'));

  testWidgets('posters pending past the wait: the phone draws the strip', (
    tester,
  ) async {
    await tester.pumpWidget(chat(envelope(status: 'pending', posters: false)));
    await tester.pump();
    expect(find.byKey(const Key('mock-poster-fallback')), findsOneWidget);
    await tester.pump(kMockPosterWait - const Duration(seconds: 1));
    expect(capturer.calls, isEmpty, reason: 'the Mac still has time');
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(capturer.calls, ['android-m3e']);
    expect(find.byKey(const Key('mock-poster-card')), findsOneWidget);
    expect(find.byKey(const Key('mock-poster-fallback')), findsNothing);
    for (var i = 0; i < 3; i++) {
      expect(devicePoster(i), findsOneWidget);
    }
    // Kept on the device, never sent to the gateway.
    expect(store.strips, hasLength(1));
    expect(gateway.calls, isEmpty);
  });

  testWidgets('posters unavailable: the phone draws the strip at once', (
    tester,
  ) async {
    await tester.pumpWidget(
      chat(envelope(status: 'unavailable', posters: false)),
    );
    await tester.pump();
    await tester.pump();
    expect(capturer.calls, ['android-m3e']);
    expect(devicePoster(0), findsOneWidget);
  });

  testWidgets('a poster fetch that fails: the phone draws the strip', (
    tester,
  ) async {
    gateway.postersFail = true;
    await tester.pumpWidget(chat(envelope()));
    await tester.pump();
    await tester.pump();
    await tester.pump();
    expect(capturer.calls, ['android-m3e']);
    expect(find.byKey(const Key('mock-poster-card')), findsOneWidget);
    expect(devicePoster(2), findsOneWidget);
  });

  testWidgets('a Mac poster that arrives later replaces the phone strip', (
    tester,
  ) async {
    await tester.pumpWidget(chat(envelope(status: 'pending', posters: false)));
    await tester.pump(kMockPosterWait);
    await tester.pump();
    expect(devicePoster(0), findsOneWidget);
    binding.applyEvent('ui.mock.posters', {
      'surface_id': 's_m0c4d1e5f6a7',
      'revision': 2,
      'posters': posterRefs(),
      'poster_status': 'ready',
    });
    await tester.pump();
    await tester.pump();
    for (var i = 0; i < 3; i++) {
      expect(macPoster(i), findsOneWidget);
      expect(devicePoster(i), findsNothing);
    }
    expect(capturer.calls, hasLength(1));
  });

  testWidgets('Mac posters that load: no capture at all', (tester) async {
    await tester.pumpWidget(chat(envelope()));
    await tester.pump(kMockPosterWait * 2);
    expect(macPoster(0), findsOneWidget);
    expect(capturer.calls, isEmpty);
  });

  testWidgets('the cached strip is reused on reopen', (tester) async {
    await tester.pumpWidget(
      chat(envelope(status: 'unavailable', posters: false)),
    );
    await tester.pump();
    await tester.pump();
    expect(capturer.calls, hasLength(1));
    // The chat closes and opens again: a new binding over the same cache.
    await tester.pumpWidget(const SizedBox());
    binding.dispose();
    capturer = FakeCapturer();
    binding = newBinding();
    await tester.pumpWidget(
      chat(envelope(status: 'unavailable', posters: false)),
    );
    await tester.pump();
    await tester.pump();
    expect(capturer.calls, isEmpty);
    expect(devicePoster(0), findsOneWidget);
  });

  testWidgets('a failed capture keeps the text fallback', (tester) async {
    capturer.fail = true;
    await tester.pumpWidget(
      chat(envelope(status: 'unavailable', posters: false)),
    );
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const Key('mock-poster-fallback')), findsOneWidget);
    await tester.pump();
    expect(capturer.calls, hasLength(1), reason: 'not retried this run');
  });

  group('platform capture', () {
    const channel = MethodChannel('com.hermesagent.hermes_android/html_poster');
    final calls = <MethodCall>[];

    setUp(() {
      calls.clear();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            calls.add(call);
            return posterPngs[calls.length - 1];
          });
    });

    tearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null),
    );

    test('draws each state from the Studio poster page at 412 x 892', () async {
      final payload = threadsPayload();
      final strip = await const PlatformMockPosterCapturer().captureStrip(
        tree: payload['tree'] as List,
        rules: payload['rules'] as List,
        pack: 'ios-26',
      );
      expect(strip, posterPngs);
      expect(calls.map((c) => c.method), everyElement('captureStudio'));
      final states = <String>[];
      for (final call in calls) {
        final args = call.arguments as Map;
        expect(args['page'], 'assets/mock_studio/poster.html');
        expect(args['width'], 412);
        expect(args['height'], 892);
        expect(args['pixelRatio'], 1.0);
        final data = (args['files'] as Map)['poster-data.js'] as String;
        expect(data, startsWith('window.HERMES_MOCK_POSTER = '));
        final json =
            jsonDecode(
                  data.substring(
                    'window.HERMES_MOCK_POSTER = '.length,
                    data.length - 2,
                  ),
                )
                as Map;
        expect(json['pack'], 'ios-26');
        expect(json['width_class'], 'compact');
        states.add(json['state'] as String);
      }
      expect(states, ['populated', 'empty', 'error']);
    });
  });

  test('poster data escapes non-ASCII as the Mac worker writes it', () {
    final data = mockPosterData(
      tree: ['\u00e9\u2028'],
      rules: const [],
      pack: 'android-m3e',
      state: 'empty',
    );
    expect(data.codeUnits.every((u) => u < 0x80), isTrue);
    expect(data, contains(r'\u00e9\u2028'));
  });
}
