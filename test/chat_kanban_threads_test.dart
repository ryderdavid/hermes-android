import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/agent_thread.dart';
import 'package:hermes_android/core/screens/kanban_thread_screen.dart';
import 'package:hermes_android/core/services/agent_threads_controller.dart';
import 'package:hermes_android/core/services/thread_wire.dart';
import 'package:hermes_android/core/widgets/kanban_thread_row.dart';
import 'package:hermes_android/core/widgets/thread_tray.dart';
import 'package:hermes_android/core/widgets/thread_steer_bar.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_threads_gateway.dart';
import 'support/thread_chat_harness.dart';

import 'package:hermes_android/core/theme/hermes_icons.dart';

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

/// What the composer pill counts of [kind] (`working`, `needs-you`,
/// `failed`), or null when it counts none or there is no pill. The header
/// counts nothing (thread-composer-tray D10).
String? _count(WidgetTester tester, String kind) {
  final finder = find.byKey(ThreadComposerPill.firstLineKey);
  if (finder.evaluate().isEmpty) return null;
  final line = tester.widget<Text>(finder).data!;
  final pattern = switch (kind) {
    'working' => RegExp(r'(\d+) threads? running'),
    'needs-you' => RegExp(r'(\d+) needs? you'),
    _ => RegExp(r'(\d+) failed'),
  };
  final match = pattern.firstMatch(line);
  if (match != null) return match.group(1);
  return kind == 'needs-you' && line.startsWith('Needs you') ? '1' : null;
}

