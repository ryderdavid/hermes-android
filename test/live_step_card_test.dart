import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/gateway_activity.dart';
import 'package:hermes_android/core/services/model_progress.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/utils/chat_display_items.dart';
import 'package:hermes_android/core/widgets/activity_row.dart';
import 'package:hermes_android/core/expressive/linear_indeterminate.dart';
import 'package:hermes_android/core/widgets/live_step_card.dart';
import 'package:hermes_android/core/widgets/now_line.dart';
import 'package:hermes_android/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/thread_chat_harness.dart';

import 'package:hermes_android/core/theme/hermes_icons.dart';

/// One live card per step (hmy-gz1l.1).
void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/image_picker'),
          (_) async => null,
        );
    modelProgress.reset();
  });

  const sentence = "Comparing the app's request with what the gateway sends.";
  ToolStepInfo step(String id, {String? text = sentence, int calls = 3}) =>
      ToolStepInfo(id: id, text: text, calls: calls);

  ChatActivityStep call(
    String id, {
    String name = 'read_file',
    String? purpose,
    String? done,
    ToolStepInfo? inStep,
    bool running = false,
    bool failed = false,
    DateTime? startedAt,
  }) => ChatActivityStep.tool(
    id: id,
    activity: GatewayToolActivity(
      name: name,
      toolId: id,
      phase: running
          ? GatewayToolActivityPhase.running
          : failed
          ? GatewayToolActivityPhase.failed
          : GatewayToolActivityPhase.completed,
      purpose: purpose,
      purposeDone: done,
      step: inStep,
      startedAt: startedAt,
    ),
  );

  group('wire', () {
    test(
      'live frames and stored rows carry the step and the finished form',
      () {
        final live = GatewayToolActivity.fromGatewayEvent('tool.start', {
          'tool_id': 'c1',
          'name': 'read_file',
          'purpose': 'Reading gateway.log',
          'purpose_done': 'Read gateway.log',
          'step': {'id': '2', 'text': sentence, 'calls': 3},
        })!;
        expect(live.step, step('2'));
        expect(live.rowPurpose, 'Reading gateway.log');
        final done = live.merge(
          GatewayToolActivity.fromGatewayEvent('tool.complete', {
            'tool_id': 'c1',
            'name': 'read_file',
            'purpose': 'Reading gateway.log',
            'purpose_done': 'Read gateway.log',
          })!,
        );
        expect(done.rowPurpose, 'Read gateway.log');
        expect(done.step, step('2'), reason: 'kept from the start frame');

        final stored = ToolCallDisplay.fromMap({
          'purpose': 'Searching the web',
          'purpose_done': 'Searched the web',
          'display_metadata': {
            'tool_step': {'id': '1', 'text': 'Looking it up.', 'calls': 1},
          },
        })!;
        expect(stored.purposeDone, 'Searched the web');
        expect(
          stored.step,
          const ToolStepInfo(id: '1', text: 'Looking it up.', calls: 1),
        );
      },
    );

    test('a refined purpose drops the stale finished form', () {
      final start = GatewayToolActivity.fromGatewayEvent('tool.start', {
        'tool_id': 'c1',
        'name': 'terminal',
        'purpose': 'Running a command',
        'purpose_done': 'Ran a command',
      })!;
      final refined = start.merge(
        GatewayToolActivity.fromGatewayEvent('tool.purpose', {
          'tool_id': 'c1',
          'name': 'terminal',
          'purpose': 'Checking the deploy script',
          'purpose_done': 'Checked the deploy script',
          'action_category': 'read',
        })!,
        phaseChange: false,
      );
      expect(refined.purposeDone, 'Checked the deploy script');
    });
  });

  group('grouping', () {
    test('the newest step\'s calls become one card where its first call was, '
        'and its one-sentence bubble goes into the header', () {
      final entries = <dynamic>[
        call('a', inStep: step('1', text: 'Earlier.', calls: 1)),
        {'role': 'assistant', 'content': sentence, '_gateway_interim': true},
        call('b', inStep: step('2')),
        call('c', inStep: step('2'), running: true),
      ];
      final out = withLiveStep(entries);
      expect(out, hasLength(2));
      expect(out.first, same(entries.first));
      final card = out.last as ChatLiveStepItem;
      expect(card.text, sentence);
      expect(card.calls.map((c) => c.id), ['b', 'c']);
      expect(card.segmentCount, 3);
      expect(card.current!.id, 'c');
    });

    test('the turn\'s opening sentence stays a message; the first card does '
        'not repeat it', () {
      final opening = {
        'role': 'assistant',
        'content': sentence,
        '_gateway_interim': true,
      };
      final out = withLiveStep([
        opening,
        call('a', inStep: step('1'), running: true),
      ]);
      expect(out, hasLength(2));
      expect(out.first, same(opening));
      final card = out.last as ChatLiveStepItem;
      expect(card.spoken, isTrue);
    });

    test('a later step\'s sentence is not an opening', () {
      final out = withLiveStep([
        call('a', inStep: step('1', text: 'Earlier.', calls: 1)),
        {'role': 'assistant', 'content': sentence, '_gateway_interim': true},
        call('b', inStep: step('2'), running: true),
      ]);
      expect((out.last as ChatLiveStepItem).spoken, isFalse);
    });

    test('a longer interim message stays a bubble', () {
      final finding = {
        'role': 'assistant',
        'content': '$sentence The gateway answers with 233 issues.',
        '_gateway_interim': true,
      };
      final out = withLiveStep([
        finding,
        call('b', inStep: step('2'), running: true),
      ]);
      expect(out.first, same(finding));
    });

    test('between steps the newest step folds: its card stays as rows and '
        'its sentence is a plain message again', () {
      final bubble = {
        'role': 'assistant',
        'content': sentence,
        '_gateway_interim': true,
      };
      final out = withLiveStep([
        call('a', inStep: step('1', text: 'Earlier.', calls: 1)),
        bubble,
        call('b', inStep: step('2', calls: 2)),
        call('c', inStep: step('2', calls: 2)),
      ]);
      expect(out, hasLength(3));
      expect(out[1], same(bubble));
      final card = out.last as ChatLiveStepItem;
      expect(card.folded, isTrue);
      expect(card.calls.map((c) => c.id), ['b', 'c']);
    });

    test('a gateway that sends no steps keeps plain rows', () {
      final entries = [call('b'), call('c', running: true)];
      expect(withLiveStep(entries), same(entries));
    });
  });

  group('card', () {
    Future<void> pump(WidgetTester tester, Widget child) => tester.pumpWidget(
      MaterialApp(
        theme: hermesTheme(Brightness.light),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Padding(padding: const EdgeInsets.all(16), child: child),
        ),
      ),
    );

    testWidgets('sentence, rail, action line; the rail lists the calls; the '
        'action line opens the running call', (tester) async {
      final t0 = DateTime.utc(2026, 12, 4, 10);
      var now = t0.add(const Duration(seconds: 92));
      ChatActivityStep? opened;
      final item = ChatLiveStepItem(
        id: 'live-step:2',
        text: sentence,
        total: 4,
        calls: [
          call(
            'b',
            purpose: 'Reading client.dart',
            done: 'Read client.dart',
            inStep: step('2', calls: 4),
            startedAt: t0,
          ),
          call(
            'c',
            name: 'terminal',
            purpose: 'Running the board tests',
            inStep: step('2', calls: 4),
            running: true,
            startedAt: t0.add(const Duration(seconds: 74)),
          ),
        ],
      );
      await pump(
        tester,
        LiveStepCard(
          item: item,
          clock: () => now,
          onOpenCall: (c) => opened = c,
        ),
      );
      expect(find.text(sentence), findsOneWidget);
      expect(find.text('2 of 4 · 1:32'), findsOneWidget);
      expect(find.text('Running the board tests'), findsOneWidget);
      expect(find.text('18s'), findsOneWidget);
      expect(find.text('Read client.dart'), findsNothing);

      // Let the card finish growing out of the pill before tapping it.
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.byKey(LiveStepCard.railKey));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        find.text('Read client.dart'),
        findsOneWidget,
        reason: 'past tense in the list',
      );

      // The tap row meets the 48 dp touch target (hmy-fipa).
      expect(
        tester.getSize(find.byKey(LiveStepCard.actionKey)).height,
        greaterThanOrEqualTo(48),
      );
      await tester.tap(find.byKey(LiveStepCard.actionKey));
      expect(opened?.id, 'c');

      now = now.add(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(
        find.text('2 of 4 · 1:33'),
        findsOneWidget,
        reason: 'the clock ticks',
      );
    });

    testWidgets('several calls: only the running segment carries the gentle '
        'M3 worm; one call: no rail (hmy-h1vj)', (tester) async {
      final t0 = DateTime.utc(2026, 12, 4, 10);
      ChatLiveStepItem item(List<ChatActivityStep> calls, int total) =>
          ChatLiveStepItem(id: 'live-step:1', calls: calls, total: total);
      await pump(
        tester,
        LiveStepCard(
          item: item([
            call('a', inStep: step('1')),
            call('b', inStep: step('1'), running: true, startedAt: t0),
          ], 3),
          clock: () => t0,
        ),
      );
      final scheme = Theme.of(tester.element(find.byType(LiveStepCard)))
          .colorScheme;
      expect(find.byKey(LiveStepCard.railKey), findsOneWidget);
      final worm = tester.widget<IndeterminateLinearIndicator>(
        find.byKey(LiveStepCard.runningSegmentKey),
      );
      expect(worm.durationScale, 2.0);
      expect(worm.thickness, LiveStepCard.railStroke);
      expect(find.byType(IndeterminateLinearIndicator), findsOneWidget);
      // It paints in its own layer: one controller, no rebuild of the card.
      expect(
        find.descendant(
          of: find.byKey(LiveStepCard.runningSegmentKey),
          matching: find.byType(RepaintBoundary),
        ),
        findsOneWidget,
      );
      final painter =
          tester
                  .widget<CustomPaint>(
                    find.descendant(
                      of: find.byKey(LiveStepCard.runningSegmentKey),
                      matching: find.byType(CustomPaint),
                    ),
                  )
                  .painter!
              as IndeterminateLinearPainter;
      expect(painter.color, scheme.primary);
      expect(painter.trackColor, scheme.secondaryContainer);
      expect(tester.hasRunningAnimations, isTrue);

      await pump(
        tester,
        LiveStepCard(
          key: const ValueKey('one'),
          item: item([
            call('c', inStep: step('2', calls: 1), running: true),
          ], 1),
          clock: () => t0,
        ),
      );
      expect(find.byKey(LiveStepCard.railKey), findsNothing);
      expect(find.byKey(LiveStepCard.runningSegmentKey), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('motion off holds the card still', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: hermesTheme(Brightness.light),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: Scaffold(
              body: LiveStepCard(
                item: ChatLiveStepItem(
                  id: 'live-step:1',
                  total: 2,
                  calls: [
                    call('c', inStep: step('1', calls: 2), running: true),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      expect(find.byKey(LiveStepCard.runningSegmentKey), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.hasRunningAnimations, isFalse);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a folded card runs no timer and no animation', (tester) async {
      await pump(
        tester,
        LiveStepCard(
          item: ChatLiveStepItem(
            id: 'live-step:1',
            total: 1,
            folded: true,
            calls: [call('c', inStep: step('1', calls: 1))],
          ),
        ),
      );
      expect(find.byKey(LiveStepCard.foldedKey), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      expect(tester.hasRunningAnimations, isFalse);
      // No periodic timer left behind: pumpWidget would fail on one.
      await tester.pumpWidget(const SizedBox());
    });

    group('fold', () {
      ChatLiveStepItem stepItem({required bool folded}) => ChatLiveStepItem(
        id: 'live-step:2',
        text: sentence,
        total: 2,
        folded: folded,
        calls: [
          call(
            'b',
            purpose: 'Reading client.dart',
            done: 'Read client.dart',
            inStep: step('2', calls: 2),
          ),
          call(
            'c',
            name: 'web_search',
            purpose: 'Searching the web',
            done: 'Searched the web',
            inStep: step('2', calls: 2),
            running: !folded,
          ),
        ],
      );

      testWidgets('a finished step springs down into the chat\'s own rows', (
        tester,
      ) async {
        await pump(tester, LiveStepCard(item: stepItem(folded: false)));
        await tester.pump(const Duration(seconds: 1));
        expect(find.byKey(LiveStepCard.cardKey), findsOneWidget);
        expect(find.byType(ActivityRow), findsNothing);

        await pump(tester, LiveStepCard(item: stepItem(folded: true)));
        await tester.pump(const Duration(milliseconds: 120));
        expect(
          find.byKey(LiveStepCard.cardKey),
          findsNothing,
          reason: 'mid-fold the card is no longer the live card',
        );
        expect(find.byKey(LiveStepCard.foldedKey), findsNothing);

        await tester.pump(const Duration(seconds: 1));
        expect(find.byKey(LiveStepCard.foldedKey), findsOneWidget);
        expect(find.byType(ActivityRow), findsNWidgets(2));
        expect(
          find.textContaining('Read client.dart', findRichText: true),
          findsOneWidget,
        );
        expect(
          find.textContaining('Searched the web', findRichText: true),
          findsOneWidget,
        );
        expect(find.text(sentence), findsNothing);
        await tester.pumpWidget(const SizedBox());
      });

      testWidgets('a card that mounts folded is rows from the first frame', (
        tester,
      ) async {
        await pump(tester, LiveStepCard(item: stepItem(folded: true)));
        expect(find.byKey(LiveStepCard.foldedKey), findsOneWidget);
        expect(find.byType(ActivityRow), findsNWidgets(2));
      });

      testWidgets('motion off folds at once', (tester) async {
        Widget app(bool folded) => MaterialApp(
          theme: hermesTheme(Brightness.light),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: Scaffold(
              body: LiveStepCard(item: stepItem(folded: folded)),
            ),
          ),
        );
        await tester.pumpWidget(app(false));
        expect(find.byKey(LiveStepCard.cardKey), findsOneWidget);
        await tester.pumpWidget(app(true));
        expect(find.byKey(LiveStepCard.foldedKey), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
      });
    });

    testWidgets('two minutes with nothing moving reads as stalled; a change '
        'is progress', (tester) async {
      final t0 = DateTime.utc(2026, 12, 4, 10);
      var now = t0;
      ChatLiveStepItem item(List<ChatActivityStep> calls) => ChatLiveStepItem(
        id: 'live-step:1',
        text: sentence,
        total: 2,
        calls: calls,
      );
      final first = call(
        'b',
        name: 'terminal',
        purpose: 'Running the tests',
        inStep: step('1', calls: 2),
        running: true,
        startedAt: t0,
      );
      await pump(tester, LiveStepCard(item: item([first]), clock: () => now));
      now = t0.add(const Duration(seconds: 119));
      await tester.pump(const Duration(seconds: 1));
      expect(find.textContaining('No progress'), findsNothing);
      now = t0.add(const Duration(seconds: 121));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('No progress for 2 min'), findsOneWidget);
      expect(find.text('1 of 2 · 2:01'), findsOneWidget);
      expect(find.byIcon(HermesIcons.hourglassBottom), findsOneWidget);

      final next = call(
        'c',
        purpose: 'Reading the log',
        inStep: step('1', calls: 2),
        running: true,
        startedAt: now,
      );
      await pump(
        tester,
        LiveStepCard(
          item: item([
            call(
              'b',
              name: 'terminal',
              purpose: 'Running the tests',
              done: 'Ran the tests',
              inStep: step('1', calls: 2),
              startedAt: t0,
            ),
            next,
          ]),
          clock: () => now,
        ),
      );
      expect(find.textContaining('No progress'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('in the chat', () {
    final card = find.byKey(LiveStepCard.cardKey);
    final line = find.byKey(NowLine.lineKey);

    testWidgets('the opening sentence is a message above the first card; '
        'a running step is one card; between steps it folds into rows and '
        'the pill says '
        'Working; finished rows read in the past tense', (tester) async {
      final chat = await pumpThreadChat(tester);
      await chat.send(tester, 'Why is the board empty?');
      await tester.pump();
      expect(line, findsOneWidget, reason: 'nothing runs yet');
      expect(card, findsNothing);

      chat.remote.emit('message.interim', {'text': sentence});
      final s = {'id': '1', 'text': sentence, 'calls': 2};
      chat.remote.emit('tool.start', {
        'tool_id': 'c1',
        'name': 'read_file',
        'args': {'path': '/repo/client.dart'},
        'purpose': 'Reading client.dart',
        'purpose_done': 'Read client.dart',
        'step': s,
      });
      await threadFrames(tester);
      expect(card, findsOneWidget);
      expect(line, findsNothing);
      expect(
        find.descendant(of: card, matching: find.text(sentence)),
        findsNothing,
        reason: 'the card does not repeat the opening message',
      );
      expect(
        find.textContaining(sentence, findRichText: true),
        findsOneWidget,
        reason: 'the opening sentence is a message',
      );
      expect(
        find.descendant(of: card, matching: find.text('Working')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: card, matching: find.text('Reading client.dart')),
        findsOneWidget,
      );

      chat.remote.emit('tool.complete', {
        'tool_id': 'c1',
        'name': 'read_file',
        'purpose': 'Reading client.dart',
        'purpose_done': 'Read client.dart',
        'step': s,
      });
      chat.remote.emit('tool.start', {
        'tool_id': 'c2',
        'name': 'web_search',
        'purpose': 'Searching the web',
        'purpose_done': 'Searched the web',
        'step': s,
      });
      await threadFrames(tester);
      expect(card, findsOneWidget, reason: 'the same step: one card');
      expect(
        find.descendant(of: card, matching: find.text('Searching the web')),
        findsOneWidget,
      );

      chat.remote.emit('tool.complete', {
        'tool_id': 'c2',
        'name': 'web_search',
        'purpose': 'Searching the web',
        'purpose_done': 'Searched the web',
        'step': s,
      });
      await threadFrames(tester);
      await tester.pump(const Duration(seconds: 1));
      expect(card, findsNothing, reason: 'between steps');
      expect(find.byKey(LiveStepCard.foldedKey), findsOneWidget);
      expect(line, findsOneWidget, reason: 'the pill shows under the rows');
      expect(
        find.textContaining('Read client.dart', findRichText: true),
        findsOneWidget,
      );
      expect(
        find.textContaining('Searched the web', findRichText: true),
        findsOneWidget,
      );

      chat.remote.finish('The app used an old field name.');
      await threadFrames(tester);
      expect(card, findsNothing);
      expect(line, findsNothing);
    });

    testWidgets('a waiting approval keeps the asking call a row', (
      tester,
    ) async {
      final chat = await pumpThreadChat(tester);
      await chat.send(tester, 'Push it');
      chat.remote.emit('tool.start', {
        'tool_id': 'call-push',
        'name': 'terminal',
        'args': {'command': 'git push origin release'},
        'step': {'id': '1', 'text': 'Pushing the branch.', 'calls': 1},
      });
      await threadFrames(tester);
      expect(card, findsOneWidget);
      chat.remote.emit('approval.request', {
        'request_id': 'g-1',
        'command': 'git push origin release',
        'description': 'Pushes the release branch.',
        'choices': ['once', 'session', 'deny'],
      });
      await threadFrames(tester);
      expect(card, findsNothing);
      expect(
        find.byKey(const ValueKey<String>('activity-tool:call-push')),
        findsOneWidget,
      );
      chat.remote.finish('Pushed.');
      await threadFrames(tester);
    });
  });
}
