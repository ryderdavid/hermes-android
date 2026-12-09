import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../models/agent_thread.dart';
import '../services/app_notices.dart';
import '../services/agent_threads_controller.dart';
import '../services/thread_wire.dart';
import '../theme/hermes_theme.dart';
import 'kanban_thread_row.dart';
import 'thread_tray.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

/// Opens the "All" sheet: every thread of the chat, slot usage, stop, stop
/// all, earlier threads, and the gateway-wide pause.
Future<void> showThreadsSheet(
  BuildContext context, {
  required AgentThreadsController controller,
  required ValueChanged<AgentThread> onOpenThread,
  ValueChanged<KanbanThread>? onOpenKanban,
  ValueChanged<AgentThread>? onAnswer,
  void Function(AgentThread thread, String text)? onReply,
  ValueChanged<AgentThread>? onRetry,
}) {
  // Slot usage changes without an event; read it fresh each time.
  controller.refreshStatus();
  controller.refreshKanban();
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheetContext) => ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.92,
      ),
      child: ThreadsSheet(
        controller: controller,
        onAnswer: onAnswer,
        onReply: onReply,
        onRetry: onRetry,
        onOpenThread: (thread) {
          Navigator.of(sheetContext).pop();
          onOpenThread(thread);
        },
        onOpenKanban: onOpenKanban == null
            ? null
            : (thread) {
                Navigator.of(sheetContext).pop();
                onOpenKanban(thread);
              },
      ),
    ),
  );
}

class ThreadsSheet extends StatefulWidget {
  const ThreadsSheet({
    required this.controller,
    required this.onOpenThread,
    this.onOpenKanban,
    this.onAnswer,
    this.onReply,
    this.onRetry,
    super.key,
  });

  final AgentThreadsController controller;
  final ValueChanged<AgentThread> onOpenThread;

  /// Answer, option replies and Retry, as in the tray (null where the
  /// gateway cannot).
  final ValueChanged<AgentThread>? onAnswer;
  final void Function(AgentThread thread, String text)? onReply;
  final ValueChanged<AgentThread>? onRetry;

  static const chipsKey = Key('threads-filter-chips');

  /// Opens a linked Kanban card's read-only view. Kanban rows carry no
  /// Stop, and Stop all and Pause never reach them.
  final ValueChanged<KanbanThread>? onOpenKanban;

  @override
  State<ThreadsSheet> createState() => _ThreadsSheetState();
}

/// The filter chips of the Threads sheet (D9).
enum ThreadsSheetFilter { all, needsYou, failed, running, done }

class _ThreadsSheetState extends State<ThreadsSheet> {
  bool _showEarlier = false;
  ThreadsSheetFilter _filter = ThreadsSheetFilter.all;
  bool _busy = false;

