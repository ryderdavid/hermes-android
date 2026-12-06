/// What copying a chat message shows (hmy-35tl).
library;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../l10n/l10n.dart';
import '../services/app_notices.dart';

/// Whether copying a chat message also shows the in-app "Message copied"
/// notice (the pill that slides down under the header).
///
/// Off: Ryder finds copying obvious, and Android 13+ already shows its own
/// "Copied" confirmation whenever an app writes the clipboard. Every message
/// copy (reply footer Copy, the Message actions sheet, your bubble's Copy
/// pill) routes through [copyMessageText], so turning this back on restores
/// the notice everywhere at once. Code-block and approval Copy buttons keep
/// their own in-place "Copied" label and are not affected.
const bool kShowCopyConfirmationSnackBar = false;

/// Puts [text] on the clipboard verbatim (markdown included) and, when
/// [showNotice] (default [kShowCopyConfirmationSnackBar]), shows the
/// "Message copied" notice.
Future<void> copyMessageText(
  BuildContext context,
  String text, {
  bool showNotice = kShowCopyConfirmationSnackBar,
}) async {
  await Clipboard.setData(ClipboardData(text: text));
  if (!showNotice || !context.mounted) return;
  appNotices.success(context.l10n.message_copied);
}
