import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/agent_thread.dart';
import 'package:hermes_android/core/services/thread_wire.dart';
import 'package:hermes_android/core/utils/chat_display_items.dart';
import 'package:hermes_android/core/utils/thread_display_items.dart';
import 'package:hermes_android/core/utils/thread_transcript.dart';
import 'package:hermes_android/core/utils/thread_worker_identity.dart';
import 'package:hermes_android/core/utils/tool_activity_summary.dart';

String _tail({int reads = 12, String? update, bool failed = false}) {
  final buffer = StringBuffer('14:45:11 user     | kickoff: cpu.7\n');
  for (var i = 0; i < reads; i++) {
    final s = (12 + i).toString().padLeft(2, '0');
    buffer
      ..write('14:45:$s tool     | -> antigravity.read(File tools/f$i.py)\n')
      ..write('14:45:$s result   | antigravity.read ok 0.1s: ok\n');
  }
  if (update != null) {
    buffer
      ..write('14:46:00 tool     | -> message_parent($update)\n')
      ..write('14:46:00 result   | message_parent ok 0.0s: {}\n');
  }
  if (failed) {
    buffer
      ..write('14:46:01 tool     | -> antigravity.execute(make)\n')
      ..write('14:46:02 result   | antigravity.execute ERROR 0.4s: boom\n');
  }
  buffer.write('14:46:03 tool     | -> antigravity.execute(git status)\n');
  return buffer.toString();
}

List<dynamic> _live(String tail) {
  final transcript = ThreadTranscript.fromTail(ThreadTailLine.parseAll(tail));
  return compactThreadDisplayItems(
    transcript.displayItems(running: true),
    argsByToolCallId: toolCallArgsById(transcript.messages),
  );
}

List<dynamic> _shown(List<dynamic> items) => [
  for (final item in items)
    if (!(item is Map && item[ThreadTranscript.taskMarker] == true)) item,
];

