import 'package:material_ui/material_ui.dart';

import '../chat_icons/chat_mark.dart';
import '../expressive/shapes.dart';
import '../l10n/l10n.dart';
import '../models/agent_thread.dart';
import '../services/agent_threads_controller.dart';
import '../services/thread_wire.dart';
import '../theme/hermes_theme.dart';
import 'inline_request_card.dart';
import 'thread_markdown.dart';
import 'thread_state.dart';
import 'thread_tray.dart';
import 'turn_fold.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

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
                    HermesIcons.callSplit,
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
/// the worker's sentence for its current step — or, once finished, its
/// result in one sentence. No rail: a running thread shows it is alive by
/// its mark turning slowly. The state,
/// tool count and time close the row.
class StartedThreadRow extends StatelessWidget {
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

  /// The second line: what the thread is doing, or what it came to.
  String? _line(BuildContext context) {
    String? firstLine(String? text) {
      final flat = text?.trim().split('\n').first.trim() ?? '';
      return flat.isEmpty ? null : flat;
    }

    return switch (thread.state) {
      AgentThreadState.running =>
        thread.currentAction(now) ??
            (thread.title == null ? null : firstLine(thread.goal)),
      AgentThreadState.needsYou => firstLine(thread.pendingQuestion?.text),
      AgentThreadState.queued =>
        thread.title == null ? null : firstLine(thread.goal),
      _ => thread.resultLine ?? firstLine(thread.summary),
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final title = thread.title ?? threadGoalLabel(context, thread.goal);
    final line = _line(context);
    final tokens = HermesTokens.of(context);
    final badge = switch (thread.state) {
      AgentThreadState.done => (HermesIcons.check, scheme.primary),
      AgentThreadState.failed => (HermesIcons.priorityHigh, scheme.error),
      AgentThreadState.stopped => (HermesIcons.stopFill, tokens.muted),
      AgentThreadState.needsYou => (HermesIcons.questionMark, tokens.warning),
      _ => null,
    };
    final meta = threadMetaLine(context, thread, now: now);
    return Semantics(
      button: onTap != null,
      label: [title, ?line, meta].join('. '),
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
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
                        letterIcon: HermesIcons.callSplit,
                        size: 40,
                        // A shape that turns like the loading indicator
                        // takes its colour, so it shows on the tray
                        // (hmy-5bvf).
                        colors: thread.state.isLive
                            ? HermesProgressRoles.runningMark(
                                Theme.of(context).colorScheme,
                              )
                            : null,
                        // A running thread's shape turns slowly.
                        motion:
                            thread.state.isLive &&
                                !MediaQuery.disableAnimationsOf(context)
                            ? MarkMotion.turn
                            : MarkMotion.none,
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
              if (trailing != null)
                trailing!
              else if (onTap != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Icon(
                    HermesIcons.chevronRight,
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

/// A turn's thread reports, folded (canvas artboard 30).
///
/// A batch arrives as one line: "N thread reports · all done" (or the mix
/// of outcomes) with a state bar, its longest run time and a chevron. Tap it
/// to list the threads, one line each; tap a thread for a five-line summary
/// with Open thread and Continue. A single report is one line already: its
/// goal, opening straight to the summary. What the user opened stays open
/// while the chat scrolls: the choices live in a map keyed by [id], like
/// [ThreadGroupMarker]'s.
class ThreadReportCard extends StatefulWidget {
  const ThreadReportCard({
    required this.report,
    this.id,
    this.onOpenThread,
    this.onContinue,
    this.initiallyOpen = false,
    super.key,
  });

  final ThreadReportAnnotation report;

  /// The chat item's id, which keys the fold choices; null keeps them for
  /// this widget's life only.
  final String? id;

  /// Opens the thread an entry belongs to. `null` hides Open thread.
  final ValueChanged<ThreadReportEntry>? onOpenThread;

  /// Sends a follow-up to the thread an entry belongs to, typed into the
  /// entry's inline field. `null` (a gateway that cannot continue threads)
  /// hides Continue.
  final ThreadFollowUp? onContinue;

  /// Starts with the batch listed and, for a single report, its summary
  /// shown (when nothing was chosen for [id] yet).
  final bool initiallyOpen;

  static const headerKey = Key('thread-report-header');

  /// The fold choices by item id: whether the batch is listed, and which
  /// entry's summary is open.
  static final Map<String, bool> _listed = {};
  static final Map<String, int?> _openEntry = {};

  @visibleForTesting
  static void resetFoldChoices() {
    _listed.clear();
    _openEntry.clear();
  }

  @override
  State<ThreadReportCard> createState() => _ThreadReportCardState();
}

/// Sends [text] as a follow-up to the thread of [entry].
typedef ThreadFollowUp = void Function(ThreadReportEntry entry, String text);

enum _Outcome { done, stopped, failed }

_Outcome _outcomeOf(ThreadReportEntry entry) =>
    ThreadOutcome.succeeded(entry.status)
    ? _Outcome.done
    : ThreadOutcome.stopped(entry.status)
    ? _Outcome.stopped
    : _Outcome.failed;

class _ThreadReportCardState extends State<ThreadReportCard> {
  bool _localListed = false;
  int? _localEntry;

  String? get _key => widget.id;
  bool get _single => widget.report.entries.length == 1;

  @override
  void initState() {
    super.initState();
    if (widget.initiallyOpen) {
      _localListed = true;
      _localEntry = _single ? 0 : null;
      final key = _key;
      if (key != null) {
        ThreadReportCard._listed.putIfAbsent(key, () => true);
        if (_single) ThreadReportCard._openEntry.putIfAbsent(key, () => 0);
      }
    }
  }

  bool get _isListed {
    final key = _key;
    return key == null
        ? _localListed
        : ThreadReportCard._listed[key] ?? _localListed;
  }

  int? get _entryOpen {
    final key = _key;
    if (key == null) return _localEntry;
    return ThreadReportCard._openEntry.containsKey(key)
        ? ThreadReportCard._openEntry[key]
        : _localEntry;
  }

  void _toggleList() => setState(() {
    final next = !_isListed;
    _localListed = next;
    if (_single) _localEntry = next ? 0 : null;
    final key = _key;
    if (key != null) {
      ThreadReportCard._listed[key] = next;
      if (_single) ThreadReportCard._openEntry[key] = next ? 0 : null;
    }
  });

  void _toggleEntry(int index) => setState(() {
    final next = _entryOpen == index ? null : index;
    _localEntry = next;
    final key = _key;
    if (key != null) ThreadReportCard._openEntry[key] = next;
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = HermesTokens.of(context);
    final entries = widget.report.entries;
    final outcomes = [for (final entry in entries) _outcomeOf(entry)];
    final failed = outcomes.where((o) => o == _Outcome.failed).length;
    final stopped = outcomes.where((o) => o == _Outcome.stopped).length;
    final done = outcomes.length - failed - stopped;
    final (icon, iconColor) = failed > 0
        ? (HermesIcons.error, scheme.error)
        : done == 0
        ? (HermesIcons.stopCircle, tokens.muted)
        : (HermesIcons.checkCircle, scheme.primary);
    final String title;
    if (_single) {
      title = threadGoalLabel(context, entries.single.goal);
    } else {
      final mix = failed == 0 && stopped == 0
          ? l10n.thread_reports_all_done
          : [
              if (done > 0) l10n.thread_count_done(done),
              if (failed > 0) l10n.thread_count_failed(failed),
              if (stopped > 0) l10n.thread_reports_stopped(stopped),
            ].join(', ');
      title = l10n.thread_reports_batch(entries.length, mix);
    }
    final longest = entries
        .map((e) => e.durationSeconds)
        .whereType<double>()
        .fold<double?>(null, (a, b) => a == null || b > a ? b : a);
    final time = longest == null
        ? null
        : formatTurnDuration(
            context,
            Duration(milliseconds: (longest * 1000).round()),
          );
    final listed = _isListed;
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final pseudo = [
      for (final (i, outcome) in outcomes.indexed)
        AgentThread(
          id: 'report-$i',
          goal: entries[i].goal ?? '',
          state: switch (outcome) {
            _Outcome.done => AgentThreadState.done,
            _Outcome.stopped => AgentThreadState.stopped,
            _Outcome.failed => AgentThreadState.failed,
          },
        ),
    ];

    Widget chevron(bool open, {double size = 20}) => AnimatedRotation(
      turns: open ? 0.5 : 0,
      duration: still ? Duration.zero : const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      child: Icon(
        HermesIcons.expandMore,
        size: size,
        color: scheme.onSurfaceVariant,
      ),
    );

    // One spoken header: "<goal> · finished, 17 tools · 1m 27s" for one
    // report; the batch line and its counts for several.
    final String spoken;
    if (_single) {
      final entry = entries.single;
      final goal = threadGoalLabel(context, entry.goal);
      final sentence = switch (outcomes.single) {
        _Outcome.done => l10n.thread_report_finished(goal),
        _Outcome.stopped => l10n.thread_report_stopped(goal),
        _Outcome.failed => l10n.thread_report_failed(goal),
      };
      final metaParts = [
        if ((entry.toolCount ?? 0) > 0)
          l10n.thread_tools_count(entry.toolCount!),
        ?time,
      ];
      spoken = [
        sentence,
        if (metaParts.isNotEmpty) metaParts.join(' · '),
      ].join(', ');
    } else {
      spoken = [title, ?time].join(', ');
    }
    final header = Semantics(
      button: true,
      expanded: listed,
      label: spoken,
      excludeSemantics: true,
      child: InkWell(
        key: ThreadReportCard.headerKey,
        onTap: _toggleList,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
            child: Row(
              children: [
                Icon(icon, size: 20, color: iconColor),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        key: _single ? const Key('thread-report-title') : null,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: tokens.onSurface,
                        ),
                      ),
                      if (!_single) ...[
                        const SizedBox(height: 6),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 120),
                          child: ThreadStateBar(threads: pseudo),
                        ),
                      ],
                    ],
                  ),
                ),
                if (time != null) ...[
                  const SizedBox(width: 8),
                  Text(
                    time,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: tokens.muted,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
                const SizedBox(width: 6),
                chevron(listed),
              ],
            ),
          ),
        ),
      ),
    );

    Widget body() {
      if (_single) {
        return _ReportDetail(
          key: const ValueKey<String>('thread-report-entry-0'),
          entry: entries.single,
          onOpen: widget.onOpenThread,
          onContinue: widget.report.earlyFailure ? null : widget.onContinue,
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, entry) in entries.indexed)
            _ReportRow(
              key: ValueKey<String>('thread-report-entry-$i'),
              entry: entry,
              outcome: outcomes[i],
              open: _entryOpen == i,
              onToggle: () => _toggleEntry(i),
              chevron: chevron(_entryOpen == i, size: 18),
              detail: _ReportDetail(
                entry: entry,
                onOpen: widget.onOpenThread,
                // An early failure warning is not a finished thread yet.
                onContinue: widget.report.earlyFailure
                    ? null
                    : widget.onContinue,
              ),
            ),
        ],
      );
    }

    final open = listed
        ? Column(
            key: const ValueKey<String>('listed'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Divider(height: 1, color: scheme.outlineVariant),
              body(),
            ],
          )
        : const SizedBox(
            key: ValueKey<String>('folded'),
            width: double.infinity,
          );

    return Padding(
      padding: _cardMargin,
      child: Material(
        color: failed > 0
            ? Color.lerp(scheme.errorContainer, scheme.surface, 0.7)
            : scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            header,
            // Only opening and closing animate; the content may still
            // change size inside (a summary's disclosure appears a frame
            // after it measures itself) without a lag.
            AnimatedSwitcher(
              duration: still
                  ? Duration.zero
                  : const Duration(milliseconds: 220),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, animation) => SizeTransition(
                sizeFactor: animation,
                alignment: Alignment.topCenter,
                child: FadeTransition(opacity: animation, child: child),
              ),
              layoutBuilder: (current, previous) => Stack(
                alignment: Alignment.topCenter,
                children: [...previous, ?current],
              ),
              child: open,
            ),
          ],
        ),
      ),
    );
  }
}

