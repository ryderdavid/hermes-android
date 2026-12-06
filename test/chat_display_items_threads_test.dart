import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/agent_thread.dart';
import 'package:hermes_android/core/models/gateway_activity.dart';
import 'package:hermes_android/core/services/thread_wire.dart';
import 'package:hermes_android/core/utils/chat_display_items.dart';

final _t0 = DateTime.utc(2026, 11, 11, 14, 0);

double _secs(DateTime time) => time.millisecondsSinceEpoch / 1000;

AgentThread _thread(
  String id, {
  required DateTime? spawnedAt,
  AgentThreadState state = AgentThreadState.running,
}) => AgentThread(id: id, goal: 'Goal $id', state: state, spawnedAt: spawnedAt);

/// Three turns, one minute apart.
List<Map<String, dynamic>> _threeTurns() => [
  {
    'id': 1,
    'role': 'user',
    'content': 'Plan the release',
    'timestamp': _secs(_t0),
  },
  {'id': 2, 'role': 'assistant', 'content': 'On it.'},
  {
    'id': 3,
    'role': 'user',
    'content': 'Friday',
    'timestamp': _secs(_t0.add(const Duration(minutes: 1))),
  },
  {'id': 4, 'role': 'assistant', 'content': 'Friday it is.'},
  {
    'id': 5,
    'role': 'user',
    'content': 'Thanks',
    'timestamp': _secs(_t0.add(const Duration(minutes: 2))),
  },
  {'id': 6, 'role': 'assistant', 'content': 'Any time.'},
];

List<String> _shape(List<dynamic> items) => [
  for (final item in items)
    switch (item) {
      final ChatThreadsStartedItem started =>
        'started:${started.threads.map((t) => t.id).join(',')}',
      final ChatThreadReportItem report =>
        'report:${report.report.entries.map((e) => e.goal).join(',')}',
      final ChatThreadMessageItem message =>
        '${message.message.kind.name}:${message.message.text}'
            '${message.stored ? '' : ' (live)'}',
      final Map<String, dynamic> bubble =>
        '${bubble['role']}:${bubble['_display_content']}',
      _ => item.runtimeType.toString(),
    },
];

