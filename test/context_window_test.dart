import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/context_window.dart';
import 'package:hermes_android/core/services/context_window_tracker.dart';
import 'package:hermes_android/core/services/ws_client.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/widgets/chat_composer.dart';
import 'package:hermes_android/core/widgets/context_window_ring.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/thread_chat_harness.dart';

Map<String, dynamic> _usage(int used, int max, {String model = 'm-1'}) => {
  'model': model,
  'input': 99999,
  'total': 123456,
  'context_used': used,
  'context_max': max,
  'context_percent': (used / max * 100).round(),
  'context_source': 'provider_usage',
  'context_estimated': false,
};

StreamEvent _frame(
  String type,
  Map<String, dynamic> data, {
  String sid = 'rt-1',
  int? seq,
}) => StreamEvent(type: type, data: data, sessionId: sid, seq: seq);

void main() {
  group('ContextWindowSample.fromUsage', () {
    test('reads the nested context figures only', () {
      final sample = ContextWindowSample.fromUsage(_usage(36000, 100000))!;
      expect(sample.used, 36000);
      expect(sample.max, 100000);
      expect(sample.approxPercentLeft, 64);
      expect(sample.isLow, isFalse);
      expect(sample.model, 'm-1');
    });

    test('missing figures are not reported, never 0% or 100%', () {
      // snapshot_usage before a model call / after a restart: counters only.
      expect(
        ContextWindowSample.fromUsage({
          'model': 'm',
          'input': 5000,
          'output': 300,
          'total': 5300,
          'calls': 2,
        }),
        isNull,
      );
      expect(ContextWindowSample.fromUsage({'context_used': 10}), isNull);
      expect(ContextWindowSample.fromUsage({'context_max': 10}), isNull);
      expect(ContextWindowSample.fromUsage(null), isNull);
      expect(ContextWindowSample.fromUsage('usage'), isNull);
    });

    test('corrupt figures are rejected', () {
      for (final usage in [
        {'context_used': -1, 'context_max': 100},
        {'context_used': 10, 'context_max': 0},
        {'context_used': 101, 'context_max': 100},
        {'context_used': '10', 'context_max': 100},
        {'context_used': true, 'context_max': 100},
        {'context_used': 1.5, 'context_max': 100},
        {'context_used': double.nan, 'context_max': 100},
      ]) {
        expect(ContextWindowSample.fromUsage(usage), isNull, reason: '$usage');
      }
    });

    test('rounding never claims a full or empty window', () {
      expect(
        const ContextWindowSample(used: 1, max: 200000).approxPercentLeft,
        99,
      );
      expect(
        const ContextWindowSample(used: 199999, max: 200000).approxPercentLeft,
        1,
      );
      expect(
        const ContextWindowSample(used: 0, max: 10).approxPercentLeft,
        100,
      );
      expect(const ContextWindowSample(used: 10, max: 10).approxPercentLeft, 0);
      expect(const ContextWindowSample(used: 88, max: 100).isLow, isTrue);
    });
  });

  group('ContextWindowTracker', () {
    late ContextWindowTracker tracker;
    final socketA = Object();
    final socketB = Object();

    setUp(() {
      tracker = ContextWindowTracker();
      tracker.bind('chat-1', runtimeSessionId: 'rt-1', connection: socketA);
    });

    test('takes session.usage and message.complete for the bound session', () {
      expect(tracker.sampleFor('chat-1'), isNull);
      tracker.observe(
        socketA,
        _frame('session.usage', {'usage': _usage(20, 100)}),
      );
      expect(tracker.sampleFor('chat-1')!.used, 20);
      tracker.observe(
        socketA,
        _frame('message.complete', {'text': 'ok', 'usage': _usage(30, 100)}),
      );
      expect(tracker.sampleFor('chat-1')!.used, 30);
      // A complete without usage (older gateway) keeps the sample.
      tracker.observe(socketA, _frame('message.complete', {'text': 'ok'}));
      expect(tracker.sampleFor('chat-1')!.used, 30);
    });

    test('ignores top-level counters, other chats, sockets and old seqs', () {
      tracker.observe(
        socketA,
        _frame('session.usage', {'context_tokens': 5, 'context_length': 10}),
      );
      expect(tracker.sampleFor('chat-1'), isNull);
      tracker.observe(
        socketA,
        _frame('session.usage', {'usage': _usage(20, 100)}, sid: 'rt-other'),
      );
      tracker.observe(
        socketB,
        _frame('session.usage', {'usage': _usage(20, 100)}),
      );
      expect(tracker.sampleFor('chat-1'), isNull);
      tracker.observe(
        socketA,
        _frame('session.usage', {'usage': _usage(40, 100)}, seq: 7),
      );
      tracker.observe(
        socketA,
        _frame('session.usage', {'usage': _usage(10, 100)}, seq: 6),
      );
      expect(tracker.sampleFor('chat-1')!.used, 40);
    });

    test('a usage view without context clears instead of going stale', () {
      tracker.observe(
        socketA,
        _frame('session.usage', {'usage': _usage(20, 100)}),
      );
      tracker.observe(
        socketA,
        _frame('message.complete', {
          'usage': {'model': 'm-1', 'input': 9, 'total': 9},
        }),
      );
      expect(tracker.sampleFor('chat-1'), isNull);
    });

    test('compaction clears until a new frame reports', () {
      tracker.observe(
        socketA,
        _frame('session.usage', {'usage': _usage(90, 100)}),
      );
      tracker.observe(socketA, _frame('status.update', {'kind': 'compacting'}));
      expect(tracker.sampleFor('chat-1'), isNull);
      tracker.observe(socketA, _frame('status.update', {'kind': 'compacted'}));
      expect(tracker.sampleFor('chat-1'), isNull);
      tracker.observe(
        socketA,
        _frame('session.usage', {'usage': _usage(25, 100)}),
      );
      expect(tracker.sampleFor('chat-1')!.used, 25);
    });

    test('reconnect: lost socket clears, rebind snapshot replaces', () {
      tracker.observe(
        socketA,
        _frame('session.usage', {'usage': _usage(20, 100)}),
      );
      tracker.connectionLost(socketA);
      expect(tracker.sampleFor('chat-1'), isNull);
      // Old socket frames after the loss are dropped.
      tracker.observe(
        socketA,
        _frame('session.usage', {'usage': _usage(20, 100)}),
      );
      expect(tracker.sampleFor('chat-1'), isNull);
      // A restarted gateway's resume carries counters only.
      tracker.bind(
        'chat-1',
        runtimeSessionId: 'rt-1',
        connection: socketB,
        info: {
          'usage': {'model': 'm-1', 'input': 10},
        },
      );
      expect(tracker.sampleFor('chat-1'), isNull);
      tracker.bind(
        'chat-1',
        runtimeSessionId: 'rt-1',
        connection: socketB,
        info: {'usage': _usage(50, 100)},
      );
      expect(tracker.sampleFor('chat-1')!.used, 50);
    });

    test('model switch drops the old window until the new model reports', () {
      tracker.observe(
        socketA,
        _frame('session.usage', {'usage': _usage(20, 100, model: 'old')}),
      );
      tracker.modelChanged('chat-1', 'new');
      expect(tracker.sampleFor('chat-1'), isNull);
      tracker.observe(
        socketA,
        _frame('session.usage', {'usage': _usage(20, 100, model: 'old')}),
      );
      expect(tracker.sampleFor('chat-1'), isNull);
      tracker.observe(
        socketA,
        _frame('session.usage', {
          'usage': _usage(5, 400, model: 'provider/new'),
        }),
      );
      expect(tracker.sampleFor('chat-1')!.max, 400);
      // Re-applying the same model keeps the sample.
      tracker.modelChanged('chat-1', 'new');
      expect(tracker.sampleFor('chat-1')!.max, 400);
    });
  });

  group('ChatScreen ring', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/image_picker'),
            (_) async => null,
          );
    });

    Finder pill() => find.byKey(ChatComposer.modelPillKey);
    Finder ring() =>
        find.descendant(of: pill(), matching: find.byType(ContextWindowRing));

    Future<void> expand(WidgetTester tester) async {
      await tester.tap(find.byType(TextField));
      await tester.pump();
      await tester.pump();
    }

    String pillValue(WidgetTester tester) {
      final node = tester.getSemantics(
        find.ancestor(of: pill(), matching: find.byType(Semantics)).first,
      );
      return node.value;
    }

    testWidgets('lives in the expanded pill only, spoken with the model', (
      tester,
    ) async {
      final samples = ValueNotifier<ContextWindowSample?>(null);
      final chat = await pumpThreadChat(tester, contextWindow: samples);
      // Folded composer: unchanged, no pill and no ring.
      expect(find.byType(ContextWindowRing), findsNothing);
      await expand(tester);
      expect(ring(), findsOneWidget);
      expect(pillValue(tester), contains('Context: not reported'));
      samples.value = const ContextWindowSample(used: 36, max: 100);
      await tester.pump();
      expect(pillValue(tester), contains('Context: about 64% left'));
      samples.value = const ContextWindowSample(used: 88, max: 100);
      await tester.pump();
      expect(pillValue(tester), contains('Context: low, about 12% left'));
      expect(
        tester.widget<ContextWindowRing>(ring()).view.status,
        ContextWindowStatus.low,
      );
      // No tap target of its own: the pill is the only button.
      expect(
        find.descendant(of: pill(), matching: find.byType(InkWell)),
        findsOneWidget,
      );

      // Mid-turn: pill disabled as before; compaction shows in the ring.
      await chat.send(tester, 'Continue');
      chat.remote.emit('status.update', {'kind': 'compacting'});
      await tester.pump();
      await expand(tester);
      expect(
        tester.widget<ContextWindowRing>(ring()).view.status,
        ContextWindowStatus.compacting,
      );
      expect(pillValue(tester), contains('summarizing conversation'));
      expect(
        tester.widget<ChatComposer>(find.byType(ChatComposer)).onModelTap,
        isNull,
      );
      chat.remote.finish();
      await threadFrames(tester);
    });

    testWidgets('narrow composer keeps ring and pill without overflow', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(300, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final samples = ValueNotifier<ContextWindowSample?>(
        const ContextWindowSample(used: 40, max: 100),
      );
      await pumpThreadChat(tester, contextWindow: samples);
      await expand(tester);
      expect(tester.takeException(), isNull);
      final ringRect = tester.getRect(ring());
      final pillRect = tester.getRect(pill());
      expect(ringRect.left - pillRect.left, 10);
      expect(ringRect.center.dy, closeTo(pillRect.center.dy, 0.5));
      expect(ringRect.size, const Size(18, 18));
    });

    for (final brightness in Brightness.values) {
      testWidgets('narrow expanded composer in ${brightness.name}', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final samples = ValueNotifier<ContextWindowSample?>(
          const ContextWindowSample(used: 36, max: 100),
        );
        await pumpThreadChat(
          tester,
          contextWindow: samples,
          theme: hermesTheme(brightness),
        );
        await expand(tester);
        await expectLater(
          find.byKey(ChatComposer.cardKey),
          matchesGoldenFile(
            'goldens/context_ring_composer_${brightness.name}.png',
          ),
        );
        samples.value = const ContextWindowSample(used: 90, max: 100);
        await tester.pump();
        await expectLater(
          find.byKey(ChatComposer.cardKey),
          matchesGoldenFile(
            'goldens/context_ring_composer_low_${brightness.name}.png',
          ),
        );
      });
    }

    testWidgets('without a context source the pill has no ring', (
      tester,
    ) async {
      await pumpThreadChat(tester);
      await expand(tester);
      expect(pill(), findsOneWidget);
      expect(find.byType(ContextWindowRing), findsNothing);
    });
  });

  group('ring visuals', () {
    Widget host(Brightness brightness, List<ContextWindowView> views) =>
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: hermesTheme(brightness),
          home: Scaffold(
            body: Center(
              child: RepaintBoundary(
                key: const Key('rings'),
                child: ColoredBox(
                  color: hermesTheme(brightness).colorScheme.surface,
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final view in views)
                          Padding(
                            padding: const EdgeInsets.all(4),
                            child: ContextWindowRing(view: view, size: 36),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );

    const views = [
      ContextWindowView(sample: ContextWindowSample(used: 36, max: 100)),
      ContextWindowView(sample: ContextWindowSample(used: 88, max: 100)),
      ContextWindowView(compacting: true),
      ContextWindowView.unavailable,
    ];

    for (final brightness in Brightness.values) {
      testWidgets('states in ${brightness.name}', (tester) async {
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(disableAnimations: true);
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );
        await tester.pumpWidget(host(brightness, views));
        await expectLater(
          find.byKey(const Key('rings')),
          matchesGoldenFile('goldens/context_ring_${brightness.name}.png'),
        );
      });
    }
  });
}
