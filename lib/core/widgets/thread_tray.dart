import 'package:flutter/material.dart';

import '../chat_icons/chat_mark.dart';
import '../expressive/shapes.dart';
import '../l10n/l10n.dart';
import '../models/agent_thread.dart';
import '../theme/hermes_theme.dart';
import 'thread_state.dart';
import 'turn_fold.dart';

/// How urgent a thread's state is, most urgent first (thread-composer-tray
/// D1): needs you, failed, running, waiting, then finished. Everything that
/// orders or colours threads on the composer uses this one order.
int threadUrgency(AgentThreadState state) => switch (state) {
  AgentThreadState.needsYou => 0,
  AgentThreadState.failed => 1,
  AgentThreadState.running => 2,
  AgentThreadState.queued => 3,
  AgentThreadState.done || AgentThreadState.stopped => 4,
};

/// [threads], most urgent first; equal urgency keeps the given order.
List<AgentThread> byUrgency(Iterable<AgentThread> threads) {
  final indexed = threads.indexed.toList()
    ..sort((a, b) {
      final byState = threadUrgency(a.$2.state) - threadUrgency(b.$2.state);
      return byState != 0 ? byState : a.$1 - b.$1;
    });
  return [for (final (_, thread) in indexed) thread];
}

/// The colour of a thread's state in a state bar, marker line or pill.
Color threadStateColor(BuildContext context, AgentThreadState state) {
  final scheme = Theme.of(context).colorScheme;
  final tokens = HermesTokens.of(context);
  return switch (state) {
    AgentThreadState.needsYou => tokens.warning,
    AgentThreadState.failed => scheme.error,
    AgentThreadState.running => scheme.primary,
    AgentThreadState.queued => scheme.outlineVariant,
    AgentThreadState.done || AgentThreadState.stopped => scheme.outline,
  };
}

/// "2 need you · 1 failed · 4 running · 1 done": every state present, in
/// urgency order, joined by [separator].
String threadCountsLine(
  BuildContext context,
  Iterable<AgentThread> threads, {
  String separator = ' · ',
}) {
  final l10n = context.l10n;
  int count(bool Function(AgentThreadState) test) =>
      threads.where((thread) => test(thread.state)).length;
  final needs = count((s) => s == AgentThreadState.needsYou);
  final failed = count((s) => s == AgentThreadState.failed);
  final running = count((s) => s == AgentThreadState.running);
  final waiting = count((s) => s == AgentThreadState.queued);
  final done = count((s) => s.isFinished && s != AgentThreadState.failed);
  return [
    if (needs > 0) l10n.thread_count_needs_you(needs),
    if (failed > 0) l10n.thread_count_failed(failed),
    if (running > 0) l10n.thread_count_running(running),
    if (waiting > 0) l10n.thread_count_waiting(waiting),
    if (done > 0) l10n.thread_count_done(done),
  ].join(separator);
}

/// A thread's title: its generated title, else its goal.
String threadTitle(BuildContext context, AgentThread thread) =>
    thread.title ?? threadGoalLabel(context, thread.goal);

String? _firstLine(String? text) {
  final line = text?.trim().split('\n').first.trim() ?? '';
  return line.isEmpty ? null : line;
}

/// What a thread is doing or came to, in one line, and the line's colour:
/// the question, the error, the step, or the result (D3).
(String, Color) threadStateLine(
  BuildContext context,
  AgentThread thread, {
  required DateTime now,
}) {
  final l10n = context.l10n;
  final scheme = Theme.of(context).colorScheme;
  final muted = scheme.onSurfaceVariant;
  final elapsed = thread.elapsed(now);
  final time = elapsed == null ? null : formatTurnDuration(context, elapsed);
  String withState(String state, String? detail) =>
      detail == null ? state : '$state · $detail';
  return switch (thread.state) {
    AgentThreadState.needsYou => (
      l10n.thread_marker_needs_you(
        _firstLine(thread.pendingQuestion?.text) ?? '',
      ),
      threadStateColor(context, thread.state),
    ),
    AgentThreadState.failed => (
      l10n.thread_marker_failed(
        thread.resultLine ??
            _firstLine(thread.summary) ??
            thread.outcome ??
            l10n.thread_state_failed,
      ),
      scheme.error,
    ),
    AgentThreadState.running => (
      withState(
        l10n.thread_state_running,
        thread.step?.text ?? thread.runningPurpose ?? time,
      ),
      muted,
    ),
    AgentThreadState.queued => (l10n.thread_state_queued, muted),
    AgentThreadState.stopped => (
      withState(l10n.thread_marker_stopped, time),
      muted,
    ),
    AgentThreadState.done => (withState(l10n.thread_state_done, time), muted),
  };
}

