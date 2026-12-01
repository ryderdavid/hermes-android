// The inline approval card's live-request guard, replay dedupe, cancel and
// restore rules, and the device-local record (hmy-ksqj.1, tasks 1.2, 1.6).
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/approval_card_record.dart';
import 'package:hermes_android/core/models/gateway_approval.dart';
import 'package:hermes_android/core/services/approval_card_controller.dart';
import 'package:hermes_android/core/services/approval_card_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _now = DateTime.utc(2026, 11, 30, 12);

GatewayApprovalRequest _request({
  String? id,
  String? gatewayId,
  String command = 'rm -rf build',
  List<String> choices = const ['once', 'session', 'deny'],
}) => GatewayApprovalRequest.fromEventData({
  'server_request_id': ?id,
  'request_id': ?gatewayId,
  'command': command,
  'description': 'Remove the build folder',
  'choices': choices,
});

class _Transport {
  final Set<String> owned = {};
  bool activeServerApproval = false;
  int generation = 1;

  ApprovalCardController controller() => ApprovalCardController(
    ownsServerRequest: owned.contains,
    hasActiveServerApproval: () => activeServerApproval || owned.isNotEmpty,
    currentGeneration: () => generation,
  );
}

void main() {
  group('server request path', () {
    test('a delivered, owned request opens one live card', () {
      final transport = _Transport()..owned.add('1.1:a');
      final cards = transport.controller();

      final intake = cards.intake(
        _request(id: '1.1:a'),
        responseGeneration: 1,
        now: _now,
        anchorMessageId: 'row-7',
      );

      expect(intake?.opened, isTrue);
      expect(cards.phaseOf('1.1:a'), ApprovalCardPhase.live);
      expect(cards['1.1:a']!.record.anchorMessageId, 'row-7');
    });

    test('a request the transport does not own opens nothing', () {
      final cards = _Transport().controller();
      expect(
        cards.intake(_request(id: '1.1:a'), responseGeneration: 1, now: _now),
        isNull,
      );
      expect(cards.isEmpty, isTrue);
    });

    test('a replay with the same id reuses the card', () {
      final transport = _Transport()..owned.add('1.1:a');
      final cards = transport.controller();
      cards.intake(_request(id: '1.1:a'), responseGeneration: 1, now: _now);

      final replay = cards.intake(
        _request(id: '1.1:a', command: 'rm -rf build '),
        responseGeneration: 1,
        now: _now.add(const Duration(minutes: 1)),
        anchorMessageId: 'row-99',
      );

      expect(replay?.opened, isFalse);
      expect(cards.entries, hasLength(1));
      // The card keeps its place; its display follows the live frame.
      expect(cards['1.1:a']!.record.anchorMessageId, isNull);
      expect(cards['1.1:a']!.request!.command, 'rm -rf build ');
    });

    test('a reconnect under a new transport id keeps the same card', () {
      final transport = _Transport()..owned.add('1.1:a');
      final cards = transport.controller();
      cards.intake(
        _request(id: '1.1:a', gatewayId: 'g1'),
        responseGeneration: 1,
        now: _now,
        anchorMessageId: 'row-7',
      );
      // The socket dropped: the client cancels without a gateway reason.
      transport.owned.remove('1.1:a');
      expect(cards.cancel('1.1:a', now: _now), isTrue);
      expect(cards.phaseOf('1.1:a'), ApprovalCardPhase.inactive);
      expect(cards['1.1:a']!.record.settled, isFalse);

      transport.owned.add('1.2:a');
      final again = cards.intake(
        _request(id: '1.2:a', gatewayId: 'g1'),
        responseGeneration: 1,
        now: _now,
      );

      expect(again?.opened, isFalse);
      expect(cards.entries.single.key, '1.2:a');
      expect(cards.entries.single.record.anchorMessageId, 'row-7');
      expect(cards.phaseOf('1.2:a'), ApprovalCardPhase.live);
    });

    test('an older card is not live once a newer request is active', () {
      final transport = _Transport()..owned.add('1.1:a');
      final cards = transport.controller();
      cards.intake(_request(id: '1.1:a'), responseGeneration: 1, now: _now);
      // The transport promoted a newer request for the session.
      transport.owned
        ..remove('1.1:a')
        ..add('1.1:b');
      cards.intake(_request(id: '1.1:b'), responseGeneration: 1, now: _now);

      expect(cards.isLive('1.1:a'), isFalse);
      expect(cards.beginSend('1.1:a', GatewayApprovalChoice.once), isFalse);
      expect(cards.isLive('1.1:b'), isTrue);
    });

    test('only offered choices may be sent, and only once', () {
      final transport = _Transport()..owned.add('1.1:a');
      final cards = transport.controller();
      cards.intake(_request(id: '1.1:a'), responseGeneration: 1, now: _now);

      expect(cards.beginSend('1.1:a', GatewayApprovalChoice.always), isFalse);
      expect(cards.beginSend('1.1:a', GatewayApprovalChoice.once), isTrue);
      expect(cards.phaseOf('1.1:a'), ApprovalCardPhase.sending);
      expect(cards.beginSend('1.1:a', GatewayApprovalChoice.deny), isFalse);

      cards.acknowledge('1.1:a', GatewayApprovalChoice.once, _now);
      expect(cards.phaseOf('1.1:a'), ApprovalCardPhase.settled);
      expect(cards['1.1:a']!.record.outcome, ApprovalOutcome.once);
      expect(cards.beginSend('1.1:a', GatewayApprovalChoice.deny), isFalse);
    });

    test('a failed send brings the choices back with the error', () {
      final transport = _Transport()..owned.add('1.1:a');
      final cards = transport.controller();
      cards.intake(_request(id: '1.1:a'), responseGeneration: 1, now: _now);
      cards.beginSend('1.1:a', GatewayApprovalChoice.once);

      cards.fail('1.1:a', 'socket closed');

      expect(cards.phaseOf('1.1:a'), ApprovalCardPhase.live);
      expect(cards['1.1:a']!.error, 'socket closed');
      expect(cards['1.1:a']!.record.outcome, isNull);
    });

    test('request.cancel before a send expires or withdraws the card', () {
      final transport = _Transport()..owned.addAll(['1.1:a', '1.1:b']);
      final cards = transport.controller();
      cards.intake(_request(id: '1.1:a'), responseGeneration: 1, now: _now);
      cards.intake(_request(id: '1.1:b'), responseGeneration: 1, now: _now);

      cards.cancel('1.1:a', reason: 'timeout', now: _now);
      cards.cancel('1.1:b', reason: 'interrupted', now: _now);

      expect(cards['1.1:a']!.record.outcome, ApprovalOutcome.expired);
      expect(cards['1.1:b']!.record.outcome, ApprovalOutcome.withdrawn);
      expect(cards.beginSend('1.1:a', GatewayApprovalChoice.once), isFalse);
      expect(cards.beginSend('1.1:b', GatewayApprovalChoice.deny), isFalse);
    });

    test('request.cancel during a send wins over a late acknowledgement', () {
      final transport = _Transport()..owned.add('1.1:a');
      final cards = transport.controller();
      cards.intake(_request(id: '1.1:a'), responseGeneration: 1, now: _now);
      cards.beginSend('1.1:a', GatewayApprovalChoice.once);

      cards.cancel('1.1:a', reason: 'timeout', now: _now);
      cards.acknowledge('1.1:a', GatewayApprovalChoice.once, _now);

      expect(cards['1.1:a']!.record.outcome, ApprovalOutcome.expired);
      expect(cards['1.1:a']!.sending, isNull);
    });

    test('cancel reasons map only to what is known (gateway '
        'RequestCancelReason)', () {
      expect(
        ApprovalCardController.outcomeForCancelReason('timeout'),
        ApprovalOutcome.expired,
      );
      for (final reason in ['interrupted', 'shutdown', 'session_closed']) {
        expect(
          ApprovalCardController.outcomeForCancelReason(reason),
          ApprovalOutcome.withdrawn,
          reason: reason,
        );
      }
      expect(
        ApprovalCardController.outcomeForCancelReason('resolved'),
        ApprovalOutcome.resolvedElsewhere,
      );
      expect(
        ApprovalCardController.outcomeForCancelReason('handled by a plugin'),
        ApprovalOutcome.unknown,
      );
      for (final outcome in [
        ApprovalOutcome.resolvedElsewhere,
        ApprovalOutcome.unknown,
      ]) {
        expect(outcome.isApproval, isFalse);
        expect(ApprovalOutcome.fromWireValue(outcome.wireValue), outcome);
      }
    });

    test('resolved elsewhere settles an idle card without a choice', () {
      final transport = _Transport()..owned.add('1.1:a');
      final cards = transport.controller();
      cards.intake(_request(id: '1.1:a'), responseGeneration: 1, now: _now);
      transport.owned.remove('1.1:a');

      expect(cards.cancel('1.1:a', reason: 'resolved', now: _now), isTrue);
      expect(cards['1.1:a']!.record.outcome, ApprovalOutcome.resolvedElsewhere);
      expect(cards.phaseOf('1.1:a'), ApprovalCardPhase.settled);
    });

    test('resolved during this card\'s send: a success keeps the choice, a '
        'failure leaves the outcome unknown', () {
      final transport = _Transport()..owned.addAll(['1.1:a', '1.1:b']);
      final cards = transport.controller();
      cards.intake(_request(id: '1.1:a'), responseGeneration: 1, now: _now);
      cards.intake(_request(id: '1.1:b'), responseGeneration: 1, now: _now);
      cards.beginSend('1.1:a', GatewayApprovalChoice.once);
      cards.beginSend('1.1:b', GatewayApprovalChoice.deny);

      cards.cancel('1.1:a', reason: 'resolved', now: _now);
      cards.cancel('1.1:b', reason: 'resolved', now: _now);
      expect(cards.phaseOf('1.1:a'), ApprovalCardPhase.sending);
      expect(cards['1.1:a']!.record.outcome, isNull);

      cards.acknowledge('1.1:a', GatewayApprovalChoice.once, _now);
      cards.fail('1.1:b', 'already answered', now: _now);

      expect(cards['1.1:a']!.record.outcome, ApprovalOutcome.once);
      expect(cards['1.1:b']!.record.outcome, ApprovalOutcome.unknown);
      expect(cards['1.1:b']!.error, isNull);
    });

    test('a replay never revives a settled card', () {
      final transport = _Transport()..owned.add('1.1:a');
      final cards = transport.controller();
      cards.intake(_request(id: '1.1:a'), responseGeneration: 1, now: _now);
      cards.cancel('1.1:a', reason: 'timeout', now: _now);

      cards.intake(_request(id: '1.1:a'), responseGeneration: 1, now: _now);

      expect(cards['1.1:a']!.record.outcome, ApprovalOutcome.expired);
      expect(cards.isLive('1.1:a'), isFalse);
    });
  });

  group('legacy session-keyed path', () {
    test('each arrival gets its own local key', () {
      final cards = _Transport().controller();
      final first = cards.intake(_request(), responseGeneration: 1, now: _now);
      final second = cards.intake(
        _request(),
        responseGeneration: 1,
        now: _now.add(const Duration(seconds: 1)),
      );

      expect(first!.key, startsWith(ApprovalCardController.localKeyPrefix));
      expect(second!.key, isNot(first.key));
      // Only the newest legacy card may answer: the session-keyed method
      // resolves whichever approval is in flight.
      expect(cards.isLive(first.key), isFalse);
      expect(cards.isLive(second.key), isTrue);
    });

    test('a replay with the gateway id updates the same card', () {
      final cards = _Transport().controller();
      final first = cards.intake(
        _request(gatewayId: 'g1'),
        responseGeneration: 1,
        now: _now,
      );
      final replay = cards.intake(
        _request(gatewayId: 'g1'),
        responseGeneration: 1,
        now: _now,
      );

      expect(replay!.opened, isFalse);
      expect(replay.key, first!.key);
      expect(cards.entries, hasLength(1));
    });

    test('a newer response generation retires the card', () {
      final transport = _Transport();
      final cards = transport.controller();
      final intake = cards.intake(_request(), responseGeneration: 1, now: _now);

      transport.generation = 2;

      expect(cards.isLive(intake!.key), isFalse);
      expect(cards.beginSend(intake.key, GatewayApprovalChoice.once), isFalse);
    });

    test('an active server approval blocks a legacy answer', () {
      final transport = _Transport();
      final cards = transport.controller();
      final intake = cards.intake(_request(), responseGeneration: 1, now: _now);

      transport.activeServerApproval = true;

      expect(cards.isLive(intake!.key), isFalse);
    });
  });

  group('restored records', () {
    test('never become live on their own', () {
      final transport = _Transport()..owned.add('1.1:a');
      final cards = transport.controller();
      cards.restore([
        ApprovalCardRecord.open(
          _request(id: '1.1:a'),
          requestKey: '1.1:a',
          createdAt: _now,
        ),
      ]);

      expect(cards['1.1:a']!.hasLiveFrame, isFalse);
      expect(cards.phaseOf('1.1:a'), ApprovalCardPhase.inactive);
      expect(cards.beginSend('1.1:a', GatewayApprovalChoice.once), isFalse);

      // A live frame with the same id must arrive first.
      cards.intake(_request(id: '1.1:a'), responseGeneration: 1, now: _now);
      expect(cards.phaseOf('1.1:a'), ApprovalCardPhase.live);
    });

    test('keep a live card when the live frame arrived first', () {
      final transport = _Transport()..owned.add('1.1:a');
      final cards = transport.controller();
      cards.intake(_request(id: '1.1:a'), responseGeneration: 1, now: _now);

      cards.restore([
        ApprovalCardRecord.open(
          _request(id: '1.1:a'),
          requestKey: '1.1:a',
          createdAt: _now,
        ).withOutcome(ApprovalOutcome.deny, _now),
      ]);

      expect(cards.phaseOf('1.1:a'), ApprovalCardPhase.live);
    });

    test('an acknowledged notification answer moves the card', () {
      final transport = _Transport()..owned.add('1.1:a');
      final cards = transport.controller();
      cards.intake(_request(id: '1.1:a'), responseGeneration: 1, now: _now);

      expect(
        cards.applyExternalAnswer('1.1:a', GatewayApprovalChoice.deny, _now),
        isTrue,
      );
      expect(cards['1.1:a']!.record.outcome, ApprovalOutcome.deny);
      expect(
        cards.applyExternalAnswer('1.1:a', GatewayApprovalChoice.once, _now),
        isFalse,
      );
    });
  });

  group('ApprovalCardRecord codec', () {
    test('the stored JSON has no command field', () {
      const secretish = 'curl -H "Authorization: Bearer REDACTED" x';
      final record = ApprovalCardRecord.open(
        GatewayApprovalRequest.fromEventData({
          'server_request_id': '1.1:a',
          'request_id': 'g1',
          'command': '$secretish\nsecond line\n',
          'description': 'Fetch the report',
          'tool_name': 'terminal',
          'subagent_id': 'sa-1',
          'goal': 'Check CI matrix',
          'choices': ['once', 'session', 'always', 'deny'],
        }),
        requestKey: '1.1:a',
        createdAt: _now,
        anchorMessageId: 'row-3',
      ).withOutcome(ApprovalOutcome.session, _now);

      final json = record.toJson();
      final encoded = jsonEncode(json);
      expect(json.containsKey('command'), isFalse);
      expect(encoded, isNot(contains('curl')));
      expect(encoded, isNot(contains('second line')));
      expect(json['line_count'], 2);

      final decoded = ApprovalCardRecord.fromJson(jsonDecode(encoded))!;
      expect(decoded.requestKey, '1.1:a');
      expect(decoded.gatewayRequestId, 'g1');
      expect(decoded.anchorMessageId, 'row-3');
      expect(decoded.toolName, 'terminal');
      expect(decoded.threadName, 'Check CI matrix');
      expect(decoded.isThread, isTrue);
      expect(decoded.description, 'Fetch the report');
      expect(decoded.offeredChoices, GatewayApprovalChoice.values);
      expect(decoded.outcome, ApprovalOutcome.session);
      expect(decoded.lineCount, 2);
    });

    test('malformed entries are skipped', () {
      expect(ApprovalCardRecord.fromJson('x'), isNull);
      expect(ApprovalCardRecord.fromJson({'request_key': ''}), isNull);
    });
  });

  group('ApprovalCardStore', () {
    test('round-trips per chat and keeps the newest cards only', () async {
      SharedPreferences.setMockInitialValues({});
      final store = await ApprovalCardStore.open();
      final records = [
        for (var i = 0; i < ApprovalCardStore.maxPerChat + 3; i++)
          ApprovalCardRecord.open(
            _request(id: 'k$i'),
            requestKey: 'k$i',
            createdAt: _now.add(Duration(minutes: i)),
          ),
      ];
      await store.save(
        connectionIdentity: 'https://gw|',
        sessionId: 's1',
        records: records,
      );

      final read = store.read(
        connectionIdentity: 'https://gw|',
        sessionId: 's1',
      );
      expect(read, hasLength(ApprovalCardStore.maxPerChat));
      expect(read.first.requestKey, 'k3');
      expect(
        store.read(connectionIdentity: 'https://gw|', sessionId: 's2'),
        isEmpty,
      );
      final prefs = await SharedPreferences.getInstance();
      final key = prefs.getKeys().single;
      expect(key, startsWith(ApprovalCardStore.keyPrefix));
      expect(key, isNot(contains('gw')));
      expect(prefs.getString(key), isNot(contains('rm -rf')));
    });
  });
}