/// One thread in a listed batch: its goal and time on one line, opening to
/// its [detail].
class _ReportRow extends StatelessWidget {
  const _ReportRow({
    required this.entry,
    required this.outcome,
    required this.open,
    required this.onToggle,
    required this.chevron,
    required this.detail,
    super.key,
  });

  final ThreadReportEntry entry;
  final _Outcome outcome;
  final bool open;
  final VoidCallback onToggle;
  final Widget chevron;
  final Widget detail;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = HermesTokens.of(context);
    final seconds = entry.durationSeconds;
    final time = seconds == null
        ? null
        : formatTurnDuration(
            context,
            Duration(milliseconds: (seconds * 1000).round()),
          );
    final mark = switch (outcome) {
      _Outcome.done => null,
      _Outcome.stopped => Icon(
        HermesIcons.stopCircle,
        size: 18,
        color: tokens.muted,
      ),
      _Outcome.failed => Icon(HermesIcons.error, size: 18, color: scheme.error),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          button: true,
          expanded: open,
          child: InkWell(
            onTap: onToggle,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
                child: Row(
                  children: [
                    SizedBox(width: 32, child: mark),
                    Expanded(
                      child: Text(
                        threadGoalLabel(context, entry.goal),
                        key: const Key('thread-report-title'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: tokens.onSurface,
                        ),
                      ),
                    ),
                    if (time != null) ...[
                      const SizedBox(width: 8),
                      Text(
                        time,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: tokens.muted,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                    const SizedBox(width: 6),
                    chevron,
                  ],
                ),
              ),
            ),
          ),
        ),
        if (open) detail,
      ],
    );
  }
}

