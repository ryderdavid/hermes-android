// Card-only approvals that survive reconnects (hmy-esin): parsing, the card
// guard across detach / replay / app restart, truthful expiry, and the
// app-wide pending approvals inbox.
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/approval_card_record.dart';
import 'package:hermes_android/core/models/gateway_approval.dart';
import 'package:hermes_android/core/services/approval_card_controller.dart';
import 'package:hermes_android/core/services/pending_approval_inbox.dart';
import 'package:hermes_android/core/widgets/pending_approvals_inbox.dart';
import 'package:hermes_android/core/widgets/terminal_approval_card.dart';
import 'package:hermes_android/l10n/app_localizations.dart';

final _now = DateTime.utc(2026, 11, 30, 12);
final _expiry = _now.add(const Duration(minutes: 5));

GatewayApprovalRequest _cardOnly({
  String? id,
  String gatewayId = 'g-1',
  String description = 'Remove the build folder',
  DateTime? expiresAt,
  String? threadGoal,
}) => GatewayApprovalRequest.fromEventData({
  'server_request_id': ?id,
  'request_id': gatewayId,
  'command': 'rm -rf build SECRET=hunter2',
  'description': description,
  'choices': ['once', 'session', 'always', 'deny'],
  'allow_permanent': true,
  'card_only': true,
  'expires_at': (expiresAt ?? _expiry).millisecondsSinceEpoch / 1000,
  if (threadGoal != null) ...{'subagent_id': 'sa-1', 'goal': threadGoal},
});

class _Transport {
  final Set<String> owned = {};

  ApprovalCardController controller() => ApprovalCardController(
    ownsServerRequest: owned.contains,
    hasActiveServerApproval: () => owned.isNotEmpty,
    currentGeneration: () => 1,
  );
}

