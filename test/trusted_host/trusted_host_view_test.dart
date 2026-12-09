import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/trusted_host/trusted_host_controller.dart';
import 'package:hermes_android/core/trusted_host/trusted_host_messages.dart';
import 'package:hermes_android/core/widgets/trusted_host_view.dart';

import '../support/fake_platform_views.dart';

/// Stands in for the platform view.
class FakeTrustedHostBackend implements TrustedHostBackend {
  final raw = StreamController<String>.broadcast();
  final drops = StreamController<void>.broadcast();
  final goneEvents = StreamController<void>.broadcast();
  final sent = <String>[];
  Map<String, Object?>? loaded;
  bool loadResult = true;
  bool disposed = false;
  int viewsBuilt = 0;

  @override
  Widget buildView(BuildContext context) {
    viewsBuilt++;
    return const SizedBox.expand(key: Key('fake-native-view'));
  }

  @override
  Future<bool> load({
    required String assetPath,
    required String channelId,
    required List<String> allowedTypes,
    required Map<String, String> query,
  }) async {
    loaded = {
      'assetPath': assetPath,
      'channelId': channelId,
      'allowedTypes': allowedTypes,
      'query': query,
    };
    return loadResult;
  }

  @override
  Future<bool> send(String json) async {
    sent.add(json);
    return true;
  }

  @override
  Stream<String> get rawMessages => raw.stream;
  @override
  Stream<void> get nativeDrops => drops.stream;
  @override
  Stream<void> get gone => goneEvents.stream;

  @override
  Future<void> dispose() async => disposed = true;
}

