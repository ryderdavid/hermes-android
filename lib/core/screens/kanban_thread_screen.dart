import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../services/agent_threads_controller.dart';
import '../services/thread_wire.dart';
import '../theme/hermes_theme.dart';
import '../widgets/hermes_components.dart';
import '../widgets/kanban_thread_row.dart';
import '../widgets/thread_markdown.dart';
import '../widgets/approval_notice.dart';
import '../expressive/loading.dart';

/// A chat-launched Kanban card, read only (hmy-sjz.4, approved mock
/// kanban-in-chat-threads-v1): its status, the latest update or why it is
/// blocked, the worker's transcript when the gateway has one, and its runs
/// in a collapsed history.
///
/// There is no composer, Steer or Stop: a card is driven from the board.
class KanbanThreadScreen extends StatefulWidget {
  const KanbanThreadScreen({
    required this.threads,
    required this.threadKey,
    required this.chatTitle,
    super.key,
  });

  final AgentThreadsController threads;

  /// [KanbanThread.key] of the card.
  final String threadKey;
  final String chatTitle;

  static Future<void> open(
    BuildContext context, {
    required AgentThreadsController threads,
    required String threadKey,
    required String chatTitle,
  }) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => KanbanThreadScreen(
          threads: threads,
          threadKey: threadKey,
          chatTitle: chatTitle,
        ),
      ),
    );
  }

  static const readOnlyKey = Key('kanban-read-only');
  static const updateKey = Key('kanban-update');
  static const transcriptKey = Key('kanban-transcript');
  static const historyKey = Key('kanban-run-history');
  static const noRunKey = Key('kanban-no-run');
  static const noTranscriptKey = Key('kanban-no-transcript');

  @override
  State<KanbanThreadScreen> createState() => _KanbanThreadScreenState();
}

class _KanbanThreadScreenState extends State<KanbanThreadScreen> {
  KanbanTranscriptSnapshot? _transcript;
  int? _loadedRun;
  bool _loading = false;
  bool _reloadPending = false;
  bool _failed = false;

  /// The card read this view last acted on. The controller also notifies
  /// for delegate events, which say nothing new about this card (hmy-qo5).
  late int _seenGeneration;

  @override
  void initState() {
    super.initState();
    _seenGeneration = widget.threads.kanbanGeneration;
    widget.threads.addListener(_onThreads);
    _loadTranscript();
  }

  @override
  void dispose() {
    widget.threads.removeListener(_onThreads);
    super.dispose();
  }

  KanbanThread? get _thread => widget.threads.kanbanThread(widget.threadKey);

  void _onThreads() {
    if (!mounted) return;
    setState(() {});
    final generation = widget.threads.kanbanGeneration;
    if (generation == _seenGeneration) return;
    _seenGeneration = generation;
    // A new read of the cards: a new run, or a running one with new
    // replies, is read again. The poll bounds how often.
    final run = _thread?.transcriptRun;
    if (run != null && (run.runId != _loadedRun || run.status == 'running')) {
      _loadTranscript();
    }
  }

