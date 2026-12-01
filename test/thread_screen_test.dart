import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/agent_thread.dart';
import 'package:hermes_android/core/screens/chat_screen.dart';
import 'package:hermes_android/core/screens/thread_screen.dart';
import 'package:hermes_android/core/services/agent_threads_controller.dart';
import 'package:hermes_android/core/services/thread_wire.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/widgets/activity_detail_sheet.dart';
import 'package:hermes_android/core/widgets/activity_row.dart';
import 'package:hermes_android/core/widgets/chat_composer.dart';
import 'package:hermes_android/core/widgets/floating_composer.dart';
import 'package:hermes_android/core/widgets/thread_checkpoint.dart';
import 'package:hermes_android/core/widgets/thread_state.dart';
import 'package:hermes_android/core/widgets/thread_steer_bar.dart';
import 'package:hermes_android/core/widgets/thread_worker_header.dart';
import 'package:hermes_android/core/widgets/transcript_edge_fade.dart';
import 'package:hermes_android/core/widgets/turn_fold.dart';
import 'package:hermes_android/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_threads_gateway.dart';
import 'support/thread_chat_harness.dart';

final _now = DateTime.utc(2026, 11, 11, 14, 34);

const _tail = '''
14:32:01 user     | kickoff: List every runtime dependency with its licence.
14:32:05 tool     | -> terminal({"command": "flutter pub deps --json"})
14:32:08 result   | terminal ok 3.1s: {}
14:32:20 assistant| 41 of 48 runtime packages are MIT/BSD/Apache.
14:32:21 tool     | -> read_file({"path": "pubspec.lock"})
''';

List<Map<String, dynamic>> _stored() => [
  {'id': 1, 'role': 'user', 'content': 'List every runtime dependency.'},
  {
    'id': 2,
    'role': 'tool',
    'tool_name': 'terminal',
    'tool_call_id': 'c1',
    'content': 'ok',
  },
  {'id': 3, 'role': 'assistant', 'content': 'All 48 are permissive.'},
];

class _Screen {
  _Screen(this.gateway, this.threads);
  final FakeThreadsGateway gateway;
  final AgentThreadsController threads;
  final Map<String, List<Map<String, dynamic>>> history = {};
  bool historyFails = false;

  Future<List<Map<String, dynamic>>> load(
    String sessionId, {
    required int limit,
    required int offset,
  }) async {
    if (historyFails) throw StateError('HTTP 500');
    final rows = history[sessionId];
    if (rows == null) throw StateError('HTTP 404');
    return offset == 0 ? rows : const [];
  }

  void event(String type, [Map<String, dynamic>? more]) =>
      threads.applyEvent(type, {
        'subagent_id': 'a',
        'goal': 'Audit dependency licences',
        'child_session_id': 'child-a',
        ...?more,
      });
}

Future<_Screen> _pump(
  WidgetTester tester, {
  ThreadSupport support = ThreadSupport.full,
  bool finished = false,
  bool? acceptingSteer,
  FakeThreadsGateway? fake,
  String goal = 'Audit dependency licences',
  String chatTitle = 'Release 3.2 planning',
  String model = 'claude-sonnet-5-5',
  String tail = _tail,
  bool reduceMotion = false,
  double textScale = 1,
  Map<String, dynamic>? runtime,
  List<Map<String, dynamic>>? stored,
}) async {
  final gateway = (fake ?? FakeThreadsGateway(support: support))
    ..tailSnapshot = ThreadTailSnapshot(available: true, text: tail)
    ..roster = ThreadRosterSnapshot(
      threads: [
        rosterRow(
          'a',
          goal: goal,
          tools: 7,
          model: model,
          startedAt: _now.millisecondsSinceEpoch / 1000 - 120,
          childSessionId: 'child-a',
          acceptingSteer: acceptingSteer,
          runtime: runtime,
        ),
      ],
    );
  final threads = AgentThreadsController(gateway: gateway, clock: () => _now);
  addTearDown(threads.dispose);
  await threads.seed();
  final screen = _Screen(gateway, threads);
  if (finished) {
    screen.history['child-a'] = stored ?? _stored();
    screen.event(ThreadEventType.complete, {
      'status': 'completed',
      'tool_count': 9,
      'duration_seconds': 150.0,
    });
  }
  await tester.pumpWidget(
    MaterialApp(
      theme: hermesTheme(Brightness.light),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          disableAnimations: reduceMotion,
          textScaler: TextScaler.linear(textScale),
        ),
        child: child!,
      ),
      home: ThreadScreen(
        threads: threads,
        threadId: 'a',
        chatTitle: chatTitle,
        loadHistory: screen.load,
      ),
    ),
  );
  await threadFrames(tester);
  // The screen's poll timer must be gone before the test ends.
  addTearDown(() => tester.pumpWidget(const SizedBox.shrink()));
  return screen;
}

/// Holds each steer until the test completes it, so the busy state shows.
class _SlowSteerGateway extends FakeThreadsGateway {
  _SlowSteerGateway() : super(support: ThreadSupport.full);

  Completer<ThreadSteerResult>? pending;

  @override
  Future<ThreadSteerResult> steer(String subagentId, String text) async {
    await super.steer(subagentId, text);
    pending = Completer<ThreadSteerResult>();
    return pending!.future;
  }
}

String _status(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const Key('thread-steer-status'))).data!;

String _headerState(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(ThreadWorkerTitle.stateKey)).data!;

String _identity(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(ThreadWorkerIdentityRow.textKey)).data!;

String _details(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(ThreadTaskDisclosure.detailsKey)).data!;

/// Opens "Task from the coordinator".
Future<void> _openTask(WidgetTester tester) async {
  await tester.tap(find.byKey(ThreadTaskDisclosure.toggleKey));
  await threadFrames(tester);
}

