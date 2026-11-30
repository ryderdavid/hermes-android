import 'package:flutter/material.dart';

import '../expressive/segmented_list.dart';
import '../l10n/l10n.dart';
import '../models/agent_thread.dart';
import '../services/agent_threads_controller.dart';
import '../services/thread_wire.dart';
import '../theme/hermes_theme.dart';
import 'hermes_components.dart';
import 'thread_markdown.dart';
import 'thread_state.dart';
import 'turn_fold.dart';

const _cardMargin = EdgeInsets.symmetric(horizontal: 16, vertical: 4);

/// The card a coordinator turn leaves when it starts threads: one row per
/// thread, each showing that thread's current state.
class ThreadsStartedCard extends StatelessWidget {
  const ThreadsStartedCard({
    required this.threads,
    required this.now,
    this.onOpenThread,
    super.key,
  });

  final List<AgentThread> threads;
  final DateTime now;

  /// `null` when the gateway cannot open threads; rows are then plain.
  final ValueChanged<AgentThread>? onOpenThread;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final open = onOpenThread;
    return Card(
      margin: _cardMargin,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
              child: Row(
                children: [
                  Icon(
                    Icons.call_split,
                    size: 18,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      context.l10n.threads_started(threads.length),
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                ],
              ),
            ),
            for (final thread in threads)
              ListTile(
                key: ValueKey<String>('started-thread-${thread.id}'),
                dense: true,
                leading: ThreadStateIcon(thread.state, expressiveRunning: true),
                title: Text(
                  threadGoalLabel(context, thread.goal),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(threadMetaLine(context, thread, now: now)),
                trailing: open == null ? null : const Icon(Icons.chevron_right),
                onTap: open == null ? null : () => open(thread),
              ),
          ],
        ),
      ),
    );
  }
}

/// A finished thread's report: goal and outcome, tool count and duration,
/// the summary, and the actions to open or continue the thread.
///
/// Drawn with the app's native card ([HermesCard]) and laid out like the
/// activity cards: the goal with a [StatusChip] for the outcome, the metrics
/// in a muted line below, then the summary and the actions. A failed thread
/// tints its card. A report of several threads is a [SegmentedListGroup] of
/// such cards, one per thread.
class ThreadReportCard extends StatelessWidget {
  const ThreadReportCard({
    required this.report,
    this.onOpenThread,
    this.onContinue,
    super.key,
  });

  final ThreadReportAnnotation report;

  /// Opens the thread an entry belongs to. `null` hides Open thread.
  final ValueChanged<ThreadReportEntry>? onOpenThread;

  /// Continues the thread an entry belongs to. `null` (a gateway that cannot
  /// continue threads) hides Continue.
  final ValueChanged<ThreadReportEntry>? onContinue;

  @override
  Widget build(BuildContext context) {
    final cards = [
      for (final (index, entry) in report.entries.indexed)
        _ReportEntry(
          key: ValueKey<String>('thread-report-entry-$index'),
          entry: entry,
          onOpen: onOpenThread,
          // An early failure warning is not a finished thread yet.
          onContinue: report.earlyFailure ? null : onContinue,
        ),
    ];
    return Padding(
      padding: _cardMargin,
      child: cards.length == 1
          ? cards.single
          : SegmentedListGroup(children: cards),
    );
  }
}

class _ReportEntry extends StatelessWidget {
  const _ReportEntry({
    required this.entry,
    this.onOpen,
    this.onContinue,
    super.key,
  });

