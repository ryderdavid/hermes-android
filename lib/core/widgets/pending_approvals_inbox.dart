import 'package:material_ui/material_ui.dart';

import 'package:hermes_android/core/l10n/l10n.dart';
import '../services/pending_approval_inbox.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

/// The app-wide list of approvals Hermes is waiting on (hmy-esin).
///
/// A navigator only: a row opens the originating chat, whose card is the one
/// place a choice can be made. Rows show no command text and offer no
/// approve/deny control.
class PendingApprovalsInbox extends StatelessWidget {
  const PendingApprovalsInbox({
    super.key,
    required this.inbox,
    required this.onOpen,
  });

  final PendingApprovalInbox inbox;
  final ValueChanged<PendingApprovalItem> onOpen;

  static Key rowKey(PendingApprovalItem item) =>
      ValueKey<String>('pending-approval-${item.key}');

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return ValueListenableBuilder<List<PendingApprovalItem>>(
      valueListenable: inbox,
      builder: (context, items, _) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
              child: Text(
                l10n.pending_approvals_title,
                style: theme.textTheme.titleMedium,
              ),
            ),
            if (items.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                child: Text(l10n.pending_approvals_empty),
              )
            else
              for (final item in items)
                ListTile(
                  key: rowKey(item),
                  leading: Icon(
                    item.state == PendingApprovalState.reconnecting
                        ? HermesIcons.syncProblem
                        : HermesIcons.pendingActions,
                  ),
                  title: Text(
                    item.description.trim().isEmpty
                        ? l10n.approval_needed
                        : item.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    [
                      if (item.threadName?.isNotEmpty ?? false)
                        l10n.approval_from_thread(item.threadName!),
                      if (item.state == PendingApprovalState.reconnecting)
                        l10n.pending_approvals_reconnecting,
                      if (item.expiresAt != null)
                        l10n.approval_card_expires_at(
                          TimeOfDay.fromDateTime(
                            item.expiresAt!.toLocal(),
                          ).format(context),
                        ),
                    ].join(' · '),
                  ),
                  trailing: const Icon(HermesIcons.chevronRight),
                  onTap: () => onOpen(item),
                ),
            const SizedBox(height: 8),
          ],
        );
      },
    );
  }
}
