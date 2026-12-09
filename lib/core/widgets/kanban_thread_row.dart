import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../models/agent_thread.dart';
import '../services/thread_wire.dart';
import '../theme/hermes_theme.dart';
import 'thread_state.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

// Rows of a chat-launched Kanban card in the existing Threads surfaces
// (hmy-sjz.4, approved mock kanban-in-chat-threads-v1): a small Kanban
// badge, the card title, its real status and latest update. Read only: the
// row opens the card's view and carries no Steer or Stop.

/// The small tonal "Kanban" label that tells a card from a delegate thread.
class KanbanBadge extends StatelessWidget {
  const KanbanBadge({super.key});

  static const badgeKey = Key('kanban-badge');

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final style = Theme.of(context).textTheme.labelSmall;
    return DecoratedBox(
      key: badgeKey,
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(HermesRadius.sm),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
        child: Text(
          context.l10n.kanban_badge,
          style: style?.copyWith(color: scheme.onSecondaryContainer),
        ),
      ),
    );
  }
}

/// The card's state mark, in the same footprint as a delegate row's.
class KanbanStateIcon extends StatelessWidget {
  const KanbanStateIcon(this.status, {this.size = 16, super.key});

  final KanbanThreadStatus status;
  final double size;

  @override
  Widget build(BuildContext context) {
    final muted = HermesTokens.of(context).muted;
    return switch (status) {
      KanbanThreadStatus.running => ThreadStateIcon(
        AgentThreadState.running,
        size: size,
      ),
      KanbanThreadStatus.queued => ThreadStateIcon(
        AgentThreadState.queued,
        size: size,
      ),
      KanbanThreadStatus.done => ThreadStateIcon(
        AgentThreadState.done,
        size: size,
      ),
      // A board state, not a question for the user: muted, not the warning
      // help mark of a thread that needs you.
      KanbanThreadStatus.blocked => ExcludeSemantics(
        child: Icon(HermesIcons.block, size: size + 2, color: muted),
      ),
      KanbanThreadStatus.review => ExcludeSemantics(
        child: Icon(HermesIcons.rateReview, size: size + 2, color: muted),
      ),
    };
  }
}

String kanbanStatusLabel(BuildContext context, KanbanThreadStatus status) {
  final l10n = context.l10n;
  return switch (status) {
    KanbanThreadStatus.running => l10n.kanban_status_running,
    KanbanThreadStatus.queued => l10n.kanban_status_queued,
    KanbanThreadStatus.blocked => l10n.kanban_status_blocked,
    KanbanThreadStatus.review => l10n.kanban_status_review,
    KanbanThreadStatus.done => l10n.kanban_status_done,
  };
}

/// "Blocked · Needs an unfolded-device check"; a queued card with no run
/// says so.
String kanbanMetaLine(BuildContext context, KanbanThread thread) {
  final update = thread.update?.replaceAll(RegExp(r'\s+'), ' ').trim();
  return [
    kanbanStatusLabel(context, thread.status),
    if (update != null && update.isNotEmpty)
      update
    else if (thread.status == KanbanThreadStatus.queued && thread.runs.isEmpty)
      context.l10n.kanban_no_run_yet,
  ].join(' · ');
}

/// A Kanban card's row in the thread picker and the Threads sheet.
class KanbanThreadTile extends StatelessWidget {
  const KanbanThreadTile({
    required this.thread,
    required this.onTap,
    required this.keyPrefix,
    this.contentPadding,
    this.minTileHeight,
    super.key,
  });

  final KanbanThread thread;
  final VoidCallback onTap;

  /// `thread-picker-kanban` or `thread-tile-kanban`; the row is keyed
  /// `<prefix>-<board>/<task>`.
  final String keyPrefix;
  final EdgeInsetsGeometry? contentPadding;
  final double? minTileHeight;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      key: ValueKey<String>('$keyPrefix-${thread.key}'),
      contentPadding: contentPadding,
      minTileHeight: minTileHeight,
      leading: KanbanStateIcon(thread.status, size: 20),
      title: Row(
        children: [
          Flexible(
            child: Text(
              thread.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          const KanbanBadge(),
        ],
      ),
      subtitle: Text(
        kanbanMetaLine(context, thread),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: const Icon(HermesIcons.chevronRight),
      onTap: onTap,
    );
  }
}