  final ThreadReportEntry entry;
  final ValueChanged<ThreadReportEntry>? onOpen;
  final ValueChanged<ThreadReportEntry>? onContinue;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final tokens = HermesTokens.of(context);
    final goal = threadGoalLabel(context, entry.goal);
    final (icon, status, outcome, title) = ThreadOutcome.succeeded(entry.status)
        ? (
            Icons.task_alt,
            HermesStatus.completed,
            l10n.thread_state_done,
            l10n.thread_report_finished(goal),
          )
        : ThreadOutcome.stopped(entry.status)
        ? (
            Icons.stop_circle_outlined,
            HermesStatus.idle,
            l10n.thread_state_stopped,
            l10n.thread_report_stopped(goal),
          )
        : (
            Icons.error_outline,
            HermesStatus.failed,
            l10n.thread_state_failed,
            l10n.thread_report_failed(goal),
          );
    final seconds = entry.durationSeconds;
    final metaParts = [
      if ((entry.toolCount ?? 0) > 0) l10n.thread_tools_count(entry.toolCount!),
      if (seconds != null)
        formatTurnDuration(
          context,
          Duration(milliseconds: (seconds * 1000).round()),
        ),
    ];
    // No break inside a segment: a wrap splits at the separator only.
    final meta = metaParts
        .map((part) => part.replaceAll(' ', '\u00a0'))
        .join(' · ');
    final summary = entry.summary?.trim() ?? '';
    // Both actions address a thread; an entry whose thread is not known
    // (a legacy turn, nothing in the roster to match) offers neither.
    final known = entry.subagentId != null;
    final open = known ? onOpen : null;
    final continueThread = known ? onContinue : null;
    final hasActions = open != null || continueThread != null;

