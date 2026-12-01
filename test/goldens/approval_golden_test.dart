// The inline approval card (hmy-ksqj.1, task 1.7): pending, Always-confirm,
// approved, denied and expired. Reviewed against
// openspec/changes/chat-review-and-compose/assets/terminal-permission-*.html.
// The code area is the hmy-ksqj.2 ApprovalCodeView wired in at integration
// (a verified "Python formatted" view with Original and Copy original).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/approval_card_record.dart';
import 'package:hermes_android/core/models/gateway_approval.dart';
import 'package:hermes_android/core/services/approval_card_controller.dart';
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
  record: outcome == null ? _record : _record.withOutcome(outcome, _at),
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
    testWidgets('approval card Always confirmation ${variant.name}', (
      tester,
    ) async {
      await pumpGolden(tester, _screen(_card()), variant: variant);
      await tester.tap(
        find.byKey(
          TerminalApprovalCard.choiceKey(GatewayApprovalChoice.always),
        ),
      );
      await tester.pumpAndSettle();
      await matchGolden(
        tester,
        'screens/approval_card_always_confirm_${variant.name}.png',
      );
    });

    for (final (name, outcome) in [
      ('approved', ApprovalOutcome.once),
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
}
