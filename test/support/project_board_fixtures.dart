/// Board replies as the server shapes them, and a fake transport (hmy-cc3m).
library;

const pbNow = 1796370000; // seconds

Map<String, dynamic> pbRow(
  String id,
  String status,
  String column, {
  int waitingOn = 0,
  int unlocks = 0,
}) => {
  'id': id,
  'title': 'Title of $id',
  'status': status,
  'board_status': column,
  'priority': 2,
  'issue_type': 'feature',
  'labels': <String>[],
  'assignee': null,
  'waiting_on': waitingOn,
  'unlocks': unlocks,
  'updated_at': null,
  'closed_at': null,
};

Map<String, dynamic> pbBoard({bool present = true}) => {
  'project_id': 'p1',
  'read_at': pbNow,
  'beads_present': present,
  'issues': present
      ? [
          pbRow('hp-1', 'in_progress', 'in_progress', unlocks: 1),
          pbRow('hp-2', 'open', 'blocked', waitingOn: 1),
          pbRow('hp-3', 'open', 'ready'),
          pbRow('hp-4', 'closed', 'done'),
        ]
      : [],
  'done_total': present ? 1 : 0,
  'truncated': false,
};

Map<String, dynamic> pbCard(
  String issue,
  String phase, {
  bool live = true,
  bool needsYou = false,
  int? attempt = 1,
}) => {
  'run_id': 'er_1',
  'issue_id': issue,
  'task_id': 't_1',
  'phase': phase,
  'phase_label': phase,
  'detail': needsYou ? 'Attempt 3 hit the model-call cap' : null,
  'attempt': attempt,
  'live': live,
  'needs_you': needsYou,
  'route': {'provider': 'openai-codex', 'model': 'gpt-6.2-sol'},
  'attempt_started_at': pbNow - 9 * 60,
};

Map<String, dynamic> pbLive({int cursor = 10, String phase = 'verifying'}) => {
  'project_id': 'p1',
  'runs': [
    {
      'run_id': 'er_1',
      'epic_id': 'fold8-polish',
      'status': 'active',
      'total': 3,
      'done': 1,
      'live': 1,
      'needs_you': 0,
    },
  ],
  'cards': [pbCard('hp-1', phase)],
  'cursor': cursor,
};

class FakeGateway {
  final replies = <String, List<Object>>{};
  final calls = <String>[];

  void answer(String method, Object reply) =>
      replies.putIfAbsent(method, () => []).add(reply);

  Future<Map<String, dynamic>> call(
    String method,
    Map<String, dynamic> params,
  ) async {
    calls.add(method);
    final queue = replies[method];
    if (queue == null || queue.isEmpty) {
      return {
        'error': {'code': -32601, 'message': 'unknown method'},
      };
    }
    final reply = queue.length > 1 ? queue.removeAt(0) : queue.first;
    if (reply is Exception) throw reply;
    if (reply is int) {
      return {
        'error': {'code': reply, 'message': 'failed $reply'},
      };
    }
    return {'result': reply};
  }
}

DateTime pbClock() => DateTime.fromMillisecondsSinceEpoch(pbNow * 1000);
