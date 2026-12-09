import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/expressive/loading.dart';
import 'package:hermes_android/core/widgets/activity_row.dart';
import 'package:hermes_android/core/widgets/chat_composer.dart';
import 'package:hermes_android/core/widgets/floating_composer.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/thread_chat_harness.dart';

import 'package:hermes_android/core/theme/hermes_icons.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/image_picker'),
          (_) async => null,
        );
  });

  testWidgets('shows compaction throughout the wait, then clears on reply', (
    tester,
  ) async {
    final chat = await pumpThreadChat(tester);
    final indicator = find.text('Summarizing conversation…').hitTestable();
    await chat.send(tester, 'Continue');
    expect(indicator, findsNothing);

    chat.remote.emit('status.update', {'kind': 'compacting'});
    await tester.pump();
    expect(indicator, findsOneWidget);
    final row = find.byType(CompactionStatusRow);
    expect(
      find.ancestor(of: row, matching: find.byType(ListView)),
      findsOneWidget,
    );
    expect(
      tester.getTopLeft(row).dy,
      greaterThanOrEqualTo(
        tester.getBottomLeft(find.text('Continue').first).dy,
      ),
    );
    expect(
      tester.getBottomLeft(row).dy,
      lessThanOrEqualTo(tester.getTopLeft(find.byKey(ChatComposer.cardKey)).dy),
    );
    expect(
      find.descendant(
        of: row,
        matching: find.byType(ExpressiveLoadingIndicator),
      ),
      findsOneWidget,
    );
    expect(tester.getSemantics(row).flagsCollection.isLiveRegion, isTrue);
    chat.remote.emit('status.update', {'kind': 'heartbeat', 'text': 'Working'});
    await tester.pump(const Duration(seconds: 30));
    expect(indicator, findsOneWidget);

    chat.remote.emit('status.update', {'kind': 'compacted'});
    await tester.pump();
    expect(indicator, findsNothing);
    chat.remote.emit('status.update', {'kind': 'compacting'});
    await tester.pump();
    chat.remote.finish();
    await tester.pump();
    expect(indicator, findsNothing);
  });

  testWidgets('shows observed compaction only for the open chat', (
    tester,
  ) async {
    final chat = await pumpThreadChat(tester);
    final indicator = find.text('Summarizing conversation…').hitTestable();
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final composer = find.byKey(ChatComposer.cardKey);
    final idleSize = tester.getSize(composer);
    chat.emitFor('different-chat', 'status.update', {'kind': 'compacting'});
    await tester.pump();
    expect(indicator, findsNothing);
    chat.emit('status.update', {'kind': 'compressing'});
    await tester.pump();
    expect(indicator, findsOneWidget);
    expect(find.byIcon(HermesIcons.autoStories), findsOneWidget);
    expect(find.byKey(ComposerTextField.foldedPreviewKey), findsOneWidget);
    expect(tester.getSize(composer), idleSize);
    chat.emit('status.update', {'kind': 'status', 'text': 'ready'});
    await tester.pump();
    expect(indicator, findsNothing);
  });

  testWidgets(
    'observed compaction follows the tail only while reading at the end',
    (tester) async {
      final chat = await pumpThreadChat(
        tester,
        messages: [
          for (var i = 0; i < 40; i++)
            {'id': i + 1, 'role': 'user', 'content': 'Message ${i + 1}'},
        ],
      );
      final list = tester.widget<ListView>(find.byType(ListView).first);
      final scroll = list.controller!;
      expect(scroll.position.extentAfter, closeTo(0, 1));
      chat.emit('status.update', {'kind': 'compacting'});
      await threadFrames(tester);
      expect(
        find.text('Summarizing conversation…').hitTestable(),
        findsOneWidget,
      );
      expect(scroll.position.extentAfter, closeTo(0, 1));
      chat.emit('status.update', {'kind': 'compacted'});
      await threadFrames(tester);
      scroll.jumpTo(scroll.position.maxScrollExtent / 2);
      await threadFrames(tester);
      final reading = scroll.offset;
      chat.emit('status.update', {'kind': 'compacting'});
      await threadFrames(tester);
      expect(scroll.offset, closeTo(reading, 1));
      expect(
        find.text('Summarizing conversation…').hitTestable(),
        findsNothing,
      );
    },
  );
}
