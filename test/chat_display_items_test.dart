import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/gateway_activity.dart';
import 'package:hermes_android/core/models/gateway_insight.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';
import 'package:hermes_android/core/utils/chat_display_items.dart';
import 'package:hermes_android/core/utils/message_content.dart';

GatewayToolActivity _tool(String name) =>
    GatewayToolActivity(name: name, phase: GatewayToolActivityPhase.completed);

GatewaySubagentActivity _subagent(String id) => GatewaySubagentActivity(
  id: id,
  goal: 'goal $id',
  phase: GatewaySubagentPhase.completed,
);

const _notice = GatewayNotice(
  kind: GatewayNoticeKind.background,
  text: 'task done',
);

void main() {
  group('buildChatDisplayItems', () {
    test('keeps user and assistant prose in order with display content', () {
      final items = buildChatDisplayItems(
        messages: [
          {'role': 'user', 'content': 'question'},
          {'role': 'assistant', 'content': 'answer'},
        ],
      );

      expect(items, hasLength(2));
      final user = items[0] as Map<String, dynamic>;
      final assistant = items[1] as Map<String, dynamic>;
      expect(user['role'], 'user');
      expect(user['_display_content'], 'question');
      expect(assistant['role'], 'assistant');
      expect(assistant['_display_content'], 'answer');
    });

    test('normalizes persisted agent replies to assistant bubbles', () {
      final items = buildChatDisplayItems(
        messages: [
          {'role': 'user', 'content': 'question'},
          {'role': 'agent', 'content': 'answer'},
        ],
      );

      final reply = items.last as Map<String, dynamic>;
      expect(reply['role'], 'assistant');
      expect(reply['_display_content'], 'answer');
      expect(reply['_retry_prompt'], 'question');
    });

    test('tags each assistant reply with the last user prompt for retry', () {
      final items = buildChatDisplayItems(
        messages: [
          {'role': 'user', 'content': 'first'},
          {'role': 'assistant', 'content': 'reply one'},
          {'role': 'user', 'content': 'second'},
          {'role': 'assistant', 'content': 'reply two'},
        ],
      );

      expect((items[1] as Map<String, dynamic>)['_retry_prompt'], 'first');
      expect((items[3] as Map<String, dynamic>)['_retry_prompt'], 'second');
      expect(
        (items[0] as Map<String, dynamic>).containsKey('_retry_prompt'),
        isFalse,
      );
    });

    test('never attaches a retry prompt before the first user message', () {
      final items = buildChatDisplayItems(
        messages: [
          {'role': 'assistant', 'content': 'unsolicited'},
        ],
      );

      expect(
        (items.single as Map<String, dynamic>).containsKey('_retry_prompt'),
        isFalse,
      );
    });

    test('drops messages that are neither user nor assistant', () {
      final items = buildChatDisplayItems(
        messages: [
          {'role': 'system', 'content': 'you are Hermes'},
          {'role': 'assistant', 'content': 'answer'},
        ],
      );

      expect(items, hasLength(1));
      expect((items.single as Map<String, dynamic>)['role'], 'assistant');
    });

    test('drops messages with no text and no reasoning', () {
      final items = buildChatDisplayItems(
        messages: [
          {'role': 'assistant', 'content': ''},
          {'role': 'assistant', 'content': 'answer'},
        ],
      );

      expect(items, hasLength(1));
      expect(
        (items.single as Map<String, dynamic>)['_display_content'],
        'answer',
      );
    });

    test('folds a finished turn\'s stored tool call above its answer', () {
      final items = buildChatDisplayItems(
        messages: [
          {'role': 'user', 'content': 'run it'},
          {'role': 'tool', 'content': 'raw output'},
          {'role': 'assistant', 'content': 'done'},
        ],
        toolActivities: [_tool('terminal')],
      );

      expect(items, hasLength(3));
      expect(items[0], isA<Map<String, dynamic>>());
      final fold = items[1] as ChatTurnFold;
      expect(fold.unfolded, isFalse);
      expect(fold.stepCount, 1);
      expect((items[2] as Map<String, dynamic>)['_display_content'], 'done');
    });

    test('keeps consecutive tool results as rows in a turn with no answer', () {
      final items = buildChatDisplayItems(
        messages: [
          {'role': 'tool', 'content': 'first'},
          {'role': 'tool', 'content': 'second'},
        ],
        toolActivities: [_tool('read_file'), _tool('write_file')],
      );

      expect(items.map((item) => (item as ChatActivityStep).activity!.name), [
        'read_file',
        'write_file',
      ]);
    });

    test('a stored step keeps its row and its own time', () {
      final first = GatewayToolActivity.fromStoredResult(
        name: 'read_file',
        timestamp: 1792544523,
      );
      final second = GatewayToolActivity.fromStoredResult(
        name: 'terminal',
        timestamp: null,
      );
      final rows = [
        {'id': 41, 'role': 'tool', 'content': 'first', 'timestamp': 1792544523},
        {'id': 42, 'role': 'tool', 'content': 'second'},
      ];
      final items = buildChatDisplayItems(
        messages: rows,
        toolActivities: [first, second],
      ).cast<ChatActivityStep>();

      expect(items, hasLength(2));
      expect(items[0].activity, same(first));
      expect(items[0].storedRow, same(rows[0]));
      expect(items[0].activity!.startedAt, isNull);
      expect(items[1].activity!.lastActivityAt, isNull);
      expect(items[1].storedRow, same(rows[1]));
    });

    test(
      'suppresses a tool result bubble even without a matching activity',
      () {
        final items = buildChatDisplayItems(
          messages: [
            {'role': 'tool', 'content': 'orphan output'},
            {'role': 'assistant', 'content': 'done'},
          ],
        );

        expect(items, hasLength(1));
        expect(
          (items.single as Map<String, dynamic>)['_display_content'],
          'done',
        );
      },
    );

    test('appends an unanchored activity that never matched a stored row', () {
      final items = buildChatDisplayItems(
        messages: [
          {'role': 'assistant', 'content': 'streaming'},
        ],
        toolActivities: [_tool('search_files')],
      );

      expect(items, hasLength(2));
      expect(items[0], isA<Map<String, dynamic>>());
      expect((items[1] as ChatActivityStep).activity!.name, 'search_files');
    });

    test('leaves the caller list untouched while consuming activities', () {
      final activities = [_tool('terminal')];
      buildChatDisplayItems(
        messages: [
          {'role': 'tool', 'content': 'output'},
        ],
        toolActivities: activities,
      );

      expect(activities, hasLength(1));
    });

    // Pinned as-is, not endorsed: isToolResultMessage classifies on the whole
    // text, so an assistant reply that *embeds* a tool-result block is treated
    // as a tool result and its surrounding prose is dropped rather than
    // stripped. Phase 1.5 reworks message hierarchy; this test records what
    // ships today so that rework is a visible, deliberate change.
    test('drops assistant prose that embeds a raw tool result block', () {
      final items = buildChatDisplayItems(
        messages: [
          {
            'role': 'assistant',
            'content':
                'before <untrusted_tool_result id="1">noise</untrusted_tool_result>',
          },
        ],
        toolActivities: [_tool('terminal')],
      );

      expect(items, hasLength(1));
      expect((items.single as ChatActivityStep).activity!.name, 'terminal');
    });

    test(
      'strips a trailing tool result block when the role is not tool-like',
      () {
        final items = buildChatDisplayItems(
          messages: [
            {'role': 'assistant', 'content': 'plain answer'},
          ],
        );

        expect(
          (items.single as Map<String, dynamic>)['_display_content'],
          'plain answer',
        );
      },
    );

    test('folds a finished answer\'s reasoning above it', () {
      final messages = [
        {
          'role': 'assistant',
          'content': 'answer',
          '_gateway_reasoning': 'thinking hard',
        },
      ];
      final folded = buildChatDisplayItems(messages: messages);
      expect(folded, hasLength(2));
      expect(folded[0], isA<ChatTurnFold>());
      expect((folded[1] as Map<String, dynamic>)['_display_content'], 'answer');

      final unfolded = buildChatDisplayItems(
        messages: messages,
        foldChoice: (_) => true,
      );
      expect(unfolded, hasLength(3));
      final reasoning = unfolded[1] as ChatActivityStep;
      expect(reasoning.isReasoning, isTrue);
      expect(reasoning.reasoning, 'thinking hard');
      expect(reasoning.reasoningHeadline, 'thinking hard');
    });

    test('stored history reasoning field renders as a reasoning step', () {
      // REST history ships reasoning under `reasoning`/`reasoning_content`,
      // not `_gateway_reasoning` (that key is only set by live deltas).
      final messages = [
        {
          'role': 'assistant',
          'content': 'answer',
          'reasoning_content': 'stored thinking',
        },
      ];
      final unfolded = buildChatDisplayItems(
        messages: messages,
        foldChoice: (_) => true,
      );
      final reasoning = unfolded[1] as ChatActivityStep;
      expect(reasoning.isReasoning, isTrue);
      expect(reasoning.reasoning, 'stored thinking');
    });

    test('keeps reasoning visible when the message is still text-free', () {
      final items = buildChatDisplayItems(
        messages: [
          {
            'role': 'assistant',
            'content': '',
            '_gateway_reasoning': 'still thinking',
            '_gateway_pending_response': true,
          },
        ],
        turnActive: true,
      );

      expect(items, hasLength(1));
      final step = items.single as ChatActivityStep;
      expect(step.reasoning, 'still thinking');
      expect(step.isRunning, isTrue);
    });

    test('ignores reasoning attached to a user message', () {
      final items = buildChatDisplayItems(
        messages: [
          {
            'role': 'user',
            'content': 'question',
            '_gateway_reasoning': 'leaked',
          },
        ],
      );

      expect(items, hasLength(1));
      expect(items.single, isA<Map<String, dynamic>>());
    });

    test('puts a stored tool row before the next message\'s reasoning', () {
      final items = buildChatDisplayItems(
        messages: [
          {'role': 'tool', 'content': 'output'},
          {
            'role': 'assistant',
            'content': 'answer',
            '_gateway_reasoning': 'thinking',
          },
        ],
        toolActivities: [_tool('terminal')],
        foldChoice: (_) => true,
      );

      expect(items[0], isA<ChatTurnFold>());
      expect((items[1] as ChatActivityStep).activity!.name, 'terminal');
      expect((items[2] as ChatActivityStep).isReasoning, isTrue);
      expect(items[3], isA<Map<String, dynamic>>());
    });

    test('orders subagents after the transcript, an unplaced notice '
        'included', () {
      final items = buildChatDisplayItems(
        messages: [
          {'role': 'assistant', 'content': 'answer'},
        ],
        subagentActivities: [_subagent('a1')],
        notices: [_notice],
      );

      expect(items, hasLength(3));
      expect(items[0], isA<Map<String, dynamic>>());
      expect((items[1] as GatewayNotice).text, 'task done');
      expect((items[2] as List<GatewaySubagentActivity>).single.id, 'a1');
    });

    test(
      'anchored notices land after their anchor message, not at the end',
      () {
        final items = buildChatDisplayItems(
          messages: [
            {'role': 'user', 'content': 'q1', 'id': 'u1'},
            {'role': 'assistant', 'content': 'a1', 'id': 'a1'},
            {'role': 'user', 'content': 'q2', 'id': 'u2'},
            {'role': 'assistant', 'content': 'a2', 'id': 'a2'},
          ],
          notices: [
            _notice.withAnchor('message:a1'),
            const GatewayNotice(kind: GatewayNoticeKind.review, text: 'later'),
          ],
        );

        expect(items, hasLength(6));
        expect((items[2] as GatewayNotice).text, 'task done');
        expect((items[3] as Map<String, dynamic>)['content'], 'q2');
        expect((items.last as GatewayNotice).text, 'later');
      },
    );

    test('returns nothing for an empty conversation', () {
      expect(buildChatDisplayItems(messages: const []), isEmpty);
    });
  });

  Map<String, dynamic> user(String text, {int? id, num? timestamp}) => {
    'role': 'user',
    'content': text,
    'id': ?id,
    'timestamp': ?timestamp,
  };
  Map<String, dynamic> assistant(String text, {int? id, num? timestamp}) => {
    'role': 'assistant',
    'content': text,
    'id': ?id,
    'timestamp': ?timestamp,
  };
  Map<String, dynamic> toolRow([int? id]) => {
    'role': 'tool',
    'content': 'output',
    'id': ?id,
  };
  GatewayToolActivity live(
    String name, {
    int? anchor,
    String? id,
    GatewayToolActivityPhase phase = GatewayToolActivityPhase.completed,
  }) => GatewayToolActivity(
    name: name,
    phase: phase,
    toolId: id,
    anchorMessageIndex: anchor,
  );

  /// A compact picture of the projection: `user:…`, `bot:…`, `fold`,
  /// `tool:<name>`, `reasoning`, `group:<name>x<count>`.
  List<String> shape(List<dynamic> items) => [
    for (final item in items)
      if (item is ChatTurnFold)
        item.unfolded ? 'fold:open' : 'fold'
      else if (item is ChatActivityGroupItem)
        'group:${item.toolName}x${item.steps.length}'
      else if (item is ChatActivityStep)
        item.isReasoning ? 'reasoning' : 'tool:${item.activity!.name}'
      else if (item is Map<String, dynamic>)
        '${item['role'] == 'user' ? 'user' : 'bot'}:${item['_display_content']}',
  ];

  group('turns (D1)', () {
    final finished = [
      user('go', id: 1),
      toolRow(2),
      toolRow(3),
      assistant('halfway', id: 4),
      toolRow(5),
      assistant('done', id: 6),
    ];
    final tools = [_tool('terminal'), _tool('terminal'), _tool('read_file')];

    test('a finished turn folds to one line above the final answer', () {
      final items = buildChatDisplayItems(
        messages: finished,
        toolActivities: tools,
      );
      expect(shape(items), ['user:go', 'fold', 'bot:done']);
      final fold = items[1] as ChatTurnFold;
      expect(fold.id, 'message:1');
      expect(fold.stepCount, 3);
    });

    test('an unfolded turn shows its steps in order, grouped', () {
      final items = buildChatDisplayItems(
        messages: finished,
        toolActivities: tools,
        foldChoice: (id) => id == 'message:1' ? true : null,
      );
      expect(shape(items), [
        'user:go',
        'fold:open',
        'group:terminalx2',
        'bot:halfway',
        'tool:read_file',
        'bot:done',
      ]);
    });

    test('a running turn shows every step ungrouped and no fold', () {
      final items = buildChatDisplayItems(
        messages: finished,
        toolActivities: tools,
        turnActive: true,
        foldChoice: (_) => true,
      );
      expect(shape(items), [
        'user:go',
        'tool:terminal',
        'tool:terminal',
        'bot:halfway',
        'tool:read_file',
        'bot:done',
      ]);
    });

    test('only the last turn is running', () {
      final items = buildChatDisplayItems(
        messages: [...finished, user('again', id: 7), toolRow(8)],
        toolActivities: [...tools, _tool('patch')],
        turnActive: true,
      );
      expect(shape(items), [
        'user:go',
        'fold',
        'bot:done',
        'user:again',
        'tool:patch',
      ]);
    });

    test('a turn that ended without a final answer stays unfolded', () {
      final items = buildChatDisplayItems(
        messages: [user('go'), toolRow(), assistant('halfway'), toolRow()],
        toolActivities: [_tool('terminal'), _tool('terminal')],
      );
      expect(shape(items), [
        'user:go',
        'tool:terminal',
        'bot:halfway',
        'tool:terminal',
      ]);
    });

    test('a sealed interim message is not a final answer', () {
      final items = buildChatDisplayItems(
        messages: [
          user('go'),
          toolRow(),
          {...assistant('halfway'), '_gateway_interim': true},
        ],
        toolActivities: [_tool('terminal')],
      );
      expect(shape(items), ['user:go', 'tool:terminal', 'bot:halfway']);
    });

    test('a plain reply has no fold line', () {
      final items = buildChatDisplayItems(
        messages: [user('hi'), assistant('hello')],
      );
      expect(shape(items), ['user:hi', 'bot:hello']);
    });

    test('interim messages alone do not fold', () {
      final items = buildChatDisplayItems(
        messages: [user('hi'), assistant('one moment'), assistant('hello')],
      );
      expect(shape(items), ['user:hi', 'bot:one moment', 'bot:hello']);
    });

    test('each turn folds on its own choice', () {
      final messages = [
        user('a', id: 1),
        toolRow(2),
        assistant('a done', id: 3),
        user('b', id: 4),
        toolRow(5),
        assistant('b done', id: 6),
      ];
      final items = buildChatDisplayItems(
        messages: messages,
        toolActivities: [_tool('terminal'), _tool('patch')],
        foldChoice: (id) => id == 'message:4' ? true : null,
      );
      expect(shape(items), [
        'user:a',
        'fold',
        'bot:a done',
        'user:b',
        'fold:open',
        'tool:patch',
        'bot:b done',
      ]);
    });

    test('a live turn is identified by its first tool call, then aliased', () {
      final liveTool = live('terminal', id: 'call-1', anchor: 0);
      final liveItems = buildChatDisplayItems(
        messages: [user('go'), assistant('done')],
        toolActivities: [liveTool],
      );
      final liveFold = liveItems.whereType<ChatTurnFold>().single;
      expect(liveFold.id, 'tool:call-1');
      expect(liveFold.aliases, isEmpty);

      // The server stores the turn: the user row id takes over, and a choice
      // made under the tool id still applies.
      final stored = buildChatDisplayItems(
        messages: [user('go', id: 9), toolRow(10), assistant('done', id: 11)],
        toolActivities: [
          GatewayToolActivity.fromStoredResult(
            name: 'terminal',
            toolId: 'call-1',
            timestamp: null,
          ),
        ],
        foldChoice: (id) => id == 'tool:call-1' ? true : null,
      );
      final storedFold = stored.whereType<ChatTurnFold>().single;
      expect(storedFold.id, 'message:9');
      expect(storedFold.aliases, ['tool:call-1']);
      expect(storedFold.unfolded, isTrue);
    });
  });

  group('live anchoring (D2)', () {
    test('text, tool, text keeps the tool between the two messages', () {
      final items = buildChatDisplayItems(
        messages: [user('go'), assistant('looking'), assistant('found it')],
        toolActivities: [live('terminal', anchor: 1)],
        turnActive: true,
      );
      expect(shape(items), [
        'user:go',
        'bot:looking',
        'tool:terminal',
        'bot:found it',
      ]);
    });

    test('a tool before any text sits above the text that follows', () {
      final items = buildChatDisplayItems(
        messages: [user('go'), assistant('found it')],
        toolActivities: [live('terminal', anchor: 0)],
        turnActive: true,
      );
      expect(shape(items), ['user:go', 'tool:terminal', 'bot:found it']);
    });

    test('two tools, an interim message, then a third tool', () {
      final items = buildChatDisplayItems(
        messages: [user('go'), assistant('halfway'), assistant('')],
        toolActivities: [
          live('terminal', anchor: 0),
          live('read_file', anchor: 0),
          live('patch', anchor: 1, phase: GatewayToolActivityPhase.running),
        ],
        turnActive: true,
      );
      expect(shape(items), [
        'user:go',
        'tool:terminal',
        'tool:read_file',
        'bot:halfway',
        'tool:patch',
      ]);
    });

    test('a live tool follows stored rows it started after', () {
      final items = buildChatDisplayItems(
        messages: [user('go'), toolRow(), assistant('next')],
        toolActivities: [_tool('terminal'), live('patch', anchor: 1)],
        turnActive: true,
      );
      expect(shape(items), [
        'user:go',
        'tool:terminal',
        'tool:patch',
        'bot:next',
      ]);
    });

    test('stored order takes over after a history refresh', () {
      // Live: both tools were anchored above the interim text by mistake of
      // timing. The stored rows say one ran after it.
      final liveItems = buildChatDisplayItems(
        messages: [user('go'), assistant('halfway'), assistant('done')],
        toolActivities: [
          live('terminal', anchor: 0, id: 'a'),
          live('patch', anchor: 0, id: 'b'),
        ],
        foldChoice: (_) => true,
      );
      expect(shape(liveItems), [
        'user:go',
        'fold:open',
        'tool:terminal',
        'tool:patch',
        'bot:halfway',
        'bot:done',
      ]);

      final stored = buildChatDisplayItems(
        messages: [
          user('go', id: 1),
          toolRow(2),
          assistant('halfway', id: 3),
          toolRow(4),
          assistant('done', id: 5),
        ],
        toolActivities: [
          GatewayToolActivity.fromStoredResult(
            name: 'terminal',
            toolId: 'a',
            timestamp: null,
          ),
          GatewayToolActivity.fromStoredResult(
            name: 'patch',
            toolId: 'b',
            timestamp: null,
          ),
        ],
        foldChoice: (_) => true,
      );
      expect(shape(stored), [
        'user:go',
        'fold:open',
        'tool:terminal',
        'bot:halfway',
        'tool:patch',
        'bot:done',
      ]);
    });

    test('merging a later event keeps the anchor', () {
      final started = live(
        'terminal',
        anchor: 3,
        phase: GatewayToolActivityPhase.running,
      );
      final done = started.merge(_tool('terminal'));
      expect(done.anchorMessageIndex, 3);
      expect(done.anchoredAt(5).anchorMessageIndex, 5);
      expect(done.anchoredAt(5).identity, started.identity);
    });
  });

  group('reasoning rows (D3)', () {
    test('uses the first line as the headline', () {
      expect(
        reasoningHeadlineOf('Checking the service binding\nThen the logs.'),
        'Checking the service binding',
      );
    });

    test('removes markdown emphasis and heading markers', () {
      expect(
        reasoningHeadlineOf('**Checking the `service` binding**\n\nmore'),
        'Checking the service binding',
      );
      expect(
        reasoningHeadlineOf('## _Plan_ for snake_case'),
        'Plan for snake_case',
      );
      expect(reasoningHeadlineOf('- first, look'), 'first, look');
    });

    test('skips leading blank lines', () {
      expect(reasoningHeadlineOf('\n  \nLook at the logs'), 'Look at the logs');
    });

    test('has no headline for empty or punctuation-only first lines', () {
      expect(reasoningHeadlineOf(''), isNull);
      expect(reasoningHeadlineOf('   \n\n'), isNull);
      expect(reasoningHeadlineOf('---\nReal text'), isNull);
      expect(reasoningHeadlineOf('**…**'), isNull);
    });

    test('cuts a very long first line', () {
      final headline = reasoningHeadlineOf('word ' * 100)!;
      expect(headline.length, lessThanOrEqualTo(160));
      expect(headline, endsWith('…'));
    });

    test('a reasoning row sits before its message and folds with the turn', () {
      final messages = [
        user('go'),
        toolRow(),
        {...assistant('done'), '_gateway_reasoning': 'Checking the binding'},
      ];
      final running = buildChatDisplayItems(
        messages: messages,
        toolActivities: [_tool('terminal')],
        turnActive: true,
      );
      expect(shape(running), [
        'user:go',
        'tool:terminal',
        'reasoning',
        'bot:done',
      ]);
      final finished = buildChatDisplayItems(
        messages: messages,
        toolActivities: [_tool('terminal')],
      );
      expect(shape(finished), ['user:go', 'fold', 'bot:done']);
      expect((finished[1] as ChatTurnFold).stepCount, 2);
    });
  });

  group('fold line (D4)', () {
    ChatTurnFold foldOf(
      List<Map<String, dynamic>> messages, {
      List<GatewayToolActivity>? tools,
    }) => buildChatDisplayItems(
      messages: messages,
      toolActivities: tools ?? [_tool('terminal')],
    ).whereType<ChatTurnFold>().single;

    test('duration comes from the stored timestamps', () {
      final fold = foldOf([
        user('go', timestamp: 1792544000),
        toolRow(),
        assistant('done', timestamp: 1792544144.5),
      ]);
      expect(fold.duration, const Duration(seconds: 144, milliseconds: 500));
    });

    test('duration comes from the observed turn times', () {
      final start = DateTime(2026, 11, 11, 15, 0, 0);
      final fold = foldOf([
        {...user('go'), '_turn_started_at': start},
        toolRow(),
        {
          ...assistant('done'),
          '_turn_ended_at': start.add(const Duration(seconds: 42)),
        },
      ]);
      expect(fold.duration, const Duration(seconds: 42));
    });

    test('states a step count when an end is missing', () {
      final noEnd = foldOf([
        user('go', timestamp: 1792544000),
        toolRow(),
        assistant('done'),
      ]);
      expect(noEnd.duration, isNull);
      expect(noEnd.stepCount, 1);

      final noStart = foldOf([
        user('go'),
        toolRow(),
        assistant('done', timestamp: 1792544000),
      ]);
      expect(noStart.duration, isNull);
    });

    test('ignores an end before the start', () {
      final fold = foldOf([
        user('go', timestamp: 1792544100),
        toolRow(),
        assistant('done', timestamp: 1792544000),
      ]);
      expect(fold.duration, isNull);
    });

    test('marks a turn with a failed step', () {
      final fold = foldOf(
        [user('go'), assistant('done')],
        tools: [
          live('terminal', anchor: 0),
          live('terminal', anchor: 0, phase: GatewayToolActivityPhase.failed),
        ],
      );
      expect(fold.hasFailure, isTrue);
      expect(fold.failureCount, 1);
      expect(fold.stepCount, 2);
      expect(
        foldOf([user('go'), toolRow(), assistant('done')]).hasFailure,
        isFalse,
      );
    });
  });

  group('grouping (D5)', () {
    ChatActivityStep step(
      String name, {
      GatewayToolActivityPhase phase = GatewayToolActivityPhase.completed,
    }) {
      final activity = GatewayToolActivity(name: name, phase: phase);
      return ChatActivityStep.tool(id: activity.identity, activity: activity);
    }

    const reasoning = ChatActivityStep.reasoning(id: 'r', reasoning: 'hm');

    test('a run of one tool becomes one group', () {
      final grouped = groupActivitySteps([
        step('terminal'),
        step('terminal'),
        step('terminal'),
      ]);
      final group = grouped.single as ChatActivityGroupItem;
      expect(group.toolName, 'terminal');
      expect(group.steps, hasLength(3));
      expect(group.activities, hasLength(3));
    });

    test('a single call is not a group', () {
      expect(
        groupActivitySteps([step('terminal')]).single,
        isA<ChatActivityStep>(),
      );
    });

    test('different tools, messages and reasoning end a run', () {
      final grouped = groupActivitySteps([
        step('terminal'),
        step('terminal'),
        step('read_file'),
        step('read_file'),
        {'role': 'assistant', '_display_content': 'text'},
        step('read_file'),
        reasoning,
        step('read_file'),
      ]);
      expect(shape(grouped), [
        'group:terminalx2',
        'group:read_filex2',
        'bot:text',
        'tool:read_file',
        'reasoning',
        'tool:read_file',
      ]);
    });

    test('reasoning rows are never grouped', () {
      final grouped = groupActivitySteps([reasoning, reasoning]);
      expect(grouped, hasLength(2));
      expect(grouped.every((item) => item is ChatActivityStep), isTrue);
    });

    test('a failure in the middle of a run keeps its own row', () {
      final failed = step('terminal', phase: GatewayToolActivityPhase.failed);
      final grouped = groupActivitySteps([
        step('terminal'),
        failed,
        step('terminal'),
      ]);
      expect(grouped, hasLength(3));
      expect(grouped[1], same(failed));
      expect(grouped.whereType<ChatActivityGroupItem>(), isEmpty);
    });

    test('a failure after a run leaves the run grouped', () {
      final grouped = groupActivitySteps([
        step('terminal'),
        step('terminal'),
        step('terminal', phase: GatewayToolActivityPhase.failed),
      ]);
      expect(shape(grouped), ['group:terminalx2', 'tool:terminal']);
    });

    test('a call that never finished is not grouped', () {
      final grouped = groupActivitySteps([
        step('terminal'),
        step('terminal', phase: GatewayToolActivityPhase.running),
      ]);
      expect(grouped.whereType<ChatActivityGroupItem>(), isEmpty);
    });

    test('a running turn is never grouped', () {
      final items = buildChatDisplayItems(
        messages: [user('go'), toolRow(), toolRow(), toolRow()],
        toolActivities: [
          _tool('terminal'),
          _tool('terminal'),
          _tool('terminal'),
        ],
        turnActive: true,
      );
      expect(items.whereType<ChatActivityGroupItem>(), isEmpty);
      expect(items.whereType<ChatActivityStep>(), hasLength(3));
    });
  });

  group('background process completion', () {
    const report =
        '[IMPORTANT: Background process proc_1 completed normally (exit code '
        '0). Command: flutter test Output: All tests passed!]';
    Map<String, dynamic> processRow(int id, {Object? metadata}) => {
      'role': 'user',
      'content': report,
      'id': id,
      'display_kind': 'process_complete',
      'display_metadata': ?metadata,
    };
    List<String> processShape(List<dynamic> items) => [
      for (final item in items)
        if (item is ChatProcessCompleteItem)
          'process:${item.title}'
        else
          ...shape([item]),
    ];

    test('a typed row is a status item, never a user bubble; the reply '
        'keeps its place and offers no retry of the report', () {
      final items = buildChatDisplayItems(
        messages: [
          user('go', id: 1),
          assistant('started', id: 2),
          processRow(
            3,
            metadata: {'display_text': 'Background Process Finished: x'},
          ),
          assistant('tests pass', id: 4),
        ],
      );
      expect(processShape(items), [
        'user:go',
        'bot:started',
        'process:Background Process Finished: x',
        'bot:tests pass',
      ]);
      final process = items[2] as ChatProcessCompleteItem;
      expect(process.id, 'process-complete:message:3');
      expect(process.report, report);
      final reply = items[3] as Map<String, dynamic>;
      expect(reply.containsKey('_retry_prompt'), isFalse);
      expect((items[1] as Map)['_retry_prompt'], 'go');
    });

    test('a completion turn that used tools folds under the status item', () {
      final items = buildChatDisplayItems(
        messages: [
          processRow(1, metadata: {'display_text': 'Failed (exit 1): x'}),
          toolRow(2),
          assistant('fixed it', id: 3),
        ],
        toolActivities: [_tool('terminal')],
      );
      expect(processShape(items), [
        'process:Failed (exit 1): x',
        'fold',
        'bot:fixed it',
      ]);
      expect((items[1] as ChatTurnFold).id, 'message:1');
    });

    test('metadata as JSON text, blank, or missing', () {
      ChatProcessCompleteItem? item(Object? metadata) =>
          processCompleteItemForUserRow(processRow(1, metadata: metadata), 0);
      expect(item('{"display_text": " A\\n  B "}')!.title, 'A B');
      expect(item({'display_text': '   '})!.title, isNull);
      expect(item('not json')!.title, isNull);
      expect(item(null)!.title, isNull);
      expect(item(null)!.report, report);
    });

    test('only the annotation counts: an untyped row with the same text, '
        'and other kinds, stay what they were', () {
      expect(processCompleteItemForUserRow(user(report, id: 1), 0), isNull);
      final items = buildChatDisplayItems(
        messages: [user(report, id: 1), assistant('ok', id: 2)],
      );
      expect(processShape(items), ['user:$report', 'bot:ok']);
      expect((items[1] as Map)['_retry_prompt'], report);
      expect(
        processCompleteItemForUserRow({
          ...user(report, id: 1),
          'display_kind': 'auto_continue',
        }, 0),
        isNull,
      );
    });

    test('an empty or tool-result-like report still opens its own turn: '
        "the reply never inherits the previous prompt's retry", () {
      for (final body in <Object?>[
        '',
        '   ',
        null,
        '<untrusted_tool_result id="c1">ok</untrusted_tool_result>',
        '{"tool_call_id": "c1", "output": "ok"}',
      ]) {
        final items = buildChatDisplayItems(
          messages: [
            user('run the tests', id: 1),
            assistant('started', id: 2),
            {...processRow(3), 'content': body},
            assistant('they pass', id: 4),
          ],
        );
        expect(processShape(items), [
          'user:run the tests',
          'bot:started',
          'process:null',
          'bot:they pass',
        ], reason: 'body: $body');
        expect(
          (items[3] as Map).containsKey('_retry_prompt'),
          isFalse,
          reason: 'body: $body',
        );
        expect((items[1] as Map)['_retry_prompt'], 'run the tests');
      }
    });

    test('a tool-result-like report is not a stored tool row: it uses up '
        'no tool activity', () {
      final row = {
        ...processRow(3),
        'content': '{"tool_call_id": "c1", "output": "ok"}',
      };
      expect(isToolResultMessage(row), isFalse);
      final items = buildChatDisplayItems(
        messages: [
          user('go', id: 1),
          assistant('started', id: 2),
          row,
          toolRow(4),
          assistant('fixed', id: 5),
        ],
        toolActivities: [_tool('terminal')],
        foldChoice: (_) => true,
      );
      expect(processShape(items), [
        'user:go',
        'bot:started',
        'process:null',
        'fold:open',
        'tool:terminal',
        'bot:fixed',
      ]);
    });

    test('the report is the stored text: a string exactly, structured '
        'parts as their plain text, and empty when there is none', () {
      ChatProcessCompleteItem item(Object? content) =>
          processCompleteItemForUserRow({
            ...processRow(1),
            'content': content,
          }, 0)!;
      const raw = '  [IMPORTANT: x]\n\nOutput:\n    kept  \n';
      expect(item(raw).report, raw);
      expect(
        item([
          {'type': 'text', 'text': 'A'},
          {'type': 'text', 'text': 'B'},
        ]).report,
        'A\n\nB',
      );
      expect(item('').report, '');
      expect(item(null).report, '');
    });

    test('export writes the title as a quoted line, never a You section '
        'or the report, even when the report is empty', () {
      final text = conversationExportText(
        title: 'Release',
        messages: [
          user('run the tests', id: 1),
          assistant('started', id: 2),
          processRow(3, metadata: {'display_text': 'Finished: flutter test'}),
          assistant('they pass', id: 4),
          {...processRow(5), 'content': ''},
          assistant('again', id: 6),
          user(report, id: 7),
        ],
        youHeading: '## You',
        hermesHeading: '## Hermes',
        processFallback: 'Background process finished',
      );
      expect(
        text,
        '# Release\n\n'
        '## You\n\nrun the tests\n\n'
        '## Hermes\n\nstarted\n\n'
        '> Finished: flutter test\n\n'
        '## Hermes\n\nthey pass\n\n'
        '> Background process finished\n\n'
        '## Hermes\n\nagain\n\n'
        '## You\n\n$report',
      );
    });

    test('export leaves out the referent block the app appended to a user '
        'message, and keeps authored prose (acceptance §4.3)', () {
      const block =
          '\n\n[viewing artifact]\nproject: p\nartifact: a\n'
          'revision: 2\nhead: yes';
      const authored = 'I was [viewing artifact] earlier, see above.';
      final text = conversationExportText(
        title: 'Brief',
        messages: [
          user('soften the headline$block', id: 1),
          assistant('Softened.', id: 2),
          user(authored, id: 3),
          // Assistant text is never rewritten.
          assistant('Quote:$block', id: 4),
        ],
        youHeading: '## You',
        hermesHeading: '## Hermes',
        processFallback: 'Background process finished',
      );
      expect(
        text,
        '# Brief\n\n'
        '## You\n\nsoften the headline\n\n'
        '## Hermes\n\nSoftened.\n\n'
        '## You\n\n$authored\n\n'
        '## Hermes\n\nQuote:$block',
      );
    });

    test('one item per stored row', () {
      final items = buildChatDisplayItems(
        messages: [
          processRow(1),
          assistant('a', id: 2),
          processRow(3),
          assistant('b', id: 4),
        ],
      );
      expect(
        items.whereType<ChatProcessCompleteItem>().map((item) => item.id),
        ['process-complete:message:1', 'process-complete:message:3'],
      );
      expect(items.whereType<Map<String, dynamic>>(), hasLength(2));
    });
  });

  group('UI surfaces', () {
    Map<String, dynamic> user(String text, {int? id}) => {
      'role': 'user',
      'content': text,
      'id': ?id,
    };
    Map<String, dynamic> assistant(String text, {bool interim = false}) => {
      'role': 'assistant',
      'content': text,
      if (interim) '_gateway_interim': true,
    };
    Map<String, dynamic> toolRow([String content = 'ok']) => {
      'role': 'tool',
      'content': content,
    };
    Map<String, dynamic> surfaceRow(
      String surfaceId, {
      Object? metadata = #standard,
    }) => {
      'role': 'tool',
      'content': 'Surface shown ($surfaceId).',
      'tool_name': 'ui_render',
      'display_kind': SurfaceDisplayKind.uiSurface,
      'display_metadata': metadata == #standard
          ? {
              'surface_id': surfaceId,
              'name': 'compare',
              'renderer': 'a2ui',
              'revision': 3,
              'title': 'Option comparison',
              'status': 'ready',
              'fallback_text': 'Three options; B is cheapest.',
            }
          : metadata,
    };

    /// A compact description of the list, for order assertions.
    List<String> shape(List<dynamic> items) => [
      for (final item in items)
        if (item is ChatSurfaceItem)
          'surface:${item.surfaceId}'
        else if (item is ChatTurnFold)
          item.unfolded ? 'fold:open' : 'fold'
        else if (item is ChatActivityStep)
          'tool:${item.activity?.name}'
        else if (item is ChatActivityGroupItem)
          'group:${item.toolName}'
        else if (item is Map<String, dynamic>)
          '${item['role']}:${item['_display_content']}'
        else
          item.runtimeType.toString(),
    ];

    test('a listed surface is placed by the time it was created', () {
      Map<String, dynamic> at(String role, String text, num time) => {
        'role': role,
        'content': text,
        'timestamp': time,
      };
      final t0 = DateTime.utc(2026, 11, 28, 9).millisecondsSinceEpoch / 1000;
      final messages = [
        at('user', 'one', t0),
        at('assistant', 'answer one', t0 + 10),
        at('user', 'two', t0 + 100),
        at('assistant', 'answer two', t0 + 110),
      ];
      List<String> order(
        DateTime? createdAt, {
        bool olderHistoryPending = false,
        int? anchor,
        List<Map<String, dynamic>>? rows,
      }) => shape(
        buildChatDisplayItems(
          messages: rows ?? messages,
          surfaces: true,
          olderHistoryPending: olderHistoryPending,
          liveSurfaces: [
            ChatLiveSurface(
              surfaceId: 's_listed',
              anchorMessageIndex: anchor,
              createdAt: createdAt,
              byTime: true,
            ),
          ],
        ),
      );
      final start = DateTime.utc(2026, 11, 28, 9);
      // Created between the two turns: after the first answer.
      expect(order(start.add(const Duration(seconds: 50))), [
        'user:one',
        'assistant:answer one',
        'surface:s_listed',
        'user:two',
        'assistant:answer two',
      ]);
      // Created after everything: at the end.
      expect(
        order(start.add(const Duration(hours: 1))).last,
        'surface:s_listed',
      );
      // Created before the oldest message loaded, with older history still
      // to be read: not part of this window.
      expect(
        order(
          start.subtract(const Duration(hours: 1)),
          olderHistoryPending: true,
        ),
        isNot(contains('surface:s_listed')),
      );
      // With no older history it was made before the first message (in an
      // empty chat): it comes first, not after every later message.
      expect(
        order(start.subtract(const Duration(hours: 1))).first,
        'surface:s_listed',
      );
      // Seen arriving (anchored after the last message then), and the
      // history read since: its time decides, so it does not move below
      // messages that came later.
      expect(order(start.add(const Duration(seconds: 50)), anchor: 3), [
        'user:one',
        'assistant:answer one',
        'surface:s_listed',
        'user:two',
        'assistant:answer two',
      ]);
      // Seen arriving after a message that is not stored yet: it stays
      // after that message until the history has it.
      final live = [
        ...messages,
        {'role': 'user', 'content': 'three'},
        {'role': 'assistant', 'content': 'answer three'},
      ];
      expect(
        order(
          start.add(const Duration(seconds: 300)),
          anchor: 5,
          rows: live,
        ).last,
        'surface:s_listed',
      );
      // Made in an empty chat (anchor -1), then messages that are not
      // stored yet: still first.
      expect(
        order(
          start,
          anchor: -1,
          rows: [
            {'role': 'user', 'content': 'three'},
            {'role': 'assistant', 'content': 'answer three'},
          ],
        ),
        ['surface:s_listed', 'user:three', 'assistant:answer three'],
      );
      // No time known: at the end.
      expect(order(null).last, 'surface:s_listed');
      // A stored row that names it wins: it is drawn there, once.
      final withRow = shape(
        buildChatDisplayItems(
          messages: [
            ...messages,
            {
              'role': 'assistant',
              'content': 'Empty canvas.',
              'timestamp': t0 + 200,
              'display_kind': 'ui_surface',
              'display_metadata': {
                'surface_id': 's_listed',
                'name': 'canvas_1',
                'renderer': 'canvas',
                'revision': 1,
                'title': 'Trip plan',
                'status': 'ready',
                'fallback_text': 'Empty canvas.',
              },
            },
          ],
          surfaces: true,
          liveSurfaces: [
            ChatLiveSurface(
              surfaceId: 's_listed',
              createdAt: start.add(const Duration(seconds: 50)),
              byTime: true,
            ),
          ],
        ),
      );
      expect(withRow.where((item) => item == 'surface:s_listed'), hasLength(1));
      expect(withRow.last, 'surface:s_listed');
    });

    test('live: text, surface, text keep that order during the turn', () {
      // The tool start sealed the first text; the surface arrived while the
      // sealed message was the newest one; the model then wrote more.
      final messages = [
        user('compare them'),
        assistant('Looking at the three options.', interim: true),
        {
          'role': 'assistant',
          'content': 'B is the one to pick.',
          '_gateway_pending_response': true,
        },
      ];
      final items = buildChatDisplayItems(
        messages: messages,
        toolActivities: [_tool('ui_render').anchoredAt(1)],
        surfaces: true,
        liveSurfaces: const [
          ChatLiveSurface(surfaceId: 's_live', anchorMessageIndex: 1),
        ],
        turnActive: true,
      );

      expect(shape(items), [
        'user:compare them',
        'assistant:Looking at the three options.',
        'tool:ui_render',
        'surface:s_live',
        'assistant:B is the one to pick.',
      ]);
      final surface = items.whereType<ChatSurfaceItem>().single;
      expect(surface.row, isNull);
      expect(surface.id, 'surface:s_live');
    });

    test('live: the ui_render call that made a surface is drawn as it', () {
      final messages = [
        user('compare them'),
        assistant('Looking at the three options.', interim: true),
        {
          'role': 'assistant',
          'content': 'B is the one to pick.',
          '_gateway_pending_response': true,
        },
      ];
      GatewayToolActivity call(String id, String name) => GatewayToolActivity(
        name: name,
        toolId: id,
        phase: GatewayToolActivityPhase.completed,
      ).anchoredAt(1);

      final items = buildChatDisplayItems(
        messages: messages,
        toolActivities: [
          call('call_a', 'terminal'),
          call('call_b', 'ui_render'),
          // The same name again only updates the surface.
          call('call_c', 'ui_render'),
        ],
        surfaces: true,
        liveSurfaces: const [
          ChatLiveSurface(surfaceId: 's_live', anchorMessageIndex: 1),
        ],
        surfaceToolCalls: const {'call_b': 's_live'},
        turnActive: true,
      );

      // The surface takes the call's place, once: the transcript reads the
      // same live as it will from history.
      expect(shape(items), [
        'user:compare them',
        'assistant:Looking at the three options.',
        'tool:terminal',
        'surface:s_live',
        'tool:ui_render',
        'assistant:B is the one to pick.',
      ]);
    });

    test('live: a tool-call mapping is ignored with surfaces off', () {
      final items = buildChatDisplayItems(
        messages: [user('go'), assistant('one', interim: true)],
        toolActivities: [
          GatewayToolActivity(
            name: 'ui_render',
            toolId: 'call_b',
            phase: GatewayToolActivityPhase.completed,
          ).anchoredAt(1),
        ],
        surfaceToolCalls: const {'call_b': 's_live'},
        turnActive: true,
      );
      expect(shape(items), ['user:go', 'assistant:one', 'tool:ui_render']);
    });

    test('live: a surface with no anchor is placed at the end', () {
      final items = buildChatDisplayItems(
        messages: [user('go'), assistant('working')],
        surfaces: true,
        liveSurfaces: const [ChatLiveSurface(surfaceId: 's_live')],
        turnActive: true,
      );
      expect(shape(items).last, 'surface:s_live');
    });

    test('history: the row is drawn as a surface in its place', () {
      final items = buildChatDisplayItems(
        messages: [
          user('compare them', id: 1),
          assistant('Looking at the three options.', interim: true),
          surfaceRow('s_one'),
          assistant('B is the one to pick.'),
        ],
        toolActivities: [_tool('ui_render')],
        surfaces: true,
      );

      // The surface was the turn's only tool row, so nothing folds.
      expect(shape(items), [
        'user:compare them',
        'assistant:Looking at the three options.',
        'surface:s_one',
        'assistant:B is the one to pick.',
      ]);
      final surface = items.whereType<ChatSurfaceItem>().single;
      expect(surface.row!.title, 'Option comparison');
      expect(surface.row!.fallbackText, 'Three options; B is cheapest.');
      expect(surface.row!.revision, 3);
      expect(surface.row!.status, SurfaceStatus.ready);
    });

    test('live then history: the same surface is drawn once, same id', () {
      final live = buildChatDisplayItems(
        messages: [user('go'), assistant('one', interim: true)],
        surfaces: true,
        liveSurfaces: const [
          ChatLiveSurface(surfaceId: 's_one', anchorMessageIndex: 1),
        ],
        turnActive: true,
      );
      final stored = buildChatDisplayItems(
        messages: [
          user('go'),
          assistant('one', interim: true),
          surfaceRow('s_one'),
          assistant('two'),
        ],
        toolActivities: [_tool('ui_render')],
        surfaces: true,
        // The chat still remembers the live arrival.
        liveSurfaces: const [
          ChatLiveSurface(surfaceId: 's_one', anchorMessageIndex: 1),
        ],
      );

      expect(stored.whereType<ChatSurfaceItem>(), hasLength(1));
      expect(
        stored.whereType<ChatSurfaceItem>().single.id,
        live.whereType<ChatSurfaceItem>().single.id,
      );
      expect(shape(stored), [
        'user:go',
        'assistant:one',
        'surface:s_one',
        'assistant:two',
      ]);
    });

    test('a folded finished turn keeps the surface visible in place', () {
      final messages = [
        user('compare them', id: 1),
        toolRow(),
        assistant('Looking at the three options.', interim: true),
        surfaceRow('s_one'),
        toolRow(),
        assistant('B is the one to pick.'),
      ];
      final activities = [
        _tool('terminal'),
        _tool('ui_render'),
        _tool('read_file'),
      ];

      final folded = buildChatDisplayItems(
        messages: messages,
        toolActivities: activities,
        surfaces: true,
      );
      expect(shape(folded), [
        'user:compare them',
        'fold',
        'surface:s_one',
        'assistant:B is the one to pick.',
      ]);
      // The surface is not counted as a step, and used up its activity.
      expect(folded.whereType<ChatTurnFold>().single.stepCount, 2);

      final unfolded = buildChatDisplayItems(
        messages: messages,
        toolActivities: activities,
        surfaces: true,
        foldChoice: (_) => true,
      );
      expect(shape(unfolded), [
        'user:compare them',
        'fold:open',
        'tool:terminal',
        'assistant:Looking at the three options.',
        'surface:s_one',
        'tool:read_file',
        'assistant:B is the one to pick.',
      ]);
    });

    test('a surface created after the last text follows the answer', () {
      final items = buildChatDisplayItems(
        messages: [
          user('go', id: 1),
          toolRow(),
          assistant('Here it is.'),
          surfaceRow('s_one'),
        ],
        toolActivities: [_tool('terminal'), _tool('ui_render')],
        surfaces: true,
      );
      expect(shape(items), [
        'user:go',
        'fold',
        'assistant:Here it is.',
        'surface:s_one',
      ]);
    });

    test('a row with the kind but no metadata is an ordinary row', () {
      for (final metadata in <Object?>[
        null,
        'surface',
        <String, dynamic>{},
        {'surface_id': ''},
        {'title': 'No id'},
      ]) {
        final items = buildChatDisplayItems(
          messages: [
            user('go', id: 1),
            surfaceRow('s_one', metadata: metadata),
            assistant('done'),
          ],
          toolActivities: [_tool('ui_render')],
          surfaces: true,
          foldChoice: (_) => true,
        );
        expect(items.whereType<ChatSurfaceItem>(), isEmpty);
        expect(shape(items), [
          'user:go',
          'fold:open',
          'tool:ui_render',
          'assistant:done',
        ], reason: 'metadata: $metadata');
      }
    });

    test('with surfaces off the row is an ordinary tool row', () {
      final messages = [
        user('go', id: 1),
        surfaceRow('s_one'),
        assistant('done'),
      ];
      final withSurfacesOff = buildChatDisplayItems(
        messages: messages,
        toolActivities: [_tool('ui_render')],
        liveSurfaces: const [ChatLiveSurface(surfaceId: 's_live')],
        foldChoice: (_) => true,
      );
      expect(shape(withSurfacesOff), [
        'user:go',
        'fold:open',
        'tool:ui_render',
        'assistant:done',
      ]);
    });

    test('a second row naming the same surface is an ordinary row', () {
      final items = buildChatDisplayItems(
        messages: [
          user('go', id: 1),
          surfaceRow('s_one'),
          surfaceRow('s_one'),
          assistant('done'),
        ],
        toolActivities: [_tool('ui_render'), _tool('ui_render')],
        surfaces: true,
        foldChoice: (_) => true,
      );
      expect(shape(items), [
        'user:go',
        'fold:open',
        'surface:s_one',
        'tool:ui_render',
        'assistant:done',
      ]);
    });

    test('two surfaces in one turn keep their order', () {
      final items = buildChatDisplayItems(
        messages: [
          user('go', id: 1),
          surfaceRow('s_one'),
          assistant('between', interim: true),
          surfaceRow('s_two'),
          assistant('done'),
        ],
        toolActivities: [_tool('ui_render'), _tool('ui_render')],
        surfaces: true,
      );
      expect(shape(items), [
        'user:go',
        'surface:s_one',
        'assistant:between',
        'surface:s_two',
        'assistant:done',
      ]);
    });
  });

  group('chatBubbleMessage', () {
    test('only a message map is a bubble', () {
      final message = <String, dynamic>{'role': 'user', 'content': 'hi'};
      expect(chatBubbleMessage(message), same(message));
    });

    test('any other item kind draws nothing instead of throwing', () {
      for (final item in <Object?>[
        null,
        'text',
        42,
        const ['a', 'b'],
        const ChatSurfaceItem(surfaceId: 's_one'),
        const ChatLiveSurface(surfaceId: 's_one'),
        <int, String>{1: 'not a message'},
        Object(),
      ]) {
        expect(chatBubbleMessage(item), isNull, reason: '$item');
      }
    });
  });

  group('improvement slots (hmy-ksqj.7)', () {
    GatewayNotice review(String text, {String? anchor, DateTime? at}) =>
        GatewayNotice(
          kind: GatewayNoticeKind.review,
          text: '💾 Self-improvement review: $text',
          anchorMessageId: anchor,
          receivedAt: at,
        );

    GatewayToolActivity call(String id, String name, {int? anchor}) =>
        GatewayToolActivity(
          toolId: id,
          name: name,
          phase: GatewayToolActivityPhase.completed,
          anchorMessageIndex: anchor,
        );

    Map<String, dynamic> storedTool(int id, String callId) => {
      'id': id,
      'role': 'tool',
      'name': 'terminal',
      'tool_call_id': callId,
      'content': 'ok',
    };

    String label(Object? item) => switch (item) {
      GatewayNotice notice => 'review:${notice.reviewSummary}',
      ChatTurnFold() => 'fold',
      ChatActivityStep step => 'tool:${step.activity?.toolId}',
      Map<String, dynamic> message =>
        '${message['role']}:${message['content']}',
      _ => '${item.runtimeType}',
    };

    test('a review anchored to a live call sits after that call, and keeps '
        'the slot once the call is stored', () {
      final notices = [review('Memory updated', anchor: 'call:c1')];
      final live = buildChatDisplayItems(
        messages: [
          {'role': 'user', 'content': 'go'},
        ],
        toolActivities: [
          call('c1', 'terminal', anchor: 0),
          call('c2', 'terminal', anchor: 0),
        ],
        notices: notices,
        turnActive: true,
      );
      expect(live.map(label), [
        'user:go',
        'tool:c1',
        'review:Memory updated',
        'tool:c2',
      ]);

      final stored = buildChatDisplayItems(
        messages: [
          {'id': 1, 'role': 'user', 'content': 'go'},
          storedTool(2, 'c1'),
          storedTool(3, 'c2'),
          {'id': 4, 'role': 'assistant', 'content': 'done'},
        ],
        toolActivities: [call('c1', 'terminal'), call('c2', 'terminal')],
        notices: notices,
        foldChoice: (_) => true,
      );
      expect(stored.map(label), [
        'user:go',
        'fold',
        'tool:c1',
        'review:Memory updated',
        'tool:c2',
        'assistant:done',
      ]);
    });

    test('two interleaved reviews keep their turns after a later turn; '
        'a folded turn still shows its review, and nothing trails', () {
      final items = buildChatDisplayItems(
        messages: [
          {'id': 1, 'role': 'user', 'content': 'go'},
          storedTool(2, 'c1'),
          {'id': 3, 'role': 'assistant', 'content': 'All done'},
          {'id': 4, 'role': 'user', 'content': 'next'},
          storedTool(5, 'c3'),
          {'id': 6, 'role': 'assistant', 'content': 'Second done'},
          {'id': 7, 'role': 'user', 'content': 'third'},
          {'id': 8, 'role': 'assistant', 'content': 'Third done'},
        ],
        toolActivities: [call('c1', 'terminal'), call('c3', 'terminal')],
        notices: [
          review('first', anchor: 'call:c1'),
          review('second', anchor: 'message:3'),
        ],
      );
      expect(items.map(label), [
        'user:go',
        'fold',
        'review:first',
        'assistant:All done',
        'review:second',
        'user:next',
        'fold',
        'assistant:Second done',
        'user:third',
        'assistant:Third done',
      ]);
    });

    test('a review with no stable row yet is placed by its time once the '
        'history is stored, not after later turns', () {
      final items = buildChatDisplayItems(
        messages: [
          {'id': 1, 'role': 'user', 'content': 'go', 'timestamp': 100},
          {'id': 2, 'role': 'assistant', 'content': 'a', 'timestamp': 110},
          {'id': 3, 'role': 'user', 'content': 'next', 'timestamp': 200},
          {'id': 4, 'role': 'assistant', 'content': 'b', 'timestamp': 210},
        ],
        notices: [
          review('timed', at: DateTime.fromMillisecondsSinceEpoch(150 * 1000)),
        ],
      );
      expect(items.map(label), [
        'user:go',
        'assistant:a',
        'review:timed',
        'user:next',
        'assistant:b',
      ]);
    });

    test('a review older than the loaded window waits for that history '
        'instead of dropping to the bottom', () {
      List<dynamic> build({required bool olderPending}) =>
          buildChatDisplayItems(
            messages: [
              {'id': 9, 'role': 'user', 'content': 'late', 'timestamp': 900},
              {'id': 10, 'role': 'assistant', 'content': 'z', 'timestamp': 910},
            ],
            notices: [
              review('old', anchor: 'message:3'),
              review(
                'older',
                at: DateTime.fromMillisecondsSinceEpoch(100 * 1000),
              ),
            ],
            olderHistoryPending: olderPending,
          );
      expect(build(olderPending: true).map(label), [
        'user:late',
        'assistant:z',
      ]);
      // With nothing older to load, a timed review is the oldest item.
      expect(build(olderPending: false).map(label).first, 'review:older');
    });
  });
}
