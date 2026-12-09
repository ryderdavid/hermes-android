import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../models/agent_thread.dart';
import '../services/agent_threads_controller.dart';
import '../services/remote_files_client.dart';
import '../services/thread_view_controller.dart';
import '../services/turn_fold_pins.dart';
import '../theme/hermes_theme.dart';
import '../utils/chat_display_items.dart';
import '../utils/thread_display_items.dart';
import '../utils/thread_transcript.dart';
import '../utils/thread_worker_identity.dart';
import '../utils/tool_activity_summary.dart';
import '../widgets/activity_detail_sheet.dart';
import '../widgets/activity_row.dart';
import '../widgets/floating_composer.dart';
import '../widgets/live_step_card.dart';
import '../widgets/now_line.dart';
import '../widgets/thread_model_runs.dart';
import '../widgets/thread_checkpoint.dart';
import '../widgets/thread_state.dart';
import '../widgets/thread_steer_bar.dart';
import '../widgets/thread_tray.dart';
import '../widgets/thread_worker_header.dart';
import '../widgets/transcript_edge_fade.dart';
import '../widgets/turn_fold.dart';
import 'chat_screen.dart' show MessageBubble;
import '../widgets/approval_notice.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

/// One thread, full screen: the task the coordinator gave it, what it has
/// done, and the bar that steers, stops or continues it.
///
/// It is pushed over the parent chat, which stays mounted underneath, so
/// opening and closing it leaves the chat's draft, scroll position and
/// composer as they were. The view is read-only apart from the bar.
class ThreadScreen extends StatefulWidget {
  const ThreadScreen({
    required this.threads,
    required this.threadId,
    required this.chatTitle,
    required this.loadHistory,
    this.mediaFilesClient,
    this.pollInterval = const Duration(seconds: 2),
    super.key,
  });

  final AgentThreadsController threads;
  final String threadId;

  /// The parent chat's title, for "Thread of …".
  final String chatTitle;
  final ThreadHistoryPageLoader? loadHistory;
  final RemoteFilesDataSource Function()? mediaFilesClient;
  final Duration pollInterval;

  /// Opens [threadId] over the current route.
  static Future<void> open(
    BuildContext context, {
    required AgentThreadsController threads,
    required String threadId,
    required String chatTitle,
    required ThreadHistoryPageLoader? loadHistory,
    RemoteFilesDataSource Function()? mediaFilesClient,
  }) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ThreadScreen(
          threads: threads,
          threadId: threadId,
          chatTitle: chatTitle,
          loadHistory: loadHistory,
          mediaFilesClient: mediaFilesClient,
        ),
      ),
    );
  }

  @override
  State<ThreadScreen> createState() => _ThreadScreenState();
}

