import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/expressive/loading.dart';
import 'package:hermes_android/core/screens/kanban_thread_screen.dart';
import 'package:hermes_android/core/services/agent_threads_controller.dart';
import 'package:hermes_android/core/services/thread_wire.dart';
import 'package:hermes_android/core/widgets/kanban_thread_row.dart';
import 'package:hermes_android/core/widgets/thread_steer_bar.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_threads_gateway.dart';
import 'support/thread_chat_harness.dart';

// Chat-launched Kanban cards in the existing Threads surfaces (hmy-sjz.4):
// rows with a Kanban badge, real status and update; a running card counts
// once in Working with the shared Expressive mark; queued and blocked cards
// show in the picker but count nowhere; a read-only view with no Steer, Stop
// or composer; delegate controls never reach a card.

Map<String, dynamic> _thread(String id, String goal) => {
  'subagent_id': id,
  'goal': goal,
  'task_index': 0,
  'task_count': 1,
};

final _running = kanbanRow(
  't_run',
  title: 'Verify folded keyboard layout',
  update: 'Folded layout clears the nav bar.',
  updateKind: 'progress',
  updatedAt: 3000,
  runs: [
    {'run_id': 2, 'status': 'running', 'started_at': 2000, 'transcript': true},
    {
      'run_id': 1,
      'status': 'crashed',
      'outcome': 'crashed',
      'started_at': 1000,
      'ended_at': 1500,
      'summary': 'Run 1 interrupted',
      'transcript': true,
    },
  ],
);
final _blocked = kanbanRow(
  't_block',
  title: 'Verify taskbar clearance',
  status: 'blocked',
  update: 'Needs an unfolded-device check',
  updateKind: 'block',
  blockKind: 'needs_input',
  runs: [
    {'run_id': 3, 'status': 'blocked', 'started_at': 900, 'ended_at': 950},
  ],
);
final _queued = kanbanRow(
  't_queue',
  title: 'Check landscape composer',
  status: 'queued',
);

String? _count(WidgetTester tester, String kind) {
  final finder = find.byKey(ValueKey('chat-thread-counter-$kind-count'));
  return finder.evaluate().isEmpty ? null : tester.widget<Text>(finder).data;
}