void main() {
  group('card-only request parsing', () {
    test('offers only once and deny, with the gateway deadline', () {
      final request = _cardOnly(id: '1.1:a');
      expect(request.cardOnly, isTrue);
      expect(request.allowPermanent, isFalse);
      expect(request.choices, [
        GatewayApprovalChoice.once,
        GatewayApprovalChoice.deny,
      ]);
      expect(request.expiresAt, _expiry);
    });

    test('legacy requests keep every offered scope', () {
      final request = GatewayApprovalRequest.fromEventData({
        'request_id': 'g',
        'choices': ['once', 'session', 'always', 'deny'],
      });
      expect(request.cardOnly, isFalse);
      expect(request.choices, GatewayApprovalChoice.values);
    });
  });

  group('card-only card across reconnects', () {
    test('a dropped socket then replay keeps one card, live again', () {
      final transport = _Transport()..owned.add('1.1:a');
      final cards = transport.controller();
      expect(
        cards
            .intake(_cardOnly(id: '1.1:a'), responseGeneration: 1, now: _now)!
            .opened,
        isTrue,
      );

      // The socket dropped: the client cancels with no reason.
      transport.owned.clear();
      cards.cancel('1.1:a', now: _now);
      expect(cards.isReconnecting('1.1:a'), isTrue);
      expect(cards.phaseOf('1.1:a'), ApprovalCardPhase.inactive);
      expect(
        cards.beginSend('1.1:a', GatewayApprovalChoice.once),
        isFalse,
        reason: 'nothing is sent while the transport is away',
      );

      // A fresh socket replays the same gateway request under a new key.
      transport.owned.add('2.1:a');
      final replay = cards.intake(
        _cardOnly(id: '2.1:a'),
        responseGeneration: 1,
        now: _now,
      );
      expect(replay!.opened, isFalse);
      expect(cards.entries.length, 1);
      expect(cards.phaseOf('2.1:a'), ApprovalCardPhase.live);
      expect(cards.isCardOnly('2.1:a'), isTrue);
    });

    test('an answer from outside the card never settles it', () {
      final transport = _Transport()..owned.add('1.1:a');
      final cards = transport.controller();
      cards.intake(_cardOnly(id: '1.1:a'), responseGeneration: 1, now: _now);
      expect(
        cards.applyExternalAnswer('1.1:a', GatewayApprovalChoice.once, _now),
        isFalse,
      );
      expect(cards['1.1:a']!.record.settled, isFalse);
      // Persisting scopes are never offered to the card either.
      expect(cards.beginSend('1.1:a', GatewayApprovalChoice.session), isFalse);
      expect(cards.beginSend('1.1:a', GatewayApprovalChoice.always), isFalse);
      expect(cards.beginSend('1.1:a', GatewayApprovalChoice.once), isTrue);
    });

    test('restored after an app restart, a replay revives the same card', () {
      final first = _Transport()..owned.add('1.1:a');
      final before = first.controller();
      before.intake(_cardOnly(id: '1.1:a'), responseGeneration: 1, now: _now);
      final stored = [
        for (final record in before.records)
          ApprovalCardRecord.fromJson(jsonDecode(jsonEncode(record.toJson())))!,
      ];
      expect(stored.single.cardOnly, isTrue);
      expect(stored.single.expiresAt, _expiry);
      expect(jsonEncode(stored.single.toJson()), isNot(contains('hunter2')));

      final transport = _Transport();
      final cards = transport.controller()..restore(stored);
      expect(cards.phaseOf('1.1:a'), ApprovalCardPhase.inactive);
      expect(cards.isReconnecting('1.1:a'), isTrue);
      expect(cards.expireOverdue(_now), isFalse);

      transport.owned.add('3.1:a');
      cards.intake(_cardOnly(id: '3.1:a'), responseGeneration: 1, now: _now);
      expect(cards.entries.length, 1);
      expect(cards.phaseOf('3.1:a'), ApprovalCardPhase.live);
    });

    test('a restored card past its deadline reads expired, not waiting', () {
      final transport = _Transport()..owned.add('1.1:a');
      final before = transport.controller();
      before.intake(_cardOnly(id: '1.1:a'), responseGeneration: 1, now: _now);
      final cards = _Transport().controller()..restore(before.records);

      expect(
        cards.expireOverdue(_expiry.add(const Duration(seconds: 1))),
        isTrue,
      );
      expect(cards['1.1:a']!.record.outcome, ApprovalOutcome.expired);
      expect(cards.isReconnecting('1.1:a'), isFalse);
    });

    testWidgets('the card says it is card-only, and reconnecting when away', (
      tester,
    ) async {
      final record = ApprovalCardRecord.open(
        _cardOnly(id: '1.1:a'),
        requestKey: '1.1:a',
        createdAt: _now,
      );
      Widget card(ApprovalCardPhase phase) => MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: TerminalApprovalCard(
            record: record,
            phase: phase,
            onChoose: (_) {},
          ),
        ),
      );
      await tester.pumpWidget(card(ApprovalCardPhase.live));
      expect(find.byKey(TerminalApprovalCard.cardOnlyKey), findsOneWidget);
      expect(
        find.byKey(
          TerminalApprovalCard.choiceKey(GatewayApprovalChoice.always),
        ),
        findsNothing,
      );
      await tester.pumpWidget(card(ApprovalCardPhase.inactive));
      expect(find.textContaining('Hermes is still waiting'), findsOneWidget);
    });
  });

  group('pending approvals inbox', () {
    test('dedupes a replayed request and tracks reconnect / end', () {
      final inbox = PendingApprovalInbox();
      inbox.upsert(
        connectionId: 'c1',
        sessionId: 's1',
        request: _cardOnly(id: '1.1:a', threadGoal: 'Fix tests'),
      );
      inbox.upsert(
        connectionId: 'c1',
        sessionId: 's1',
        request: _cardOnly(id: '1.1:b', gatewayId: 'g-2'),
      );
      // Reconnect replays g-1 under a new transport id: same entry.
      inbox.markReconnecting('c1', ['g-1', 'g-2']);
      expect(
        inbox.value.map((item) => item.state),
        everyElement(PendingApprovalState.reconnecting),
      );
      inbox.upsert(
        connectionId: 'c1',
        sessionId: 's1',
        request: _cardOnly(id: '2.1:a', threadGoal: 'Fix tests'),
      );
      expect(inbox.value.length, 2);
      final g1 = inbox.value.firstWhere((i) => i.gatewayRequestId == 'g-1');
      expect(g1.state, PendingApprovalState.waiting);
      expect(g1.threadName, 'Fix tests');

      // Another connection's request with the same id stays separate.
      inbox.upsert(connectionId: 'c2', sessionId: 's9', request: _cardOnly());
      expect(inbox.value.length, 3);
      inbox.remove('c1', 'g-1');
      expect(inbox.value.map((i) => i.key), ['c1|s1|g-2', 'c2|s9|g-1']);

      inbox.pruneExpired(_expiry.add(const Duration(seconds: 1)));
      expect(inbox.value, isEmpty);
    });

    test('a request without a gateway id or chat is not listed', () {
      final inbox = PendingApprovalInbox();
      inbox.upsert(
        connectionId: 'c1',
        sessionId: '',
        request: _cardOnly(id: '1.1:a'),
      );
      inbox.upsert(
        connectionId: 'c1',
        sessionId: 's1',
        request: GatewayApprovalRequest.fromEventData({'command': 'ls'}),
      );
      expect(inbox.value, isEmpty);
    });

    testWidgets('rows open the chat and never show the command', (
      tester,
    ) async {
      final inbox = PendingApprovalInbox()
        ..upsert(
          connectionId: 'c1',
          sessionId: 's1',
          request: _cardOnly(id: '1.1:a'),
        );
      PendingApprovalItem? opened;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: PendingApprovalsInbox(
              inbox: inbox,
              onOpen: (item) => opened = item,
            ),
          ),
        ),
      );
      expect(find.text('Remove the build folder'), findsOneWidget);
      expect(find.textContaining('hunter2'), findsNothing);
      expect(find.textContaining('rm -rf'), findsNothing);
      await tester.tap(
        find.byKey(PendingApprovalsInbox.rowKey(inbox.value.first)),
      );
      expect(opened?.gatewayRequestId, 'g-1');
      expect(opened?.sessionId, 's1');
    });
  });
}
