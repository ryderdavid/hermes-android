import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../utils/turn_recovery_fallback.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

/// The chat's note that it runs on the legacy transport without background
/// recovery (hmy-wst5): one calm line above the transcript, not an alert.
/// Low emphasis by design: no container fill, `onSurfaceVariant` icon and
/// `bodySmall` text, so it reads as status. A dismissal holds while the chat
/// stays open; [LegacyTransportNotice.none] draws nothing.
class LegacyTransportNoticeRow extends StatefulWidget {
  const LegacyTransportNoticeRow({required this.notice, super.key});

  final LegacyTransportNotice notice;

  static const dismissKey = Key('legacy-transport-notice-dismiss');

  @override
  State<LegacyTransportNoticeRow> createState() =>
      _LegacyTransportNoticeRowState();
}

class _LegacyTransportNoticeRowState extends State<LegacyTransportNoticeRow> {
  bool _dismissed = false;

  @override
  Widget build(BuildContext context) {
    if (_dismissed || widget.notice == LegacyTransportNotice.none) {
      return const SizedBox.shrink();
    }
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final color = theme.colorScheme.onSurfaceVariant;
    final text = widget.notice == LegacyTransportNotice.liveOnly
        ? l10n.legacy_notice_live_only
        : l10n.legacy_notice_recovery_off;
    return Padding(
      // 16 dp leading inset: M3 list item horizontal padding (Compose
      // `ListItem`, 16.dp). The trailing button brings its own 48 dp target.
      padding: const EdgeInsetsDirectional.only(start: 16, end: 4),
      child: Row(
        children: [
          // 18 dp icon, 8 dp gap: M3 assist chip leading icon and its gap
          // (Compose `AssistChipDefaults.IconSize`, chip icon-label spacing).
          Icon(HermesIcons.info, size: 18, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(color: color),
            ),
          ),
          IconButton(
            key: LegacyTransportNoticeRow.dismissKey,
            tooltip: l10n.dismiss,
            iconSize: 18,
            color: color,
            onPressed: () => setState(() => _dismissed = true),
            icon: const Icon(HermesIcons.close),
          ),
        ],
      ),
    );
  }
}
