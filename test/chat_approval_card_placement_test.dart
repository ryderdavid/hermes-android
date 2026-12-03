// Where an inline approval card sits in the transcript (hmy-ksqj.1, D1):
// directly below the tool call that was running when the request arrived
// (live or stored), else after the stored message that was newest then, in
// arrival order, never inserted into earlier history by command text, and
// still visible when its turn folds.
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/gateway_activity.dart';
import 'package:hermes_android/core/models/gateway_insight.dart';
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

List<String> _shape(List<dynamic> items) => [
  for (final item in items)
    if (item is ChatTurnFold)
      'fold'
    else if (item is ChatApprovalCardItem)
      'approval:${item.requestKey}'
    else if (item is ChatActivityStep && item.activity != null)
      'tool:${item.activity!.toolId}'
    else if (item is ChatConnectionCardItem)
      'connection:${item.opId}'
    else if (item is Map<String, dynamic>)
      '${item['role'] == 'user' ? 'user' : 'bot'}:${item['_display_content']}',
];

void main() {
  test('a card follows its arrival anchor, and later messages follow it', () {
    final items = buildChatDisplayItems(
      messages: [
        _user('first', 1),
        _bot('reply one', 2),
        _user('second', 3),
        _bot('reply two', 4),
      ],
      approvalCards: const [
        ChatApprovalAnchor(requestKey: 'a', anchorMessageId: 'message:2'),
      ],
    );

    expect(_shape(items), [
      'user:first',
      'bot:reply one',
      'approval:a',
      'user:second',
      'bot:reply two',
    ]);
  });

  test('two cards on one anchor keep their arrival order', () {
    final at = DateTime.utc(2026, 11, 30, 12);
    final items = buildChatDisplayItems(
      messages: [_user('run it', 1), _bot('ok', 2)],
      approvalCards: [
        ChatApprovalAnchor(
          requestKey: 'later',
          anchorMessageId: 'message:2',
          createdAt: at.add(const Duration(seconds: 5)),
        ),
        ChatApprovalAnchor(
          requestKey: 'earlier',
          anchorMessageId: 'message:2',
          createdAt: at,
        ),
      ],
      connectionCards: [
        ChatConnectionAnchor(
          opId: 'op',
          anchorMessageId: 'message:2',
          createdAt: at.add(const Duration(seconds: 2)),
        ),
      ],
    );

    expect(_shape(items), [
      'user:run it',
      'bot:ok',
      'approval:earlier',
      'connection:op',
      'approval:later',
    ]);
  });

  test('an unanchored card trails the chat', () {
    final items = buildChatDisplayItems(
      messages: [_user('hi', 1), _bot('hello', 2)],
      approvalCards: const [ChatApprovalAnchor(requestKey: 'x')],
    );

    expect(_shape(items).last, 'approval:x');
  });

  test('a folded turn keeps its approval card visible', () {
    final items = buildChatDisplayItems(
      messages: [
        _user('clean up', 1),
        _bot('working', 2),
        _bot('done', 3),
        _user('next', 4),
        _bot('sure', 5),
      ],
      approvalCards: const [
        ChatApprovalAnchor(requestKey: 'a', anchorMessageId: 'message:2'),
      ],
      foldChoice: (_) => false,
    );

    expect(_shape(items), contains('approval:a'));
  });

  GatewayToolActivity tool(
    String id, {
    int? anchor,
    GatewayToolActivityPhase phase = GatewayToolActivityPhase.running,
  }) => GatewayToolActivity(
    name: 'terminal',
    phase: phase,
    toolId: id,
    anchorMessageIndex: anchor,
  );

  test('a card anchored to the running call sits directly below that call, '
      'before anything that started after it', () {
    final items = buildChatDisplayItems(
      messages: [
        _user('first', 1),
        _bot('reply one', 2),
        _user('push it', 3),
        // Streaming text has no row id yet.
        {'role': 'assistant', 'content': 'Pushing the branch.'},
      ],
      toolActivities: [tool('call-1', anchor: 3), tool('call-2', anchor: 3)],
      approvalCards: [
        ChatApprovalAnchor(
          requestKey: 'a',
          anchorMessageId: GatewayNotice.callAnchor('call-1'),
        ),
      ],
      turnActive: true,
    );

    expect(_shape(items), [
      'user:first',
      'bot:reply one',
      'user:push it',
      'bot:Pushing the branch.',
      'tool:call-1',
      'approval:a',
      'tool:call-2',
    ]);
  });

  test('once the turn is stored, the card follows its call\'s result row', () {
    final items = buildChatDisplayItems(
      messages: [
        _user('push it', 1),
        _bot('Pushing the branch.', 2),
        {
          'id': 3,
          'role': 'tool',
          'tool_call_id': 'call-1',
          'content': 'pushed',
        },
        _bot('Pushed.', 4),
      ],
      toolActivities: [
        tool('call-1', phase: GatewayToolActivityPhase.completed),
      ],
      approvalCards: [
        ChatApprovalAnchor(
          requestKey: 'a',
          anchorMessageId: GatewayNotice.callAnchor('call-1'),
        ),
      ],
      foldChoice: (_) => true,
    );

    expect(_shape(items), [
      'user:push it',
      'fold',
      'bot:Pushing the branch.',
      'tool:call-1',
      'approval:a',
      'bot:Pushed.',
    ]);
  });
}
