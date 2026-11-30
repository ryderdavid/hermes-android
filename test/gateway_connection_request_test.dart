// The manage_connections card model (hmy-bvh): parsing the gateway's
// connection.request / connection.update frames, seq ordering, and what the
// phone may approve. Frames mirror what the real tui_gateway sends (see
// scripts/connection_approval_gateway.py and the live test).
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/gateway_connection_request.dart';

Map<String, dynamic> _request({
  String opId = 'op-1',
  int seq = 0,
  double deadline = 2000000000,
  List<Map<String, dynamic>>? targets,
}) => {
  'op_id': opId,
  'seq': seq,
  'deadline_at': deadline,
  'timeout_seconds': 600.0,
  'targets':
      targets ??
      [
        {
          'name': 'open-design',
          'kind': 'mcp',
          'action': 'install',
          'state': 'pending',
          'resolved': false,
          'launch': {'kind': 'stdio', 'target': 'docker exec open-design'},
        },
      ],
};

Map<String, dynamic> _update({
  String opId = 'op-1',
  required int seq,
  required String state,
  bool settled = false,
  String sessionId = 'sid-1',
  String ownerType = 'session',
}) => {
  'op_id': opId,
  'seq': seq,
  'deadline_at': 2000000000.0,
  'settled': settled,
  if (settled) 'settled_at': 1999999000.0,
  if (settled) 'settled_by': 'all_resolved',
  'owner': {'type': ownerType, 'session_id': sessionId},
  'targets': [
    {
      'name': 'open-design',
      'kind': 'mcp',
      'action': 'install',
      'state': state,
      'resolved': state == 'connected' || state == 'skipped',
    },
  ],
};

GatewayConnectionRequest _parse(Map<String, dynamic> payload) =>
    GatewayConnectionRequest.fromPayload(payload, gatewaySessionId: 'sid-1')!;