void main() {
  group('Started N threads card', () {
    test('one card lists every thread a single turn started', () {
      final at = _t0.add(const Duration(seconds: 20));
      final items = buildChatDisplayItems(
        messages: _threeTurns(),
        threads: [
          _thread('a', spawnedAt: at),
          _thread('b', spawnedAt: at.add(const Duration(seconds: 1))),
          _thread('c', spawnedAt: at.add(const Duration(seconds: 2))),
        ],
      );

      expect(_shape(items), [
        'user:Plan the release',
        'assistant:On it.',
        'started:a,b,c',
        'user:Friday',
        'assistant:Friday it is.',
        'user:Thanks',
        'assistant:Any time.',
      ]);
    });

    test('Threads from different turns: each turn shows its own marker', () {
      final items = buildChatDisplayItems(
        messages: _threeTurns(),
        threads: [
          _thread('a', spawnedAt: _t0.add(const Duration(seconds: 5))),
          _thread('b', spawnedAt: _t0.add(const Duration(seconds: 70))),
        ],
      );

      expect(_shape(items), [
        'user:Plan the release',
        'assistant:On it.',
        'started:a',
        'user:Friday',
        'assistant:Friday it is.',
        'started:b',
        'user:Thanks',
        'assistant:Any time.',
      ]);
    });

    test('the card carries the thread objects, so rows show their state', () {
      final items = buildChatDisplayItems(
        messages: _threeTurns(),
        threads: [
          _thread(
            'a',
            spawnedAt: _t0.add(const Duration(seconds: 5)),
            state: AgentThreadState.needsYou,
          ),
        ],
      );

      final card = items.whereType<ChatThreadsStartedItem>().single;
      expect(card.threads.single.state, AgentThreadState.needsYou);
      expect(card.id, 'threads-started:a');
    });

    test('a running turn still shows its card, after the steps so far', () {
      final items = buildChatDisplayItems(
        messages: [
          {'role': 'user', 'content': 'Go', '_turn_started_at': _t0},
          {'role': 'assistant', 'content': 'Splitting this up'},
        ],
        threads: [_thread('a', spawnedAt: _t0.add(const Duration(seconds: 3)))],
        turnActive: true,
      );

      expect(_shape(items), [
        'user:Go',
        'assistant:Splitting this up',
        'started:a',
      ]);
    });

    test('Starting turn not loaded: no marker under the newest message', () {
      final items = buildChatDisplayItems(
        messages: _threeTurns(),
        olderHistoryPending: true,
        threads: [
          // Started before the loaded history begins.
          _thread('early', spawnedAt: _t0.subtract(const Duration(hours: 1))),
        ],
      );

      expect(items.whereType<ChatThreadsStartedItem>(), isEmpty);
    });

    test(
      'a thread older than a fully loaded chat goes with its first turn',
      () {
        final items = buildChatDisplayItems(
          messages: _threeTurns(),
          threads: [
            _thread('early', spawnedAt: _t0.subtract(const Duration(hours: 1))),
          ],
        );

        expect(_shape(items).indexOf('started:early'), 2);
      },
    );

    test('Several threads from one call: the marker sits right after the '
        'call that started them, mid-turn', () {
      final messages = <Map<String, dynamic>>[
        {
          'id': 1,
          'role': 'user',
          'content': 'Ship it',
          'timestamp': _secs(_t0),
        },
        {
          'id': 2,
          'role': 'assistant',
          'content': '',
          'tool_calls': [
            {
              'id': 'call-read',
              'function': {'name': 'read_file', 'arguments': '{}'},
            },
          ],
        },
        {'id': 3, 'role': 'tool', 'tool_call_id': 'call-read', 'content': 'ok'},
        {
          'id': 4,
          'role': 'assistant',
          'content': '',
          'tool_calls': [
            {
              'id': 'call-deleg',
              'function': {'name': 'delegate_task', 'arguments': '{}'},
            },
          ],
        },
        {
          'id': 5,
          'role': 'tool',
          'tool_call_id': 'call-deleg',
          'content':
              '{"status": "dispatched", "delegation_id": "deleg_9", "count": 2}',
        },
        {
          'id': 6,
          'role': 'assistant',
          'content': '',
          'tool_calls': [
            {
              'id': 'call-after',
              'function': {'name': 'terminal', 'arguments': '{}'},
            },
          ],
        },
        {
          'id': 7,
          'role': 'tool',
          'tool_call_id': 'call-after',
          'content': 'ok',
        },
        {'id': 8, 'role': 'assistant', 'content': 'Both are running.'},
      ];
      GatewayToolActivity call(String id, String name) => GatewayToolActivity(
        name: name,
        toolId: id,
        phase: GatewayToolActivityPhase.completed,
      );
      AgentThread worker(String id) => AgentThread(
        id: id,
        goal: 'Goal $id',
        state: AgentThreadState.running,
        delegationId: 'deleg_9',
        // A clock the turn rule would place elsewhere: the call wins.
        spawnedAt: _t0.add(const Duration(hours: 3)),
      );
      final items = buildChatDisplayItems(
        messages: messages,
        toolActivities: [
          call('call-read', 'read_file'),
          call('call-deleg', 'delegate_task'),
          call('call-after', 'terminal'),
        ],
        threads: [worker('a'), worker('b')],
        foldChoice: (_) => true,
      );

      final shape = _shape(items);
      final marker = shape.indexOf('started:a,b');
      expect(marker, greaterThan(0));
      final before = items[marker - 1];
      expect(
        before is ChatActivityStep
            ? before.activity!.toolId
            : (before as ChatActivityGroupItem).steps.last.activity!.toolId,
        'call-deleg',
      );
      expect(shape.last, 'assistant:Both are running.');
    });

    test('a folded turn shows its marker under the fold line', () {
      final items = buildChatDisplayItems(
        messages: [
          {'id': 1, 'role': 'user', 'content': 'Go', 'timestamp': _secs(_t0)},
          {
            'id': 2,
            'role': 'assistant',
            'content': '',
            'tool_calls': [
              {
                'id': 'call-deleg',
                'function': {'name': 'delegate_task', 'arguments': '{}'},
              },
            ],
          },
          {
            'id': 3,
            'role': 'tool',
            'tool_call_id': 'call-deleg',
            'content': '{"delegation_id": "deleg_1"}',
          },
          {'id': 4, 'role': 'assistant', 'content': 'Started.'},
        ],
        toolActivities: [
          GatewayToolActivity(
            name: 'delegate_task',
            toolId: 'call-deleg',
            phase: GatewayToolActivityPhase.completed,
          ),
        ],
        threads: [
          AgentThread(
            id: 'a',
            goal: 'Goal a',
            state: AgentThreadState.done,
            delegationId: 'deleg_1',
          ),
        ],
      );

      final shape = _shape(items);
      expect(shape, [
        'user:Go',
        'ChatTurnFold',
        'started:a',
        'assistant:Started.',
      ]);
    });

    test('no threads, no card', () {
      final items = buildChatDisplayItems(messages: _threeTurns());
      expect(items.whereType<ChatThreadsStartedItem>(), isEmpty);
    });
  });

  group('thread report card', () {
    const report = '''
[ASYNC DELEGATION COMPLETE — deleg_1]
A background subagent you dispatched earlier has finished.

Original goal: Draft release notes
Status: completed   Duration: 240.0s
--- RESULT ---
Drafted the notes.''';

    test('replaces the raw task-source text; the reply stays a message', () {
      final items = buildChatDisplayItems(
        messages: [
          {'id': 1, 'role': 'user', 'content': 'Friday'},
          {'id': 2, 'role': 'assistant', 'content': 'Friday it is.'},
          {
            'id': 3,
            'role': 'user',
            'content': report,
            'display_kind': 'async_delegation_complete',
          },
          {'id': 4, 'role': 'assistant', 'content': 'The notes are drafted.'},
        ],
      );

      expect(_shape(items), [
        'user:Friday',
        'assistant:Friday it is.',
        'report:Draft release notes',
        'assistant:The notes are drafted.',
      ]);
      final card = items.whereType<ChatThreadReportItem>().single;
      expect(card.id, 'thread-report:message:3');
      expect(card.report.entries.single.summary, 'Drafted the notes.');
      // The coordinator's reply to a report has no user prompt to retry.
      final reply = items.last as Map<String, dynamic>;
      expect(reply.containsKey('_retry_prompt'), isFalse);
    });

    test('a person quoting a report keeps their bubble', () {
      final items = buildChatDisplayItems(
        messages: [
          {'id': 1, 'role': 'user', 'content': 'What is this?\n$report'},
        ],
      );

      expect(items.whereType<ChatThreadReportItem>(), isEmpty);
      expect((items.single as Map<String, dynamic>)['role'], 'user');
    });
  });

  group('thread message cards', () {
    const update = '''
[THREAD UPDATE — sa-1]
A background thread you started sent an interim update.
Thread task: Check CI matrix
--- UPDATE ---
2 of 5 jobs fail.''';

    test('an update turn becomes a card', () {
      final items = buildChatDisplayItems(
        messages: [
          {
            'id': 7,
            'role': 'user',
            'content': update,
            'display_kind': 'async_delegation_message',
          },
          {'id': 8, 'role': 'assistant', 'content': 'CI has two failures.'},
        ],
      );

      expect(_shape(items), [
        'update:2 of 5 jobs fail.',
        'assistant:CI has two failures.',
      ]);
    });

    test('the server annotation wins over the scaffold text', () {
      final items = buildChatDisplayItems(
        messages: [
          {
            'id': 7,
            'role': 'user',
            'content': update,
            'display_kind': 'async_delegation_message',
            'display_metadata': {
              'type': 'async_delegation_message',
              'message_id': 'dmsg_1',
              'kind': 'update',
              'text': 'From the annotation.',
              'subagent_id': 'sa-1',
              'goal': 'Check CI matrix',
            },
          },
        ],
      );

      final card = items.whereType<ChatThreadMessageItem>().single;
      expect(card.message.text, 'From the annotation.');
      expect(card.message.messageId, 'dmsg_1');
    });

    test('a live message shows until the history has it, then once', () {
      final live = ThreadMessageAnnotation.parse({
        'type': 'async_delegation_message',
        'message_id': 'dmsg_1',
        'kind': 'update',
        'text': '2 of 5 jobs fail.',
        'subagent_id': 'sa-1',
        'goal': 'Check CI matrix',
      })!;

      final before = buildChatDisplayItems(
        messages: [
          {'id': 1, 'role': 'user', 'content': 'Friday'},
          {'id': 2, 'role': 'assistant', 'content': 'Friday it is.'},
        ],
        liveThreadMessages: [live],
      );
      expect(_shape(before).last, 'update:2 of 5 jobs fail. (live)');

      final after = buildChatDisplayItems(
        messages: [
          {'id': 1, 'role': 'user', 'content': 'Friday'},
          {'id': 2, 'role': 'assistant', 'content': 'Friday it is.'},
          {'id': 7, 'role': 'user', 'content': update},
        ],
        liveThreadMessages: [live],
      );
      expect(_shape(after), [
        'user:Friday',
        'assistant:Friday it is.',
        'update:2 of 5 jobs fail.',
      ]);
    });

    test('a live question is matched to its stored turn by question id', () {
      final live = ThreadMessageAnnotation.parse({
        'type': 'async_delegation_message',
        'message_id': 'dmsg_2',
        'kind': 'question',
        'text': 'Drop them?',
        'subagent_id': 'sa-1',
        'question_id': 'q_1',
      })!;
      final items = buildChatDisplayItems(
        messages: [
          {
            'id': 9,
            'role': 'user',
            'content':
                '[THREAD QUESTION — sa-1, question q_1]\n'
                'Thread task: Audit\n--- QUESTION ---\nDrop them, or flag?',
          },
        ],
        liveThreadMessages: [live],
      );

      expect(items.whereType<ChatThreadMessageItem>(), hasLength(1));
    });
  });
}
