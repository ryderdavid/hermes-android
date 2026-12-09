import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/gateway_activity.dart';
import 'package:hermes_android/core/services/model_progress.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/utils/chat_display_items.dart';
import 'package:hermes_android/core/widgets/now_line.dart';
import 'package:hermes_android/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/thread_chat_harness.dart';

import 'package:hermes_android/core/theme/hermes_icons.dart';

/// The "Working" pill under a running turn while no step card runs
/// (hmy-gz1l.1).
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

  final line = find.byKey(NowLine.lineKey);

  ChatActivityStep tool(
    String id,
    String name, {
    String? purpose,
    bool running = false,
  }) => ChatActivityStep.tool(
    id: id,
    activity: GatewayToolActivity(
      name: name,
      toolId: id,
      phase: running
          ? GatewayToolActivityPhase.running
          : GatewayToolActivityPhase.completed,
      purpose: purpose,
    ),
  );

  group('state', () {
    test('counts only the running turn\'s tools; the running one names the '
        'step', () {
      final state = NowLineState.of([
        {'role': 'user', 'content': 'earlier'},
        tool('a', 'terminal'),
        {'role': 'assistant', 'content': 'done'},
        {'role': 'user', 'content': 'now'},
        tool('b', 'read_file', purpose: 'Reading the gateway log'),
        tool('c', 'terminal', purpose: 'Running the test gate', running: true),
        tool('d', 'search_files'),
      ]);
      expect(state.toolCount, 3);
      expect(state.step, 'Running the test gate');
    });

    test('the gateway step wins; with no tools and no step it is empty', () {
      final withStep = NowLineState.of([
        {'role': 'user', 'content': 'now'},
        tool('b', 'read_file', purpose: 'Reading', running: true),
      ], gatewayStep: 'Checking why the deploy refused.');
      expect(withStep.step, 'Checking why the deploy refused.');
      final empty = NowLineState.of([
        {'role': 'user', 'content': 'now'},
      ], gatewayStep: '  ');
      expect(empty.step, isNull);
      expect(empty.toolCount, 0);
    });

    test('with nothing running, the newest tool names the step', () {
      final state = NowLineState.of([
        {'role': 'user', 'content': 'now'},
        tool('b', 'read_file', purpose: 'Reading the log'),
        tool('c', 'web_search'),
      ]);
      expect(state.step, isNot('Reading the log'));
      expect(state.step, isNotNull);
    });
  });

  group('widget', () {
    Future<void> pump(WidgetTester tester, NowLine line) => tester.pumpWidget(
      MaterialApp(
        theme: hermesTheme(Brightness.light),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: line),
      ),
    );

    testWidgets('elapsed time ticks and the step and tools read out', (
      tester,
    ) async {
      var now = DateTime.utc(2026, 12, 4, 10, 2, 14);
      await pump(
        tester,
        NowLine(
          state: NowLineState(
            step: 'Reading the gateway log',
            startedAt: DateTime.utc(2026, 12, 4, 10),
            toolCount: 12,
          ),
          clock: () => now,
        ),
      );
      expect(find.text('Reading the gateway log · 2:14'), findsOneWidget);
      now = now.add(const Duration(seconds: 3));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Reading the gateway log · 2:17'), findsOneWidget);
      expect(
        find.textContaining('12 tools'),
        findsNothing,
        reason: 'the count is for screen readers only',
      );
      expect(
        find.bySemanticsLabel(
          'Current step, Reading the gateway log, 12 tools',
        ),
        findsOneWidget,
      );
    });

    testWidgets('two minutes without a new step or tool reads as stalled', (
      tester,
    ) async {
      var now = DateTime.utc(2026, 12, 4, 10, 0, 30);
      NowLine at(String step, int tools) => NowLine(
        state: NowLineState(
          step: step,
          startedAt: DateTime.utc(2026, 12, 4, 10),
          toolCount: tools,
        ),
        clock: () => now,
      );
      await pump(tester, at('Running the gate', 4));
      now = now.add(const Duration(seconds: 119));
      await tester.pump(const Duration(seconds: 1));
      expect(find.textContaining('No progress'), findsNothing);
      now = now.add(const Duration(seconds: 2));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('No progress for 2 min · 2:31'), findsOneWidget);
      expect(find.byIcon(HermesIcons.hourglassBottom), findsOneWidget);
      // A new tool call is progress.
      await pump(tester, at('Running the gate', 5));
      expect(find.textContaining('No progress'), findsNothing);
      expect(find.byIcon(HermesIcons.hourglassBottom), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('no step reads "Working"; no start time leaves elapsed out', (
      tester,
    ) async {
      await pump(tester, const NowLine(state: NowLineState(toolCount: 1)));
      expect(find.text('Working'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Current step, Working, 1 tool'),
        findsOneWidget,
      );
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('in the chat', () {
    testWidgets('shows a "Working" pill with the time while no step card '
        'runs, and leaves when the turn ends', (tester) async {
      final chat = await pumpThreadChat(tester);
      expect(line, findsNothing);
      await chat.send(tester, 'Why did the deploy refuse?');
      await tester.pump();
      expect(line, findsOneWidget);
      expect(
        find.descendant(
          of: line,
          matching: find.textContaining(RegExp(r'^Working · \d+:\d\d$')),
        ),
        findsOneWidget,
      );

      // An older gateway: no step on the call, so no card; the line counts it.
      chat.remote.emit('tool.start', {
        'tool_id': 'call-1',
        'name': 'terminal',
        'context': 'tail gateway.log',
        'purpose': 'Reading the gateway log',
      });
      await tester.pump();
      expect(line, findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('1 tool')), findsOneWidget);
      // The sentence belongs to the step card, never to this line.
      chat.remote.emit('status.update', {
        'kind': 'step',
        'text': 'Checking the deploy script for the refusal.',
      });
      await tester.pump();
      expect(
        find.descendant(of: line, matching: find.textContaining('Working')),
        findsOneWidget,
      );

      chat.remote.finish('It refused because the target was not a descendant.');
      await threadFrames(tester);
      expect(line, findsNothing);
    });

    testWidgets('steps aside while an approval waits on the owner', (
      tester,
    ) async {
      final chat = await pumpThreadChat(tester);
      await chat.send(tester, 'Push the release branch');
      chat.remote.emit('tool.start', {
        'tool_id': 'call-push',
        'name': 'terminal',
        'args': {'command': 'git push origin release'},
      });
      await threadFrames(tester);
      expect(line, findsOneWidget);
      chat.remote.emit('approval.request', {
        'request_id': 'g-1',
        'command': 'git push origin release',
        'description': 'Pushes the release branch.',
        'choices': ['once', 'session', 'deny'],
      });
      await threadFrames(tester);
      expect(line, findsNothing);
      chat.remote.finish('Pushed.');
      await threadFrames(tester);
    });

    testWidgets('a step from the last turn does not show under the next', (
      tester,
    ) async {
      final chat = await pumpThreadChat(tester);
      await chat.send(tester, 'First');
      chat.remote.emit('status.update', {'kind': 'step', 'text': 'Old step.'});
      await tester.pump();
      chat.remote.finish('Done.');
      await threadFrames(tester);
      await chat.send(tester, 'Second');
      await tester.pump();
      expect(find.text('Old step.'), findsNothing);
      expect(
        find.descendant(of: line, matching: find.textContaining('Working')),
        findsOneWidget,
      );
      chat.remote.finish('Done again.');
      await threadFrames(tester);
    });
  });
}