/// One segment per thread, in the given (start) order, each coloured by its
/// state (D4). It has no text of its own; its label is the count line.
class ThreadStateBar extends StatelessWidget {
  const ThreadStateBar({required this.threads, super.key});

  final List<AgentThread> threads;

  static const barKey = ValueKey<String>('thread-state-bar');

  @override
  Widget build(BuildContext context) {
    return Semantics(
      key: barKey,
      label: threadCountsLine(context, threads, separator: ', '),
      excludeSemantics: true,
      child: SizedBox(
        height: 6,
        child: Row(
          children: [
            for (final (index, thread) in threads.indexed) ...[
              if (index > 0) const SizedBox(width: 3),
              Expanded(
                child: DecoratedBox(
                  key: ValueKey<String>('thread-state-segment-${thread.id}'),
                  decoration: BoxDecoration(
                    color: threadStateColor(context, thread.state),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A thread's own mark: its shape (turning while it runs, still under
/// reduced motion), labelled like a chat's, with a state badge once it
/// needs the user or has ended.
class ThreadMark extends StatelessWidget {
  const ThreadMark({
    required this.thread,
    this.size = 40,
    this.badge = true,
    this.ringColor,
    super.key,
  });

  final AgentThread thread;
  final double size;

  /// False where marks are stacked: the state bar carries state there.
  final bool badge;

  /// The ring around the badge: the surface the mark sits on.
  final Color? ringColor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tokens = HermesTokens.of(context);
    final glyph = !badge
        ? null
        : switch (thread.state) {
            AgentThreadState.done => (Icons.check_rounded, scheme.primary),
            AgentThreadState.failed => (
              Icons.priority_high_rounded,
              scheme.error,
            ),
            AgentThreadState.stopped => (Icons.stop_rounded, tokens.muted),
            AgentThreadState.needsYou => (
              Icons.question_mark_rounded,
              tokens.warning,
            ),
            _ => null,
          };
    final badgeSize = size * 0.45 < 14 ? 14.0 : size * 0.45;
    return SizedBox.square(
      dimension: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          ChatMark(
            // The worker's stored session, so its icon is labelled and kept
            // like a chat's.
            sessionId: thread.childSessionId ?? 'thread:${thread.id}',
            // No title yet: nothing to label; the shape holds a glyph.
            title: thread.title ?? '',
            letterStyle: MarkStyle.unassigned,
            letterIcon: Icons.call_split,
            size: size,
            busy:
                thread.state == AgentThreadState.running &&
                !MediaQuery.disableAnimationsOf(context),
          ),
          if (glyph case (final icon, final color))
            Positioned(
              right: -3,
              bottom: -3,
              child: Container(
                key: ValueKey<String>('thread-badge-$icon'),
                width: badgeSize,
                height: badgeSize,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: ringColor ?? scheme.surfaceContainerLow,
                    width: 2,
                  ),
                ),
                child: Icon(icon, size: badgeSize * 0.6, color: scheme.surface),
              ),
            ),
        ],
      ),
    );
  }
}

/// Up to [max] thread marks overlapping, most urgent first, then "+N".
class ThreadMarkStack extends StatelessWidget {
  const ThreadMarkStack({
    required this.threads,
    this.max = 3,
    this.size = 26,
    required this.background,
    required this.ink,
    super.key,
  });

  final List<AgentThread> threads;
  final int max;
  final double size;

  /// The surface under the stack and the counter's colour.
  final Color background;
  final Color ink;

  @override
  Widget build(BuildContext context) {
    final shown = threads.take(max).toList();
    final more = threads.length - shown.length;
    final overlap = size * 0.35;
    final width =
        size +
        (shown.length - 1) * (size - overlap) +
        (more > 0 ? size - overlap + 2 : 0);
    return ExcludeSemantics(
      child: SizedBox(
        width: width,
        height: size,
        child: Stack(
          children: [
            if (more > 0)
              Positioned(
                left: shown.length * (size - overlap),
                child: Container(
                  key: const ValueKey<String>('thread-stack-more'),
                  height: size,
                  constraints: BoxConstraints(minWidth: size),
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: ink,
                    borderRadius: BorderRadius.circular(size / 2),
                    border: Border.all(color: background, width: 2),
                  ),
                  child: Text(
                    '+$more',
                    style: TextStyle(
                      color: background,
                      fontSize: size * 0.44,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            for (var i = shown.length - 1; i >= 0; i--)
              Positioned(
                left: i * (size - overlap),
                child: ThreadMark(thread: shown[i], size: size, badge: false),
              ),
          ],
        ),
      ),
    );
  }
}

/// The Answer button of a thread that needs the user.
class ThreadAnswerButton extends StatelessWidget {
  const ThreadAnswerButton({required this.onPressed, super.key});

  final VoidCallback onPressed;

  static const buttonKey = ValueKey<String>('thread-answer');

  @override
  Widget build(BuildContext context) {
    final warning = HermesTokens.of(context).warning;
    return FilledButton(
      key: buttonKey,
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: warning,
        foregroundColor: Theme.of(context).colorScheme.surface,
        minimumSize: const Size(64, 40),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        tapTargetSize: MaterialTapTargetSize.padded,
      ),
      child: Text(context.l10n.thread_answer),
    );
  }
}

/// A thread started by one call: one line where it started (D3, artboard
/// 16 and 20). Tapping it opens the thread.
class ThreadMarker extends StatelessWidget {
  const ThreadMarker({
    required this.thread,
    required this.now,
    this.onOpen,
    this.onAnswer,
    super.key,
  });

  final AgentThread thread;
  final DateTime now;
  final VoidCallback? onOpen;

  /// Null where the question cannot be answered from here.
  final VoidCallback? onAnswer;

  static const titleKey = ValueKey<String>('thread-marker-title');
  static const lineKey = ValueKey<String>('thread-marker-line');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (line, color) = threadStateLine(context, thread, now: now);
    final answer = thread.state == AgentThreadState.needsYou ? onAnswer : null;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          child: Row(
            children: [
              ThreadMark(
                thread: thread,
                size: 28,
                ringColor: theme.colorScheme.surface,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.thread_marker_started(
                        threadTitle(context, thread),
                      ),
                      key: titleKey,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      line,
                      key: lineKey,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(color: color),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (answer != null)
                ThreadAnswerButton(onPressed: answer)
              else if (onOpen != null)
                Icon(
                  Icons.chevron_right,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A thread in two lines: its title, then its question, error or step, with
/// its action or time at the end (the grouped marker, and the tray past
/// four threads).
class ThreadCompactRow extends StatelessWidget {
  const ThreadCompactRow({
    required this.thread,
    required this.now,
    this.onOpen,
    this.onAnswer,
    this.onRetry,
    this.ringColor,
    super.key,
  });

  final AgentThread thread;
  final DateTime now;
  final VoidCallback? onOpen;
  final VoidCallback? onAnswer;
  final VoidCallback? onRetry;
  final Color? ringColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final title = threadTitle(context, thread);
    var (line, color) = threadStateLine(context, thread, now: now);
    // The row's own state words are implied by its section; show the detail.
    if (thread.state == AgentThreadState.needsYou) {
      line = _firstLine(thread.pendingQuestion?.text) ?? line;
      color = scheme.onSurface;
    }
    final elapsed = thread.elapsed(now);
    final Widget? trailing = switch (thread.state) {
      AgentThreadState.needsYou when onAnswer != null => ThreadAnswerButton(
        onPressed: onAnswer!,
      ),
      AgentThreadState.failed when onRetry != null => FilledButton(
        key: const ValueKey<String>('thread-retry'),
        onPressed: onRetry,
        style: FilledButton.styleFrom(
          backgroundColor: scheme.error,
          foregroundColor: scheme.onError,
          minimumSize: const Size(64, 40),
          padding: const EdgeInsets.symmetric(horizontal: 16),
        ),
        child: Text(context.l10n.thread_retry),
      ),
      AgentThreadState.running when elapsed != null => Text(
        formatTurnDuration(context, elapsed),
        softWrap: false,
        style: theme.textTheme.bodySmall?.copyWith(
          color: scheme.outline,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
      _ when onOpen != null => Icon(
        Icons.chevron_right,
        color: scheme.onSurfaceVariant,
      ),
      _ => null,
    };
    return InkWell(
      key: ValueKey<String>('thread-row-${thread.id}'),
      onTap: onOpen,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 7, 12, 7),
        child: Row(
          children: [
            ThreadMark(thread: thread, size: 30, ringColor: ringColor),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    line,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(color: color),
                  ),
                ],
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 8), trailing],
          ],
        ),
      ),
    );
  }
}

/// Threads started by one call: one marker with their marks, "Started N
/// threads" and the state bar (D4, artboards 21 and 24). Tapping it opens
/// their rows in place, in start order; the choice is kept per marker for
/// the app session.
class ThreadGroupMarker extends StatefulWidget {
  const ThreadGroupMarker({
    required this.id,
    required this.threads,
    required this.now,
    this.onOpen,
    this.onAnswer,
    this.onRetry,
    super.key,
  });

  final String id;
  final List<AgentThread> threads;
  final DateTime now;
  final ValueChanged<AgentThread>? onOpen;
  final ValueChanged<AgentThread>? onAnswer;
  final ValueChanged<AgentThread>? onRetry;

  static final Map<String, bool> _unfolded = {};

  @visibleForTesting
  static void resetFoldChoices() => _unfolded.clear();

  static const headerKey = ValueKey<String>('thread-group-header');

  @override
  State<ThreadGroupMarker> createState() => _ThreadGroupMarkerState();
}

class _ThreadGroupMarkerState extends State<ThreadGroupMarker> {
  bool get _open => ThreadGroupMarker._unfolded[widget.id] ?? false;

  void _toggle() =>
      setState(() => ThreadGroupMarker._unfolded[widget.id] = !_open);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final background = scheme.surfaceContainer;
    final threads = widget.threads;
    VoidCallback? bind(ValueChanged<AgentThread>? action, AgentThread thread) =>
        action == null ? null : () => action(thread);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(22),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              button: true,
              expanded: _open,
              child: InkWell(
                key: ThreadGroupMarker.headerKey,
                onTap: _toggle,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                  child: Row(
                    children: [
                      ThreadMarkStack(
                        threads: threads,
                        max: 4,
                        size: 24,
                        background: background,
                        ink: scheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.l10n.threads_started(threads.length),
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 5),
                            ThreadStateBar(threads: threads),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        _open ? Icons.expand_less : Icons.expand_more,
                        color: scheme.onSurfaceVariant,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (_open) ...[
              Divider(
                height: 1,
                indent: 12,
                endIndent: 12,
                color: scheme.outlineVariant,
              ),
              for (final thread in threads)
                ThreadCompactRow(
                  thread: thread,
                  now: widget.now,
                  ringColor: background,
                  onOpen: bind(widget.onOpen, thread),
                  onAnswer: bind(widget.onAnswer, thread),
                  onRetry: bind(widget.onRetry, thread),
                ),
              const SizedBox(height: 4),
            ],
          ],
        ),
      ),
    );
  }
}

/// Asks the user for [thread]'s answer: its question, one button per option
/// and a field for free text. Returns the reply, or null when dismissed.
Future<String?> showThreadAnswerSheet(
  BuildContext context,
  AgentThread thread,
) {
  final question = thread.pendingQuestion;
  if (question == null) return Future.value();
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) => _AnswerSheet(thread: thread),
  );
}

class _AnswerSheet extends StatefulWidget {
  const _AnswerSheet({required this.thread});

  final AgentThread thread;

  @override
  State<_AnswerSheet> createState() => _AnswerSheetState();
}

class _AnswerSheetState extends State<_AnswerSheet> {
  final _field = TextEditingController();

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  void _send(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    Navigator.of(context).pop(trimmed);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final question = widget.thread.pendingQuestion!;
    final warning = HermesTokens.of(context).warning;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ThreadMark(thread: widget.thread, size: 32),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  threadTitle(context, widget.thread),
                  style: theme.textTheme.titleSmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(question.text, style: theme.textTheme.bodyLarge),
          if (question.options.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final option in question.options)
                  FilledButton(
                    key: ValueKey<String>('thread-option-$option'),
                    onPressed: () => _send(option),
                    style: FilledButton.styleFrom(
                      backgroundColor: warning,
                      foregroundColor: theme.colorScheme.surface,
                    ),
                    child: Text(option),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey<String>('thread-answer-field'),
            controller: _field,
            autofocus: question.options.isEmpty,
            minLines: 1,
            maxLines: 4,
            textInputAction: TextInputAction.send,
            onSubmitted: _send,
            decoration: InputDecoration(
              hintText: l10n.thread_reply_hint,
              suffixIcon: IconButton(
                tooltip: l10n.thread_reply_send,
                icon: const Icon(Icons.send_rounded),
                onPressed: () => _send(_field.text),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