Future<void> _openPicker(WidgetTester tester) =>
    openThreadsSheetFromMenu(tester);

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

    test('a kanban_create frame says whether a card was made (hmy-942)', () {
      KanbanCreateSignal of(String type, Map<String, dynamic> data) =>
          KanbanCreateSignal.of(type, data);
      const ok = {'ok': true, 'task_id': 't_1', 'status': 'running'};
      expect(
        of('tool.complete', {'name': 'kanban_create', 'result': ok}),
        KanbanCreateSignal.created,
      );
      // Bridge namespaces name the same tool.
      for (final name in [
        'mcp__hermes-tools__kanban_create',
        'hermes-tools.kanban_create',
        'Kanban_Create',
      ]) {
        expect(
          of('tool.complete', {'name': name, 'result': ok}),
          KanbanCreateSignal.created,
          reason: name,
        );
      }
      expect(
        of('tool.complete', {
          'name': 'kanban_create',
          'result': {'error': 'assignee is required'},
        }),
        KanbanCreateSignal.failed,
      );
      expect(
        of('tool.complete', {
          'name': 'kanban_create',
          'error': 'boom',
          'result': ok,
        }),
        KanbanCreateSignal.failed,
      );
      // A relay row without a result, or a result text, is not proof.
      expect(
        of('tool.complete', {'name': 'kanban_create'}),
        KanbanCreateSignal.pending,
      );
      expect(
        of('tool.complete', {'name': 'kanban_create', 'result': 'created'}),
        KanbanCreateSignal.pending,
      );
      expect(
        of('tool.start', {'name': 'kanban_create'}),
        KanbanCreateSignal.pending,
      );
      for (final name in ['kanban_show', 'kanban_list', 'delegate_task']) {
        expect(
          of('tool.complete', {'name': name, 'result': ok}),
          KanbanCreateSignal.none,
        );
      }
      expect(
        of('tool.progress', {'name': 'kanban_create'}),
        KanbanCreateSignal.none,
      );
      expect(KanbanCreateSignal.toolIdOf({'tool_call_id': 'call-1'}), 'call-1');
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

    test('a fresh read is not swallowed by one already in flight, and '
        'fresh reads during it share one follow-up (hmy-942)', () async {
      final inFlight = Completer<void>();
      final gateway = FakeThreadsGateway()
        ..kanban = []
        ..kanbanGate = inFlight;
      final controller = AgentThreadsController(gateway: gateway);
      addTearDown(controller.dispose);
      final first = controller.refreshKanban();
      // A plain read during it still shares it.
      final shared = controller.refreshKanban();
      gateway.kanban = [_running];
      final followUps = [
        controller.refreshKanban(fresh: true),
        controller.refreshKanban(fresh: true),
        controller.refreshKanban(fresh: true),
      ];
      expect(gateway.callCount('kanban'), 1);
      final generation = controller.kanbanGeneration;
      inFlight.complete();
      await Future.wait([first, shared, ...followUps]);
      expect(gateway.callCount('kanban'), 2);
      expect(controller.kanbanRunningCount, 1);
      expect(controller.kanbanGeneration, generation + 2);
      // With no read in flight, a fresh read is just a read.
      await controller.refreshKanban(fresh: true);
      expect(gateway.callCount('kanban'), 3);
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
        // The pill shows the card with a turning mark.
        expect(
          tester
              .widget<ThreadMark>(
                find.descendant(
                  of: find.byType(ThreadComposerPill),
                  matching: find.byType(ThreadMark),
                ),
              )
              .thread
              .state,
          AgentThreadState.running,
        );
        // No new header icon or counter.
        expect(find.byType(KanbanBadge), findsNothing);
        expect(
          find.bySemanticsLabel(RegExp('1 thread running')),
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

    testWidgets('queued and blocked cards alone stay in the Threads sheet', (
      tester,
    ) async {
      final gateway = FakeThreadsGateway()..kanban = [_blocked, _queued];
      await pumpThreadChat(tester, gateway: gateway);
      await threadFrames(tester);
      expect(_count(tester, 'working'), isNull);
      expect(find.byType(ThreadComposerPill), findsNothing);

      await _openPicker(tester);
      final blockedRow = find.byKey(
        const ValueKey('thread-tile-kanban-default/t_block'),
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
        find.byKey(const ValueKey('thread-tile-kanban-default/t_run')),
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
      expect(find.byIcon(HermesIcons.stopCircle), findsNothing);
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
        find.byKey(const ValueKey('thread-tile-kanban-default/t_block')),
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
        find.byKey(const ValueKey('thread-tile-kanban-default/t_queue')),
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
      expect(find.byType(ThreadComposerPill), findsNothing);
      expect(find.byType(KanbanBadge), findsNothing);
    });

    testWidgets('run history names each outcome; an unknown one says so '
        '(hmy-ceq)', (tester) async {
      final gateway = FakeThreadsGateway()
        ..kanban = [
          kanbanRow(
            't_hist',
            title: 'Retry the fold check',
            status: 'blocked',
            update: 'Gave up after repeated failures',
            updateKind: 'block',
            runs: [
              {'run_id': 6, 'status': 'paused_by_board'},
              {'run_id': 5, 'status': 'released', 'outcome': 'reclaimed'},
              {'run_id': 4, 'status': 'timed_out', 'outcome': 'timed_out'},
              {'run_id': 3, 'status': 'failed', 'outcome': 'spawn_failed'},
              {'run_id': 2, 'status': 'crashed', 'outcome': 'crashed'},
              {'run_id': 1, 'status': 'done', 'outcome': 'completed'},
            ],
          ),
        ];
      await pumpThreadChat(tester, gateway: gateway);
      await _openPicker(tester);
      await tester.tap(
        find.byKey(const ValueKey('thread-tile-kanban-default/t_hist')),
      );
      await threadFrames(tester);
      await tester.tap(find.text('Run history'));
      await threadFrames(tester);
      expect(find.text('Run 6 · Status unknown'), findsOneWidget);
      expect(find.text('Run 5 · Returned to queue'), findsOneWidget);
      expect(find.text('Run 4 · Timed out'), findsOneWidget);
      expect(find.text('Run 3 · Failed'), findsOneWidget);
      expect(find.text('Run 2 · Interrupted'), findsOneWidget);
      expect(find.text('Run 1 · Done'), findsOneWidget);
    });

    testWidgets('an open card rereads its running transcript on a new card '
        'read or run, not on unrelated chat events (hmy-qo5)', (tester) async {
      final gateway = FakeThreadsGateway()
        ..kanban = [_running]
        ..kanbanTranscripts['default/t_run'] = const KanbanTranscriptSnapshot(
          available: true,
          running: true,
          runId: 2,
          replies: ['Measuring the folded layout.'],
        );
      final chat = await pumpThreadChat(tester, gateway: gateway);
      await _openPicker(tester);
      await tester.tap(
        find.byKey(const ValueKey('thread-tile-kanban-default/t_run')),
      );
      await threadFrames(tester);
      expect(gateway.callCount('kanbanTranscript'), 1);

      // Delegate traffic notifies the controller; the card did not change.
      chat.emit(ThreadEventType.start, _thread('d1', 'Audit licences'));
      for (var step = 0; step < 4; step++) {
        chat.emit(ThreadEventType.tool, {
          ..._thread('d1', 'Audit licences'),
          'tool_name': 'read_file',
        });
      }
      await threadFrames(tester);
      expect(gateway.callCount('kanbanTranscript'), 1);

      // The poll reads the cards again: the running run's replies refresh.
      await tester.pump(AgentThreadsController.kanbanPollInterval);
      await threadFrames(tester);
      expect(gateway.callCount('kanbanTranscript'), 2);

      // A new run is read as soon as a card read shows it.
      gateway.kanban = [
        kanbanRow(
          't_run',
          title: 'Verify folded keyboard layout',
          updatedAt: 4000,
          runs: [
            {
              'run_id': 3,
              'status': 'running',
              'started_at': 3500,
              'transcript': true,
            },
          ],
        ),
      ];
      await tester.pump(AgentThreadsController.kanbanPollInterval);
      await threadFrames(tester);
      expect(gateway.calls.last, 'kanbanTranscript default/t_run|3');
      expect(gateway.callCount('kanbanTranscript'), 3);
    });
  });

  // hmy-942: a chat that opened with no Kanban cards shows the first card
  // its own turn creates, in the same open chat, without a reopen.
  group('first card while the chat is open (hmy-942)', () {
    Map<String, dynamic> create(
      String toolId, {
      Object? result = const {
        'ok': true,
        'task_id': 't_run',
        'status': 'running',
      },
    }) => {
      'tool_id': toolId,
      'name': 'kanban_create',
      'args': {'title': 'Verify folded keyboard layout', 'assignee': 'qa'},
      'result': result,
    };

    testWidgets('the created card shows Working 1 and opens, though the '
        'bind read was still in flight', (tester) async {
      final bindRead = Completer<void>();
      final gateway = FakeThreadsGateway()
        ..kanban = []
        ..kanbanGate = bindRead;
      final chat = await pumpThreadChat(tester, gateway: gateway);
      expect(gateway.callCount('kanban'), 1);
      expect(find.byType(ThreadComposerPill), findsNothing);

      await chat.send(tester, 'Put the fold check on the board');
      gateway.kanban = [_running];
      chat.remote.emit('tool.start', create('call-k')..remove('result'));
      // The async copy usually arrives first; the turn's own copy follows.
      chat.emit('tool.complete', create('call-k'));
      chat.remote.emit('tool.complete', create('call-k'));
      await threadFrames(tester);
      // The bind read was sent before the card existed and answers empty
      // after the create: it must not stand in for the read the create
      // asked for.
      bindRead.complete();
      await threadFrames(tester);

      expect(_count(tester, 'working'), '1');
      expect(gateway.callCount('kanban'), 2);

      chat.remote.finish('It is on the board.');
      await threadFrames(tester);
      expect(_count(tester, 'working'), '1');
      expect(
        gateway.callCount('kanban'),
        2,
        reason: 'one read for the create, none again at the turn end',
      );

      await _openPicker(tester);
      await tester.tap(
        find.byKey(const ValueKey('thread-tile-kanban-default/t_run')),
      );
      await threadFrames(tester);
      expect(find.byType(KanbanThreadScreen), findsOneWidget);
      expect(find.text('Folded layout clears the nav bar.'), findsOneWidget);
    });

    testWidgets('a created card still queued turns Working on the next poll', (
      tester,
    ) async {
      final gateway = FakeThreadsGateway()..kanban = [];
      final chat = await pumpThreadChat(tester, gateway: gateway);
      await chat.send(tester, 'Queue the landscape check');
      gateway.kanban = [_queued];
      chat.remote.emit(
        'tool.complete',
        create(
          'call-q',
          result: const {'ok': true, 'task_id': 't_queue', 'status': 'ready'},
        ),
      );
      await threadFrames(tester);
      expect(_count(tester, 'working'), isNull);
      expect(find.byType(ThreadComposerPill), findsNothing);

      gateway.kanban = [
        kanbanRow(
          't_queue',
          title: 'Check landscape composer',
          updatedAt: 5000,
          runs: [
            {'run_id': 1, 'status': 'running', 'started_at': 4900},
          ],
        ),
      ];
      await tester.pump(AgentThreadsController.kanbanPollInterval);
      await threadFrames(tester);
      expect(_count(tester, 'working'), '1');
      chat.remote.finish();
      await threadFrames(tester);
    });

    testWidgets('with no tool events the own turn end reads the cards once', (
      tester,
    ) async {
      final gateway = FakeThreadsGateway()..kanban = [];
      final chat = await pumpThreadChat(tester, gateway: gateway);
      await chat.send(tester, 'Put the fold check on the board');
      gateway.kanban = [_running];
      chat.remote.finish('It is on the board.');
      await threadFrames(tester);
      expect(_count(tester, 'working'), '1');
      expect(gateway.callCount('kanban'), 2);
    });

    testWidgets('an empty chat is not polled; another chat\'s create and a '
        'failed create read nothing', (tester) async {
      final gateway = FakeThreadsGateway()..kanban = [];
      final chat = await pumpThreadChat(tester, gateway: gateway);
      expect(gateway.callCount('kanban'), 1);
      await tester.pump(const Duration(minutes: 3));
      expect(gateway.callCount('kanban'), 1);

      gateway.kanban = [_running];
      chat.emitFor('chat-2', 'tool.complete', create('call-other'));
      chat.emitFor('chat-2', 'message.complete', {'text': 'done'});
      await threadFrames(tester);
      expect(gateway.callCount('kanban'), 1);

      await chat.send(tester, 'Put the fold check on the board');
      chat.remote.emit('tool.start', create('call-f')..remove('result'));
      chat.remote.emit(
        'tool.complete',
        create('call-f', result: const {'error': 'assignee is required'}),
      );
      await threadFrames(tester);
      expect(gateway.callCount('kanban'), 1);
      chat.remote.finish('The board refused it.');
      await threadFrames(tester);
      expect(gateway.callCount('kanban'), 1);
      expect(find.byType(ThreadComposerPill), findsNothing);
    });
  });
}
