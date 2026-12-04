import 'package:flutter/material.dart';

import '../chat_icons/chat_mark.dart';
import '../expressive/segmented_list.dart';
import '../expressive/shapes.dart';
import '../l10n/l10n.dart';
import '../models/agent_thread.dart';
import '../services/agent_threads_controller.dart';
import '../services/thread_wire.dart';
import '../theme/hermes_theme.dart';
import 'hermes_components.dart';
import 'inline_request_card.dart';
import 'thread_markdown.dart';
import 'thread_state.dart';
import 'turn_fold.dart';
import 'wavy_rail.dart';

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
            for (final (index, thread) in threads.indexed) ...[
              if (index > 0)
                Divider(
                  height: 1,
                  indent: 16,
                  endIndent: 16,
                  color: theme.colorScheme.outlineVariant,
                ),
              StartedThreadRow(
                key: ValueKey<String>('started-thread-${thread.id}'),
                thread: thread,
                now: now,
                onTap: open == null ? null : () => open(thread),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// One thread in the started card, drawn like a chat (canvas artboard 11):
/// the thread's own mark (its shape turns while it runs, and takes a badge
/// when it ends), its generated title in bold, then what it is doing now —
/// the worker's sentence for its current step over a small rail of that
/// step's calls — or, once finished, its result in one sentence. The state,
/// tool count and time close the row.
class StartedThreadRow extends StatefulWidget {
  const StartedThreadRow({
    required this.thread,
    required this.now,
    this.onTap,
    this.trailing,
    super.key,
  });

  final AgentThread thread;
  final DateTime now;
  final VoidCallback? onTap;

  /// Replaces the chevron (the Threads sheet's Stop).
  final Widget? trailing;

  static const titleKey = ValueKey<String>('started-thread-title');
  static const lineKey = ValueKey<String>('started-thread-line');
  static const railKey = ValueKey<String>('started-thread-rail');

  @override
  State<StartedThreadRow> createState() => _StartedThreadRowState();
}

class _StartedThreadRowState extends State<StartedThreadRow>
    with TickerProviderStateMixin {
  late final AnimationController _wave = AnimationController(
    vsync: this,
    duration: WavyRail.waveCycle,
  );
  late final AnimationController _crawl = AnimationController(
    vsync: this,
    duration: WavyRail.crawlCycle,
  );

  bool get _railShown {
    final step = widget.thread.step;
    return widget.thread.state == AgentThreadState.running &&
        step != null &&
        step.calls > 0;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncMotion();
  }

  @override
  void didUpdateWidget(StartedThreadRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncMotion();
  }

  void _syncMotion() {
    final move = _railShown && !MediaQuery.disableAnimationsOf(context);
    if (move) {
      if (!_wave.isAnimating) _wave.repeat();
      if (!_crawl.isAnimating) _crawl.repeat();
    } else {
      _wave.stop();
      _crawl.stop();
    }
  }

  @override
  void dispose() {
    _wave.dispose();
    _crawl.dispose();
    super.dispose();
  }

  /// The second line: what the thread is doing, or what it came to.
  String? _line(BuildContext context) {
    final thread = widget.thread;
    String? firstLine(String? text) {
      final flat = text?.trim().split('\n').first.trim() ?? '';
      return flat.isEmpty ? null : flat;
    }

    return switch (thread.state) {
      AgentThreadState.running =>
        thread.step?.text ??
            thread.runningPurpose ??
            (thread.title == null ? null : firstLine(thread.goal)),
      AgentThreadState.needsYou => firstLine(thread.pendingQuestion?.text),
      AgentThreadState.queued =>
        thread.title == null ? null : firstLine(thread.goal),
      _ => thread.resultLine ?? firstLine(thread.summary),
    };
  }

  Widget _rail(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final step = widget.thread.step!;
    final calls = step.calls.clamp(1, 8);
    final running = widget.thread.runningPurpose != null;
    if (calls == 1) {
      return RailWorm(
        color: scheme.primary,
        trackColor: scheme.outlineVariant,
        crawl: running ? _crawl : const AlwaysStoppedAnimation(0.5),
      );
    }
    Widget line(Color color) => Container(
      height: WavyRail.stroke,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(WavyRail.stroke / 2),
      ),
    );
    return SizedBox(
      height: WavyRail.height,
      child: Row(
        children: [
          for (var i = 0; i < calls; i++) ...[
            if (i > 0) const SizedBox(width: 4),
            Expanded(
              child: i == calls - 1 && running
                  ? RailSquiggle(color: scheme.primary, phase: _wave)
                  : Center(child: line(scheme.primary)),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final thread = widget.thread;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final title = thread.title ?? threadGoalLabel(context, thread.goal);
    final line = _line(context);
    final tokens = HermesTokens.of(context);
    final badge = switch (thread.state) {
      AgentThreadState.done => (Icons.check_rounded, scheme.primary),
      AgentThreadState.failed => (Icons.priority_high_rounded, scheme.error),
      AgentThreadState.stopped => (Icons.stop_rounded, tokens.muted),
      AgentThreadState.needsYou => (
        Icons.question_mark_rounded,
        tokens.warning,
      ),
      _ => null,
    };
    final meta = threadMetaLine(context, thread, now: widget.now);
    return Semantics(
      button: widget.onTap != null,
      label: [title, ?line, meta].join('. '),
      excludeSemantics: true,
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 8, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: SizedBox.square(
                  dimension: 40,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      ChatMark(
                        // The worker's stored session, so its icon is
                        // labelled and kept like a chat's.
                        sessionId:
                            thread.childSessionId ?? 'thread:${thread.id}',
                        // No title yet: nothing to label; the shape holds
                        // a glyph.
                        title: thread.title ?? '',
                        letterStyle: MarkStyle.unassigned,
                        letterIcon: Icons.call_split,
                        size: 40,
                        busy:
                            thread.state.isLive &&
                            !MediaQuery.disableAnimationsOf(context),
                      ),
                      if (badge case (final icon, final color))
                        Positioned(
                          right: -3,
                          bottom: -3,
                          child: Container(
                            key: ValueKey<String>('started-thread-badge-$icon'),
                            width: 18,
                            height: 18,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: scheme.surfaceContainerLow,
                                width: 2,
                              ),
                            ),
                            child: Icon(icon, size: 11, color: scheme.surface),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      key: StartedThreadRow.titleKey,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (line != null) ...[
                      const SizedBox(height: 4),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 250),
                        child: Text(
                          line,
                          key: ValueKey<String>('line:$line'),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                    if (_railShown)
                      Padding(
                        padding: const EdgeInsets.only(top: 8, bottom: 2),
                        child: SizedBox(
                          key: StartedThreadRow.railKey,
                          width: 150,
                          child: _rail(context),
                        ),
                      ),
                    const SizedBox(height: 4),
                    Text(
                      meta,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.outline,
                      ),
                    ),
                  ],
                ),
              ),
              if (widget.trailing != null)
                widget.trailing!
              else if (widget.onTap != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Icon(
                    Icons.chevron_right,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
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

  /// Sends a follow-up to the thread an entry belongs to, typed into the
  /// entry's inline field. `null` (a gateway that cannot continue threads)
  /// hides Continue.
  final ThreadFollowUp? onContinue;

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

/// Sends [text] as a follow-up to the thread of [entry].
typedef ThreadFollowUp = void Function(ThreadReportEntry entry, String text);

class _ReportEntry extends StatefulWidget {
  const _ReportEntry({
    required this.entry,
    this.onOpen,
    this.onContinue,
    super.key,
  });

  final ThreadReportEntry entry;
  final ValueChanged<ThreadReportEntry>? onOpen;
  final ThreadFollowUp? onContinue;

  @override
  State<_ReportEntry> createState() => _ReportEntryState();
}

class _ReportEntryState extends State<_ReportEntry> {
  /// Continue opens the follow-up field in the card (hmy-v3iy); there is no
  /// dialog.
  bool _composing = false;
  String? _sent;
  DateTime? _sentAt;

  void _send(ThreadFollowUp follow, String text) {
    follow(widget.entry, text);
    setState(() {
      _composing = false;
      _sent = text;
      _sentAt = DateTime.now();
    });
  }

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    final onOpen = widget.onOpen;
    final onContinue = widget.onContinue;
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
                    onPressed: () => setState(() => _composing = !_composing),
                    icon: const Icon(Icons.reply, size: 18),
                    label: Text(l10n.continue_label),
                  ),
              ],
            ),
          ],
          if (_sent case final String sent when !_composing) ...[
            const SizedBox(height: HermesSpacing.xs),
            ThreadRepliedLine(text: sent, at: _sentAt!),
            const SizedBox(height: HermesSpacing.sm),
          ],
          if (_composing && continueThread != null) ...[
            const SizedBox(height: HermesSpacing.xs),
            ThreadInlineReplyField(
              hint: l10n.thread_follow_up_hint,
              sendLabel: l10n.thread_follow_up_send,
              autofocus: true,
              onSend: (text) => _send(continueThread, text),
            ),
            const SizedBox(height: HermesSpacing.md),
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

  /// Answers the question with one of the thread's options, or with the
  /// text typed into the card's reply field. `null` (a gateway that cannot
  /// take replies) hides both.
  final ValueChanged<String>? onReply;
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
    // The owner's own reply from this device: "You replied · <time>" and
    // the reply, as the card shows it once sent (hmy-v3iy).
    final repliedHere =
        isQuestion &&
            record?.state == ThreadQuestionState.answered &&
            record?.answeredBy != ThreadAnsweredBy.coordinator
        ? record?.answeredAt
        : null;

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
            if (repliedHere != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: ThreadRepliedLine(
                  text: record!.answer ?? '',
                  at: repliedHere,
                ),
              )
            else if (outcome != null)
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
            if (reply != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: ThreadInlineReplyField(
                  hint: l10n.thread_reply_hint,
                  sendLabel: l10n.thread_reply_send,
                  onSend: reply,
                ),
              ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              children: [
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

/// A reply or follow-up typed straight into a thread card (hmy-v3iy), in
/// place of the dialog it used to open: a field with a send button that is
/// enabled once there is text. [onSend] gets the trimmed text, once per
/// send; the field then clears.
class ThreadInlineReplyField extends StatefulWidget {
  const ThreadInlineReplyField({
    super.key,
    required this.hint,
    required this.sendLabel,
    required this.onSend,
    this.autofocus = false,
  });

  final String hint;
  final String sendLabel;
  final ValueChanged<String> onSend;
  final bool autofocus;

  static const fieldKey = Key('thread-text-field');
  static const sendKey = Key('thread-text-send');

  @override
  State<ThreadInlineReplyField> createState() => _ThreadInlineReplyFieldState();
}

class _ThreadInlineReplyFieldState extends State<ThreadInlineReplyField> {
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

  void _send() {
    final text = _text.text.trim();
    if (text.isEmpty) return;
    _text.clear();
    widget.onSend(text);
  }

  @override
  Widget build(BuildContext context) {
    final ready = _text.text.trim().isNotEmpty;
    return TextField(
      key: ThreadInlineReplyField.fieldKey,
      controller: _text,
      autofocus: widget.autofocus,
      minLines: 1,
      maxLines: 5,
      textCapitalization: TextCapitalization.sentences,
      textInputAction: TextInputAction.send,
      onSubmitted: (_) => _send(),
      decoration: InputDecoration(
        hintText: widget.hint,
        suffixIcon: Padding(
          padding: const EdgeInsetsDirectional.only(end: 4),
          child: IconButton.filled(
            key: ThreadInlineReplyField.sendKey,
            tooltip: widget.sendLabel,
            onPressed: ready ? _send : null,
            icon: const Icon(Icons.arrow_forward_rounded, size: 20),
          ),
        ),
      ),
    );
  }
}

/// "You replied · `time`" and the reply, once a reply or follow-up typed in
/// a thread card was sent.
class ThreadRepliedLine extends StatelessWidget {
  const ThreadRepliedLine({super.key, required this.text, required this.at});

  final String text;
  final DateTime at;

  static const chipKey = Key('thread-replied');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InlineOutcomeChip(
          chipKey: chipKey,
          text: context.l10n.thread_replied_at(inlineDecidedAt(context, at)),
          tone: InlineOutcomeTone.positive,
          icon: Icons.check_rounded,
        ),
        if (text.trim().isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            '“${text.trim()}”',
            key: const Key('thread-replied-text'),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}
