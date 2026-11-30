// The connection card's persisted record (hmy-7ps): presentation frozen at
// first sight, states moved only by newer frames, decisions never cleared,
// and nothing secret in what is stored.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:hermes_android/core/models/connection_card_record.dart';
import 'package:hermes_android/core/models/gateway_connection_request.dart';

GatewayConnectionRequest _frame({
  int seq = 0,
  String state = 'pending',
  bool settled = false,
  List<Map<String, dynamic>>? extraTargets,
  Map<String, dynamic> target = const {},
}) => GatewayConnectionRequest.fromPayload({
  'op_id': 'op-1',
  'seq': seq,
  'deadline_at': 2000000000.0,
  'tool_call_id': 'call_mc',
  'settled': settled,
  'targets': [
    {
      'name': 'open-design',
      'kind': 'mcp',
      'action': 'install',
      'state': state,
      'launch': {'kind': 'stdio', 'target': 'npx open-design'},
      ...target,
    },
    ...?extraTargets,
  ],
}, gatewaySessionId: 'runtime-1')!;

void main() {
  final created = DateTime.utc(2026, 11, 30, 12);

  test('opening freezes what the row offered and where the card goes', () {
    final record = ConnectionCardRecord.open(
      _frame(),
      createdAt: created,
      anchorMessageId: 'message:4',
    );
    final row = record.rows.single;
    expect(row.offeredApprove, isTrue);
    expect(row.offeredDecline, isTrue);
    expect(row.decision, isNull);
    expect(record.toolCallId, 'call_mc');
    expect(record.anchorMessageId, 'message:4');
  });

  test('newer frames move states; stale frames move nothing; the offer '
      'and the acknowledged decision survive', () {
    var record = ConnectionCardRecord.open(_frame(), createdAt: created);
    record = record.withDecision('open-design', ConnectionDecision.approved);
    record = record.applyFrame(_frame(seq: 2, state: 'initiated'));
    expect(record.rows.single.state, 'initiated');
    expect(record.rows.single.offeredApprove, isTrue);
    expect(record.rows.single.decision, ConnectionDecision.approved);
    final stale = record.applyFrame(_frame(seq: 1, state: 'pending'));
    expect(identical(stale, record), isTrue);
    // A second decision never overwrites the first.
    record = record.withDecision('open-design', ConnectionDecision.declined);
    expect(record.rows.single.decision, ConnectionDecision.approved);
  });

  test('a system expiry is not a user decision; a user transition is', () {
    final open = ConnectionCardRecord.open(_frame(), createdAt: created);
    final expired = open.applyFrame(
      _frame(seq: 1, state: 'expired'),
      change: {
        'target': 'open-design',
        'from': 'pending',
        'to': 'expired',
        'actor': 'system',
      },
    );
    expect(expired.rows.single.decision, isNull);
    final declined = open.applyFrame(
      _frame(seq: 1, state: 'skipped', target: {'resolved': true}),
      change: {
        'target': 'open-design',
        'from': 'pending',
        'to': 'skipped',
        'actor': 'user',
      },
    );
    expect(declined.rows.single.decision, ConnectionDecision.declined);
  });

  test('round-trips through JSON without credentials, links or details', () {
    var record = ConnectionCardRecord.open(
      _frame(
        extraTargets: [
          {
            'name': 'needs-token',
            'kind': 'mcp',
            'action': 'install',
            'state': 'pending',
            'connect_url': 'https://auth.example/secret-link',
            'required_env': [
              {
                'name': 'SUPER_SECRET_TOKEN',
                'required': true,
                'secret': true,
                'default': 'hunter2',
              },
              {
                'name': 'OTHER_TOKEN',
                'required': true,
                'secret': true,
                'default': '',
              },
            ],
          },
        ],
      ),
      createdAt: created,
    );
    record = record
        .withDecision('open-design', ConnectionDecision.approved)
        .applyFrame(
          _frame(
            seq: 1,
            state: 'failed',
            target: {'detail': 'npm exited 1 at /Users/someone/private'},
          ),
        );
    expect(record.rows.first.detail, contains('npm exited'));
    final json = jsonEncode(record.toJson());
    expect(json, isNot(contains('SUPER_SECRET_TOKEN')));
    expect(json, isNot(contains('OTHER_TOKEN')));
    expect(json, isNot(contains('hunter2')));
    expect(json, isNot(contains('secret-link')));
    expect(json, isNot(contains('npm exited')));
    final restored = ConnectionCardRecord.fromJson(jsonDecode(json))!;
    expect(restored.rows.first.decision, ConnectionDecision.approved);
    expect(restored.rows.first.state, 'failed');
    expect(restored.rows.first.detail, isNull);
    expect(
      restored.rows.last.unsupported,
      GatewayConnectionUnsupported.needsCredentials,
    );
    expect(restored.rows.last.offeredApprove, isFalse);
    expect(restored.rows.last.offeredDecline, isTrue);
    expect(restored.toolCallId, 'call_mc');
    expect(restored.createdAt.isAtSameMomentAs(created), isTrue);
  });
}
