// The inline approval card (hmy-ksqj.1, task 1.7; hmy-yxf8): pending (the
// 2x2 action grid), decided in place, and the compact approved, session,
// denied and expired cards of a reopened chat. Reviewed against the
// approved 2026-12-03 mock (Main, Decided boards).
// The code area is the hmy-ksqj.2 ApprovalCodeView wired in at integration
// (a verified "Python formatted" view with Original and Copy original).
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/approval_card_record.dart';
import 'package:hermes_android/core/models/gateway_approval.dart';
import 'package:hermes_android/core/services/approval_card_controller.dart';
import 'package:hermes_android/core/services/approval_notice.dart';
import 'package:hermes_android/core/services/pending_approval_inbox.dart';
import 'package:hermes_android/core/widgets/approval_notice.dart';
import 'package:hermes_android/core/widgets/terminal_approval_card.dart';

import 'golden_harness.dart';

const _command = '''python3 - <<'EOF'
from collections import Counter
from pathlib import Path

counts = Counter(p.suffix.lower() for p in Path("outbox").iterdir() if p.is_file())
print(counts.most_common())
EOF''';

final _request = GatewayApprovalRequest.fromEventData({
  'server_request_id': '1.1:srq-golden',
  'command': _command,
  'description':
      'Counts files by extension in outbox/. It skips symlinks and '
      'writes nothing.',
  'choices': ['once', 'session', 'always', 'deny'],
});

final _at = DateTime.utc(2026, 11, 30, 12);

/// A local wall-clock time, so "by you · 10:42 AM" renders the same in
/// every time zone.
final _decidedAt = DateTime(2026, 11, 30, 10, 42);

ApprovalCardRecord get _record => ApprovalCardRecord.open(
  _request,
  requestKey: '1.1:srq-golden',
  createdAt: _at,
);

Widget _screen(Widget card) => Scaffold(
  body: SafeArea(
    child: Align(
      alignment: Alignment.topCenter,
      child: Padding(padding: const EdgeInsets.only(top: 24), child: card),
    ),
  ),
);

TerminalApprovalCard _card({
  ApprovalCardPhase phase = ApprovalCardPhase.live,
  ApprovalOutcome? outcome,
}) => TerminalApprovalCard(
  record: outcome == null ? _record : _record.withOutcome(outcome, _decidedAt),
  command: _request.command,
  phase: phase,
  onChoose: (_) {},
);

void main() {
  for (final variant in goldenMatrix) {
    testWidgets('approval card pending ${variant.name}', (tester) async {
      await pumpGolden(tester, _screen(_card()), variant: variant);
      await matchGolden(
        tester,
        'screens/approval_card_pending_${variant.name}.png',
      );
    });
  }

  final lightDark = goldenMatrix.where(
    (variant) => variant.name == 'light_blue' || variant.name == 'dark_blue',
  );
  for (final variant in lightDark) {
    testWidgets('approval card decided in place ${variant.name}', (
      tester,
    ) async {
      final decided = ValueNotifier<ApprovalOutcome?>(null);
      await pumpGolden(
        tester,
        _screen(
          ValueListenableBuilder<ApprovalOutcome?>(
            valueListenable: decided,
            builder: (context, outcome, _) => _card(
              phase: outcome == null
                  ? ApprovalCardPhase.live
                  : ApprovalCardPhase.settled,
              outcome: outcome,
            ),
          ),
        ),
        variant: variant,
      );
      decided.value = ApprovalOutcome.once;
      await tester.pumpAndSettle();
      await matchGolden(
        tester,
        'screens/approval_card_decided_in_place_${variant.name}.png',
      );
    });

    for (final (name, outcome) in [
      ('approved', ApprovalOutcome.once),
      ('session', ApprovalOutcome.session),
      ('denied', ApprovalOutcome.deny),
      ('expired', ApprovalOutcome.expired),
    ]) {
      testWidgets('approval card $name ${variant.name}', (tester) async {
        await pumpGolden(
          tester,
          _screen(_card(phase: ApprovalCardPhase.settled, outcome: outcome)),
          variant: variant,
        );
        await matchGolden(
          tester,
          'screens/approval_card_${name}_${variant.name}.png',
        );
      });
    }
  }

  // The app-wide notice (hmy-jd3k) on another chat's screen: a pill under
  // the header, clear of the composer.
  for (final variant in lightDark) {
    testWidgets('approval notice elsewhere ${variant.name}', (tester) async {
      final inbox = PendingApprovalInbox();
      final chats = VisibleChatTracker()
        ..report(
          Object(),
          const VisibleChat(
            connectionId: 'c',
            sessionIds: {'deploy'},
            title: 'Deploy staging',
          ),
          visible: false,
        );
      final notice = ApprovalNoticeController(
        inbox: inbox,
        notificationTaps: ValueNotifier(const []),
        chats: chats,
      );
      addTearDown(notice.dispose);
      inbox.upsert(
        connectionId: 'c',
        sessionId: 'deploy',
        request: GatewayApprovalRequest.fromEventData({
          'server_request_id': '1.1:n',
          'request_id': 'g-n',
          'command': 'git push origin release/2.1.31',
          'description': 'git push',
          'choices': ['once', 'deny'],
        }),
      );
      await pumpGolden(
        tester,
        ApprovalNoticeHost(
          controller: notice,
          onReview: (_) {},
          child: Scaffold(
            appBar: AppBar(title: const Text('Weekend plans')),
            body: const HeaderNoticeArea(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Saturday has a 40% chance of rain after 2 pm, so I would '
                  'do the hike in the morning.',
                ),
              ),
            ),
          ),
        ),
        variant: variant,
      );
      await matchGolden(
        tester,
        'screens/approval_notice_elsewhere_${variant.name}.png',
      );
    });
  }
}