void main() {
  test('each controller gets its own 256-bit channel id', () {
    final ids = {
      for (var i = 0; i < 200; i++) TrustedHostController.newChannelId(),
    };
    expect(ids, hasLength(200));
    for (final id in ids) {
      expect(id, matches(RegExp(r'^[A-Za-z0-9_-]{43}$')));
      expect(base64Url.decode('$id='), hasLength(32));
    }
  });

  test('load passes the page, the channel and the contract types', () async {
    final backend = FakeTrustedHostBackend();
    final controller = TrustedHostController(backend: backend);
    expect(
      await controller.load(
        'assets/canvas/index.html',
        channelId: controller.channelId,
        queryParameters: {'engine': 'list', 'channel': 'spoofed'},
      ),
      isTrue,
    );
    expect(backend.loaded, {
      'assetPath': 'assets/canvas/index.html',
      'channelId': controller.channelId,
      'allowedTypes': TrustedHostMessageValidator.pageTypes,
      'query': {'engine': 'list'},
    });
    // One page per controller.
    expect(
      await controller.load(
        'assets/canvas/index.html',
        channelId: controller.channelId,
      ),
      isFalse,
    );
    controller.dispose();
  });

  test('load refuses a channel that is not this controller\'s', () async {
    final backend = FakeTrustedHostBackend();
    final controller = TrustedHostController(backend: backend);
    expect(
      await controller.load('assets/canvas/index.html', channelId: 'another'),
      isFalse,
    );
    expect(backend.loaded, isNull);
    controller.dispose();
  });

  test(
    'only validated messages reach the stream; the rest are counted',
    () async {
      final backend = FakeTrustedHostBackend();
      final controller = TrustedHostController(backend: backend);
      final received = <TrustedHostMessage>[];
      controller.messages.listen(received.add);

      String msg(Map<String, dynamic> m) =>
          jsonEncode({'v': 1, 'channel': controller.channelId, ...m});
      backend.raw
        ..add(
          msg({'type': 'ready', 'engine': 'reactflow', 'engine_version': '12'}),
        )
        ..add(
          msg({
            'type': 'ready',
            'engine': 'reactflow',
            'engine_version': '12',
            'channel': 'x',
          }),
        )
        ..add(
          msg({
            'type': 'ready',
            'engine': 'reactflow',
            'engine_version': '12',
            'v': 2,
          }),
        )
        ..add(msg({'type': 'exec'}))
        ..add(msg({'type': 'viewport', 'x': 0, 'y': 0}))
        ..add('A' * (trustedHostMaxMessageBytes + 1))
        ..add(
          msg({
            'type': 'selection',
            'ids': ['n1'],
            'labels': ['One'],
          }),
        );
      backend.drops.add(null);
      await pumpEventQueue();

      expect(received.map((m) => m.type), ['ready', 'selection']);
      expect(controller.droppedMessages, {
        TrustedHostDropReason.channel: 1,
        TrustedHostDropReason.version: 1,
        TrustedHostDropReason.unknownType: 1,
        TrustedHostDropReason.schema: 1,
        TrustedHostDropReason.oversize: 1,
        TrustedHostDropReason.native: 1,
      });
      controller.dispose();
    },
  );

  test('send stamps the version and channel and enforces the limit', () async {
    final backend = FakeTrustedHostBackend();
    final controller = TrustedHostController(backend: backend);
    expect(
      await controller.send({
        'type': 'set_mode',
        'mode': 'read',
        'channel': 'x',
        'v': 9,
      }),
      isTrue,
    );
    expect(jsonDecode(backend.sent.single), {
      'type': 'set_mode',
      'mode': 'read',
      'v': 1,
      'channel': controller.channelId,
    });
    expect(await controller.send({'mode': 'read'}), isFalse);
    expect(
      await controller.send({
        'type': 'image',
        'data_url': 'A' * trustedHostMaxMessageBytes,
      }),
      isFalse,
    );
    expect(backend.sent, hasLength(1));
    controller.dispose();
    expect(
      await controller.send({'type': 'set_mode', 'mode': 'edit'}),
      isFalse,
    );
  });

  testWidgets('dispose tears the native view down', (tester) async {
    final backend = FakeTrustedHostBackend();
    final controller = TrustedHostController(backend: backend);
    final received = <TrustedHostMessage>[];
    var done = false;
    controller.messages.listen(received.add, onDone: () => done = true);

    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: TrustedHostView(controller: controller),
      ),
    );
    expect(find.byKey(const Key('fake-native-view')), findsOneWidget);

    controller.dispose();
    await tester.pump();
    expect(find.byKey(const Key('fake-native-view')), findsNothing);
    expect(backend.disposed, isTrue);
    expect(controller.isDisposed, isTrue);
    expect(done, isTrue);

    // Nothing sent by a page after teardown is delivered.
    backend.raw.add(
      jsonEncode({
        'v': 1,
        'channel': controller.channelId,
        'type': 'error',
        'message': 'late',
      }),
    );
    await tester.pump();
    expect(received, isEmpty);
    controller.dispose(); // A second call is harmless.

    // A view mounted for a disposed controller builds nothing native.
    final built = backend.viewsBuilt;
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: TrustedHostView(key: UniqueKey(), controller: controller),
      ),
    );
    expect(backend.viewsBuilt, built);
  });

  testWidgets('a failed load or a dead page shows the placeholder', (
    tester,
  ) async {
    final backend = FakeTrustedHostBackend()..loadResult = false;
    final controller = TrustedHostController(backend: backend);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: TrustedHostView(
          controller: controller,
          unavailable: const Text('unavailable'),
        ),
      ),
    );
    expect(
      await controller.load(
        'assets/canvas/index.html',
        channelId: controller.channelId,
      ),
      isFalse,
    );
    await tester.pump();
    expect(find.text('unavailable'), findsOneWidget);
    expect(find.byKey(const Key('fake-native-view')), findsNothing);
    controller.dispose();

    final backend2 = FakeTrustedHostBackend();
    final controller2 = TrustedHostController(backend: backend2);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: TrustedHostView(
          controller: controller2,
          unavailable: const Text('unavailable'),
        ),
      ),
    );
    expect(find.byKey(const Key('fake-native-view')), findsOneWidget);
    backend2.goneEvents.add(null);
    await tester.pump();
    await tester.pump();
    expect(find.text('unavailable'), findsOneWidget);
    controller2.dispose();
  });

  group('placement rule G3', () {
    testWidgets('a trusted host inside a Scrollable fails an assertion', (
      tester,
    ) async {
      final controller = TrustedHostController(
        backend: FakeTrustedHostBackend(),
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: ListView(
            children: [
              SizedBox(
                height: 300,
                child: TrustedHostView(controller: controller),
              ),
            ],
          ),
        ),
      );
      final error = tester.takeException();
      expect(error, isA<FlutterError>());
      final message = (error as FlutterError).toStringDeep();
      expect(message, contains('TrustedHostView'));
      expect(message, contains('G3'));
    });

    testWidgets('a trusted host outside any list builds its view', (
      tester,
    ) async {
      final controller = TrustedHostController(
        backend: FakeTrustedHostBackend(),
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Column(
            children: [
              const Text('chrome'),
              Expanded(child: TrustedHostView(controller: controller)),
            ],
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('fake-native-view')), findsOneWidget);
    });
  });

  // Task 8.2 (W5): in the background no frame removes the platform view, so
  // disposing the controller releases the WebView over its own channel.
  testWidgets('disposing the platform backend releases the WebView without '
      'waiting for a frame', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final views = FakeAndroidPlatformViews(
      tester,
      viewType: PlatformTrustedHostBackend.viewType,
    );
    final controller = TrustedHostController();
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: TrustedHostView(controller: controller),
      ),
    );
    expect(views.created, hasLength(1));
    final id = views.created.single;
    expect(views.viewCalls[id], isNull);

    controller.dispose();
    await tester.idle();
    expect(views.viewCalls[id]!.map((call) => call.method), ['release']);
    // The platform view itself goes with the next frame.
    expect(views.disposed, isEmpty);
    await tester.pump();
    expect(views.disposed, [id]);
    debugDefaultTargetPlatformOverride = null;
  });
}