  AgentThreadsController get _controller => widget.controller;

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    final l10n = context.l10n;
    try {
      await action();
    } catch (error) {
      appNotices.error(l10n.threads_action_failed('$error'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _stop(AgentThread thread) => _run(() async {
    final l10n = context.l10n;
    final found = await _controller.stop(thread.id);
    if (!found) appNotices.info(l10n.threads_already_finished);
  });

  Future<void> _stopAll(int running) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.threads_stop_all_title),
        content: Text(l10n.threads_stop_all_body(running)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            key: const Key('threads-stop-all-confirm'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.threads_stop_all),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _run(() async {
      await _controller.stopAll();
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) => _build(context),
    );
  }

  bool _matches(AgentThread thread) => switch (_filter) {
    ThreadsSheetFilter.all => true,
    ThreadsSheetFilter.needsYou => thread.state == AgentThreadState.needsYou,
    ThreadsSheetFilter.failed => thread.state == AgentThreadState.failed,
    ThreadsSheetFilter.running =>
      thread.state == AgentThreadState.running ||
          thread.state == AgentThreadState.queued,
    ThreadsSheetFilter.done =>
      thread.state == AgentThreadState.done ||
          thread.state == AgentThreadState.stopped,
  };

  Widget _build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = HermesTokens.of(context);
    final active = byUrgency(_controller.activeThreads);
    final earlier = _controller.finishedThreads;
    final all = [..._controller.activeThreads, ...earlier];
    final running = active.where((thread) => thread.state.isLive).length;
    final used = _controller.slotsInUse;
    final limit = _controller.slotLimit;
    final now = _controller.now;
    final canStop = _controller.support.steer;
    final background = scheme.surfaceContainerLow;

    final usage = [
      if (all.isNotEmpty) threadCountsLine(context, all),
      if (used != null && limit != null)
        l10n.thread_picker_slots(used, limit)
      else if (all.isEmpty)
        l10n.threads_active_count(active.length),
      ?_controller.slotModel,
    ].join(' · ');

    int count(ThreadsSheetFilter filter) {
      final saved = _filter;
      _filter = filter;
      final n = all.where(_matches).length;
      _filter = saved;
      return n;
    }

    Widget row(AgentThread thread) {
      final stop = thread.state.isLive && canStop
          ? IconButton(
              key: ValueKey<String>('thread-stop-${thread.id}'),
              onPressed: _busy ? null : () => _stop(thread),
              icon: const Icon(HermesIcons.stopCircle),
              tooltip: l10n.threads_stop_tooltip,
            )
          : null;
      return ThreadFullRow(
        key: ValueKey<String>('thread-tile-${thread.id}'),
        thread: thread,
        now: now,
        ringColor: background,
        onOpen: () => widget.onOpenThread(thread),
        onAnswer: widget.onAnswer == null
            ? null
            : () => widget.onAnswer!(thread),
        onReply: widget.onReply == null
            ? null
            : (text) => widget.onReply!(thread, text),
        onRetry: widget.onRetry == null ? null : () => widget.onRetry!(thread),
        trailing: stop,
      );
    }

    final chips = [
      (ThreadsSheetFilter.all, l10n.thread_filter_all),
      (ThreadsSheetFilter.needsYou, l10n.thread_state_needs_you),
      (ThreadsSheetFilter.failed, l10n.thread_state_failed),
      (ThreadsSheetFilter.running, l10n.thread_state_running),
      (ThreadsSheetFilter.done, l10n.thread_state_done),
    ];
    final filtered = _filter == ThreadsSheetFilter.all
        ? active
        : all.where(_matches).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 12, 4),
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      l10n.threads_title,
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                ),
                if (canStop)
                  TextButton(
                    key: const Key('threads-stop-all'),
                    onPressed: _busy || running == 0
                        ? null
                        : () => _stopAll(running),
                    style: TextButton.styleFrom(foregroundColor: tokens.danger),
                    child: Text(l10n.threads_stop_all),
                  ),
              ],
            ),
          ),
          if (all.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 4, 24, 6),
              child: ThreadStateBar(threads: all),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
            child: Text(
              usage,
              key: const Key('threads-sheet-usage'),
              style: theme.textTheme.bodySmall?.copyWith(color: tokens.muted),
            ),
          ),
          if (all.isNotEmpty)
            SingleChildScrollView(
              key: ThreadsSheet.chipsKey,
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Row(
                children: [
                  for (final (filter, label) in chips)
                    if (filter == ThreadsSheetFilter.all || count(filter) > 0)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          key: ValueKey<String>(
                            'threads-filter-${filter.name}',
                          ),
                          label: Text('$label ${count(filter)}'),
                          selected: _filter == filter,
                          showCheckmark: false,
                          onSelected: (_) => setState(() => _filter = filter),
                        ),
                      ),
                ],
              ),
            ),
          for (final thread in filtered) row(thread),
          if (_filter == ThreadsSheetFilter.all)
            for (final card in _controller.kanbanThreads)
              KanbanThreadTile(
                thread: card,
                keyPrefix: 'thread-tile-kanban',
                contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                onTap: () => widget.onOpenKanban?.call(card),
              ),
          if (_filter == ThreadsSheetFilter.all && earlier.isNotEmpty) ...[
            ListTile(
              key: const Key('threads-earlier'),
              contentPadding: const EdgeInsets.symmetric(horizontal: 24),
              leading: const Icon(HermesIcons.history),
              title: Text(l10n.threads_earlier),
              subtitle: Text(l10n.threads_earlier_count(earlier.length)),
              trailing: Icon(
                _showEarlier ? HermesIcons.expandLess : HermesIcons.expandMore,
              ),
              onTap: () => setState(() => _showEarlier = !_showEarlier),
            ),
            if (_showEarlier)
              for (final thread in earlier) row(thread),
          ],
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
            child: OutlinedButton.icon(
              key: const Key('threads-pause'),
              onPressed: _busy
                  ? null
                  : () =>
                        _run(() => _controller.setPaused(!_controller.paused)),
              icon: Icon(
                _controller.paused ? HermesIcons.playArrow : HermesIcons.pause,
              ),
              label: Text(
                _controller.paused
                    ? l10n.threads_resume_new
                    : l10n.threads_pause_new,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
            child: Text(
              _controller.paused
                  ? l10n.threads_paused_gateway_wide
                  : l10n.threads_pause_gateway_wide,
              key: const Key('threads-pause-scope'),
              style: theme.textTheme.bodySmall?.copyWith(color: tokens.muted),
            ),
          ),
        ],
      ),
    );
  }
}
