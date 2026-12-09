import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/services/app_notices.dart';
import 'package:hermes_android/core/services/approval_notice.dart';
import 'package:hermes_android/core/widgets/approval_notice.dart';

import 'golden_harness.dart';

/// The pill kinds (hmy-r4d6): success with Undo, info, a two-line error
/// with its dismiss, and the approval notice they share the shape with.
void main() {
  for (final variant in goldenMatrix) {
    testWidgets('notice kinds ${variant.name}', (tester) async {
      final notices = AppNoticeController();
      final toasts = [
        notices.success(
          'Job paused',
          action: AppToastAction(label: 'Undo', onPressed: () {}),
        ),
        notices.info("Read aloud isn't available on this device"),
        notices.error(
          "Couldn't move the conversation: the project folder is gone",
        ),
        notices.error(
          "Couldn't load models for this profile",
          action: AppToastAction(label: 'Retry', onPressed: () {}),
        ),
      ];
      const approval = ApprovalNoticeState(
        item: ApprovalNoticeItem(
          key: 'k',
          connectionId: 'c',
          sessionId: 's',
          requestId: 'r',
          detail: 'git push',
        ),
        waitingElsewhere: 1,
        chatTitle: 'Deploy staging',
      );
      await pumpGolden(
        tester,
        Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final notice in [...toasts, approval]) ...[
                  AppNoticePill(notice: notice, notices: notices),
                  const SizedBox(height: 14),
                ],
              ],
            ),
          ),
        ),
        variant: variant,
        size: const Size(412, 420),
      );
      await matchGolden(tester, 'components/notice_kinds_${variant.name}.png');
    });
  }
}
