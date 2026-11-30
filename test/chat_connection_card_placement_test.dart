// Where the manage_connections card sits in the transcript (hmy-7ps): right
// after the tool call that opened it, from the first frame on, and still
// there when the turn folds, when the call is stored, and when the chat is
// read again. Without its call it follows the message that was newest when
// it arrived, or its arrival time.
import 'package:flutter_test/flutter_test.dart';

import 'package:hermes_android/core/models/gateway_activity.dart';
import 'package:hermes_android/core/utils/chat_display_items.dart';

Map<String, dynamic> _user(String text, int id, {num? at}) => {
  'role': 'user',
  'content': text,
  'id': id,
  'timestamp': ?at,
};

Map<String, dynamic> _bot(String text, int id, {num? at}) => {
  'role': 'assistant',
  'content': text,
  'id': id,
  'timestamp': ?at,
};

Map<String, dynamic> _call(String callId, int id) => {
  'role': 'assistant',
  'content': '',
  'id': id,
  'tool_calls': [
    {
      'id': callId,
      'type': 'function',
      'function': {'name': 'manage_connections', 'arguments': '{}'},
    },
  ],
};

Map<String, dynamic> _toolRow(String callId, int id) => {
  'role': 'tool',
  'tool_call_id': callId,
  'tool_name': 'manage_connections',
  'content': '{"ok": true}',
  'id': id,
};

GatewayToolActivity _activity(
  String name, {
  String? id,
  int? anchor,
  GatewayToolActivityPhase phase = GatewayToolActivityPhase.completed,
}) => GatewayToolActivity(
  name: name,
  phase: phase,
  toolId: id,
  anchorMessageIndex: anchor,
);

List<String> _shape(List<dynamic> items) => [
  for (final item in items)
    if (item is ChatTurnFold)
      'fold'
    else if (item is ChatConnectionCardItem)
      'card:${item.opId}'
    else if (item is ChatActivityStep)
      'tool:${item.activity!.name}'
    else if (item is Map<String, dynamic>)
      '${item['role'] == 'user' ? 'user' : 'bot'}:${item['_display_content']}',
];

void main() {
  const card = ChatConnectionAnchor(opId: 'op-1', toolCallId: 'call_mc');

  test('a live request sits right after its running tool call, not at '
      'the end', () {
    final items = buildChatDisplayItems(
      messages: [
        _user('earlier', 1),
        _bot('earlier reply', 2),
        {'role': 'user', 'content': 'Install Open Design'},
      ],
      toolActivities: [
        _activity(
          'manage_connections',
          id: 'call_mc',
          anchor: 2,
          phase: GatewayToolActivityPhase.running,
        ),
        _activity('terminal', id: 'call_later', anchor: 2),
      ],
      connectionCards: const [card],
      turnActive: true,
    );
    expect(_shape(items), [
      'user:earlier',
      'bot:earlier reply',
      'user:Install Open Design',
      'tool:manage_connections',
      'card:op-1',
      'tool:terminal',
    ]);
  });

  test('once stored, the card follows the stored tool row and stays '
      'visible when the turn folds', () {
    final messages = [
      _user('earlier', 1),
      _bot('earlier reply', 2),
      _user('Install Open Design', 3),
      _call('call_mc', 4),
      _toolRow('call_mc', 5),
      _bot('Installed.', 6),
    ];
    final folded = buildChatDisplayItems(
      messages: messages,
      toolActivities: [_activity('manage_connections', id: 'call_mc')],
      connectionCards: const [card],
    );
    expect(_shape(folded), [
      'user:earlier',
      'bot:earlier reply',
      'user:Install Open Design',
      'fold',
      'card:op-1',
      'bot:Installed.',
    ]);

    final unfolded = buildChatDisplayItems(
      messages: messages,
      toolActivities: [_activity('manage_connections', id: 'call_mc')],
      connectionCards: const [card],
      foldChoice: (_) => true,
    );
    expect(_shape(unfolded), [
      'user:earlier',
      'bot:earlier reply',
      'user:Install Open Design',
      'fold',
      'tool:manage_connections',
      'card:op-1',
      'bot:Installed.',
    ]);
  });

  test('a reloaded history with no live activity still places the card by '
      'its tool_call_id, exactly once', () {
    final items = buildChatDisplayItems(
      messages: [
        _user('Install Open Design', 3),
        _call('call_mc', 4),
        _toolRow('call_mc', 5),
        _bot('Installed.', 6),
        _user('thanks', 7),
        _bot('welcome', 8),
      ],
      connectionCards: const [card],
    );
    expect(_shape(items), [
      'user:Install Open Design',
      'card:op-1',
      'bot:Installed.',
      'user:thanks',
      'bot:welcome',
    ]);
    expect(items.whereType<ChatConnectionCardItem>(), hasLength(1));
  });

  test('without its call the card follows its anchor message', () {
    final items = buildChatDisplayItems(
      messages: [
        _user('first', 1),
        _bot('one', 2),
        _user('second', 3),
        _bot('two', 4),
      ],
      connectionCards: const [
        ChatConnectionAnchor(opId: 'op-2', anchorMessageId: 'message:2'),
      ],
    );
    expect(_shape(items), [
      'user:first',
      'bot:one',
      'card:op-2',
      'user:second',
      'bot:two',
    ]);
  });

  test('by arrival time when neither call nor anchor is loaded; older than '
      'the loaded window it waits for that history', () {
    final messages = [
      _user('a', 10, at: 1796032800),
      _bot('b', 11, at: 1796032860),
      _user('c', 12, at: 1796033100),
      _bot('d', 13, at: 1796033160),
    ];
    final items = buildChatDisplayItems(
      messages: messages,
      connectionCards: [
        ChatConnectionAnchor(
          opId: 'op-3',
          toolCallId: 'call_gone',
          anchorMessageId: 'message:999',
          createdAt: DateTime.utc(2026, 11, 30, 10, 2),
        ),
      ],
    );
    expect(_shape(items), ['user:a', 'bot:b', 'card:op-3', 'user:c', 'bot:d']);

    final older = buildChatDisplayItems(
      messages: messages,
      olderHistoryPending: true,
      connectionCards: [
        ChatConnectionAnchor(
          opId: 'op-4',
          createdAt: DateTime.utc(2026, 11, 30, 9),
        ),
      ],
    );
    expect(older.whereType<ChatConnectionCardItem>(), isEmpty);
  });

  test('a card with nothing to place it by trails the chat', () {
    final items = buildChatDisplayItems(
      messages: [_user('a', 1), _bot('b', 2)],
      connectionCards: const [ChatConnectionAnchor(opId: 'op-5')],
    );
    expect(_shape(items), ['user:a', 'bot:b', 'card:op-5']);
  });
}