Future<void> _openPicker(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('chat-title-block')));
  await threadFrames(tester);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('wire', () {
    test('parses rows and drops ones it cannot show', () {
      final page = KanbanThreadsPage.parse({
        'threads': [
          {'task_id': 't1', 'board': 'side', 'title': 'A', 'status': 'review'},
          {'task_id': 't2', 'board': 'default', 'status': 'paused'},
          {'board': 'default', 'status': 'running'},
        ],
        'next_cursor': 'abc',
      });
      expect(page.threads.single.key, 'side/t1');
      expect(page.threads.single.status, KanbanThreadStatus.review);
      expect(page.nextCursor, 'abc');
      expect(_running.transcriptRun!.runId, 2);
      expect(_blocked.transcriptRun, isNull);
    });

    test('a transcript keeps only reply text', () {
      final snapshot = KanbanTranscriptSnapshot.parse({
        'available': true,
        'running': true,
        'run_id': 2,
        'rows': [
          {'role': 'assistant', 'text': 'one'},
          {'role': 'assistant', 'text': ' '},
          'junk',
        ],
        'truncated': false,
      });
      expect(snapshot.replies, ['one']);
      expect(snapshot.runId, 2);
    });
  });

  group('controller', () {
    test('reads cards without delegate support, once per card', () async {
      final gateway = FakeThreadsGateway(support: ThreadSupport.none)
        ..kanban = [_queued, _running, _blocked, _running];
      final controller = AgentThreadsController(gateway: gateway);
      addTearDown(controller.dispose);
      await controller.seed();
      await controller.refreshKanban();
      expect(controller.kanbanThreads.map((t) => t.taskId), [
        't_run',
        't_block',
        't_queue',
      ]);
      expect(controller.kanbanRunningCount, 1);
      // Reconnecting reads again and still shows each card once.
      await controller.seed();
      await controller.refreshKanban();
      expect(controller.kanbanThreads, hasLength(3));
    });

    test('a failed read keeps the cards; an older gateway has none', () async {
      final gateway = FakeThreadsGateway()..kanban = [_running];
      final controller = AgentThreadsController(gateway: gateway);
      addTearDown(controller.dispose);
      await controller.refreshKanban();
      gateway.failures['kanban'] = StateError('socket closed');
      await controller.refreshKanban();
      expect(controller.kanbanThreads.single.taskId, 't_run');
      gateway.kanban = null;
      await controller.refreshKanban();
      expect(controller.kanbanThreads, isEmpty);
    });
  });

  group('chat', () {
    testWidgets(
      'a lone running card shows Working 1 with the Expressive mark',
      (tester) async {
        final gateway = FakeThreadsGateway()..kanban = [_running];
        await pumpThreadChat(tester, gateway: gateway);
        await threadFrames(tester);

        expect(_count(tester, 'working'), '1');
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('chat-thread-counter-working-icon')),
            matching: find.byType(ExpressiveLoadingIndicator),
          ),
          findsOneWidget,
        );
        // No new header icon or counter.
        expect(find.byType(KanbanBadge), findsNothing);
        expect(
          find.bySemanticsLabel(RegExp('1 working', caseSensitive: false)),
          findsOneWidget,
        );
      },
    );

    testWidgets('a running card and a running delegate count once each; '
        'queued and blocked count nowhere', (tester) async {
      final gateway = FakeThreadsGateway()
        ..kanban = [_running, _blocked, _queued];
      final chat = await pumpThreadChat(tester, gateway: gateway);
      chat.emit(ThreadEventType.start, _thread('d1', 'Audit licences'));
      await threadFrames(tester);

      expect(_count(tester, 'working'), '2');
      expect(_count(tester, 'needs-you'), isNull);
      expect(_count(tester, 'failed'), isNull);

      // Repeated reads (reconnects, picker opens) never double-count.
      await _openPicker(tester);
      await tester.tapAt(const Offset(10, 600));
      await threadFrames(tester);
      expect(_count(tester, 'working'), '2');
    });

    testWidgets('queued and blocked cards alone still open the picker', (
      tester,
    ) async {
      final gateway = FakeThreadsGateway()..kanban = [_blocked, _queued];
      await pumpThreadChat(tester, gateway: gateway);
      await threadFrames(tester);
      expect(_count(tester, 'working'), isNull);
      expect(
        find.byKey(const Key('chat-thread-summary-caret')),
        findsOneWidget,
      );

      await _openPicker(tester);
      final blockedRow = find.byKey(
        const ValueKey('thread-picker-kanban-default/t_block'),
      );
      expect(blockedRow, findsOneWidget);
      expect(
        find.descendant(of: blockedRow, matching: find.byType(KanbanBadge)),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: blockedRow,
          matching: find.text('Blocked · Needs an unfolded-device check'),
        ),
        findsOneWidget,
      );
      expect(find.text('Queued · No run yet'), findsOneWidget);
    });

    testWidgets('a card opens read only: update, transcript, collapsed runs, '
        'no Steer, Stop or composer', (tester) async {
      final gateway = FakeThreadsGateway()
        ..kanban = [_running]
        ..kanbanTranscripts['default/t_run'] = const KanbanTranscriptSnapshot(
          available: true,
          running: true,
          runId: 2,
          replies: ['The composer actions fit at cover-screen width.'],
        );
      await pumpThreadChat(tester, gateway: gateway);
      await _openPicker(tester);
      await tester.tap(
        find.byKey(const ValueKey('thread-picker-kanban-default/t_run')),
      );
      await threadFrames(tester);

      expect(find.byType(KanbanThreadScreen), findsOneWidget);
      expect(find.byKey(KanbanThreadScreen.readOnlyKey), findsOneWidget);
      expect(find.text('Latest update'), findsOneWidget);
      expect(find.text('Folded layout clears the nav bar.'), findsOneWidget);
      expect(
        find.text('The composer actions fit at cover-screen width.'),
        findsOneWidget,
      );
      expect(gateway.calls, contains('kanbanTranscript default/t_run|2'));
      expect(find.byType(ThreadSteerBar), findsNothing);
      expect(find.byType(TextField), findsNothing);
      expect(find.byIcon(Icons.stop_circle_outlined), findsNothing);
      // Run history starts collapsed, newest run first once opened.
      expect(find.text('Run 1 · Interrupted'), findsNothing);
      await tester.tap(find.text('Run history'));
      await threadFrames(tester);
      expect(find.text('Run 2 · Running'), findsOneWidget);
      expect(find.text('Run 1 · Interrupted'), findsOneWidget);
      expect(find.text('Run 1 interrupted'), findsOneWidget);
    });

    testWidgets('a blocked card says why; a queued one says no run yet', (
      tester,
    ) async {
      final gateway = FakeThreadsGateway()..kanban = [_blocked, _queued];
      await pumpThreadChat(tester, gateway: gateway);
      await _openPicker(tester);
      await tester.tap(
        find.byKey(const ValueKey('thread-picker-kanban-default/t_block')),
      );
      await threadFrames(tester);
      expect(find.text("Why it's blocked"), findsOneWidget);
      expect(find.text('Needs an unfolded-device check'), findsOneWidget);
      expect(find.byKey(KanbanThreadScreen.noTranscriptKey), findsOneWidget);
      expect(gateway.callCount('kanbanTranscript'), 0);

      await tester.pageBack();
      await threadFrames(tester);
      await _openPicker(tester);
      await tester.tap(
        find.byKey(const ValueKey('thread-picker-kanban-default/t_queue')),
      );
      await threadFrames(tester);
      expect(find.byKey(KanbanThreadScreen.noRunKey), findsOneWidget);
      expect(find.byKey(KanbanThreadScreen.transcriptKey), findsNothing);
    });

    testWidgets('Manage lists cards with no Stop; Stop all never reaches '
        'them', (tester) async {
      final gateway = FakeThreadsGateway()..kanban = [_running];
      final chat = await pumpThreadChat(tester, gateway: gateway);
      chat.emit(ThreadEventType.start, _thread('d1', 'Audit licences'));
      await threadFrames(tester);
      await _openPicker(tester);
      await tester.tap(find.byKey(const Key('thread-picker-manage')));
      await threadFrames(tester);

      expect(
        find.byKey(const ValueKey('thread-tile-kanban-default/t_run')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('thread-stop-default/t_run')),
        findsNothing,
      );
      expect(find.byKey(const ValueKey('thread-stop-d1')), findsOneWidget);

      await tester.tap(find.byKey(const Key('threads-stop-all')));
      await threadFrames(tester);
      // One running delegate: the card is not among those Stop all stops.
      expect(find.textContaining('1 running'), findsWidgets);
      await tester.tap(find.byKey(const Key('threads-stop-all-confirm')));
      await threadFrames(tester);
      expect(gateway.calls.where((c) => c.startsWith('interrupt')), [
        'interrupt d1',
      ]);
    });

    testWidgets('a gateway without kanban.threads shows nothing new', (
      tester,
    ) async {
      final gateway = FakeThreadsGateway();
      await pumpThreadChat(tester, gateway: gateway);
      await threadFrames(tester);
      expect(gateway.callCount('kanban'), greaterThanOrEqualTo(1));
      expect(find.byKey(const Key('chat-thread-summary')), findsNothing);
      expect(find.byType(KanbanBadge), findsNothing);
    });
  });
}
