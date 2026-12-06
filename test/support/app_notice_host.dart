import 'package:flutter/widgets.dart';
import 'package:hermes_android/core/services/approval_notice.dart';
import 'package:hermes_android/core/services/pending_approval_inbox.dart';
import 'package:hermes_android/core/widgets/approval_notice.dart';

/// A `MaterialApp.builder` that puts the app-wide notice host (hmy-r4d6)
/// above the navigator, as the app does, so a toast raised by a widget
/// pumped without a header slot still shows.
Widget withAppNoticeHost(BuildContext context, Widget? child) =>
    ApprovalNoticeHost(
      controller: ApprovalNoticeController(
        inbox: PendingApprovalInbox(),
        notificationTaps: ValueNotifier(const []),
        inputs: ValueNotifier(const []),
        chats: VisibleChatTracker(),
      ),
      onReview: (_) {},
      child: child!,
    );