/// A report's opened part: tools and time, a five-line summary (Show full
/// report expands it in place), then Open thread and Continue, which opens
/// the follow-up field in place (hmy-v3iy).
class _ReportDetail extends StatefulWidget {
  const _ReportDetail({
    required this.entry,
    this.onOpen,
    this.onContinue,
    super.key,
  });

  final ThreadReportEntry entry;
  final ValueChanged<ThreadReportEntry>? onOpen;
  final ThreadFollowUp? onContinue;

  @override
  State<_ReportDetail> createState() => _ReportDetailState();
}

class _ReportDetailState extends State<_ReportDetail> {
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
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final tokens = HermesTokens.of(context);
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
    final meta = metaParts.map((part) => part.replaceAll(' ', ' ')).join(' · ');
    final summary = entry.summary?.trim() ?? '';
    // Both actions address a thread; an entry whose thread is not known
    // (a legacy turn, nothing in the roster to match) offers neither.
    final known = entry.subagentId != null;
    final open = known ? widget.onOpen : null;
    final continueThread = known ? widget.onContinue : null;
    return Padding(
      padding: const EdgeInsets.fromLTRB(46, 0, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (meta.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                meta,
                key: const Key('thread-report-meta'),
                style: tokens.typography.label.copyWith(color: tokens.muted),
              ),
            ),
          SelectionArea(
            child: summary.isEmpty
                ? Text(
                    l10n.thread_report_no_summary,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: tokens.muted,
                    ),
                  )
                // Workers report in Markdown. Only a well-formed head is
                // parsed, then bounded to five lines; Show full report
                // expands it in place, and Select all copies the whole.
                : _ReportSummary(summary: summary),
          ),
          if (open != null || continueThread != null)
            Wrap(
              spacing: HermesSpacing.xs,
              children: [
                if (open != null)
                  TextButton(
                    key: const Key('thread-report-open'),
                    onPressed: () => open(entry),
                    child: Text(l10n.thread_open),
                  ),
                if (continueThread != null)
                  TextButton(
                    key: const Key('thread-report-continue'),
                    onPressed: () => setState(() => _composing = !_composing),
                    child: Text(l10n.continue_label),
                  ),
              ],
            ),
          if (_sent case final String sent when !_composing) ...[
            const SizedBox(height: HermesSpacing.xs),
            ThreadRepliedLine(text: sent, at: _sentAt!),
          ],
          if (_composing && continueThread != null) ...[
            const SizedBox(height: HermesSpacing.xs),
            ThreadInlineReplyField(
              hint: l10n.thread_follow_up_hint,
              sendLabel: l10n.thread_follow_up_send,
              autofocus: true,
              onSend: (text) => _send(continueThread, text),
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

  /// The preview's height in body lines (artboard 30: five).
  static const maxLines = 5;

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
                    _expanded ? HermesIcons.expandLess : HermesIcons.expandMore,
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
                  isQuestion ? HermesIcons.help : HermesIcons.campaign,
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
            icon: const Icon(HermesIcons.arrowForward, size: 20),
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
          icon: HermesIcons.check,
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
