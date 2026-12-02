import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/agent_thread.dart';
import 'package:hermes_android/core/services/agent_threads_controller.dart';
import 'package:hermes_android/core/services/thread_wire.dart';
import 'package:hermes_android/core/services/ws_client.dart';

import 'support/fake_threads_gateway.dart';

final _now = DateTime.utc(2026, 11, 11, 14, 30);

class _DelayedRosterGateway extends FakeThreadsGateway {
  final requested = Completer<void>();
  final response = Completer<ThreadRosterSnapshot>();

  @override
  Future<ThreadRosterSnapshot> listThreads() {
    requested.complete();
    return response.future;
  }
}

AgentThreadsController _controller(FakeThreadsGateway gateway) {
  final controller = AgentThreadsController(
    gateway: gateway,
    clock: () => _now,
  );
  addTearDown(controller.dispose);
  return controller;
}

Map<String, dynamic> _event(
  String id, {
  String goal = 'Audit',
  Object? extra,
}) => {
  'subagent_id': id,
  'goal': goal,
  'task_index': 0,
  'task_count': 1,
  if (extra is Map<String, dynamic>) ...extra,
};

void main() {
  group('seed', () {
    test('checkpoint recovers an unseen worker without a prompt', () async {
      final start = _now.subtract(const Duration(minutes: 11));
      final gateway = FakeThreadsGateway(support: ThreadSupport.full)
        ..roster = ThreadRosterSnapshot(
          threads: [
            rosterRow('late', startedAt: start.millisecondsSinceEpoch / 1000),
          ],
        );
      final controller = _controller(gateway);
      controller.applyEvent(ThreadEventType.message, {
        'type': 'async_delegation_message',
        'message_id': 'dmsg_late',
        'kind': 'update',
        'text': 'Checkpoint',
        'subagent_id': 'late',
      });
      await pumpEventQueue();
      expect(controller.threads.single.id, 'late');
      expect(
        controller.threads.single.elapsed(_now),
        const Duration(minutes: 11),
      );
    });

    test('late progress does not start a new timer', () async {
      final start = _now.subtract(const Duration(minutes: 11));
      final gateway = FakeThreadsGateway()
        ..roster = ThreadRosterSnapshot(
          threads: [
            rosterRow('late', startedAt: start.millisecondsSinceEpoch / 1000),
          ],
        );
      final controller = _controller(gateway);
      controller.applyEvent(ThreadEventType.progress, _event('late'));
      expect(controller.thread('late')!.elapsed(_now), isNull);
      await pumpEventQueue();
      expect(
        controller.threads.single.elapsed(_now),
        const Duration(minutes: 11),
      );
    });

    test('reads the roster, slot usage and pause from the gateway', () async {
      final gateway = FakeThreadsGateway()
        ..roster = ThreadRosterSnapshot(
          threads: [
            rosterRow(
              'a',
              goal: 'Audit licences',
              tools: 7,
              model: 'sonnet',
              startedAt: 1767000000,
              childSessionId: 'child-a',
            ),
            rosterRow(
              'b',
              goal: 'Check CI',
              question: {'question_id': 'q1', 'text': 'Re-run?'},
            ),
          ],
        )
        ..status = const DelegationStatusSnapshot(
          activeCount: 2,
          paused: true,
          maxConcurrent: 3,
          model: 'sonnet',
        );
      final controller = _controller(gateway);

      await controller.seed();

      expect(controller.threads.map((t) => t.id), ['b', 'a']);
      final a = controller.thread('a')!;
      expect(a.state, AgentThreadState.running);
      expect(a.goal, 'Audit licences');
      expect(a.toolCount, 7);
      expect(a.model, 'sonnet');
      expect(a.childSessionId, 'child-a');
      expect(controller.thread('b')!.state, AgentThreadState.needsYou);
      expect(controller.thread('b')!.pendingQuestion?.questionId, 'q1');
      expect(controller.slotsInUse, 2);
      expect(controller.slotLimit, 3);
      expect(controller.paused, isTrue);
    });

    test(
      'a delayed roster cannot overwrite newer live worker events',
      () async {
        final gateway = _DelayedRosterGateway();
        final controller = _controller(gateway);
        controller.applyEvent(ThreadEventType.start, _event('finished'));
        controller.applyEvent(ThreadEventType.start, _event('missed-finish'));
        final seed = controller.seed();
        await gateway.requested.future;

        controller.applyEvent(ThreadEventType.start, _event('new'));
        controller.applyEvent(
          ThreadEventType.complete,
          _event('finished', extra: {'status': 'completed'}),
        );
        gateway.response.complete(
          ThreadRosterSnapshot(
            threads: [rosterRow('finished'), rosterRow('found')],
          ),
        );
        await seed;

        expect(controller.activeThreads.map((thread) => thread.id), [
          'new',
          'found',
        ]);
        expect(controller.thread('finished')?.state, AgentThreadState.done);
        expect(
          controller.thread('missed-finish')?.state,
          AgentThreadState.done,
        );
      },
    );

    test('a stock gateway is probed, then seeded', () async {
      final gateway = FakeThreadsGateway(support: ThreadSupport.none)
        ..supportAfterProbe = ThreadSupport.stock
        ..roster = ThreadRosterSnapshot(threads: [rosterRow('a')]);
      final controller = _controller(gateway);
      expect(controller.support.roster, isFalse);

      await controller.seed();

      // The Kanban read (hmy-sjz.4) has its own probe, beside the roster.
      expect(gateway.calls.take(3), ['probe', 'kanban', 'list']);
      expect(controller.support.roster, isTrue);
      expect(controller.thread('a'), isNotNull);
    });

    test('without thread support nothing is listed', () async {
      final gateway = FakeThreadsGateway(support: ThreadSupport.none);
      final controller = _controller(gateway);

      await controller.seed();

      // Only the probes; Kanban cards have their own (hmy-sjz.4).
      expect(gateway.calls, ['probe', 'kanban']);
      expect(controller.hasThreads, isFalse);
      expect(controller.support.roster, isFalse);
    });

    test('nested children are not the chat\'s threads', () async {
      final gateway = FakeThreadsGateway()
        ..roster = ThreadRosterSnapshot(
          threads: [
            rosterRow('a'),
            ThreadRosterRow.parse({
              'subagent_id': 'a-child',
              'parent_id': 'a',
              'depth': 1,
            })!,
          ],
        );
      final controller = _controller(gateway);

      await controller.seed();

      expect(controller.threads.map((t) => t.id), ['a']);
    });

    test('support that arrives later triggers a seed', () async {
      final gateway = FakeThreadsGateway(support: ThreadSupport.none);
      final controller = _controller(gateway);
      await controller.seed();
      gateway.roster = ThreadRosterSnapshot(threads: [rosterRow('a')]);

      // A session.info event advertised the keys.
      gateway.support = ThreadSupport.full;
      await pumpEventQueue();

      expect(controller.support.messages, isTrue);
      expect(controller.thread('a'), isNotNull);
    });
  });

  group('events', () {
    test('build a thread from spawn to completion', () {
      final controller = _controller(FakeThreadsGateway());
      final finished = <AgentThread>[];
      controller.onThreadFinished = finished.add;

      controller.applyEvent(ThreadEventType.spawnRequested, _event('a'));
      expect(controller.thread('a')!.state, AgentThreadState.running);
      expect(controller.thread('a')!.spawnedAt, _now);

      controller.applyEvent(
        ThreadEventType.start,
        _event('a', extra: {'model': 'sonnet', 'child_session_id': 'child-a'}),
      );
      controller.applyEvent(
        ThreadEventType.tool,
        _event('a', extra: {'tool_name': 'terminal'}),
      );
      controller.applyEvent(
        ThreadEventType.tool,
        _event('a', extra: {'tool_name': 'read_file'}),
      );
      final running = controller.thread('a')!;
      expect(running.toolCount, 2);
      expect(running.lastTool, 'read_file');
      expect(running.model, 'sonnet');
      expect(running.childSessionId, 'child-a');

      controller.applyEvent(
        ThreadEventType.complete,
        _event(
          'a',
          extra: {
            'status': 'completed',
            'summary': 'All MIT.',
            'tool_count': 12,
            'duration_seconds': 184.2,
          },
        ),
      );
      final done = controller.thread('a')!;
      expect(done.state, AgentThreadState.done);
      expect(done.summary, 'All MIT.');
      expect(done.toolCount, 12);
      expect(done.elapsed(_now), const Duration(milliseconds: 184200));
      expect(finished.single.id, 'a');
    });

    test('completion status decides done, failed or stopped', () {
      final controller = _controller(FakeThreadsGateway());
      for (final (id, status, state) in [
        ('ok', 'completed', AgentThreadState.done),
        ('err', 'error', AgentThreadState.failed),
        ('late', 'timeout', AgentThreadState.failed),
        ('cut', 'interrupted', AgentThreadState.stopped),
      ]) {
        controller.applyEvent(ThreadEventType.start, _event(id));
        controller.applyEvent(
          ThreadEventType.complete,
          _event(id, extra: {'status': status}),
        );
        expect(controller.thread(id)!.state, state, reason: status);
      }
    });

    test('keep the read-only list an old gateway shows', () {
      final controller = _controller(
        FakeThreadsGateway(support: ThreadSupport.none),
      );

      controller.applyEvent(ThreadEventType.start, _event('a', goal: 'Audit'));
      controller.applyEvent(
        ThreadEventType.complete,
        _event('a', goal: 'Audit'),
      );

      expect(controller.legacyActivities.single.goal, 'Audit');
      expect(controller.legacyActivities.single.isComplete, isTrue);
    });

    test('a late progress event does not revive a finished thread', () {
      final controller = _controller(FakeThreadsGateway());
      controller.applyEvent(ThreadEventType.start, _event('a'));
      controller.applyEvent(
        ThreadEventType.complete,
        _event('a', extra: {'status': 'completed'}),
      );

      controller.applyEvent(ThreadEventType.thinking, _event('a'));

      expect(controller.thread('a')!.state, AgentThreadState.done);
    });

    test('a start after completion is the same thread running again', () {
      final controller = _controller(FakeThreadsGateway());
      controller.applyEvent(ThreadEventType.start, _event('a'));
      controller.applyEvent(
        ThreadEventType.complete,
        _event('a', extra: {'status': 'completed', 'summary': 'First.'}),
      );

      controller.applyEvent(ThreadEventType.spawnRequested, _event('a'));

      final again = controller.thread('a')!;
      expect(again.state, AgentThreadState.running);
      expect(again.summary, isNull);
      expect(again.toolCount, 0);
      expect(controller.threads, hasLength(1));
    });

    test('other event types are not thread events', () {
      final controller = _controller(FakeThreadsGateway());
      expect(controller.applyEvent('tool.start', {'name': 'x'}), isFalse);
      expect(controller.hasThreads, isFalse);
    });
  });

  group('re-seed', () {
    test('repairs a completion missed while disconnected', () async {
      final gateway = FakeThreadsGateway()
        ..roster = ThreadRosterSnapshot(
          threads: [rosterRow('a'), rosterRow('b')],
        );
      final controller = _controller(gateway);
      await controller.seed();
      expect(controller.activeThreads, hasLength(2));

      // The socket drops; "a" finishes; no subagent.complete ever arrives.
      gateway.roster = ThreadRosterSnapshot(
        threads: [rosterRow('b', tools: 4)],
      );
      await controller.seed();

      expect(controller.thread('a')!.state, AgentThreadState.done);
      expect(controller.thread('a')!.endedAt, _now);
      expect(controller.thread('b')!.state, AgentThreadState.running);
      expect(controller.thread('b')!.toolCount, 4);
    });

    test('a missed failure is read from the failed delegations', () async {
      final gateway = FakeThreadsGateway()
        ..roster = ThreadRosterSnapshot(
          threads: [rosterRow('a', delegationId: 'deleg_1')],
        );
      final controller = _controller(gateway);
      await controller.seed();

      gateway.roster = ThreadRosterSnapshot(
        failed: [
          ThreadFailedDelegation.parse({
            'delegation_id': 'deleg_1',
            'status': 'error',
            'goal': 'Thread',
            'error': 'model not found',
          })!,
        ],
      );
      await controller.seed();

      final thread = controller.thread('a')!;
      expect(thread.state, AgentThreadState.failed);
      expect(thread.summary, 'model not found');
      // The failure record is the same thread, not a second entry.
      expect(controller.threads, hasLength(1));
    });

    test(
      'a failed read keeps the rows and a checkpoint reads again (cpu.9)',
      () async {
        final start = _now.subtract(const Duration(minutes: 11));
        final gateway = FakeThreadsGateway(support: ThreadSupport.full)
          ..roster = ThreadRosterSnapshot(
            threads: [
              rosterRow('a', startedAt: start.millisecondsSinceEpoch / 1000),
            ],
          );
        final controller = _controller(gateway);
        // Reopened chat: progress arrives before any successful read, and
        // the first read fails (the deployed NameError, or a timeout).
        gateway.failures['list'] = JsonRpcError('subagent.list', 'NameError');
        controller.applyEvent(ThreadEventType.progress, _event('a'));
        await pumpEventQueue();
        expect(controller.rosterStale, isTrue);
        expect(controller.threads.single.id, 'a');
        expect(controller.thread('a')!.state, AgentThreadState.running);
        expect(controller.thread('a')!.elapsed(_now), isNull);

        controller.applyEvent(ThreadEventType.message, {
          'type': 'async_delegation_message',
          'message_id': 'dmsg_1',
          'kind': 'update',
          'text': 'Checkpoint',
          'subagent_id': 'a',
        });
        await pumpEventQueue();

        expect(controller.rosterStale, isFalse);
        expect(controller.threads, hasLength(1));
        expect(
          controller.thread('a')!.elapsed(_now),
          const Duration(minutes: 11),
        );
      },
    );

    testWidgets('a failed read is retried on a timer (cpu.9)', (tester) async {
      final gateway = FakeThreadsGateway()
        ..roster = ThreadRosterSnapshot(threads: [rosterRow('a')]);
      final controller = AgentThreadsController(
        gateway: gateway,
        clock: () => _now,
      );
      controller.applyEvent(ThreadEventType.start, _event('a'));
      gateway.failures['list'] = JsonRpcError('subagent.list', 'Timeout');
      await controller.seed();
      expect(gateway.callCount('list'), 1);
      expect(controller.thread('a')!.state, AgentThreadState.running);

      await tester.pump(AgentThreadsController.rosterRetryDelays.first);
      await tester.pump();

      expect(gateway.callCount('list'), 2);
      expect(controller.rosterStale, isFalse);
      controller.dispose();
    });

    test(
      'a roster answering after an event still anchors elapsed time',
      () async {
        final start = _now.subtract(const Duration(minutes: 11));
        final gateway = _DelayedRosterGateway();
        final controller = _controller(gateway);
        final seed = controller.seed();
        await gateway.requested.future;
        // Progress for a worker this device never saw start, while the
        // read is in flight: the event's row is newer than the snapshot.
        controller.applyEvent(
          ThreadEventType.tool,
          _event('a', extra: {'tool_name': 'terminal', 'tool_count': 9}),
        );
        gateway.response.complete(
          ThreadRosterSnapshot(
            threads: [
              rosterRow(
                'a',
                tools: 3,
                startedAt: start.millisecondsSinceEpoch / 1000,
              ),
            ],
          ),
        );
        await seed;

        final thread = controller.thread('a')!;
        expect(controller.threads, hasLength(1));
        expect(thread.toolCount, 9);
        expect(thread.elapsed(_now), const Duration(minutes: 11));
        // The "Started N threads" card belongs to the turn of the start.
        expect(controller.threadsInStartOrder.single.spawnedAt, start);
      },
    );

    test('a failed seed keeps what the events built', () async {
      final gateway = FakeThreadsGateway();
      final controller = _controller(gateway);
      controller.applyEvent(ThreadEventType.start, _event('a'));
      gateway.failures['list'] = JsonRpcError('subagent.list', 'Timeout');

      await controller.seed();

      expect(controller.thread('a')!.state, AgentThreadState.running);
    });

    test('closes a question the roster no longer lists', () async {
      final gateway = FakeThreadsGateway()
        ..roster = ThreadRosterSnapshot(threads: [rosterRow('a')]);
      final controller = _controller(gateway);
      await controller.seed();
      controller.applyEvent(ThreadEventType.question, {
        'subagent_id': 'a',
        'question_id': 'q1',
        'status': 'pending',
        'text': 'Drop them?',
      });
      expect(controller.thread('a')!.state, AgentThreadState.needsYou);
      expect(
        controller.questionRecord('a', 'q1').state,
        ThreadQuestionState.pending,
      );

      // Reconnect: the answered/expired event was missed.
      await controller.seed();

      expect(controller.thread('a')!.state, AgentThreadState.running);
      expect(
        controller.questionRecord('a', 'q1').state,
        ThreadQuestionState.closed,
      );
    });

    test('queued follow-ups are listed as queued', () async {
      final gateway = FakeThreadsGateway()
        ..roster = ThreadRosterSnapshot(
          queued: [
            ThreadQueuedRow.parse({'subagent_id': 'a', 'goal': 'Notes'})!,
          ],
        );
      final controller = _controller(gateway);

      await controller.seed();

      expect(controller.thread('a')!.state, AgentThreadState.queued);
      expect(controller.queuePosition('a'), 1);
    });
  });

  group('order', () {
    test(
      'needs-you first, then running, queued, and finished newest first',
      () async {
        var now = _now;
        final gateway = FakeThreadsGateway();
        final controller = AgentThreadsController(
          gateway: gateway,
          clock: () => now,
        );
        addTearDown(controller.dispose);
        for (final id in ['run1', 'done-old', 'wait', 'run2', 'done-new']) {
          controller.applyEvent(ThreadEventType.start, _event(id));
        }
        controller.applyEvent(
          ThreadEventType.complete,
          _event('done-old', extra: {'status': 'completed'}),
        );
        now = now.add(const Duration(minutes: 1));
        controller.applyEvent(
          ThreadEventType.complete,
          _event('done-new', extra: {'status': 'completed'}),
        );
        controller.applyEvent(ThreadEventType.question, {
          'subagent_id': 'wait',
          'question_id': 'q1',
          'status': 'pending',
          'text': '?',
        });
        gateway.continueResult = const ThreadContinueResult(
          status: ThreadContinueStatus.queued,
          position: 1,
        );
        controller.rememberFinished(id: 'queued', goal: 'Queued');
        await controller.continueThread('queued', 'again');

        expect(controller.threads.map((t) => t.id), [
          'wait',
          'run1',
          'run2',
          'queued',
          'done-new',
          'done-old',
        ]);
        expect(controller.activeThreads.map((t) => t.id), [
          'wait',
          'run1',
          'run2',
          'queued',
        ]);
        expect(controller.finishedThreads.map((t) => t.id), [
          'done-new',
          'done-old',
        ]);
      },
    );
  });

  group('actions', () {
    test('stop marks the thread once the gateway confirms', () async {
      final gateway = FakeThreadsGateway();
      final controller = _controller(gateway);
      controller.applyEvent(ThreadEventType.start, _event('a'));

      expect(await controller.stop('a'), isTrue);

      expect(gateway.calls, contains('interrupt a'));
      expect(controller.thread('a')!.state, AgentThreadState.stopped);

      // The interrupted run's own completion keeps it stopped.
      controller.applyEvent(
        ThreadEventType.complete,
        _event('a', extra: {'status': 'failed'}),
      );
      expect(controller.thread('a')!.state, AgentThreadState.stopped);
    });

    test('stop of an already finished thread re-reads the roster', () async {
      final gateway = FakeThreadsGateway()..interruptFound = false;
      final controller = _controller(gateway);
      controller.applyEvent(ThreadEventType.start, _event('a'));

      expect(await controller.stop('a'), isFalse);
      await pumpEventQueue();

      expect(gateway.calls, contains('list'));
      expect(controller.thread('a')!.state, AgentThreadState.done);
    });

    test('stop all interrupts every running thread of this chat', () async {
      final gateway = FakeThreadsGateway();
      final controller = _controller(gateway);
      for (final id in ['a', 'b', 'c']) {
        controller.applyEvent(ThreadEventType.start, _event(id));
      }
      controller.applyEvent(
        ThreadEventType.complete,
        _event('c', extra: {'status': 'completed'}),
      );

      expect(await controller.stopAll(), 2);

      expect(gateway.calls.where((c) => c.startsWith('interrupt')), [
        'interrupt a',
        'interrupt b',
      ]);
      expect(controller.activeThreads, isEmpty);
    });

    test('pause is sent to the gateway and reflected', () async {
      final gateway = FakeThreadsGateway();
      final controller = _controller(gateway);

      await controller.setPaused(true);

      expect(gateway.calls, ['pause true']);
      expect(controller.paused, isTrue);
    });

    test('a steer is acknowledged by the thread\'s next step', () async {
      final gateway = FakeThreadsGateway();
      final controller = _controller(gateway);
      controller.applyEvent(ThreadEventType.start, _event('a'));

      final record = await controller.steer('a', ' Skip dev-only deps ');

      expect(gateway.calls, ['steer a|Skip dev-only deps']);
      expect(record.status, ThreadSteerStatus.sent);

      controller.applyEvent(
        ThreadEventType.tool,
        _event('a', extra: {'tool_name': 'terminal'}),
      );
      expect(
        controller.steerRecord('a')!.status,
        ThreadSteerStatus.acknowledged,
      );
    });

    test('a steer that races with completion did not land', () async {
      final gateway = FakeThreadsGateway();
      final controller = _controller(gateway);
      controller.applyEvent(ThreadEventType.start, _event('a'));
      await controller.steer('a', 'Skip dev-only deps');

      controller.applyEvent(
        ThreadEventType.complete,
        _event('a', extra: {'status': 'completed'}),
      );

      final record = controller.steerRecord('a')!;
      expect(record.status, ThreadSteerStatus.didNotLand);
      expect(record.text, 'Skip dev-only deps');
    });

    test('a rejected steer did not land', () async {
      final gateway = FakeThreadsGateway()
        ..steerResult = const ThreadSteerResult(queued: false);
      final controller = _controller(gateway);
      controller.applyEvent(ThreadEventType.start, _event('a'));

      final record = await controller.steer('a', 'too late');

      expect(record.status, ThreadSteerStatus.didNotLand);
    });
  });

  group('questions', () {
    AgentThreadsController asked(FakeThreadsGateway gateway) {
      final controller = _controller(gateway);
      controller.applyEvent(ThreadEventType.start, _event('a', goal: 'Audit'));
      controller.applyEvent(ThreadEventType.question, {
        'subagent_id': 'a',
        'question_id': 'q1',
        'status': 'pending',
        'goal': 'Audit',
        'text': 'Drop the two AGPL packages?',
        'options': ['Drop', 'Flag for legal'],
      });
      return controller;
    }

    test('a pending question puts the thread in needs-you', () {
      final gateway = FakeThreadsGateway(support: ThreadSupport.full);
      final questions = <String>[];
      final controller = _controller(gateway)
        ..onThreadQuestion = (thread, question) => questions.add(question.text);
      controller.applyEvent(ThreadEventType.start, _event('a'));

      controller.applyEvent(ThreadEventType.question, {
        'subagent_id': 'a',
        'question_id': 'q1',
        'status': 'pending',
        'text': 'Drop them?',
      });

      expect(controller.thread('a')!.state, AgentThreadState.needsYou);
      expect(controller.threads.first.id, 'a');
      expect(questions, ['Drop them?']);
    });

    test('a reply goes to that thread and records the answer', () async {
      final gateway = FakeThreadsGateway(support: ThreadSupport.full);
      final controller = asked(gateway);

      await controller.reply(
        subagentId: 'a',
        questionId: 'q1',
        text: 'Flag them for legal',
      );

      expect(gateway.calls, ['reply a|q1|Flag them for legal']);
      final record = controller.questionRecord('a', 'q1');
      expect(record.state, ThreadQuestionState.answered);
      expect(record.answer, 'Flag them for legal');
      expect(record.answeredBy, ThreadAnsweredBy.user);
      expect(controller.thread('a')!.state, AgentThreadState.running);
    });

    test('a duplicate reply is rejected and the question closed', () async {
      final gateway = FakeThreadsGateway(support: ThreadSupport.full);
      final controller = asked(gateway);
      gateway.failures['reply'] = JsonRpcError(
        ThreadRpc.reply,
        'Question q1 is closed: it was already answered by the coordinator.',
        code: ThreadReplyWire.closedCode,
      );

      await expectLater(
        controller.reply(subagentId: 'a', questionId: 'q1', text: 'late'),
        throwsA(
          isA<ThreadQuestionClosedException>().having(
            (e) => e.message,
            'message',
            contains('already answered by the coordinator'),
          ),
        ),
      );

      expect(
        controller.questionRecord('a', 'q1').state,
        ThreadQuestionState.closed,
      );
      expect(controller.thread('a')!.state, AgentThreadState.running);
    });

    test('the coordinator\'s answer arrives as an event', () {
      final controller = asked(FakeThreadsGateway(support: ThreadSupport.full));
      controller.markCoordinatorDeciding(subagentId: 'a', questionId: 'q1');
      expect(
        controller.questionRecord('a', 'q1').state,
        ThreadQuestionState.deciding,
      );
      // Still waiting: the thread stays in needs-you until answered.
      expect(controller.thread('a')!.state, AgentThreadState.needsYou);

      controller.applyEvent(ThreadEventType.question, {
        'subagent_id': 'a',
        'question_id': 'q1',
        'status': 'answered',
        'answered_by': 'coordinator',
        'answer': 'Flag them.',
      });

      final record = controller.questionRecord('a', 'q1');
      expect(record.state, ThreadQuestionState.answered);
      expect(record.answeredBy, ThreadAnsweredBy.coordinator);
      expect(record.answer, 'Flag them.');
      expect(controller.thread('a')!.state, AgentThreadState.running);
    });

    test('an expired question leaves needs-you', () {
      final controller = asked(FakeThreadsGateway(support: ThreadSupport.full));

      controller.applyEvent(ThreadEventType.question, {
        'subagent_id': 'a',
        'question_id': 'q1',
        'status': 'expired',
      });

      expect(
        controller.questionRecord('a', 'q1').state,
        ThreadQuestionState.expired,
      );
      expect(controller.thread('a')!.state, AgentThreadState.running);
    });

    test('an unknown question is open only while the roster says so', () async {
      final gateway = FakeThreadsGateway(support: ThreadSupport.full)
        ..roster = ThreadRosterSnapshot(
          threads: [
            rosterRow('a', question: {'question_id': 'q7', 'text': '?'}),
          ],
        );
      final controller = _controller(gateway);
      await controller.seed();

      expect(
        controller.questionRecord('a', 'q7').state,
        ThreadQuestionState.pending,
      );
      expect(
        controller.questionRecord('a', 'q-old').state,
        ThreadQuestionState.closed,
      );
    });

    test('live messages are kept once per message id', () {
      final controller = _controller(
        FakeThreadsGateway(support: ThreadSupport.full),
      );
      final payload = {
        'type': 'async_delegation_message',
        'message_id': 'dmsg_1',
        'kind': 'update',
        'text': '2 of 5 jobs fail',
        'subagent_id': 'a',
        'goal': 'Check CI',
      };

      controller.applyEvent(ThreadEventType.message, payload);
      controller.applyEvent(ThreadEventType.message, payload);

      expect(controller.liveMessages.single.text, '2 of 5 jobs fail');
    });
  });

  group('continue', () {
    test('a dispatched follow-up runs the same thread again', () async {
      final gateway = FakeThreadsGateway(support: ThreadSupport.full)
        ..continueResult = const ThreadContinueResult(
          status: ThreadContinueStatus.dispatched,
          delegationId: 'deleg_2',
          childSessionId: 'child-2',
        );
      final controller = _controller(gateway);
      controller.applyEvent(ThreadEventType.start, _event('a'));
      controller.applyEvent(
        ThreadEventType.complete,
        _event('a', extra: {'status': 'completed'}),
      );

      final result = await controller.continueThread('a', ' Shorter ');

      expect(gateway.calls, contains('continue a|Shorter'));
      expect(result.status, ThreadContinueStatus.dispatched);
      final thread = controller.thread('a')!;
      expect(thread.state, AgentThreadState.running);
      expect(thread.childSessionId, 'child-2');
      expect(thread.delegationId, 'deleg_2');
    });

    test('with every slot in use the follow-up is queued', () async {
      final gateway = FakeThreadsGateway(support: ThreadSupport.full)
        ..continueResult = const ThreadContinueResult(
          status: ThreadContinueStatus.queued,
          position: 2,
        );
      final controller = _controller(gateway);
      controller.applyEvent(ThreadEventType.start, _event('a'));
      controller.applyEvent(
        ThreadEventType.complete,
        _event('a', extra: {'status': 'completed'}),
      );

      await controller.continueThread('a', 'Shorter');

      expect(controller.thread('a')!.state, AgentThreadState.queued);
      expect(controller.queuePosition('a'), 2);

      // It starts by itself when a slot frees.
      controller.applyEvent(ThreadEventType.start, _event('a'));
      expect(controller.thread('a')!.state, AgentThreadState.running);
      expect(controller.queuePosition('a'), isNull);
    });

    test('a refused follow-up leaves the thread as it was', () async {
      final gateway = FakeThreadsGateway(support: ThreadSupport.full)
        ..continueResult = const ThreadContinueResult(
          status: ThreadContinueStatus.rejected,
          error: 'Delegation spawning is paused.',
        );
      final controller = _controller(gateway);
      controller.applyEvent(ThreadEventType.start, _event('a'));
      controller.applyEvent(
        ThreadEventType.complete,
        _event('a', extra: {'status': 'completed'}),
      );

      final result = await controller.continueThread('a', 'Shorter');

      expect(result.error, 'Delegation spawning is paused.');
      expect(controller.thread('a')!.state, AgentThreadState.done);
    });
  });

  group('finished workers (hmy-7djd)', () {
    ThreadFinishedRow finishedRow(
      String id, {
      String status = 'completed',
      String? childSessionId = 'child-a',
      DateTime? startedAt,
      DateTime? completedAt,
      double? duration = 600,
      String? delegationId = 'd1',
    }) => ThreadFinishedRow.parse({
      'subagent_id': id,
      'delegation_id': delegationId,
      'task_index': 0,
      'goal': 'Audit',
      'status': status,
      'tool_count': 4,
      'duration_seconds': duration,
      'started_at': startedAt == null
          ? null
          : startedAt.millisecondsSinceEpoch / 1000,
      'completed_at': completedAt == null
          ? null
          : completedAt.millisecondsSinceEpoch / 1000,
      'child_session_id': childSessionId,
    })!;

    test(
      'a fresh list shows one finished row that opens its transcript',
      () async {
        final start = _now.subtract(const Duration(minutes: 20));
        final end = _now.subtract(const Duration(minutes: 10));
        final gateway = FakeThreadsGateway()
          ..roster = ThreadRosterSnapshot(
            finished: [
              finishedRow('a', startedAt: start, completedAt: end),
              // An older run of the same worker: still one row.
              finishedRow('a', childSessionId: 'child-old'),
            ],
          );
        final controller = _controller(gateway);

        await controller.seed();

        final thread = controller.threads.single;
        expect(thread.id, 'a');
        expect(thread.state, AgentThreadState.done);
        expect(thread.childSessionId, 'child-a');
        expect(thread.goal, 'Audit');
        expect(thread.toolCount, 4);
        expect(thread.elapsed(_now), const Duration(minutes: 10));
        expect(thread.spawnedAt, start);
        expect(thread.endedAt, end);
      },
    );

    test('a worker that ended while the chat was closed finishes from the '
        'record, and its failure row is not a second entry', () async {
      final gateway = FakeThreadsGateway();
      final controller = _controller(gateway);
      controller.applyEvent(ThreadEventType.start, _event('a'));
      gateway.roster = ThreadRosterSnapshot(
        finished: [finishedRow('a', status: 'timeout', duration: 90)],
        failed: [
          ThreadFailedDelegation.parse({
            'delegation_id': 'd1',
            'task_index': 0,
            'status': 'timeout',
            'error': 'slow',
            'subagent_id': 'a',
          })!,
        ],
      );

      await controller.seed();

      expect(controller.threads, hasLength(1));
      final thread = controller.thread('a')!;
      expect(thread.state, AgentThreadState.failed);
      expect(thread.durationSeconds, 90);
      expect(thread.childSessionId, 'child-a');
    });

    test(
      'an event-finished worker keeps its state and gains the locator',
      () async {
        final gateway = FakeThreadsGateway();
        final controller = _controller(gateway);
        controller.applyEvent(ThreadEventType.start, _event('a'));
        controller.applyEvent(
          ThreadEventType.complete,
          _event('a', extra: {'status': 'interrupted', 'duration_seconds': 5}),
        );
        gateway.roster = ThreadRosterSnapshot(
          finished: [finishedRow('a', status: 'completed')],
        );

        await controller.seed();

        final thread = controller.thread('a')!;
        expect(thread.state, AgentThreadState.stopped);
        expect(thread.durationSeconds, 5);
        expect(thread.childSessionId, 'child-a');
      },
    );

    test('a worker running again is live, not finished', () async {
      final gateway = FakeThreadsGateway()
        ..roster = ThreadRosterSnapshot(
          threads: [rosterRow('a')],
          finished: [finishedRow('a')],
        );
      final controller = _controller(gateway);

      await controller.seed();

      expect(controller.threads.single.state, AgentThreadState.running);
    });

    test('a report fills in the transcript of a row that has none', () {
      final controller = _controller(FakeThreadsGateway());
      controller.applyEvent(ThreadEventType.start, _event('a'));
      controller.applyEvent(
        ThreadEventType.complete,
        _event('a', extra: {'status': 'completed'}),
      );

      controller.rememberFinished(
        id: 'a',
        status: 'failed',
        childSessionId: 'child-a',
      );

      expect(controller.thread('a')!.childSessionId, 'child-a');
      expect(controller.thread('a')!.state, AgentThreadState.done);
    });
  });
}