    return HermesCard(
      // Like the activity cards, only a thread that broke is tinted.
      status: status == HermesStatus.failed ? status : null,
      padding: EdgeInsets.fromLTRB(
        HermesSpacing.lg,
        HermesSpacing.md,
        HermesSpacing.lg,
        hasActions ? HermesSpacing.xs : HermesSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // One spoken header: "<goal> · finished, 12 tools · 4m 0s".
          Semantics(
            container: true,
            label: [
              title,
              if (metaParts.isNotEmpty) metaParts.join(' · '),
            ].join(', '),
            child: ExcludeSemantics(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: Icon(
                      icon,
                      size: 18,
                      color: tokens.colorForStatus(status),
                    ),
                  ),
                  const SizedBox(width: HermesSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          goal,
                          key: const Key('thread-report-title'),
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: tokens.onSurface,
                          ),
                        ),
                        if (meta.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              meta,
                              key: const Key('thread-report-meta'),
                              style: tokens.typography.label.copyWith(
                                color: tokens.muted,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: HermesSpacing.sm),
                  StatusChip(status: status, label: outcome),
                ],
              ),
            ),
          ),
          const SizedBox(height: HermesSpacing.sm),
          SelectionArea(
            child: summary.isEmpty
                ? Text(
                    l10n.thread_report_no_summary,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: tokens.muted,
                    ),
                  )
                // Workers report in Markdown. Only a well-formed head is
                // parsed, then bounded, so the card stays compact and fast
                // without raw syntax at the cut; Show full report expands
                // it in place, and Select all copies the whole report.
                : _ReportSummary(summary: summary),
          ),
          if (hasActions) ...[
            const SizedBox(height: HermesSpacing.xs),
            Wrap(
              spacing: HermesSpacing.xs,
              children: [
                if (open != null)
                  TextButton.icon(
                    key: const Key('thread-report-open'),
                    onPressed: () => open(entry),
                    icon: const Icon(Icons.open_in_new, size: 18),
                    label: Text(l10n.thread_open),
                  ),
                if (continueThread != null)
                  TextButton.icon(
                    key: const Key('thread-report-continue'),
                    onPressed: () => continueThread(entry),
                    icon: const Icon(Icons.reply, size: 18),
                    label: Text(l10n.continue_label),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// A report's Markdown summary: a bounded preview with, only when the
/// preview hides part of the report, a Show full report disclosure that
/// expands the whole report in place (and Show less to fold it back).
///
/// The preview parses only a bounded head; the whole report is parsed only
/// once the user expands it. Whether anything is hidden comes from the
/// preview itself: a source cut before parsing, or a head that wraps past
/// the line budget at the card's width.
class _ReportSummary extends StatefulWidget {
  const _ReportSummary({required this.summary});

  final String summary;

  /// The preview's height in body lines.
  static const maxLines = 16;

  @override
  State<_ReportSummary> createState() => _ReportSummaryState();
}

class _ReportSummaryState extends State<_ReportSummary> {
  bool _clipped = false;
  bool _expanded = false;

  @override
  void didUpdateWidget(_ReportSummary oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.summary != widget.summary) {
      // A new report is measured afresh, folded.
      _expanded = false;
      _clipped = false;
    }
  }

  void _onClippedChanged(bool clipped) {
    if (!mounted || _expanded || clipped == _clipped) return;
    setState(() => _clipped = clipped);
  }

  void _toggle() {
    final collapsing = _expanded;
    setState(() => _expanded = !_expanded);
    if (!collapsing) return;
    // Folding a long report can leave its start above the viewport; bring
    // it back so the reader is not dropped into later content.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || Scrollable.maybeOf(context) == null) return;
      Scrollable.ensureVisible(
        context,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtStart,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final body = _expanded
        ? ThreadMarkdown(
            key: const Key('thread-report-summary'),
            data: widget.summary,
          )
        : ThreadMarkdown(
            key: const Key('thread-report-summary'),
            data: widget.summary,
            maxLines: _ReportSummary.maxLines,
            onClippedChanged: _onClippedChanged,
          );
    final label = _expanded
        ? l10n.thread_report_show_less
        : l10n.thread_report_show_full;
    // One shape whether or not the disclosure shows: the disclosure appears
    // a frame after the preview measures itself, and moving the Markdown
    // then would remount it and drop it from the selection.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        body,
        // Outside the selection: the label is a control, not report text.
        if (_clipped || _expanded)
          SelectionContainer.disabled(
            // One node: the button, with its expanded state.
            child: MergeSemantics(
              child: Semantics(
                expanded: _expanded,
                child: TextButton.icon(
                  key: const Key('thread-report-expand'),
                  onPressed: _toggle,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: HermesSpacing.sm,
                    ),
                  ),
                  icon: Icon(
                    _expanded ? Icons.expand_less : Icons.expand_more,
                    size: 18,
                  ),
                  label: Text(label),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// A thread speaking to the main chat mid-run: an update, or a question
/// that waits for an answer.
///
/// An open question uses the emphasised container and offers Reply and Let
/// coordinator decide. Once it is answered, expired or otherwise closed the
/// card records how, and the actions go.
class ThreadMessageCard extends StatelessWidget {
  const ThreadMessageCard({
    required this.message,
    this.question,
    this.goal,
    this.onOpenThread,
    this.onReply,
    this.onLetCoordinatorDecide,
    super.key,
  });

  final ThreadMessageAnnotation message;

  /// How the question stands. Ignored for an update.
  final ThreadQuestionRecord? question;

  /// The thread's goal when the message itself does not carry it.
  final String? goal;
  final VoidCallback? onOpenThread;

  /// Answers the question. Called with one of the thread's options, or with
  /// `null` to ask the user for free text. `null` (a gateway that cannot
  /// take replies) hides the action.
  final ValueChanged<String?>? onReply;
  final VoidCallback? onLetCoordinatorDecide;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = HermesTokens.of(context);
    final isQuestion = message.isQuestion;
    final record = question;
    final pending = isQuestion && record?.state == ThreadQuestionState.pending;
    final emphasised = isQuestion && (record?.isOpen ?? false);
    final foreground = emphasised ? scheme.onTertiaryContainer : null;
    final name = threadGoalLabel(context, message.goal ?? goal);
    final reply = pending ? onReply : null;
    final decide = pending ? onLetCoordinatorDecide : null;
    final open = onOpenThread;
    final merged = message.mergedCount;

    final outcome = !isQuestion || record == null
        ? null
        : switch (record.state) {
            ThreadQuestionState.pending => null,
            ThreadQuestionState.deciding => l10n.thread_question_deciding,
            ThreadQuestionState.answered => switch ((
              record.answeredBy,
              record.answer,
            )) {
              (ThreadAnsweredBy.coordinator, final answer?) =>
                l10n.thread_question_answered_by_coordinator(answer),
              (ThreadAnsweredBy.coordinator, null) =>
                l10n.thread_question_answered_coordinator_plain,
              (_, final answer?) => l10n.thread_question_answered_by_you(
                answer,
              ),
              (_, null) => l10n.thread_question_answered,
            },
            ThreadQuestionState.expired => l10n.thread_question_expired,
            ThreadQuestionState.cancelled => l10n.thread_question_cancelled,
            ThreadQuestionState.closed => l10n.thread_question_closed,
          };

    return Card(
      margin: _cardMargin,
      color: emphasised ? scheme.tertiaryContainer : null,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isQuestion ? Icons.help_outline : Icons.campaign_outlined,
                  size: 18,
                  color: foreground ?? scheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isQuestion
                        ? l10n.thread_question_title(name)
                        : l10n.thread_update_title(name),
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: foreground,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            SelectionArea(
              child: Text(
                message.text,
                style: theme.textTheme.bodyMedium?.copyWith(color: foreground),
              ),
            ),
            if (merged != null && merged > 1)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  l10n.thread_updates_merged(merged),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: tokens.muted,
                  ),
                ),
              ),
            if (outcome != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  outcome,
                  key: const Key('thread-question-outcome'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: foreground ?? tokens.muted,
                  ),
                ),
              ),
            if (reply != null && message.options.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Wrap(
                  spacing: 8,
                  children: [
                    for (final option in message.options)
                      ActionChip(
                        label: Text(option),
                        onPressed: () => reply(option),
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              children: [
                if (reply != null)
                  FilledButton.tonal(
                    onPressed: () => reply(null),
                    child: Text(l10n.thread_reply),
                  ),
                if (decide != null)
                  TextButton(
                    onPressed: decide,
                    style: foreground == null
                        ? null
                        : TextButton.styleFrom(foregroundColor: foreground),
                    child: Text(l10n.thread_let_coordinator_decide),
                  ),
                if (open != null)
                  TextButton(
                    onPressed: open,
                    style: foreground == null
                        ? null
                        : TextButton.styleFrom(foregroundColor: foreground),
                    child: Text(l10n.thread_open),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Asks for one piece of text: a reply to a thread, or a follow-up for one.
/// Resolves to the trimmed text, or `null` when cancelled.
Future<String?> showThreadTextDialog(
  BuildContext context, {
  required String title,
  required String hint,
  required String sendLabel,
  String? body,
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _ThreadTextDialog(
      title: title,
      hint: hint,
      sendLabel: sendLabel,
      body: body,
    ),
  );
}

class _ThreadTextDialog extends StatefulWidget {
  const _ThreadTextDialog({
    required this.title,
    required this.hint,
    required this.sendLabel,
    this.body,
  });

  final String title;
  final String hint;
  final String sendLabel;
  final String? body;

  @override
  State<_ThreadTextDialog> createState() => _ThreadTextDialogState();
}

class _ThreadTextDialogState extends State<_ThreadTextDialog> {
  final _text = TextEditingController();

  @override
  void initState() {
    super.initState();
    _text.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = _text.text.trim();
    return AlertDialog(
      title: Text(widget.title, maxLines: 2, overflow: TextOverflow.ellipsis),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.body case final body?) ...[
            Flexible(child: SingleChildScrollView(child: Text(body))),
            const SizedBox(height: 16),
          ],
          TextField(
            key: const Key('thread-text-field'),
            controller: _text,
            autofocus: true,
            minLines: 1,
            maxLines: 5,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(hintText: widget.hint),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.l10n.cancel),
        ),
        FilledButton(
          key: const Key('thread-text-send'),
          onPressed: text.isEmpty
              ? null
              : () => Navigator.of(context).pop(text),
          child: Text(widget.sendLabel),
        ),
      ],
    );
  }
}
