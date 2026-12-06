import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/gateway_insight.dart';
import 'package:hermes_android/core/services/gateway_notice_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The facts an improvement bubble shows come from the gateway's
/// `review.summary` text only, and survive a restart (hmy-ksqj.7).
void main() {
  GatewayNotice review(String text) =>
      GatewayNotice(kind: GatewayNoticeKind.review, text: text);

  group('review text', () {
    test('splits the gateway label from the outcomes it joined', () {
      final notice = review(
        "💾 Self-improvement review: Skill 'hermes-android' patched · "
        'Memory updated',
      );
      expect(notice.reviewLabel, 'Self-improvement review');
      expect(
        notice.reviewSummary,
        "Skill 'hermes-android' patched · Memory updated",
      );
      expect(notice.reviewOutcomes, [
        "Skill 'hermes-android' patched",
        'Memory updated',
      ]);
    });

    test('reads the full-width colon of the zh label', () {
      final notice = review('💾 自我改进回顾：Memory updated');
      expect(notice.reviewLabel, '自我改进回顾');
      expect(notice.reviewOutcomes, ['Memory updated']);
    });

    test('without a label the whole text is the summary, with no label '
        'invented', () {
      final notice = review('Memory updated');
      expect(notice.reviewLabel, isNull);
      expect(notice.reviewSummary, 'Memory updated');
      expect(notice.reviewOutcomes, ['Memory updated']);
    });

    test('a background notice has no review label', () {
      const notice = GatewayNotice(
        kind: GatewayNoticeKind.background,
        text: 'Build: done',
      );
      expect(notice.reviewLabel, isNull);
      expect(notice.reviewSummary, 'Build: done');
    });

    test('the anchor is part of the identity; an unanchored notice keeps '
        'the old identity', () {
      final plain = review('💾 Self-improvement review: Memory updated');
      expect(plain.identity, 'review||${plain.text}');
      expect(
        plain.withAnchor('message:3').identity,
        isNot(plain.withAnchor('message:9').identity),
      );
    });

    test('the gateway seq is part of the identity, so identical wording '
        'from two events never shares one', () {
      final plain = review('💾 Self-improvement review: Memory updated');
      final a = plain.withAnchor('message:3').withGatewaySeq(10);
      final b = plain.withAnchor('message:3').withGatewaySeq(11);
      expect(a.identity, isNot(b.identity));
      expect(a.sameWording(b), isTrue);
      expect(plain.withGatewaySeq(null).identity, plain.identity);
    });
  });

  group('GatewayNoticeStore', () {
    test('round-trips text, anchor and arrival time per chat', () async {
      SharedPreferences.setMockInitialValues({});
      final store = await GatewayNoticeStore.open();
      final at = DateTime.utc(2026, 11, 30, 17, 5);
      final notice = review(
        '💾 Self-improvement review: Memory updated',
      ).withAnchor('call:c1').withReceivedAt(at).withGatewaySeq(42);
      await store.save(
        connectionIdentity: 'http://gw|',
        sessionId: 's1',
        notices: [notice],
      );

      final read = store.read(
        connectionIdentity: 'http://gw|',
        sessionId: 's1',
      );
      expect(read, hasLength(1));
      expect(read.single.identity, notice.identity);
      expect(read.single.receivedAt!.isAtSameMomentAs(at), isTrue);
      expect(read.single.gatewaySeq, 42);
      expect(
        store.read(connectionIdentity: 'http://gw|', sessionId: 's2'),
        isEmpty,
      );
    });

    test('keeps the newest notices and skips unreadable entries', () async {
      SharedPreferences.setMockInitialValues({});
      final store = await GatewayNoticeStore.open();
      await store.save(
        connectionIdentity: 'c',
        sessionId: 's',
        notices: [
          for (var i = 0; i < GatewayNoticeStore.maxPerChat + 3; i++)
            review('💾 Self-improvement review: change $i'),
        ],
      );
      final read = store.read(connectionIdentity: 'c', sessionId: 's');
      expect(read, hasLength(GatewayNoticeStore.maxPerChat));
      expect(read.first.reviewSummary, 'change 3');

      final prefs = await SharedPreferences.getInstance();
      final key = prefs.getKeys().single;
      await prefs.setString(
        key,
        jsonEncode([
          {'kind': 'unknown', 'text': 'x'},
          {'kind': 'review'},
          {'kind': 'review', 'text': 'kept'},
        ]),
      );
      expect(
        store.read(connectionIdentity: 'c', sessionId: 's').single.text,
        'kept',
      );
      // No gateway URL in the preference key.
      expect(key.contains('http'), isFalse);
    });
  });
}