void main() {
  group('compactThreadDisplayItems', () {
    test('a live run of finished calls is one item; the running call stays '
        'its own row', () {
      final items = _shown(_live(_tail()));
      expect(items, hasLength(2));
      final run = items.first as ThreadToolRunItem;
      expect(run.steps, hasLength(12));
      expect(run.steps.last.activity!.summary, contains('f11.py'));
      expect(run.group.steps, run.steps);
      final current = items.last as ChatActivityStep;
      expect(current.isRunning, isTrue);
    });

    test('the run id stays the same as the run grows', () {
      final before = _shown(_live(_tail(reads: 3))).first as ThreadToolRunItem;
      final after = _shown(_live(_tail(reads: 9))).first as ThreadToolRunItem;
      expect(after.id, before.id);
    });

    test('a single finished call stays an ordinary row', () {
      final items = _shown(_live(_tail(reads: 1)));
      expect(items.whereType<ThreadToolRunItem>(), isEmpty);
      expect(items.whereType<ChatActivityStep>(), hasLength(2));
    });

    test('a failed call stays visible and ends the run', () {
      final items = _shown(_live(_tail(reads: 4, failed: true)));
      expect(items[0], isA<ThreadToolRunItem>());
      expect((items[1] as ChatActivityStep).isFailed, isTrue);
      expect((items[2] as ChatActivityStep).isRunning, isTrue);
    });

    test('a live update reads the worker text from the call preview', () {
      final items = _shown(
        _live(
          _tail(
            reads: 3,
            update: jsonEncode({'kind': 'update', 'text': 'Base is clean.'}),
          ),
        ),
      );
      final point = items.whereType<ThreadCheckpointItem>().single;
      expect(point.text, 'Base is clean.');
      expect(point.question, isFalse);
      expect(point.truncated, isFalse);
      expect(items.indexOf(point), 1);
    });

    test('an update the tail cut short keeps what it holds, marked cut', () {
      final transcript = ThreadTranscript.fromTail(
        ThreadTailLine.parseAll(
          '14:45:11 user     | kickoff: x\n'
          '14:46:00 tool     | -> message_parent({"kind": "question", '
          r'"text": "Use \"main\" or the\nrelease branch? It'
          ')\n',
        ),
      );
      final items = compactThreadDisplayItems(
        transcript.displayItems(running: true),
      );
      final point = items.whereType<ThreadCheckpointItem>().single;
      expect(point.question, isTrue);
      expect(point.text, 'Use "main" or the\nrelease branch? It');
      expect(point.truncated, isTrue);
    });

    test('a call whose text cannot be read stays a tool row', () {
      final items = _shown(_live(_tail(reads: 0, update: 'Run update')));
      expect(items.whereType<ThreadCheckpointItem>(), isEmpty);
    });

    test('stored history: updates come from the assistant call arguments, '
        'same-tool groups join the run, prose stays', () {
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
      final rows = <Map<String, dynamic>>[
        {'id': 1, 'role': 'user', 'content': 'task'},
        {
          'id': 2,
          'role': 'assistant',
          'content': '',
          'tool_calls': [
            call('a', 'read_file', {'path': 'a'}),
            call('b', 'read_file', {'path': 'b'}),
            call('c', 'terminal', {'command': 'ls'}),
            call('m', 'message_parent', {'kind': 'update', 'text': 'Halfway.'}),
          ],
        },
        result(3, 'a', 'read_file'),
        result(4, 'b', 'read_file'),
        result(5, 'c', 'terminal'),
        result(6, 'm', 'message_parent'),
        {'id': 7, 'role': 'assistant', 'content': 'Done: all good.'},
      ];
      final transcript = ThreadTranscript.fromHistory(rows);
      final items = _shown(
        compactThreadDisplayItems(
          transcript.displayItems(running: false),
          argsByToolCallId: toolCallArgsById(transcript.messages),
        ),
      );
      // Fold line (unfolded by default), the run, the update, the reply.
      expect(items[0], isA<ChatTurnFold>());
      final run = items[1] as ThreadToolRunItem;
      expect(run.steps.map((s) => s.activity!.name), [
        'read_file',
        'read_file',
        'terminal',
      ]);
      expect((items[2] as ThreadCheckpointItem).text, 'Halfway.');
      expect((items[3] as Map)['_display_content'], 'Done: all good.');
    });
  });

  group('threadWorkerIdentity', () {
    AgentThread thread(Map<String, dynamic>? runtime, {String? model}) =>
        AgentThread(
          id: 'a',
          goal: 'Gemini Carbon high',
          state: AgentThreadState.running,
          model: model,
          runtime: parseThreadRuntime(runtime),
        );

    test('no runtime: no identity (older gateway)', () {
      expect(threadWorkerIdentity(thread(null, model: 'x')), isNull);
      expect(parseThreadRuntime({'model': {}}), isNull);
    });

    test('external: confirmed model and acknowledged effort; a requested '
        'value that differs is kept apart', () {
      final identity = threadWorkerIdentity(
        thread({
          'kind': 'external',
          'agent': 'antigravity',
          'agent_version': '1.5.21',
          'model': {
            'requested': 'neon',
            'value': 'gemini-4-neon',
            'source': 'explicit',
            'confirmed': true,
          },
          'effort': {
            'requested': 'high',
            'value': 'medium',
            'source': 'explicit',
            'state': 'acknowledged',
          },
        }, model: 'claude-opus-5-5'),
      )!;
      expect(identity.agentName, 'Antigravity');
      expect(identity.agentVersion, '1.5.21');
      expect(identity.model, 'gemini-4-neon');
      expect(identity.modelProvenance, ThreadModelProvenance.confirmed);
      expect(identity.requestedModel, 'neon');
      expect(identity.effort, 'medium');
      expect(identity.effortProvenance, ThreadEffortProvenance.acknowledged);
      expect(identity.requestedEffort, 'high');
    });

    test('external: the worker default; the event-stamped model is never '
        'used for an external worker', () {
      final identity = threadWorkerIdentity(
        thread({
          'kind': 'external',
          'agent': 'antigravity',
          'model': {
            'value': 'gemini-4-carbon',
            'source': 'antigravity_default',
            'confirmed': false,
          },
          'effort': {'source': 'antigravity_default', 'state': 'unavailable'},
        }, model: 'claude-opus-5-5'),
      )!;
      expect(identity.model, 'gemini-4-carbon');
      expect(identity.modelProvenance, ThreadModelProvenance.workerDefault);
      expect(identity.effort, isNull);
      expect(identity.effortProvenance, ThreadEffortProvenance.unavailable);

      final starting = threadWorkerIdentity(
        thread({
          'kind': 'external',
          'agent': 'antigravity',
        }, model: 'claude-opus-5-5'),
      )!;
      expect(starting.model, isNull);
      expect(starting.agentName, 'Antigravity');
    });

    test('native: the configured model and default effort, no agent name', () {
      final identity = threadWorkerIdentity(
        thread({
          'kind': 'hermes',
          'model': {
            'requested': null,
            'value': 'claude-sonnet-5-5',
            'source': 'route',
            'confirmed': false,
          },
          'effort': {
            'requested': null,
            'value': 'high',
            'source': 'route_default',
            'state': 'default',
          },
        }),
      )!;
      expect(identity.agentName, isNull);
      expect(identity.model, 'claude-sonnet-5-5');
      expect(identity.modelProvenance, ThreadModelProvenance.configured);
      expect(identity.effort, 'high');
      expect(identity.effortProvenance, ThreadEffortProvenance.configured);
    });

    test('roster rows carry runtime and worker_state; the controller keeps '
        'them on the thread', () {
      final row = ThreadRosterRow.parse({
        'subagent_id': 'a',
        'status': 'running',
        'worker_state': 'IDLE',
        'runtime': {'kind': 'external', 'agent': 'antigravity'},
      })!;
      expect(row.workerState, 'idle');
      expect(row.runtime!.isExternal, isTrue);
      final event = ThreadProgressEvent.parse(ThreadEventType.start, {
        'subagent_id': 'a',
        'runtime': {'kind': 'hermes'},
      })!;
      expect(event.runtime!.kind, 'hermes');
    });
  });
}