void main() {
  group('running thread', () {
    testWidgets('header shows the goal, parent and state; the task, tools, '
        'time, model and live indicator open from the task line', (
      tester,
    ) async {
      await _pump(tester);

      expect(find.text('Audit dependency licences'), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(ThreadWorkerTitle.parentKey)).data,
        'Release 3.2 planning',
      );
      expect(_headerState(tester), 'Running');
      // No separate metadata strip under the header any more.
      expect(find.byKey(const Key('thread-meta')), findsNothing);
      expect(tester.widget<AppBar>(find.byType(AppBar)).bottom, isNull);

      // Collapsed by default: the line, not its contents.
      expect(find.text('Task from the coordinator'), findsOneWidget);
      expect(find.byKey(ThreadTaskDisclosure.taskKey), findsNothing);
      expect(find.byKey(const Key('thread-live')), findsNothing);

      await _openTask(tester);
      expect(
        find.text('List every runtime dependency with its licence.'),
        findsOneWidget,
      );
      // The details leave the state to the header.
      expect(_details(tester), '7 tools · 2m 0s · claude-sonnet-5-5');
      expect(find.byKey(const Key('thread-live')), findsOneWidget);
    });

    testWidgets('draws tool activity and text with the chat\'s own rows', (
      tester,
    ) async {
      await _pump(tester);

      expect(find.byType(ActivityRow), findsNWidgets(2));
      expect(find.text('Read file: pubspec.lock'), findsOneWidget);
      final bubble = tester.widget<MessageBubble>(find.byType(MessageBubble));
      expect(bubble.content, '41 of 48 runtime packages are MIT/BSD/Apache.');
      expect(bubble.isUser, isFalse);
      // Read-only: the steer bar is not the chat composer.
      expect(find.byType(ChatComposer), findsNothing);
      // The task is a card, not a user bubble.
      expect(
        tester
            .widgetList<MessageBubble>(find.byType(MessageBubble))
            .where((b) => b.isUser),
        isEmpty,
      );
    });

    testWidgets('a long press selects worker reply text in place', (
      tester,
    ) async {
      String? clipboard;
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          clipboard =
              (call.arguments as Map<Object?, Object?>)['text'] as String?;
        }
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );
      await _pump(tester);

      final reply = find.text('41 of 48 runtime packages are MIT/BSD/Apache.');
      await tester.longPressAt(
        tester.getRect(reply).topLeft + const Offset(6, 8),
      );
      await threadFrames(tester);

      expect(find.byType(BottomSheet), findsNothing);
      expect(find.text('Message actions'), findsOneWidget);
      await tester.tap(find.text('Copy'));
      await threadFrames(tester);
      expect(clipboard, '41');
    });

    testWidgets('new activity appears as the thread works', (tester) async {
      final screen = await _pump(tester);
      expect(find.text('Web search: pdfx_core licence'), findsNothing);

      screen.gateway.tailSnapshot = const ThreadTailSnapshot(
        available: true,
        text:
            '$_tail'
            '14:32:22 result   | read_file ok 0.2s: sdks\n'
            '14:32:30 tool     | -> web_search({"query": "pdfx_core licence"})\n',
      );
      await tester.pump(const Duration(seconds: 2));
      await tester.pump();

      expect(find.byType(ActivityRow), findsNWidgets(3));
      expect(find.text('Web search: pdfx_core licence'), findsOneWidget);
    });

    testWidgets('a row opens the same detail sheet as in the chat', (
      tester,
    ) async {
      await _pump(tester);

      await tester.tap(find.text('Read file: pubspec.lock'));
      await threadFrames(tester);

      expect(find.byType(ActivityDetailSheet), findsOneWidget);
    });
  });

  // hmy-sjz.5: a running worker whose tail the gateway will not or cannot
  // send must not read as "Nothing from this thread yet".
  group('live progress status', () {
    final unavailable = find.byKey(const Key('thread-live-unavailable'));
    final failed = find.byKey(const Key('thread-live-failed'));
    final empty = find.byKey(const Key('thread-empty'));

    testWidgets('an unavailable tail says so, offers Retry and recovers', (
      tester,
    ) async {
      final screen = await _pump(tester, tail: '');
      expect(empty, findsOneWidget);

      screen.gateway.tailSnapshot = const ThreadTailSnapshot(available: false);
      await tester.pump(const Duration(seconds: 2));
      await tester.pump();
      expect(unavailable, findsOneWidget);
      expect(empty, findsNothing);
      expect(failed, findsNothing);
      expect(
        find.text(
          "Live progress isn't available for this thread right now. Its "
          'full transcript appears when it finishes.',
        ),
        findsOneWidget,
      );

      screen.gateway.tailSnapshot = const ThreadTailSnapshot(
        available: true,
        text: _tail,
      );
      final polls = screen.gateway.callCount('tail');
      await tester.tap(
        find.descendant(of: unavailable, matching: find.text('Retry')),
      );
      await tester.pump();
      expect(screen.gateway.callCount('tail'), polls + 1);
      expect(unavailable, findsNothing);
      expect(find.byType(ActivityRow), findsNWidgets(2));
    });

    testWidgets('a failed tail request is not shown as an empty thread', (
      tester,
    ) async {
      final fake = FakeThreadsGateway(support: ThreadSupport.full)
        ..failures['tail'] = StateError('socket closed');
      final screen = await _pump(tester, fake: fake);

      expect(failed, findsOneWidget);
      expect(empty, findsNothing);
      expect(find.byType(ActivityRow), findsNothing);
      expect(
        find.text("Couldn't load live progress. Trying again automatically."),
        findsOneWidget,
      );

      // The next tick recovers on its own.
      await tester.pump(const Duration(seconds: 2));
      await tester.pump();
      expect(failed, findsNothing);
      expect(find.byType(ActivityRow), findsNWidgets(2));
      expect(screen.gateway.callCount('tail'), 2);
    });

    testWidgets('a failure after content keeps the rows and adds the note', (
      tester,
    ) async {
      final screen = await _pump(tester);
      expect(find.byType(ActivityRow), findsNWidgets(2));

      screen.gateway.failures['tail'] = StateError('timeout');
      await tester.pump(const Duration(seconds: 2));
      await tester.pump();

      expect(find.byType(ActivityRow), findsNWidgets(2));
      expect(failed, findsOneWidget);
      expect(empty, findsNothing);
    });

    testWidgets('a successful empty tail is "Nothing from this thread yet"', (
      tester,
    ) async {
      await _pump(tester, tail: '');

      expect(empty, findsOneWidget);
      expect(find.text('Nothing from this thread yet.'), findsOneWidget);
      expect(unavailable, findsNothing);
      expect(failed, findsNothing);
    });
  });

  group('finished thread', () {
    testWidgets('shows the stored transcript, marked done, with no live '
        'indicator', (tester) async {
      await _pump(tester, finished: true);

      expect(_headerState(tester), 'Done');
      await _openTask(tester);
      expect(_details(tester), '9 tools · 2m 30s · claude-sonnet-5-5');
      expect(find.byKey(const Key('thread-live')), findsNothing);
      expect(find.text('List every runtime dependency.'), findsOneWidget);
      expect(find.byType(TurnFoldLine), findsOneWidget);
      expect(find.byType(ActivityRow), findsOneWidget);
      expect(
        tester.widget<MessageBubble>(find.byType(MessageBubble)).content,
        'All 48 are permissive.',
      );
      expect(find.byKey(const Key('thread-history-unavailable')), findsNothing);
    });

    testWidgets('a finished background process in the transcript is a status '
        'row, never the task or a user bubble; the reply stays', (
      tester,
    ) async {
      final screen = await _pump(tester);
      screen.history['child-a'] = [
        ..._stored(),
        {
          'id': 4,
          'role': 'user',
          'content': '',
          'display_kind': 'process_complete',
          'display_metadata': {'display_text': 'Finished: flutter test'},
        },
        {'id': 5, 'role': 'assistant', 'content': 'The suite passes.'},
      ];
      screen.event(ThreadEventType.complete, {'status': 'completed'});
      await threadFrames(tester);

      // The stored kickoff is the task, inside the disclosure.
      await _openTask(tester);
      expect(
        tester.widget<Text>(find.byKey(ThreadTaskDisclosure.taskKey)).data,
        'List every runtime dependency.',
      );
      final row = find.byKey(
        const ValueKey<String>('process-complete:message:4'),
      );
      expect(row, findsOneWidget);
      expect(
        find.descendant(of: row, matching: find.text('Finished: flutter test')),
        findsOneWidget,
      );
      expect(
        tester
            .widgetList<MessageBubble>(find.byType(MessageBubble))
            .map((bubble) => '${bubble.isUser}:${bubble.content}'),
        ['false:All 48 are permissive.', 'false:The suite passes.'],
      );

      await tester.tap(row);
      await threadFrames(tester);
      expect(find.text('No report text was stored'), findsOneWidget);
    });

    testWidgets('a failed thread is marked failed', (tester) async {
      final screen = await _pump(tester);
      screen.history['child-a'] = _stored();

      screen.event(ThreadEventType.complete, {'status': 'error'});
      await threadFrames(tester);

      expect(_headerState(tester), 'Failed');
      await _openTask(tester);
      expect(find.byKey(const Key('thread-live')), findsNothing);
    });

    testWidgets('history that cannot be loaded is labelled; what was shown '
        'stays', (tester) async {
      final screen = await _pump(tester);
      screen.historyFails = true;

      screen.event(ThreadEventType.complete, {'status': 'completed'});
      await threadFrames(tester);

      expect(
        find.byKey(const Key('thread-history-unavailable')),
        findsOneWidget,
      );
      expect(
        find.text('The stored transcript could not be loaded.'),
        findsOneWidget,
      );
      // Not an error screen: the task and the last live activity remain.
      expect(find.text('Task from the coordinator'), findsOneWidget);
      expect(find.byType(ActivityRow), findsNWidgets(2));
      expect(tester.takeException(), isNull);

      // Retry once the gateway answers.
      screen
        ..historyFails = false
        ..history['child-a'] = _stored();
      await tester.tap(find.text('Retry'));
      await threadFrames(tester);
      expect(find.byKey(const Key('thread-history-unavailable')), findsNothing);
      expect(find.text('All 48 are permissive.'), findsOneWidget);
    });
  });

  // hmy-cjq0, approved mock thread-view-expressive-v2.
  group('compact worker header', () {
    testWidgets('two lines: goal above, then branch glyph, parent and the '
        'state with the Expressive running mark', (tester) async {
      await _pump(tester);

      final goal = tester.getRect(find.byKey(ThreadWorkerTitle.goalKey));
      final branch = tester.getRect(find.byKey(ThreadWorkerTitle.branchKey));
      final parent = tester.getRect(find.byKey(ThreadWorkerTitle.parentKey));
      final mark = tester.getRect(find.byKey(ThreadWorkerTitle.stateIconKey));
      final state = tester.getRect(find.byKey(ThreadWorkerTitle.stateKey));
      final back = tester.getRect(find.byType(BackButton));

      expect(branch.top, greaterThanOrEqualTo(goal.bottom));
      expect(parent.center.dy, closeTo(branch.center.dy, 1));
      expect(state.center.dy, closeTo(parent.center.dy, 1));
      expect(branch.right, lessThanOrEqualTo(parent.left));
      expect(mark.left, greaterThanOrEqualTo(parent.right));
      expect(state.left, greaterThanOrEqualTo(mark.right));
      expect(goal.left, greaterThanOrEqualTo(back.right));
      // The whole title fits inside the header.
      final bar = tester.getRect(find.byType(AppBar));
      expect(state.bottom, lessThanOrEqualTo(bar.bottom));
      expect(
        find.descendant(
          of: find.byKey(ThreadWorkerTitle.stateIconKey),
          matching: find.byKey(ThreadRunningMark.markKey),
        ),
        findsOneWidget,
      );
      expect(find.byKey(ThreadRunningMark.staticKey), findsNothing);
      expect(
        tester.widget<Text>(find.byKey(ThreadWorkerTitle.goalKey)).style,
        ThreadWorkerTitle.goalStyle(
          Theme.of(tester.element(find.byType(ThreadScreen))),
        ),
      );
    });

    testWidgets('reduced motion shows the still running shape; the state '
        'word stays', (tester) async {
      await _pump(tester, reduceMotion: true);

      expect(find.byKey(ThreadRunningMark.staticKey), findsOneWidget);
      expect(_headerState(tester), 'Running');
    });

    testWidgets('a finished state replaces the mark with its icon and '
        'colour', (tester) async {
      await _pump(tester, finished: true);

      expect(find.byKey(ThreadRunningMark.markKey), findsNothing);
      final icon = tester.widget<Icon>(
        find.descendant(
          of: find.byKey(ThreadWorkerTitle.stateIconKey),
          matching: find.byType(Icon),
        ),
      );
      expect(icon.icon, Icons.check_circle_outline);
      final context = tester.element(find.byType(ThreadScreen));
      expect(
        tester
            .widget<Text>(find.byKey(ThreadWorkerTitle.stateKey))
            .style
            ?.color,
        HermesTokens.of(context).success,
      );
    });

    testWidgets('one accessible header names goal, parent and state; Back '
        'still pops', (tester) async {
      final semantics = tester.ensureSemantics();
      await _pump(tester);

      expect(
        find.bySemanticsLabel(
          'Audit dependency licences, Thread of Release 3.2 planning, Running',
        ),
        findsOneWidget,
      );
      expect(find.byType(BackButton), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('narrow width with large text: long parent and goal '
        'ellipsize, the state never disappears', (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await _pump(
        tester,
        textScale: 1.6,
        goal:
            'Audit every runtime dependency licence across all of the '
            'release packages',
        chatTitle: 'Release 3.2 planning with a very long coordinator name',
      );

      expect(tester.takeException(), isNull);
      final state = tester.getRect(find.byKey(ThreadWorkerTitle.stateKey));
      expect(state.width, greaterThan(0));
      expect(state.right, lessThanOrEqualTo(320));
      // The whole word, not an ellipsis; the long parent gives way instead.
      expect(
        tester
            .renderObject<RenderParagraph>(
              find.byKey(ThreadWorkerTitle.stateKey),
            )
            .didExceedMaxLines,
        isFalse,
      );
      expect(
        tester
            .renderObject<RenderParagraph>(
              find.byKey(ThreadWorkerTitle.parentKey),
            )
            .didExceedMaxLines,
        isTrue,
      );
      final bar = tester.getRect(find.byType(AppBar));
      expect(state.bottom, lessThanOrEqualTo(bar.bottom));
      expect(
        tester.getRect(find.byKey(ThreadWorkerTitle.goalKey)).right,
        lessThanOrEqualTo(320),
      );
    });

    testWidgets('very large text on a narrow screen drops the parent before '
        'the state', (tester) async {
      tester.view.physicalSize = const Size(280, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await _pump(tester, textScale: 2.4);

      expect(tester.takeException(), isNull);
      expect(find.byKey(ThreadWorkerTitle.stateKey), findsOneWidget);
      expect(
        tester.getRect(find.byKey(ThreadWorkerTitle.stateKey)).right,
        lessThanOrEqualTo(280),
      );
    });
  });

  group('task from the coordinator', () {
    testWidgets('collapsed by default; a tap opens and closes it, with a '
        '48dp target', (tester) async {
      await _pump(tester);

      final toggle = find.byKey(ThreadTaskDisclosure.toggleKey);
      expect(tester.getSize(toggle).height, greaterThanOrEqualTo(48));
      expect(find.byKey(ThreadTaskDisclosure.contentKey), findsNothing);

      await _openTask(tester);
      expect(find.byKey(ThreadTaskDisclosure.contentKey), findsOneWidget);
      expect(
        find.ancestor(
          of: find.byKey(ThreadTaskDisclosure.taskKey),
          matching: find.byType(SelectionArea),
        ),
        findsOneWidget,
      );

      await _openTask(tester);
      expect(find.byKey(ThreadTaskDisclosure.contentKey), findsNothing);
    });

    testWidgets('accessible as a distinct expandable button; the semantic '
        'tap opens it', (tester) async {
      final semantics = tester.ensureSemantics();
      await _pump(tester);

      final node = find.bySemanticsLabel('Task from the coordinator');
      expect(node, findsOneWidget);
      expect(
        tester.getSemantics(node),
        matchesSemantics(
          label: 'Task from the coordinator',
          isButton: true,
          hasExpandedState: true,
          isExpanded: false,
          hasTapAction: true,
          onTapHint: 'Show details',
        ),
      );
      final size = tester.getSemantics(node).rect.size;
      expect(size.height, greaterThanOrEqualTo(48));

      tester.semantics.tap(find.semantics.byLabel('Task from the coordinator'));
      await threadFrames(tester);
      expect(find.byKey(ThreadTaskDisclosure.contentKey), findsOneWidget);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Task from the coordinator')),
        matchesSemantics(
          label: 'Task from the coordinator',
          isButton: true,
          hasExpandedState: true,
          isExpanded: true,
          hasTapAction: true,
          onTapHint: 'Hide details',
        ),
      );
      semantics.dispose();
    });

    testWidgets('stays open through live updates, and its details follow '
        'them', (tester) async {
      final screen = await _pump(tester);
      await _openTask(tester);
      expect(_details(tester), '7 tools · 2m 0s · claude-sonnet-5-5');

      screen.gateway.tailSnapshot = const ThreadTailSnapshot(
        available: true,
        text:
            '$_tail'
            '14:32:22 result   | read_file ok 0.2s: sdks\n'
            '14:32:30 tool     | -> web_search({"query": "pdfx_core licence"})\n',
      );
      screen.event(ThreadEventType.tool, {
        'tool_name': 'web_search',
        'tool_count': 8,
      });
      await tester.pump(const Duration(seconds: 2));
      await threadFrames(tester);

      expect(find.text('Web search: pdfx_core licence'), findsOneWidget);
      expect(find.byKey(ThreadTaskDisclosure.contentKey), findsOneWidget);
      expect(_details(tester), startsWith('8 tools'));
      expect(find.byKey(const Key('thread-live')), findsOneWidget);
    });

    testWidgets('a reopened finished thread opens to its stored details, '
        'with no Live', (tester) async {
      await _pump(tester, finished: true);
      expect(find.byKey(ThreadTaskDisclosure.contentKey), findsNothing);

      await _openTask(tester);
      expect(_details(tester), '9 tools · 2m 30s · claude-sonnet-5-5');
      expect(find.byKey(const Key('thread-live')), findsNothing);
    });

    testWidgets('metadata without an assignment still opens to the details, '
        'with no invented task text', (tester) async {
      await _pump(
        tester,
        goal: '',
        tail:
            '14:32:05 tool     | -> terminal({"command": "flutter pub deps"})\n',
      );

      expect(find.text('Task from the coordinator'), findsOneWidget);
      await _openTask(tester);
      expect(find.byKey(ThreadTaskDisclosure.taskKey), findsNothing);
      expect(_details(tester), '7 tools · 2m 0s · claude-sonnet-5-5');
      expect(find.byKey(const Key('thread-live')), findsOneWidget);
    });

    testWidgets('a queued worker with no task, details or live run shows no '
        'empty disclosure', (tester) async {
      final gateway = FakeThreadsGateway(support: ThreadSupport.full)
        ..tailSnapshot = const ThreadTailSnapshot(available: true, text: '')
        ..roster = const ThreadRosterSnapshot(
          queued: [ThreadQueuedRow(subagentId: 'a', goal: '')],
        );
      final threads = AgentThreadsController(
        gateway: gateway,
        clock: () => _now,
      );
      addTearDown(threads.dispose);
      await threads.seed();
      expect(threads.thread('a')!.state, AgentThreadState.queued);
      await tester.pumpWidget(
        MaterialApp(
          theme: hermesTheme(Brightness.light),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ThreadScreen(
            threads: threads,
            threadId: 'a',
            chatTitle: 'Release 3.2 planning',
            loadHistory: (_, {required limit, required offset}) async =>
                const [],
          ),
        ),
      );
      await threadFrames(tester);
      addTearDown(() => tester.pumpWidget(const SizedBox.shrink()));

      expect(_headerState(tester), 'Queued');
      expect(find.byKey(const Key('thread-task')), findsNothing);
      expect(find.text('Task from the coordinator'), findsNothing);
    });

    testWidgets('opens at once under reduced motion', (tester) async {
      await _pump(tester, reduceMotion: true);

      await tester.tap(find.byKey(ThreadTaskDisclosure.toggleKey));
      await tester.pump();
      final open = tester.getSize(find.byKey(const Key('thread-task'))).height;
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.getSize(find.byKey(const Key('thread-task'))).height, open);
      expect(
        tester
            .widget<AnimatedRotation>(
              find.descendant(
                of: find.byKey(ThreadTaskDisclosure.toggleKey),
                matching: find.byType(AnimatedRotation),
              ),
            )
            .duration,
        Duration.zero,
      );
    });

    testWidgets('opens with a short size animation otherwise', (tester) async {
      await _pump(tester);

      await tester.tap(find.byKey(ThreadTaskDisclosure.toggleKey));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      final midway = tester
          .getSize(find.byKey(const Key('thread-task')))
          .height;
      await threadFrames(tester);
      final open = tester.getSize(find.byKey(const Key('thread-task'))).height;
      expect(midway, lessThan(open));
    });
  });

  group('steer bar', () {
    Future<void> steer(WidgetTester tester, String text) async {
      await tester.enterText(find.byKey(const Key('thread-steer-field')), text);
      await tester.pump();
      await tester.tap(find.byKey(const Key('thread-steer-send')));
      await threadFrames(tester);
    }

    TextField field(WidgetTester tester) =>
        tester.widget<TextField>(find.byKey(const Key('thread-steer-field')));

    testWidgets('sends the text to that thread and records it as queued, '
        'then acknowledged', (tester) async {
      final screen = await _pump(tester);

      await steer(tester, 'Skip dev-only dependencies');

      expect(
        screen.gateway.calls,
        contains('steer a|Skip dev-only dependencies'),
      );
      expect(_status(tester), "Steer queued for the thread's next step.");
      expect(field(tester).controller!.text, isEmpty);

      screen.event(ThreadEventType.tool, {'tool_name': 'terminal'});
      await threadFrames(tester);
      expect(_status(tester), 'The thread picked up your steer.');
    });

    testWidgets('a steer that races with completion did not land; the text '
        'is kept for a follow-up', (tester) async {
      final screen = await _pump(tester);
      screen.history['child-a'] = _stored();
      await steer(tester, 'Skip dev-only dependencies');

      screen.event(ThreadEventType.complete, {'status': 'completed'});
      await threadFrames(tester);

      expect(
        _status(tester),
        startsWith('The thread finished before your steer'),
      );
      expect(field(tester).controller!.text, 'Skip dev-only dependencies');
      // The gateway continues threads: the kept text can go as a follow-up.
      expect(find.byKey(const Key('thread-continue-send')), findsOneWidget);
      await tester.tap(find.byKey(const Key('thread-continue-send')));
      await threadFrames(tester);
      expect(
        screen.gateway.calls,
        contains('continue a|Skip dev-only dependencies'),
      );
    });

    testWidgets('a steer the gateway rejects stays in the field', (
      tester,
    ) async {
      final screen = await _pump(tester);
      screen.gateway.steerResult = const ThreadSteerResult(queued: false);

      await steer(tester, 'Too late');

      expect(
        _status(tester),
        startsWith('The thread finished before your steer'),
      );
      expect(field(tester).controller!.text, 'Too late');
    });

    testWidgets('a transport failure is reported and the text kept', (
      tester,
    ) async {
      final screen = await _pump(tester);
      screen.gateway.failures['steer'] = StateError('socket closed');

      await steer(tester, 'Skip dev-only dependencies');

      expect(_status(tester), startsWith("Couldn't send the steer"));
      expect(field(tester).controller!.text, 'Skip dev-only dependencies');
      expect(tester.takeException(), isNull);
    });

    testWidgets('Stop interrupts that thread', (tester) async {
      final screen = await _pump(tester);
      screen.history['child-a'] = _stored();

      await tester.tap(find.byKey(const Key('thread-stop')));
      await threadFrames(tester);

      expect(screen.gateway.calls, contains('interrupt a'));
      expect(screen.threads.thread('a')!.state, AgentThreadState.stopped);
      expect(find.byKey(const Key('thread-live')), findsNothing);
      expect(find.byKey(const Key('thread-stop')), findsNothing);
    });

    testWidgets('a thread that does not accept steering: input disabled '
        'with the reason, Stop still there', (tester) async {
      final screen = await _pump(tester, acceptingSteer: false);

      expect(field(tester).enabled, isFalse);
      expect(_status(tester), "This thread doesn't accept steering.");
      expect(
        tester
            .widget<IconButton>(find.byKey(const Key('thread-steer-send')))
            .onPressed,
        isNull,
      );

      await tester.tap(find.byKey(const Key('thread-stop')));
      await threadFrames(tester);
      expect(screen.gateway.calls, contains('interrupt a'));
    });

    testWidgets('the send button needs text', (tester) async {
      await _pump(tester);

      expect(
        tester
            .widget<IconButton>(find.byKey(const Key('thread-steer-send')))
            .onPressed,
        isNull,
      );
    });

    testWidgets('a finished thread on a gateway that cannot continue has no '
        'bar', (tester) async {
      await _pump(tester, support: ThreadSupport.stock, finished: true);

      expect(find.byKey(const Key('thread-steer-field')), findsNothing);
      expect(find.byKey(const Key('thread-continue-send')), findsNothing);
      expect(find.byType(ThreadSteerBar), findsOneWidget);
      expect(tester.getSize(find.byType(ThreadSteerBar)).height, 0);
    });
  });

  group('continue from the thread view', () {
    testWidgets('sends the follow-up and the thread runs again', (
      tester,
    ) async {
      final screen = await _pump(tester, finished: true);

      await tester.enterText(
        find.byKey(const Key('thread-steer-field')),
        'Make the summary shorter',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('thread-continue-send')));
      await threadFrames(tester);

      expect(
        screen.gateway.calls,
        contains('continue a|Make the summary shorter'),
      );
      expect(screen.threads.thread('a')!.state, AgentThreadState.running);
      expect(_headerState(tester), 'Running');
      await _openTask(tester);
      expect(find.byKey(const Key('thread-live')), findsOneWidget);
      // Running again: the bar steers and stops.
      expect(find.byKey(const Key('thread-stop')), findsOneWidget);
    });

    testWidgets('with every slot in use the thread shows as queued', (
      tester,
    ) async {
      final screen = await _pump(tester, finished: true);
      screen.gateway.continueResult = const ThreadContinueResult(
        status: ThreadContinueStatus.queued,
        position: 2,
      );

      await tester.enterText(
        find.byKey(const Key('thread-steer-field')),
        'Make the summary shorter',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('thread-continue-send')));
      await threadFrames(tester);

      expect(screen.threads.thread('a')!.state, AgentThreadState.queued);
      expect(_headerState(tester), 'Queued');
      expect(_status(tester), 'Follow-up queued. It starts when a slot frees.');
      expect(find.byKey(const Key('thread-steer-field')), findsNothing);
    });

    testWidgets('a refusal keeps the text and says why', (tester) async {
      final screen = await _pump(tester, finished: true);
      screen.gateway.continueResult = const ThreadContinueResult(
        status: ThreadContinueStatus.rejected,
        error: 'Delegation spawning is paused.',
      );

      await tester.enterText(
        find.byKey(const Key('thread-steer-field')),
        'Make the summary shorter',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('thread-continue-send')));
      await threadFrames(tester);

      expect(_status(tester), contains('Delegation spawning is paused.'));
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('thread-steer-field')))
            .controller!
            .text,
        'Make the summary shorter',
      );
    });
  });

  group('parent chat', () {
    setUp(
      () => SharedPreferences.setMockInitialValues({'verbose_mode': false}),
    );

    testWidgets('the draft and the scroll offset survive opening and closing '
        'a thread', (tester) async {
      final messages = [
        for (var turn = 0; turn < 30; turn++) ...[
          {'id': turn * 2 + 1, 'role': 'user', 'content': 'Question $turn'},
          {
            'id': turn * 2 + 2,
            'role': 'assistant',
            'content': 'Answer $turn\n\nwith a second paragraph.',
          },
        ],
      ];
      final chat = await pumpThreadChat(tester, messages: messages);
      chat.emit(ThreadEventType.start, {
        'subagent_id': 'a',
        'goal': 'Audit dependency licences',
      });
      await threadFrames(tester);

      // An unsent draft, and a position away from the end of the list.
      await tester.enterText(find.byType(TextField), 'half-written thought');
      final list = find.byWidgetPredicate(
        (widget) =>
            widget is ListView && widget.scrollDirection == Axis.vertical,
      );
      ScrollPosition position() =>
          tester.widget<ListView>(list).controller!.position;
      await tester.drag(list, const Offset(0, 900));
      await threadFrames(tester);
      final offsetBefore = position().pixels;
      expect(position().maxScrollExtent, greaterThan(900));
      expect(offsetBefore, lessThan(position().maxScrollExtent));

      await tester.tap(find.byKey(const Key('chat-title-block')));
      await threadFrames(tester);
      await tester.tap(
        find.byKey(const ValueKey<String>('thread-picker-row-a')),
      );
      await threadFrames(tester);
      expect(find.byType(ThreadScreen), findsOneWidget);

      await tester.pageBack();
      await threadFrames(tester);

      expect(find.byType(ThreadScreen), findsNothing);
      final composer = tester.widget<TextField>(find.byType(TextField));
      expect(composer.controller!.text, 'half-written thought');
      expect(position().pixels, offsetBefore);
    });
  });

  // chat-review-and-compose D8: the folded steer row acts on the page's
  // thread only, with the same availability as the expanded bar.
  group('folded steer bar', () {
    final preview = find.descendant(
      of: find.byKey(const Key('thread-steer-card')),
      matching: find.byKey(ComposerTextField.foldedPreviewKey),
    );
    final field = find.byKey(const Key('thread-steer-field'));
    final steerSend = find.byKey(const Key('thread-steer-send'));
    final stop = find.byKey(const Key('thread-stop'));
    IconButton button(WidgetTester tester, Finder finder) =>
        tester.widget<IconButton>(finder);
    List<String> actions(FakeThreadsGateway gateway) => gateway.calls
        .where(
          (call) =>
              call.startsWith('steer ') ||
              call.startsWith('interrupt ') ||
              call.startsWith('continue '),
        )
        .toList();

    /// Types [text], then gives the focus up as a transcript tap does.
    Future<void> typeAndFold(WidgetTester tester, String text) async {
      await tester.enterText(field, text);
      await tester.pump();
      FocusManager.instance.primaryFocus?.unfocus();
      await threadFrames(tester);
      expect(preview, findsOneWidget);
    }

    testWidgets('dragging the worker transcript folds the steer bar; '
        'automatic movement does not, and a tap opens it again (hmy-x1qy)', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(412, 892);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetViewInsets);
      final tail = StringBuffer();
      for (var step = 0; step < 40; step++) {
        tail.writeln(
          '14:32:${(step + 10).toString().padLeft(2, '0')} assistant| '
          'Finding $step: package $step is permissive.',
        );
      }
      await _pump(tester, tail: tail.toString());
      final list = find.byKey(const Key('thread-transcript'));
      final controller = tester.widget<ListView>(list).controller!;
      bool focused() => tester.widget<TextField>(field).focusNode!.hasFocus;
      TextEditingController text() =>
          tester.widget<TextField>(field).controller!;
      expect(controller.position.maxScrollExtent, greaterThan(600));

      /// A point on message text clear of the steer card.
      Offset onMessageText() {
        final cardTop = tester
            .getRect(find.byKey(const Key('thread-steer-card')))
            .top;
        for (var step = 39; step >= 0; step--) {
          final words = find.textContaining(
            'Finding $step:',
            findRichText: true,
          );
          if (words.evaluate().isEmpty) continue;
          final center = tester.getCenter(words.first);
          if (center.dy > 150 && center.dy < cardTop - 40) return center;
        }
        fail('no message text on screen');
      }

      // Opens folded; an explicit tap opens it before anything is typed.
      expect(focused(), isFalse);
      expect(preview, findsOneWidget);
      await tester.tap(field);
      await threadFrames(tester);
      expect(focused(), isTrue);
      expect(preview, findsNothing);

      // Programmatic scrolling and the keyboard keep it open.
      controller.jumpTo(controller.position.maxScrollExtent / 2);
      await threadFrames(tester);
      tester.view.viewInsets = const FakeViewPadding(bottom: 340);
      await threadFrames(tester);
      tester.view.viewInsets = FakeViewPadding.zero;
      await threadFrames(tester);
      expect(focused(), isTrue);
      expect(preview, findsNothing);

      // The owner's drag, starting on message text, folds it.
      final before = controller.position.pixels;
      await tester.dragFrom(onMessageText(), const Offset(0, 300));
      await threadFrames(tester);
      expect(controller.position.pixels, lessThan(before));
      expect(focused(), isFalse);
      expect(preview, findsOneWidget);

      // The next tap opens it; a steer draft folds keeping its selection.
      await tester.tap(field);
      await threadFrames(tester);
      expect(focused(), isTrue);
      await tester.enterText(field, 'Skip dev-only\ndependencies');
      const selection = TextSelection(baseOffset: 0, extentOffset: 4);
      text().selection = selection;
      await tester.pump();
      await tester.dragFrom(onMessageText(), const Offset(0, -200));
      await threadFrames(tester);
      expect(focused(), isFalse);
      expect(preview, findsOneWidget);
      expect(text().text, 'Skip dev-only\ndependencies');
      expect(text().selection, selection);
      expect(button(tester, steerSend).onPressed, isNotNull);
      expect(tester.takeException(), isNull);
    });

    testWidgets('folded Steer goes to this thread only; while it is in '
        'flight the row is disabled like the expanded bar', (tester) async {
      final gateway = _SlowSteerGateway();
      await _pump(tester, fake: gateway);
      await typeAndFold(tester, 'Skip dev-only dependencies');
      expect(button(tester, steerSend).onPressed, isNotNull);

      await tester.tap(steerSend);
      await tester.pump();
      // In flight: field, Stop and Steer disabled, still folded.
      expect(preview, findsOneWidget);
      expect(tester.widget<TextField>(field).enabled, isFalse);
      expect(button(tester, steerSend).onPressed, isNull);
      expect(button(tester, stop).onPressed, isNull);

      gateway.pending!.complete(const ThreadSteerResult(queued: true));
      await threadFrames(tester);
      expect(actions(gateway), ['steer a|Skip dev-only dependencies']);
      expect(tester.widget<TextField>(field).controller!.text, isEmpty);
      expect(_status(tester), "Steer queued for the thread's next step.");
      expect(preview, findsOneWidget);
    });

    testWidgets('folded Stop interrupts this thread only', (tester) async {
      final screen = await _pump(tester);
      screen.history['child-a'] = _stored();
      expect(preview, findsOneWidget);

      await tester.tap(stop);
      await threadFrames(tester);
      expect(actions(screen.gateway), ['interrupt a']);
    });

    testWidgets('folded Continue sends the follow-up to this thread only', (
      tester,
    ) async {
      final screen = await _pump(tester, finished: true);
      await typeAndFold(tester, 'Make the summary shorter');

      await tester.tap(find.byKey(const Key('thread-continue-send')));
      await threadFrames(tester);
      expect(actions(screen.gateway), ['continue a|Make the summary shorter']);
    });

    testWidgets('steering unsupported stays disabled while folded, with '
        'the reason', (tester) async {
      await _pump(tester, acceptingSteer: false);
      expect(preview, findsOneWidget);
      expect(tester.widget<TextField>(field).enabled, isFalse);
      expect(button(tester, steerSend).onPressed, isNull);
      expect(button(tester, stop).onPressed, isNotNull);
      expect(_status(tester), "This thread doesn't accept steering.");
    });

    testWidgets('a steer that did not land comes back into the folded field '
        'with its status', (tester) async {
      final screen = await _pump(tester);
      screen.history['child-a'] = _stored();
      await typeAndFold(tester, 'Skip dev-only dependencies');
      await tester.tap(steerSend);
      await threadFrames(tester);
      expect(tester.widget<TextField>(field).controller!.text, isEmpty);

      screen.event(ThreadEventType.complete, {'status': 'completed'});
      await threadFrames(tester);

      expect(preview, findsOneWidget);
      expect(
        tester.widget<TextField>(field).controller!.text,
        'Skip dev-only dependencies',
      );
      expect(
        tester
            .widget<RichText>(
              find.descendant(of: preview, matching: find.byType(RichText)),
            )
            .text
            .toPlainText(),
        'Skip dev-only dependencies',
      );
      expect(
        _status(tester),
        startsWith('The thread finished before your steer'),
      );
    });
  });

  // The main chat's header edge fade, mirrored under the worker header.
  group('worker header fade', () {
    testWidgets('the worker transcript fades under the header like the main '
        'chat, away from the start only (hmy-zcs7)', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(412, 892);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final tail = StringBuffer();
      for (var step = 0; step < 40; step++) {
        tail.writeln(
          '14:32:${(step + 10).toString().padLeft(2, '0')} assistant| '
          'Finding $step: package $step is permissive.',
        );
      }
      await _pump(tester, tail: tail.toString());
      final controller = tester
          .widget<ListView>(find.byKey(const Key('thread-transcript')))
          .controller!;
      final fade = find.byKey(ChatHeaderEdgeFade.fadeKey);
      final header = tester.getRect(find.byType(AppBar));
      expect(controller.position.maxScrollExtent, greaterThan(600));

      // At the start of the transcript nothing is faded.
      controller.jumpTo(0);
      await threadFrames(tester);
      expect(fade, findsNothing);

      // Partway into the ramp: a partial fade directly under the header.
      controller.jumpTo(TranscriptEdgeFade.defaultFadeExtent / 2);
      await threadFrames(tester);
      expect(fade, findsOneWidget);
      expect(
        tester.widget<TranscriptEdgeFade>(fade).opacity,
        closeTo(0.5, 1e-6),
      );
      final rect = tester.getRect(fade);
      expect(rect.top, header.bottom);
      expect(rect.height, TranscriptEdgeFade.defaultFadeExtent);
      expect(rect.width, header.width);

      // Past the ramp: the full main-chat treatment.
      controller.jumpTo(controller.position.maxScrollExtent / 2);
      await threadFrames(tester);
      final painted = tester.widget<TranscriptEdgeFade>(fade);
      expect(painted.edge, TranscriptEdge.top);
      expect(painted.opacity, 1);
      expect(
        painted.color,
        effectiveAppBarBackground(
          tester.element(find.byType(AppBar)),
          scrolledUnder: true,
        ),
      );
      expect(tester.getRect(fade).top, header.bottom);

      // Back at the start it is gone again; the header never moved.
      controller.jumpTo(0);
      await threadFrames(tester);
      expect(fade, findsNothing);
      expect(tester.getRect(find.byType(AppBar)), header);
      expect(find.byType(BackButton), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a short worker transcript that does not scroll shows no '
        'header fade (hmy-zcs7)', (tester) async {
      await _pump(tester);
      final position = tester
          .widget<ListView>(find.byKey(const Key('thread-transcript')))
          .controller!
          .position;
      expect(position.pixels, position.minScrollExtent);
      expect(find.byKey(ChatHeaderEdgeFade.fadeKey), findsNothing);
    });
  });

  group('folded steer bar in a parent chat', () {
    setUp(
      () => SharedPreferences.setMockInitialValues({'verbose_mode': false}),
    );

    testWidgets('steering from the folded row leaves the parent chat draft '
        'and other threads alone', (tester) async {
      final gateway = FakeThreadsGateway(support: ThreadSupport.full);
      final chat = await pumpThreadChat(tester, gateway: gateway);
      for (final (id, goal) in [
        ('a', 'Audit dependency licences'),
        ('b', 'Draft release notes'),
      ]) {
        chat.emit(ThreadEventType.start, {'subagent_id': id, 'goal': goal});
      }
      await threadFrames(tester);
      await tester.enterText(
        find.byKey(const Key('chat-message-composer')),
        'half-written thought',
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await threadFrames(tester);

      await tester.tap(find.byKey(const Key('chat-title-block')));
      await threadFrames(tester);
      await tester.tap(
        find.byKey(const ValueKey<String>('thread-picker-row-a')),
      );
      await threadFrames(tester);
      expect(find.byType(ThreadScreen), findsOneWidget);

      final steerField = find.byKey(const Key('thread-steer-field'));
      await tester.enterText(steerField, 'Skip dev-only dependencies');
      await tester.pump();
      FocusManager.instance.primaryFocus?.unfocus();
      await threadFrames(tester);
      expect(
        find.descendant(
          of: find.byKey(const Key('thread-steer-card')),
          matching: find.byKey(ComposerTextField.foldedPreviewKey),
        ),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('thread-steer-send')));
      await threadFrames(tester);

      expect(
        gateway.calls.where((call) => call.startsWith('steer ')).toList(),
        ['steer a|Skip dev-only dependencies'],
      );
      expect(chat.remote.prompts, isEmpty);

      await tester.pageBack();
      await threadFrames(tester);
      expect(find.byType(ThreadScreen), findsNothing);
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('chat-message-composer')))
            .controller!
            .text,
        'half-written thought',
      );
    });
  });

  // hmy-al2t: an Antigravity worker's page names who does the work, and
  // its real words lead over compact runs of tool calls.
  group('external worker identity', () {
    const agyRuntime = <String, dynamic>{
      'kind': 'external',
      'agent': 'antigravity',
      'agent_version': '1.5.21',
      'protocol_version': 1,
      'acp_session_id': 'acp-1',
      'model': {
        'requested': 'gemini-4-carbon',
        'value': 'gemini-4-carbon',
        'source': 'explicit',
        'confirmed': true,
      },
      'effort': {
        'requested': 'medium',
        'value': 'medium',
        'source': 'explicit',
        'state': 'acknowledged',
      },
    };

    testWidgets('the header keeps the parent chat; agent, confirmed model '
        'and effort show in their own row with the state', (tester) async {
      final semantics = tester.ensureSemantics();
      final screen = await _pump(
        tester,
        goal: 'cpu.7 · Implement pinned parallel worktree fan-out',
        model: 'gemini-4-carbon',
        runtime: agyRuntime,
      );
      // Progress events stamp the coordinator's model; never shown for an
      // external worker.
      screen.event(ThreadEventType.tool, {
        'goal': 'cpu.7 · Implement pinned parallel worktree fan-out',
        'model': 'claude-opus-5-5',
        'tool_name': 'antigravity.read',
      });
      await threadFrames(tester);

      expect(_identity(tester), 'Antigravity · gemini-4-carbon · medium');
      expect(find.byKey(ThreadWorkerIdentityRow.iconKey), findsOneWidget);
      // The approved parent line stays: branch glyph, parent chat, state.
      expect(
        tester.widget<Text>(find.byKey(ThreadWorkerTitle.parentKey)).data,
        'Release 3.2 planning',
      );
      expect(find.byKey(ThreadWorkerTitle.branchKey), findsOneWidget);
      expect(_headerState(tester), 'Running');
      expect(
        tester.widget<Text>(find.byKey(ThreadWorkerIdentityRow.stateKey)).data,
        'Running',
      );
      expect(
        find.bySemanticsLabel(
          'cpu.7 · Implement pinned parallel worktree fan-out, '
          'Thread of Release 3.2 planning, Running',
        ),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(
          'Antigravity · gemini-4-carbon · medium, Running',
        ),
        findsOneWidget,
      );
      // The identity row sits below the header, above the task line.
      expect(
        tester.getRect(find.byKey(ThreadWorkerIdentityRow.rowKey)).bottom,
        lessThanOrEqualTo(
          tester.getRect(find.byKey(ThreadTaskDisclosure.toggleKey)).top,
        ),
      );
      expect(find.textContaining('claude-opus-5-5'), findsNothing);

      await _openTask(tester);
      // The model moves out of the generic details into its own lines.
      expect(_details(tester), '8 tools · 2m 0s');
      final lines = tester
          .widgetList<Text>(
            find.descendant(
              of: find.byKey(ThreadTaskDisclosure.workerKey),
              matching: find.byType(Text),
            ),
          )
          .map((text) => text.data)
          .toList();
      expect(lines, [
        'Antigravity 1.5.21',
        'Model gemini-4-carbon, confirmed by the worker',
        'Effort medium, acknowledged by the server',
      ]);
      semantics.dispose();
    });

    testWidgets('a starting worker shows the requested model as requested; '
        'no effort offered says so; nothing is read from the title', (
      tester,
    ) async {
      await _pump(
        tester,
        goal: 'Run on Carbon Medium',
        runtime: {
          'kind': 'external',
          'agent': 'antigravity',
          'model': {
            'requested': 'gemini-4-neon',
            'value': null,
            'source': 'explicit',
            'confirmed': false,
          },
          'effort': {
            'requested': null,
            'value': null,
            'source': 'antigravity_default',
            'state': 'unavailable',
          },
        },
      );

      expect(_identity(tester), 'Antigravity · gemini-4-neon (requested)');
      expect(find.byKey(ThreadWorkerTitle.parentKey), findsOneWidget);
      await _openTask(tester);
      final lines = tester
          .widgetList<Text>(
            find.descendant(
              of: find.byKey(ThreadTaskDisclosure.workerKey),
              matching: find.byType(Text),
            ),
          )
          .map((text) => text.data)
          .toList();
      expect(lines, [
        'Antigravity',
        'Model gemini-4-neon requested, not yet confirmed',
        'The worker offers no effort setting',
      ]);
      expect(find.textContaining('Carbon'), findsOneWidget); // the goal only
    });

    testWidgets('a gateway without runtime keeps the parent line', (
      tester,
    ) async {
      await _pump(tester);
      expect(find.byKey(ThreadWorkerIdentityRow.rowKey), findsNothing);
      expect(find.byKey(ThreadWorkerTitle.parentKey), findsOneWidget);
    });

    testWidgets('narrow width with large text: parent and state stay in the '
        'header; the identity row wraps without hiding its state', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await _pump(
        tester,
        textScale: 1.6,
        chatTitle: 'Release 3.2 planning with a very long coordinator name',
        runtime: {
          ...agyRuntime,
          'model': {
            'requested': 'gemini-4-carbon-preview-long-name',
            'value': 'gemini-4-carbon-preview-long-name',
            'source': 'explicit',
            'confirmed': true,
          },
        },
      );

      expect(tester.takeException(), isNull);
      final bar = tester.getRect(find.byType(AppBar));
      final parent = find.byKey(ThreadWorkerTitle.parentKey);
      expect(parent, findsOneWidget);
      expect(tester.getRect(parent).right, lessThanOrEqualTo(320));
      final headerState = find.byKey(ThreadWorkerTitle.stateKey);
      expect(tester.getRect(headerState).bottom, lessThanOrEqualTo(bar.bottom));
      expect(
        tester.renderObject<RenderParagraph>(headerState).didExceedMaxLines,
        isFalse,
      );

      final row = tester.getRect(find.byKey(ThreadWorkerIdentityRow.rowKey));
      expect(row.top, greaterThanOrEqualTo(bar.bottom));
      expect(row.right, lessThanOrEqualTo(320));
      expect(row.height, greaterThanOrEqualTo(48));
      final text = tester.getRect(find.byKey(ThreadWorkerIdentityRow.textKey));
      expect(text.right, lessThanOrEqualTo(320));
      final rowState = find.byKey(ThreadWorkerIdentityRow.stateKey);
      expect(tester.getRect(rowState).right, lessThanOrEqualTo(320));
      expect(
        tester.renderObject<RenderParagraph>(rowState).didExceedMaxLines,
        isFalse,
      );

      // A tap on the identity opens where each value came from.
      await tester.tap(find.byKey(ThreadWorkerIdentityRow.textKey));
      await threadFrames(tester);
      expect(find.byKey(ThreadTaskDisclosure.workerKey), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a completion without runtime keeps the identity seen while '
        'running', (tester) async {
      final screen = await _pump(tester, runtime: agyRuntime);
      screen.event(ThreadEventType.complete, {
        'status': 'completed',
        'tool_count': 9,
        'duration_seconds': 150.0,
      });
      await threadFrames(tester);
      expect(_headerState(tester), 'Done');
      expect(_identity(tester), 'Antigravity · gemini-4-carbon · medium');
      expect(find.byKey(ThreadWorkerTitle.parentKey), findsOneWidget);
    });

    String agyTail({bool withUpdate = false}) {
      final buffer = StringBuffer(
        '14:45:11 user     | kickoff: cpu.7 · Implement fan-out\n'
        '14:45:11 start    | cpu.7 · Implement fan-out\n',
      );
      for (var i = 0; i < 12; i++) {
        final second = (12 + i).toString().padLeft(2, '0');
        buffer
          ..write(
            '14:45:$second tool     | -> antigravity.read('
            'File Code/hermes-agent-cpu-fanout/tools/f$i.py)\n',
          )
          ..write('14:45:$second result   | antigravity.read ok 0.1s: ok\n');
      }
      if (withUpdate) {
        buffer
          ..write(
            '14:46:00 tool     | -> message_parent({"kind": "update", '
            r'"text": "Base is clean;\nstarting the **fan-out**."})'
            '\n',
          )
          ..write('14:46:00 result   | message_parent ok 0.0s: {}\n');
      }
      buffer.write(
        '14:46:01 tool     | -> antigravity.execute('
        'git -C /Users/ryder/Code/hermes-agent-cpu-fanout status -sb)\n',
      );
      return buffer.toString();
    }

    testWidgets('live: twelve finished calls fold into one row; the running '
        'call stays its own row; the run opens every call', (tester) async {
      await _pump(tester, runtime: agyRuntime, tail: agyTail());

      expect(find.byType(ActivityRow), findsNWidgets(2));
      expect(find.text('12 tool calls'), findsOneWidget);
      expect(find.textContaining('status -sb'), findsOneWidget);
      // No agent prose is invented for a worker that wrote none.
      expect(find.byType(MessageBubble), findsNothing);

      await tester.tap(find.text('12 tool calls'));
      await threadFrames(tester);
      final sheet = find.byType(ActivityDetailSheet);
      expect(sheet, findsOneWidget);
      expect(
        find.descendant(of: sheet, matching: find.text('Tool calls')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: sheet, matching: find.textContaining('f0.py')),
        findsWidgets,
      );
      // Every call is listed (the unit test checks all twelve).
    });

    testWidgets('live: an update the worker sent leads as its own words, '
        'with its details one tap away', (tester) async {
      await _pump(tester, runtime: agyRuntime, tail: agyTail(withUpdate: true));

      expect(find.byType(ThreadCheckpointCard), findsOneWidget);
      expect(find.text('Update'), findsOneWidget);
      expect(
        find.textContaining('starting the', findRichText: true),
        findsOneWidget,
      );
      // The update sits between the folded run and the running call.
      final run = tester.getRect(find.text('12 tool calls'));
      final card = tester.getRect(find.byType(ThreadCheckpointCard));
      final running = tester.getRect(find.textContaining('status -sb'));
      expect(card.top, greaterThanOrEqualTo(run.bottom));
      expect(running.top, greaterThanOrEqualTo(card.bottom));

      await tester.tap(find.byKey(ThreadCheckpointCard.detailsKey));
      await threadFrames(tester);
      expect(find.byType(ActivityDetailSheet), findsOneWidget);
    });

    testWidgets('reopened: stored calls fold the same way and the stored '
        'update reads from its call arguments', (tester) async {
      Map<String, dynamic> call(String id, String name, Object args) => {
        'id': id,
        'function': {'name': name, 'arguments': jsonEncode(args)},
      };
      Map<String, dynamic> result(int row, String id, String name) => {
        'id': row,
        'role': 'tool',
        'tool_name': name,
        'tool_call_id': id,
        'content': 'ok',
      };
      await _pump(
        tester,
        finished: true,
        runtime: agyRuntime,
        stored: [
          {'id': 1, 'role': 'user', 'content': 'cpu.7 · Implement fan-out'},
          {
            'id': 2,
            'role': 'assistant',
            'content': '',
            'tool_calls': [
              call('c1', 'antigravity.read', {'path': 'a.py'}),
              call('c2', 'antigravity.read', {'path': 'b.py'}),
              call('m1', 'message_parent', {
                'kind': 'update',
                'text': 'Found the worktree helper.',
              }),
              call('c3', 'antigravity.execute', {'command': 'git status'}),
              call('c4', 'antigravity.read', {'path': 'c.py'}),
            ],
          },
          result(3, 'c1', 'antigravity.read'),
          result(4, 'c2', 'antigravity.read'),
          result(5, 'm1', 'message_parent'),
          result(6, 'c3', 'antigravity.execute'),
          result(7, 'c4', 'antigravity.read'),
        ],
      );

      expect(_headerState(tester), 'Done');
      // The identity seen while it ran stays after the roster drops it.
      expect(_identity(tester), 'Antigravity · gemini-4-carbon · medium');
      expect(find.byKey(ThreadWorkerTitle.parentKey), findsOneWidget);
      expect(find.text('2 tool calls'), findsNWidgets(2));
      expect(find.byType(ThreadCheckpointCard), findsOneWidget);
      expect(
        find.textContaining('Found the worktree helper.', findRichText: true),
        findsOneWidget,
      );
      expect(find.byType(MessageBubble), findsNothing);
    });
  });
}