  Future<void> _loadTranscript() async {
    final thread = _thread;
    final run = thread?.transcriptRun;
    if (thread == null || run == null) return;
    if (_loading) {
      // A read that started before this card read may miss it.
      _reloadPending = true;
      return;
    }
    setState(() => _loading = true);
    try {
      final snapshot = await widget.threads.kanbanTranscript(
        thread,
        runId: run.runId,
      );
      if (!mounted) return;
      setState(() {
        _transcript = snapshot;
        _loadedRun = run.runId;
        _failed = false;
      });
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
    if (_reloadPending && mounted) {
      _reloadPending = false;
      await _loadTranscript();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final tokens = HermesTokens.of(context);
    final thread = _thread;
    final chat = widget.chatTitle.trim().isEmpty
        ? l10n.untitled_chat
        : widget.chatTitle;
    return Scaffold(
      appBar: AppBar(
        leading: const BackButton(),
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              thread?.title ?? l10n.kanban_badge,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              l10n.thread_of_chat(chat),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(color: tokens.muted),
            ),
          ],
        ),
      ),
      body: HeaderNoticeArea(
        child: thread == null
            ? const SizedBox.shrink()
            : SelectionArea(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                  children: [
                    Row(
                      children: [
                        KanbanStateIcon(thread.status, size: 14),
                        const SizedBox(width: 8),
                        Text(
                          kanbanStatusLabel(context, thread.status),
                          style: theme.textTheme.labelLarge,
                        ),
                        const SizedBox(width: 8),
                        const KanbanBadge(),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l10n.kanban_read_only,
                      key: KanbanThreadScreen.readOnlyKey,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: tokens.muted,
                      ),
                    ),
                    const SizedBox(height: 16),
                    ..._updateSection(context, thread),
                    ..._transcriptSection(context, thread),
                    if (thread.runs.isNotEmpty) _history(context, thread),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _heading(BuildContext context, String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Semantics(
      header: true,
      child: Text(text, style: Theme.of(context).textTheme.titleSmall),
    ),
  );

  List<Widget> _updateSection(BuildContext context, KanbanThread thread) {
    final l10n = context.l10n;
    if (thread.status == KanbanThreadStatus.queued && thread.runs.isEmpty) {
      return [
        HermesCard(
          key: KanbanThreadScreen.noRunKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _heading(context, l10n.kanban_no_run_yet),
              Text(l10n.kanban_no_run_yet_body),
            ],
          ),
        ),
        const SizedBox(height: 16),
      ];
    }
    final update = thread.update;
    if (update == null) return const [];
    final blocked = thread.status == KanbanThreadStatus.blocked;
    return [
      HermesCard(
        key: KanbanThreadScreen.updateKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _heading(
              context,
              blocked ? l10n.kanban_why_blocked : l10n.kanban_latest_update,
            ),
            ThreadMarkdown(data: update),
          ],
        ),
      ),
      const SizedBox(height: 16),
    ];
  }

  List<Widget> _transcriptSection(BuildContext context, KanbanThread thread) {
    final l10n = context.l10n;
    final run = thread.transcriptRun;
    if (run == null && thread.runs.isEmpty) return const [];
    final transcript = _transcript;
    final Widget body;
    if (run == null || (transcript != null && !transcript.available)) {
      body = Text(
        l10n.kanban_no_transcript,
        key: KanbanThreadScreen.noTranscriptKey,
      );
    } else if (_failed && transcript == null) {
      body = Text(l10n.kanban_transcript_failed);
    } else if (transcript == null) {
      body = const Center(child: ExpressiveLoadingIndicator());
    } else if (transcript.replies.isEmpty) {
      body = Text(
        l10n.kanban_no_transcript,
        key: KanbanThreadScreen.noTranscriptKey,
      );
    } else {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final reply in transcript.replies)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: ThreadMarkdown(data: reply),
            ),
        ],
      );
    }
    return [
      HermesCard(
        key: KanbanThreadScreen.transcriptKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [_heading(context, l10n.kanban_run_transcript), body],
        ),
      ),
      const SizedBox(height: 16),
    ];
  }

  Widget _history(BuildContext context, KanbanThread thread) {
    final l10n = context.l10n;
    final tokens = HermesTokens.of(context);
    final total = thread.runsTotal > thread.runs.length
        ? thread.runsTotal
        : thread.runs.length;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        key: KanbanThreadScreen.historyKey,
        title: Text(l10n.kanban_run_history),
        children: [
          for (final (index, run) in thread.runs.indexed)
            ListTile(
              key: ValueKey<String>('kanban-run-${run.runId}'),
              title: Text(
                l10n.kanban_run_label(
                  total - index,
                  _runStatusLabel(context, run),
                ),
              ),
              subtitle: run.summary == null
                  ? null
                  : Text(
                      run.summary!,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: tokens.muted),
                    ),
            ),
        ],
      ),
    );
  }

  String _runStatusLabel(BuildContext context, KanbanThreadRun run) {
    final l10n = context.l10n;
    // The board's run statuses (hmy-ceq). A released or reclaimed run gave
    // its claim back and the card returned to the queue. A status this
    // build does not know is not guessed at.
    return switch (run.status) {
      'running' => l10n.kanban_status_running,
      'done' => l10n.kanban_status_done,
      'blocked' => l10n.kanban_status_blocked,
      'crashed' => l10n.kanban_run_interrupted,
      'failed' || 'gave_up' || 'spawn_failed' => l10n.kanban_run_failed,
      'timed_out' => l10n.kanban_run_timed_out,
      'released' || 'reclaimed' => l10n.kanban_run_released,
      _ => l10n.kanban_run_unknown,
    };
  }
}