void main() {
  test('an MCP install with no credentials is approvable and declinable', () {
    final request = _parse(_request());
    expect(request.opId, 'op-1');
    expect(request.gatewaySessionId, 'sid-1');
    final target = request.targets.single;
    expect(target.canApprove, isTrue);
    expect(target.canDecline, isTrue);
    expect(target.launchTarget, 'docker exec open-design');
    expect(request.isOpen(DateTime.fromMillisecondsSinceEpoch(0)), isTrue);
  });

  test('answers carry exactly the user choice for one row', () {
    expect(GatewayConnectionRequest.answerFor('open-design', approve: true), {
      'targets': [
        {'name': 'open-design', 'status': 'approved'},
      ],
    });
    expect(GatewayConnectionRequest.answerFor('open-design', approve: false), {
      'targets': [
        {'name': 'open-design', 'status': 'skipped'},
      ],
    });
    expect(GatewayConnectionRequest.continueAnswer, {'settled_by': 'continue'});
  });

  test('fails closed: credentials, sign-in and unknown rows are '
      'decline-only', () {
    final request = _parse(
      _request(
        targets: [
          {
            'name': 'needs-token',
            'kind': 'mcp',
            'action': 'install',
            'state': 'pending',
            'required_env': [
              {
                'name': 'TOKEN',
                'required': true,
                'secret': true,
                'default': '',
              },
            ],
          },
          {
            'name': 'gmail',
            'kind': 'connector',
            'action': 'connect',
            'state': 'initiated',
          },
          {
            'name': 'linear',
            'kind': 'mcp',
            'action': 'authorize',
            'state': 'pending',
          },
          {
            'name': 'future',
            'kind': 'mcp',
            'action': 'teleport',
            'state': 'pending',
          },
        ],
      ),
    );
    final byName = {for (final t in request.targets) t.name: t};
    expect(
      byName['needs-token']!.unsupported,
      GatewayConnectionUnsupported.needsCredentials,
    );
    expect(byName['gmail']!.unsupported, GatewayConnectionUnsupported.signIn);
    expect(byName['linear']!.unsupported, GatewayConnectionUnsupported.signIn);
    expect(byName['future']!.unsupported, GatewayConnectionUnsupported.unknown);
    for (final target in request.targets) {
      expect(target.canApprove, isFalse, reason: target.name);
      expect(target.canDecline, isTrue, reason: target.name);
    }
  });

  test('a credential with a default does not block approval', () {
    final request = _parse(
      _request(
        targets: [
          {
            'name': 'with-default',
            'kind': 'plugin',
            'action': 'install',
            'state': 'pending',
            'required_env': [
              {
                'name': 'REGION',
                'required': true,
                'secret': false,
                'default': 'us',
              },
            ],
          },
        ],
      ),
    );
    expect(request.targets.single.canApprove, isTrue);
  });

  test('only a pending row can be approved; resolved rows take nothing', () {
    for (final state in ['initiated', 'failed', 'expired']) {
      final target = _parse(_update(seq: 1, state: state)).targets.single;
      expect(target.canApprove, isFalse, reason: state);
      expect(target.canDecline, isTrue, reason: state);
    }
    for (final state in ['connected', 'skipped']) {
      final target = _parse(_update(seq: 1, state: state)).targets.single;
      expect(target.canApprove, isFalse, reason: state);
      expect(target.canDecline, isFalse, reason: state);
    }
  });

  test('frames fold in seq order; older and duplicate frames are stale', () {
    final opened = _parse(_request());
    final working = _parse(_update(seq: 2, state: 'initiated'));
    final (afterWorking, change) = GatewayConnectionRequest.fold(
      opened,
      working,
    );
    expect(change, GatewayConnectionFrame.updated);
    expect(afterWorking!.targets.single.state, 'initiated');

    final late = _parse(_update(seq: 1, state: 'pending'));
    final (afterLate, lateChange) = GatewayConnectionRequest.fold(
      afterWorking,
      late,
    );
    expect(lateChange, GatewayConnectionFrame.stale);
    expect(afterLate!.targets.single.state, 'initiated');

    final (_, duplicate) = GatewayConnectionRequest.fold(afterWorking, working);
    expect(duplicate, GatewayConnectionFrame.stale);

    final done = _parse(_update(seq: 3, state: 'connected', settled: true));
    final (settled, _) = GatewayConnectionRequest.fold(afterWorking, done);
    expect(settled!.settled, isTrue);
    expect(settled.isOpen(DateTime.fromMillisecondsSinceEpoch(0)), isFalse);
  });

  test('a new operation replaces the card; a settled frame of an unseen '
      'operation opens nothing', () {
    final opened = _parse(_request());
    final next = _parse(_request(opId: 'op-2'));
    final (replaced, change) = GatewayConnectionRequest.fold(opened, next);
    expect(change, GatewayConnectionFrame.opened);
    expect(replaced!.opId, 'op-2');

    final foreign = _parse(
      _update(opId: 'op-9', seq: 4, state: 'connected', settled: true),
    );
    final (kept, foreignChange) = GatewayConnectionRequest.fold(
      replaced,
      foreign,
    );
    expect(foreignChange, GatewayConnectionFrame.stale);
    expect(kept!.opId, 'op-2');
    final (none, noneChange) = GatewayConnectionRequest.fold(null, foreign);
    expect(noneChange, GatewayConnectionFrame.stale);
    expect(none, isNull);
  });

  test('an update can open a card the phone missed the request for', () {
    final (card, change) = GatewayConnectionRequest.fold(
      null,
      _parse(_update(seq: 1, state: 'pending')),
    );
    expect(change, GatewayConnectionFrame.opened);
    expect(card!.targets.single.canApprove, isTrue);
  });

  test('rejects account-owned, other-session and malformed frames', () {
    expect(
      GatewayConnectionRequest.fromPayload(
        _update(seq: 1, state: 'pending', ownerType: 'account'),
        gatewaySessionId: 'sid-1',
      ),
      isNull,
    );
    expect(
      GatewayConnectionRequest.fromPayload(
        _update(seq: 1, state: 'pending', sessionId: 'sid-2'),
        gatewaySessionId: 'sid-1',
      ),
      isNull,
    );
    expect(
      GatewayConnectionRequest.fromPayload({
        'seq': 0,
        'deadline_at': 1.0,
        'targets': [],
      }, gatewaySessionId: 'sid-1'),
      isNull,
    );
    // A row that does not parse makes the whole frame unanswerable.
    expect(
      GatewayConnectionRequest.fromPayload(
        _request(
          targets: [
            {'name': 'x', 'kind': 'mcp'},
          ],
        ),
        gatewaySessionId: 'sid-1',
      ),
      isNull,
    );
  });

  test('the deadline closes the card', () {
    final request = _parse(_request(deadline: 100));
    expect(request.isOpen(DateTime.fromMillisecondsSinceEpoch(99000)), isTrue);
    expect(
      request.isOpen(DateTime.fromMillisecondsSinceEpoch(100000)),
      isFalse,
    );
  });

  test('a directory operation (no targets) parses as decline-only', () {
    final request = GatewayConnectionRequest.fromPayload({
      'op_id': 'op-d',
      'seq': 0,
      'deadline_at': 2000000000.0,
      'timeout_seconds': 600.0,
      'targets': [],
      'display': {
        'suggested': ['gmail'],
      },
    }, gatewaySessionId: 'sid-1');
    expect(request, isNotNull);
    expect(request!.isDirectory, isTrue);
    expect(request.targets, isEmpty);
  });
}
