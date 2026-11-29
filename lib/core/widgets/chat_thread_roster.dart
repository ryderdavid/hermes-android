import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/l10n.dart';
import '../models/agent_thread.dart';
import '../theme/hermes_theme.dart';
import 'thread_state.dart';

int _workingCount(List<AgentThread> threads) =>
    threads.where((thread) => thread.state == AgentThreadState.running).length;

/// Stays at the trailing edge while the other context badges scroll.
class ChatThreadsPill extends StatelessWidget {
  const ChatThreadsPill({
    required this.threads,
    required this.expanded,
    required this.paused,
    this.focusNode,
    required this.onToggle,
    super.key,
  });

  final List<AgentThread> threads;
  final bool expanded;
  final bool paused;
  final FocusNode? focusNode;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final label = l10n.chat_threads_count(threads.length);
    final color = expanded ? scheme.onPrimary : scheme.onPrimaryContainer;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(expanded ? 11 : HermesRadius.xxl),
    );
    return Semantics(
      key: const Key('chat-threads-pill'),
      button: true,
      expanded: expanded,
      label: label,
      value: [
        l10n.chat_threads_working(_workingCount(threads)),
        if (paused) l10n.threads_paused_gateway_wide,
      ].join(' · '),
      onTap: onToggle,
      excludeSemantics: true,
      child: CallbackShortcuts(
        bindings: {
          if (expanded)
            const SingleActivator(LogicalKeyboardKey.escape): onToggle,
        },
        child: InkWell(
          focusNode: focusNode,
          customBorder: shape,
          onTap: onToggle,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            child: Center(
              widthFactor: 1,
              child: Ink(
                decoration: ShapeDecoration(
                  color: expanded ? scheme.primary : scheme.primaryContainer,
                  shape: shape,
                ),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      paused ? Icons.pause : Icons.account_tree_outlined,
                      size: 15,
                      color: color,
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: color,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      expanded ? Icons.expand_less : Icons.expand_more,
                      size: 15,
                      color: color,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Live roster in the controller's attention-first order. Normal-height chats
/// scroll longer rosters; short ones page one row to leave room for the chat.
class ChatThreadRoster extends StatefulWidget {
  const ChatThreadRoster({
    required this.threads,
    required this.paused,
    required this.compact,
    required this.onOpenThread,
    required this.onManage,
    required this.onCollapse,
    super.key,
  });

  final List<AgentThread> threads;
  final bool paused;
  final bool compact;
  final ValueChanged<AgentThread> onOpenThread;
  final VoidCallback onManage;
  final VoidCallback onCollapse;

  @override
  State<ChatThreadRoster> createState() => _ChatThreadRosterState();
}

class _ChatThreadRosterState extends State<ChatThreadRoster> {
  String? _selectedId;

  @override
  Widget build(BuildContext context) {
    final threads = widget.threads;
    if (threads.isEmpty) return const SizedBox.shrink();
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final index = threads.indexWhere((thread) => thread.id == _selectedId);
    final page = index < 0 ? 0 : index;
    final compact = widget.compact;
    final visible = compact ? [threads[page]] : threads;
    void go(int index) => setState(() => _selectedId = threads[index].id);

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): widget.onCollapse,
      },
      child: DecoratedBox(
        key: const Key('chat-thread-roster'),
        decoration: BoxDecoration(
          color: scheme.surface,
          border: Border(bottom: BorderSide(color: scheme.outlineVariant)),
        ),
        child: ListView.builder(
          primary: false,
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
          itemCount: visible.length + 1,
          itemBuilder: (context, index) {
            if (index > 0) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: _ThreadRow(
                  key: ValueKey('thread-row-${visible[index - 1].id}'),
                  thread: visible[index - 1],
                  first: index == 1,
                  last: index == visible.length,
                  onTap: () => widget.onOpenThread(visible[index - 1]),
                ),
              );
            }
            return Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          l10n.chat_threads_title,
                          style: theme.textTheme.labelLarge,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        [
                          l10n.chat_threads_working(_workingCount(threads)),
                          if (widget.paused) l10n.threads_paused_chip,
                        ].join(' · '),
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                if (compact && threads.length > 1) ...[
                  IconButton(
                    key: const Key('chat-threads-previous'),
                    tooltip: l10n.chat_threads_previous,
                    icon: const BackButtonIcon(),
                    onPressed: page > 0 ? () => go(page - 1) : null,
                  ),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      l10n.chat_threads_page(page + 1, threads.length),
                      style: theme.textTheme.labelSmall,
                      textScaler: MediaQuery.textScalerOf(
                        context,
                      ).clamp(maxScaleFactor: 1.3),
                    ),
                  ),
                  IconButton(
                    key: const Key('chat-threads-next'),
                    tooltip: l10n.chat_threads_next,
                    icon: const Icon(Icons.arrow_forward),
                    onPressed: page + 1 < threads.length
                        ? () => go(page + 1)
                        : null,
                  ),
                ],
                IconButton(
                  key: const Key('chat-threads-manage'),
                  tooltip: l10n.chat_threads_manage,
                  onPressed: widget.onManage,
                  icon: const Icon(Icons.tune),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ThreadRow extends StatelessWidget {
  const _ThreadRow({
    required this.thread,
    required this.first,
    required this.last,
    required this.onTap,
    super.key,
  });

  final AgentThread thread;
  final bool first;
  final bool last;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final waiting = thread.state == AgentThreadState.needsYou;
    final goal = threadGoalLabel(context, thread.goal);
    final status = thread.state == AgentThreadState.running
        ? context.l10n.chat_threads_working_status
        : threadStateLabel(context, thread.state);
    final foreground = waiting ? scheme.onTertiaryContainer : scheme.onSurface;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(first ? 18 : 6),
        bottom: Radius.circular(last ? 18 : 6),
      ),
    );
    return Semantics(
      button: true,
      label: '$goal, $status',
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: waiting ? scheme.tertiaryContainer : scheme.surfaceContainerLow,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Row(
                children: [
                  SizedBox.square(
                    dimension: 30,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: waiting
                            ? scheme.surface
                            : scheme.primaryContainer,
                      ),
                      child: Center(
                        child: ThreadStateIcon(thread.state, size: 14),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: Text(
                      goal,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: foreground,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      status,
                      textAlign: TextAlign.end,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: waiting ? foreground : scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