class _ThreadScreenState extends State<ThreadScreen>
    with WidgetsBindingObserver {
  late final ThreadViewController _view;
  final TurnFoldPins _foldPins = TurnFoldPins();
  final ScrollController _transcriptScroll = ScrollController();

  /// Focus of the steer field. The steer bar folds to one row while it does
  /// not have focus (chat-review-and-compose D8); a tap on the transcript
  /// that no row takes gives it up.
  final FocusNode _steerFocus = FocusNode();

  /// Measured height of the floating steer / follow-up input; the
  /// transcript pads its end by it so the last row scrolls clear of it.
  double _composerOverlayHeight = 0;

  /// Whether "Task from the coordinator" is open. Collapsed by default;
  /// held here so live updates and transcript rebuilds keep it.
  bool _taskExpanded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _view = ThreadViewController(
      threads: widget.threads,
      threadId: widget.threadId,
      loadHistory: widget.loadHistory,
      pollInterval: widget.pollInterval,
    )..setVisible(true);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Nothing is polled for a view nobody is looking at.
    _view.setVisible(state == AppLifecycleState.resumed);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _view.dispose();
    _transcriptScroll.dispose();
    _steerFocus.dispose();
    super.dispose();
  }

  /// The floating input changed height (a status line, a longer draft, the
  /// keyboard toggling the safe-area inset). The transcript's end padding
  /// follows it; a transcript at its end stays at its end.
  void _onComposerOverlaySize(Size size) {
    if (!mounted) return;
    if ((size.height - _composerOverlayHeight).abs() < 0.5) return;
    final position = _transcriptScroll.hasClients
        ? _transcriptScroll.position
        : null;
    final atEnd =
        position != null && position.maxScrollExtent - position.pixels <= 24;
    setState(() => _composerOverlayHeight = size.height);
    if (atEnd) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_transcriptScroll.hasClients) return;
        final position = _transcriptScroll.position;
        _transcriptScroll.jumpTo(position.maxScrollExtent);
      });
    }
  }

  /// A drag of the transcript folds a focused steer bar, as a tap does;
  /// automatic and nested scrolling leave it alone.
  bool _onTranscriptScrollStart(ScrollStartNotification notification) {
    if (isTranscriptDragStart(notification) && _steerFocus.hasFocus) {
      _steerFocus.unfocus();
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _view,
      builder: (context, _) => _build(context),
    );
  }

  Widget _build(BuildContext context) {
    final l10n = context.l10n;
    final thread = _view.thread;
    // The thread's generated title, named like a chat's, else its goal
    // (canvas artboard 10).
    final goal = thread?.title ?? threadGoalLabel(context, thread?.goal);
    final identity = thread == null ? null : threadWorkerIdentity(thread);

    return Scaffold(
      // Compact two-line header (approved mock thread-view-expressive-v2):
      // the goal, then the parent chat and the thread's state. Run details
      // live in the task disclosure at the top of the transcript.
      appBar: AppBar(
        leading: const BackButton(),
        titleSpacing: 0,
        toolbarHeight: ThreadWorkerTitle.toolbarHeightOf(context),
        title: Row(
          children: [
            // The thread's own mark, as in its chat's started marker.
            if (thread != null) ...[
              ThreadMark(
                key: const Key('thread-header-mark'),
                thread: thread,
                size: 40,
                badge: false,
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: ThreadWorkerTitle(
                goal: goal,
                parent: widget.chatTitle.trim().isEmpty
                    ? l10n.untitled_chat
                    : widget.chatTitle,
                state: thread?.state,
                worker: threadWorkerHeaderLine(context, identity),
              ),
            ),
          ],
        ),
      ),
      // The steer / follow-up input floats over the transcript like the
      // chat composer; the transcript pads its end by the input's measured
      // height. Both layers are keyed, so a layer added later cannot slide
      // into the input's slot and rebuild it (dropping focus and keyboard).
      body: HeaderNoticeArea(
        child: LayoutBuilder(
          builder: (context, viewport) => Stack(
            children: [
              Positioned.fill(
                key: const ValueKey<String>('thread-transcript-layer'),
                // A tap on the transcript folds the steer bar; rows and
                // selectable text win the tap first. The owner's own drag of
                // the transcript folds it too.
                child: GestureDetector(
                  key: const Key('thread-transcript-tap'),
                  onTap: _steerFocus.unfocus,
                  // Screen readers move focus themselves; no unlabelled action.
                  excludeFromSemantics: true,
                  child: NotificationListener<ScrollStartNotification>(
                    onNotification: _onTranscriptScrollStart,
                    child: _buildTranscript(context, thread, identity),
                  ),
                ),
              ),
              ChatHeaderEdgeFade(
                key: const ValueKey<String>('thread-header-fade-layer'),
                controller: _transcriptScroll,
              ),
              FloatingComposerLayer(
                key: const ValueKey<String>('thread-composer-layer'),
                onSizeChanged: _onComposerOverlaySize,
                child: KeyedSubtree(
                  key: const Key('thread-composer-overlay'),
                  child: ThreadSteerBar(
                    controller: widget.threads,
                    threadId: widget.threadId,
                    availableHeight: viewport.maxHeight,
                    focusNode: _steerFocus,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTranscript(
    BuildContext context,
    AgentThread? thread,
    ThreadWorkerIdentity? identity,
  ) {
    final l10n = context.l10n;
    final transcript = _view.transcript;
    final running = thread?.state.isLive ?? false;
    // What the worker said leads; runs of finished tool calls fold into one
    // row each, live and reopened alike (hmy-al2t).
    final items = compactThreadDisplayItems(
      transcript.displayItems(
        running: running,
        foldChoice: (turnId) => _foldPins[turnId],
      ),
      argsByToolCallId: toolCallArgsById(transcript.messages),
    );
    for (final fold in items.whereType<ChatTurnFold>()) {
      for (final alias in fold.aliases) {
        _foldPins.alias(alias, fold.id);
      }
    }
    final task = _view.task;
    final modelRuns = _view.modelRuns;
    final taskDetails = thread == null
        ? ''
        : threadMetaLine(
            context,
            thread,
            now: widget.threads.now,
            // A reported runtime names the model in its own lines, with
            // where it came from.
            withModel: identity == null,
            withState: false,
          );
    final workerDetails = threadWorkerDetailLines(context, identity);
    final live = _view.isLive;
    final status = _view.historyStatus;
    // While the tail stands in for the transcript, say which of "nothing yet",
    // "not available" and "failed" it is; they are different answers.
    final liveStatus = live ? _view.liveStatus : null;
    final shown = [
      for (final item in items)
        if (!(item is Map<String, dynamic> &&
            item[ThreadTranscript.taskMarker] == true))
          item,
    ];

    return ListView(
      key: const Key('thread-transcript'),
      controller: _transcriptScroll,
      padding: EdgeInsets.only(top: 8, bottom: 8 + _composerOverlayHeight),
      children: [
        // Reachable whenever there is an assignment, run details or a live
        // run; with no task it opens to the details, without task text. A
        // sparse worker with none of them shows no empty disclosure.
        if (task != null ||
            taskDetails.isNotEmpty ||
            workerDetails.isNotEmpty ||
            live)
          ThreadTaskDisclosure(
            task: task,
            details: taskDetails,
            workerDetails: workerDetails,
            live: live,
            expanded: _taskExpanded,
            onToggle: () => setState(() => _taskExpanded = !_taskExpanded),
          ),
        // Which model actually answered each model CLI run (artboard 32).
        if (modelRuns.isNotEmpty) ThreadModelRunsCard(runs: modelRuns),
        if (_view.tailTruncated)
          _Note(
            key: const Key('thread-tail-truncated'),
            icon: HermesIcons.history,
            text: l10n.thread_live_tail_truncated,
          ),
        if (status == ThreadHistoryStatus.partial)
          _Note(
            key: const Key('thread-history-partial'),
            icon: HermesIcons.historyToggleOff,
            text: l10n.thread_history_partial,
            onRetry: _view.retryHistory,
          ),
        for (final item in shown) _buildItem(context, item, transcript),
        // Between steps of a running thread, the pill the next step's card
        // grows from, as in the chat.
        if (live &&
            liveStatus == ThreadLiveStatus.available &&
            !shown.any((i) => i is ChatLiveStepItem && !i.folded))
          NowLine(
            key: const Key('thread-now-line'),
            state: NowLineState(
              startedAt: thread?.startedAt,
              toolCount: thread?.toolCount ?? 0,
            ),
            clock: () => widget.threads.now,
          ),
        if (liveStatus == ThreadLiveStatus.waiting && shown.isEmpty)
          const Padding(
            key: Key('thread-live-waiting'),
            padding: EdgeInsets.all(16),
            child: LinearProgressIndicator(),
          ),
        if (liveStatus == ThreadLiveStatus.unavailable)
          _Note(
            key: const Key('thread-live-unavailable'),
            icon: HermesIcons.visibilityOff,
            text: l10n.thread_live_unavailable,
            onRetry: _view.retryLive,
          ),
        if (liveStatus == ThreadLiveStatus.failed)
          _Note(
            key: const Key('thread-live-failed'),
            icon: HermesIcons.cloudOff,
            text: l10n.thread_live_failed,
            onRetry: _view.retryLive,
          ),
        if (status == ThreadHistoryStatus.loading)
          const Padding(
            padding: EdgeInsets.all(16),
            child: LinearProgressIndicator(),
          ),
        if (status == ThreadHistoryStatus.unavailable)
          _Note(
            key: const Key('thread-history-unavailable'),
            icon: HermesIcons.cloudOff,
            text: l10n.thread_history_unavailable,
            onRetry: thread?.childSessionId == null ? null : _view.retryHistory,
          ),
        if (shown.isEmpty &&
            (liveStatus == null || liveStatus == ThreadLiveStatus.available) &&
            status != ThreadHistoryStatus.loading &&
            status != ThreadHistoryStatus.unavailable)
          _Note(
            key: const Key('thread-empty'),
            icon: HermesIcons.hourglassEmpty,
            text: l10n.thread_no_activity_yet,
          ),
      ],
    );
  }

  Widget _buildItem(
    BuildContext context,
    Object? item,
    ThreadTranscript transcript,
  ) {
    if (item is ChatLiveStepItem) {
      return LiveStepCard(
        key: ValueKey<String>(item.id),
        item: item,
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        onOpenCall: (call) => showActivityDetailSheet(
          context,
          step: call,
          messages: transcript.messages,
        ),
      );
    }
    if (item is ChatTurnFold) {
      return TurnFoldLine(
        key: ValueKey<String>('turn-fold-${item.id}'),
        duration: item.duration,
        stepCount: item.stepCount,
        failureCount: item.failureCount,
        unfolded: item.unfolded,
        onTap: () => setState(() => _foldPins.pin(item.id, !item.unfolded)),
      );
    }
    if (item is ChatActivityStep) {
      void open() => showActivityDetailSheet(
        context,
        step: item,
        messages: transcript.messages,
      );
      final key = ValueKey<String>('activity-${item.id}');
      return item.isReasoning
          ? ActivityRow.reasoning(
              key: key,
              headline: item.reasoningHeadline,
              running: item.isRunning,
              onTap: open,
            )
          : ActivityRow.tool(key: key, activity: item.activity!, onTap: open);
    }
    if (item is ChatActivityGroupItem) {
      return ActivityRow.group(
        key: ValueKey<String>('activity-${item.id}'),
        first: item.steps.first.activity!,
        count: item.steps.length,
        onTap: () => showActivityDetailSheet(
          context,
          group: item,
          messages: transcript.messages,
        ),
      );
    }
    if (item is ThreadToolRunItem) {
      final l10n = context.l10n;
      return ActivityRow(
        key: ValueKey<String>('activity-${item.id}'),
        icon: HermesIcons.build,
        label: l10n.thread_tool_run(item.steps.length),
        kindLabel: l10n.thread_tool_run_kind,
        onTap: () => showActivityDetailSheet(
          context,
          group: item.group,
          groupTitle: l10n.thread_tool_run_kind,
          messages: transcript.messages,
        ),
      );
    }
    if (item is ThreadCheckpointItem) {
      return ThreadCheckpointCard(
        key: ValueKey<String>(item.id),
        item: item,
        onShowDetails: () => showActivityDetailSheet(
          context,
          step: item.step,
          messages: transcript.messages,
        ),
      );
    }
    if (item is ChatProcessCompleteItem) {
      return ProcessCompleteRow(key: ValueKey<String>(item.id), item: item);
    }
    if (item is Map<String, dynamic>) {
      return MessageBubble(
        content: (item['_display_content'] as String?) ?? '',
        isUser: item['role'] == 'user',
        metadata: item,
        mediaFilesClient: widget.mediaFilesClient,
      );
    }
    return const SizedBox.shrink();
  }
}

/// A plain line that says what the view could not show.
class _Note extends StatelessWidget {
  const _Note({
    required this.icon,
    required this.text,
    this.onRetry,
    super.key,
  });

  final IconData icon;
  final String text;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = HermesTokens.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 8, 16, 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: tokens.muted),
          const SizedBox(width: HermesSpacing.md),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodySmall?.copyWith(color: tokens.muted),
            ),
          ),
          if (onRetry != null)
            TextButton(onPressed: onRetry, child: Text(context.l10n.retry)),
        ],
      ),
    );
  }
}
