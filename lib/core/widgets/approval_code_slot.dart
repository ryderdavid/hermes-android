import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hermes_android/core/l10n/l10n.dart';

import '../theme/hermes_theme.dart';

/// The code area of an inline approval card (hmy-ksqj.1).
///
/// **Integration point for hmy-ksqj.2.** The code-review worker delivers
/// `ApprovalCodeView` (named `String source`: the command exactly as
/// received). When it lands, make this function return
/// `ApprovalCodeView(source: source)` and delete [ApprovalVerbatimCode].
/// Nothing else in the card changes: the card passes the untrimmed command
/// here and nowhere else, and authorization never depends on what this
/// widget displays.
///
/// Until then the card shows [ApprovalVerbatimCode]: the exact original at
/// readable size, never soft-wrapped and never truncated, scrolling
/// sideways inside the code block only.
Widget buildApprovalCodeView({required String source}) =>
    ApprovalVerbatimCode(source: source);

/// The interim verbatim view: exact text, regular code size, no soft wrap,
/// horizontal scroll confined to the block, and a copy action that puts the
/// received string on the clipboard byte for byte.
class ApprovalVerbatimCode extends StatelessWidget {
  const ApprovalVerbatimCode({required this.source, super.key});

  final String source;

  static const blockKey = Key('approval-code-block');
  static const copyKey = Key('approval-copy-original');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final mono = theme.textTheme.bodyMedium?.copyWith(
      fontFamily: 'monospace',
      fontSize: 13,
      height: 1.5,
      color: scheme.onSurface,
    );
    return DecoratedBox(
      key: blockKey,
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(HermesRadius.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              key: copyKey,
              onPressed: () => Clipboard.setData(ClipboardData(text: source)),
              child: Text(context.l10n.copy_code),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: Text(source, softWrap: false, style: mono),
          ),
        ],
      ),
    );
  }
}
