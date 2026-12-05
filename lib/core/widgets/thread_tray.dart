import 'package:flutter/material.dart';

import '../chat_icons/chat_mark.dart';
import '../expressive/shapes.dart';
import '../l10n/l10n.dart';
import '../models/agent_thread.dart';
import '../theme/hermes_theme.dart';
import 'floating_composer.dart';
import 'thread_cards.dart';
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
      withState(l10n.thread_state_running, thread.currentAction(now) ?? time),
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
          // Segments are empty boxes: they take the bar's height only when
          // stretched to it.
          crossAxisAlignment: CrossAxisAlignment.stretch,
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

/// A thread's own mark: its shape (turning slowly while it runs, still under
/// reduced motion), labelled like a chat's, with a state badge once it
/// needs the user or has ended.
class ThreadMark extends StatelessWidget {
  const ThreadMark({
    required this.thread,
    this.size = 40,
    this.badge = true,
    this.ringColor,
    this.on,
    this.ink,
    super.key,
  });

  final AgentThread thread;
  final double size;

  /// False where marks are stacked: the state bar carries state there.
  final bool badge;

  /// The ring around the badge: the surface the mark sits on.
  final Color? ringColor;

  /// A tinted container the mark sits on (the pill) and its ink. A running
  /// mark turns like the loading indicator, so it takes the indicator's
  /// colours for that container (HermesProgressRoles.runningMark): a
  /// container-filled shape on a container fades to about 1.1:1 (hmy-5bvf).
  final Color? on;
  final Color? ink;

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
            colors: thread.state == AgentThreadState.running
                ? HermesProgressRoles.runningMark(scheme, on: on, ink: ink)
                : null,
            // A running thread's shape turns slowly; anything else is still.
            motion:
                thread.state == AgentThreadState.running &&
                    !MediaQuery.disableAnimationsOf(context)
                ? MarkMotion.turn
                : MarkMotion.none,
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
    final marksWidth = size + (shown.length - 1) * (size - overlap);
    // The marks overlap each other; the +N count sits after them with a
    // gap, never over the last mark (hmy-zsoa.11).
    return ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: marksWidth,
            height: size,
            child: Stack(
              children: [
                for (var i = shown.length - 1; i >= 0; i--)
                  Positioned(
                    left: i * (size - overlap),
                    // A ring of the surface keeps overlapping marks apart.
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: background,
                        shape: BoxShape.circle,
                      ),
                      child: ThreadMark(
                        thread: shown[i],
                        size: size,
                        badge: false,
                        on: background,
                        ink: ink,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (more > 0) ...[
            const SizedBox(width: 3),
            Container(
              key: const ValueKey<String>('thread-stack-more'),
              height: size,
              constraints: BoxConstraints(minWidth: size),
              padding: const EdgeInsets.symmetric(horizontal: 4),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: ink,
                borderRadius: BorderRadius.circular(size / 2),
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
          ],
        ],
      ),
    );
  }
}

/// The small filled button of a one- or two-line thread row, the pill and
/// a marker: 32 dp to look at, a 48 dp target to touch (D11).
ButtonStyle compactThreadButtonStyle(
  BuildContext context, {
  required Color background,
  required Color foreground,
}) => FilledButton.styleFrom(
  backgroundColor: background,
  foregroundColor: foreground,
  minimumSize: const Size(48, 32),
  padding: const EdgeInsets.symmetric(horizontal: 12),
  // No compact density: it would shrink the 48 dp touch target too.
  visualDensity: VisualDensity.standard,
  tapTargetSize: MaterialTapTargetSize.padded,
  textStyle: Theme.of(
    context,
  ).textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w600),
);

/// The Answer button of a thread that needs the user.
class ThreadAnswerButton extends StatelessWidget {
  const ThreadAnswerButton({required this.onPressed, super.key});

  final VoidCallback onPressed;

  static const buttonKey = ValueKey<String>('thread-answer');

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      key: buttonKey,
      onPressed: onPressed,
      style: compactThreadButtonStyle(
        context,
        background: HermesTokens.of(context).warning,
        foreground: Theme.of(context).colorScheme.surface,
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
    // The state is carried by the mark, the colour and the section; the
    // line shows the detail (artboards 22 and 24).
    final detail = switch (thread.state) {
      AgentThreadState.needsYou => _firstLine(thread.pendingQuestion?.text),
      AgentThreadState.failed =>
        thread.resultLine ?? _firstLine(thread.summary),
      AgentThreadState.running => thread.currentAction(now),
      AgentThreadState.done => thread.resultLine ?? _firstLine(thread.summary),
      _ => null,
    };
    if (detail != null) line = detail;
    if (thread.state == AgentThreadState.needsYou) color = scheme.onSurface;
    final elapsed = thread.elapsed(now);
    final Widget? trailing = switch (thread.state) {
      AgentThreadState.needsYou when onAnswer != null => ThreadAnswerButton(
        onPressed: onAnswer!,
      ),
      AgentThreadState.failed when onRetry != null => FilledButton(
        key: const ValueKey<String>('thread-retry'),
        onPressed: onRetry,
        style: compactThreadButtonStyle(
          context,
          background: scheme.error,
          foreground: scheme.onError,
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

/// Which threads of each chat the user has seen end (D7), for the app
/// session, so a reopened chat keeps them. A thread already finished when
/// a chat first shows it counts as seen: old work never lights the pill.
class ThreadSeenStore {
  ThreadSeenStore._();

  static final Map<String, _ChatSeen> _chats = {};

  static _ChatSeen _of(String chat) => _chats.putIfAbsent(chat, _ChatSeen.new);

  /// Records first sightings in [chat]: a thread first seen finished is
  /// seen already.
  static void observe(String chat, Iterable<AgentThread> threads) {
    final seen = _of(chat);
    for (final thread in threads) {
      if (seen.known.add(thread.id) && thread.state.isFinished) {
        seen.seen.add(thread.id);
      }
      // A thread that runs again (continued, retried) is news again.
      if (thread.state.isActive) seen.seen.remove(thread.id);
    }
  }

  static bool isSeen(String chat, String threadId) =>
      _of(chat).seen.contains(threadId);

  /// The user opened [threadId] (its page, marker or tray row).
  static void markSeen(String chat, String threadId) =>
      _of(chat).seen.add(threadId);

  /// The user opened the tray or sent a message: every thread that has
  /// ended so far is seen, except failures, which wait to be opened.
  static void markEndedSeen(String chat, Iterable<AgentThread> threads) {
    final seen = _of(chat);
    for (final thread in threads) {
      if (thread.state.isFinished && thread.state != AgentThreadState.failed) {
        seen.seen.add(thread.id);
      }
    }
  }

  /// The threads of [chat] that newly need the user or newly failed (and
  /// are unseen), each returned once (D11: TalkBack hears it once). A new
  /// question is news again; a failure already seen when first shown is not.
  static List<AgentThread> takeAnnouncements(
    String chat,
    Iterable<AgentThread> threads,
  ) {
    final record = _of(chat);
    final out = <AgentThread>[];
    for (final thread in threads) {
      final key = switch (thread.state) {
        AgentThreadState.needsYou =>
          'q:${thread.id}:${thread.pendingQuestion?.questionId ?? ''}',
        AgentThreadState.failed when !record.seen.contains(thread.id) =>
          'f:${thread.id}',
        _ => null,
      };
      if (key != null && record.announced.add(key)) out.add(thread);
    }
    return out;
  }

  @visibleForTesting
  static void reset() => _chats.clear();
}

class _ChatSeen {
  final Set<String> known = {};
  final Set<String> seen = {};
  final Set<String> announced = {};
}

/// Where the composer's pill or tray appears (D11): it grows up from the
/// composer on the spatial spring curve and fades; switching between pill
/// and tray cross-fades as the tray rises. Under reduced motion it only
/// fades.
class ThreadComposerSlot extends StatelessWidget {
  const ThreadComposerSlot({required this.child, super.key});

  /// The pill, the tray, or null when nothing shows.
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    return AnimatedSwitcher(
      duration: Duration(milliseconds: reduced ? 150 : 350),
      reverseDuration: const Duration(milliseconds: 150),
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.bottomCenter,
        children: [...previous, ?current],
      ),
      transitionBuilder: (child, animation) {
        final fade = FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: child,
        );
        if (reduced) return fade;
        // The spatial spring's slight overshoot is for size only: opacity
        // must stay within 0–1.
        return _RiseFromComposer(
          sizeFactor: CurvedAnimation(
            parent: animation,
            curve: const Cubic(0.34, 1.3, 0.64, 1),
            reverseCurve: Curves.easeIn,
          ),
          child: fade,
        );
      },
      child: child == null
          ? const SizedBox.shrink(key: ValueKey<String>('thread-slot-empty'))
          : _TuckedUnderComposer(
              key: ValueKey<String>(
                child is ThreadComposerTray
                    ? 'thread-slot-tray-tuck'
                    : 'thread-slot-pill-tuck',
              ),
              child: KeyedSubtree(
                key: ValueKey<String>(
                  child is ThreadComposerTray
                      ? 'thread-slot-tray'
                      : 'thread-slot-pill',
                ),
                child: child!,
              ),
            ),
    );
  }
}

/// Grows the pill or tray up out of the composer: like a [SizeTransition]
/// anchored at the bottom, but its clip stays open below the slot, so the
/// part tucked under the composer card is never cut off (hmy-tpmt). A
/// clipped tuck left a flat edge and a strip of the band between the pill
/// and the card, which read as the pill being clipped by the fade.
class _RiseFromComposer extends AnimatedWidget {
  const _RiseFromComposer({
    required Animation<double> sizeFactor,
    required this.child,
  }) : super(listenable: sizeFactor);

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final factor = (listenable as Animation<double>).value;
    return ClipRect(
      clipper: const _OpenBelowClipper(),
      child: Align(
        alignment: Alignment.bottomCenter,
        heightFactor: factor < 0 ? 0 : factor,
        child: child,
      ),
    );
  }
}

/// Clips above the slot only: below it the tucked part runs on under the
/// composer card, which is painted after it.
class _OpenBelowClipper extends CustomClipper<Rect> {
  const _OpenBelowClipper();

  @override
  Rect getClip(Size size) =>
      Rect.fromLTRB(0, 0, size.width, size.height + _TuckedUnderComposer.tuck);

  @override
  bool shouldReclip(_OpenBelowClipper oldClipper) => false;
}

/// Moves the pill or tray down so its square-ish bottom sits under the
/// composer card's top edge, joined to it as in artboards 16–22: past the
/// card's top margin, then [overlap] under the card. The composer is
/// painted after it, so it covers the overlap.
class _TuckedUnderComposer extends StatelessWidget {
  const _TuckedUnderComposer({required this.child, super.key});

  final Widget child;

  /// How far the pill runs on under the card itself.
  static const overlap = 10.0;

  /// How far below the slot the pill's bottom sits: the composer card's
  /// top margin, then [overlap].
  static const tuck = FloatingComposerCard.topMargin + overlap;

  @override
  Widget build(BuildContext context) => Padding(
    // The pill's top stays 2 × overlap below the slot's top, as before;
    // the slot ends at the card's top margin.
    padding: const EdgeInsets.only(top: 2 * overlap - tuck),
    child: Transform.translate(offset: const Offset(0, tuck), child: child),
  );
}

/// What the composer shows for a chat's threads (D5, D7): the threads that
/// are active or ended unseen, most urgent first, and the state that
/// colours the pill. Empty when nothing needs showing.
class ThreadComposerSummary {
  ThreadComposerSummary._(this.threads, this.inStartOrder);

  /// [all] threads of the chat in start order; [chat] keys the seen store.
  factory ThreadComposerSummary.of(String chat, List<AgentThread> all) {
    ThreadSeenStore.observe(chat, all);
    final shown = [
      for (final thread in all)
        if (thread.state.isActive || !ThreadSeenStore.isSeen(chat, thread.id))
          thread,
    ];
    return ThreadComposerSummary._(byUrgency(shown), shown);
  }

  /// Most urgent first.
  final List<AgentThread> threads;

  /// The same threads in start order (the state bar's order).
  final List<AgentThread> inStartOrder;

  bool get isEmpty => threads.isEmpty;

  /// The state that colours the pill: the most urgent present, or done when
  /// every shown thread has ended (failures already seen do not show).
  AgentThreadState get top =>
      threads.isEmpty ? AgentThreadState.done : threads.first.state;

  /// Every shown thread has ended and none failed: the neutral pill. An
  /// unseen failure keeps the error colour even after the rest finish.
  bool get allEnded => threads.every(
    (thread) =>
        thread.state.isFinished && thread.state != AgentThreadState.failed,
  );

  int count(AgentThreadState state) =>
      threads.where((thread) => thread.state == state).length;
}

/// The pill joined to the top of the composer (D5, artboards 16, 18, 21):
/// the colour of the most urgent thread, up to three marks and +N, a count
/// line and a detail line, the state bar past three threads, and Answer
/// when a thread needs the user.
class ThreadComposerPill extends StatelessWidget {
  const ThreadComposerPill({
    required this.summary,
    required this.onTap,
    this.onAnswer,
    this.open = false,
    this.now,
    super.key,
  });

  final ThreadComposerSummary summary;
  final VoidCallback onTap;

  /// The time the newest step's age is judged at (now when null).
  final DateTime? now;

  /// Answers the most urgent question; null where questions cannot be
  /// answered from the chat.
  final ValueChanged<AgentThread>? onAnswer;

  /// The tray is open: the chevron points down.
  final bool open;

  static const pillKey = ValueKey<String>('thread-composer-pill');
  static const firstLineKey = ValueKey<String>('thread-pill-first-line');
  static const secondLineKey = ValueKey<String>('thread-pill-second-line');

  /// The pill's container and ink for [summary]'s top state.
  static (Color, Color) colors(
    BuildContext context,
    ThreadComposerSummary summary,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final tokens = HermesTokens.of(context);
    if (summary.allEnded) {
      return (scheme.surfaceContainerHighest, scheme.onSurface);
    }
    return switch (summary.top) {
      AgentThreadState.needsYou => (
        Color.lerp(tokens.warning, scheme.surface, 0.78)!,
        scheme.onSurface,
      ),
      AgentThreadState.failed => (
        scheme.errorContainer,
        scheme.onErrorContainer,
      ),
      _ => (scheme.primaryContainer, scheme.onPrimaryContainer),
    };
  }

  String _firstLine(BuildContext context) {
    final l10n = context.l10n;
    final total = summary.threads.length;
    final needs = summary.count(AgentThreadState.needsYou);
    final failed = summary.count(AgentThreadState.failed);
    final running = summary.count(AgentThreadState.running);
    final waiting = summary.count(AgentThreadState.queued);
    if (summary.allEnded) return l10n.thread_pill_done(total);
    final rest = [
      if (failed > 0 && summary.top != AgentThreadState.failed)
        l10n.thread_count_failed(failed),
      if (running > 0 && summary.top != AgentThreadState.running)
        l10n.thread_count_running(running),
      if (waiting > 0) l10n.thread_count_waiting(waiting),
    ];
    return switch (summary.top) {
      AgentThreadState.needsYou when total > 3 => [
        l10n.thread_count_needs_you(needs),
        l10n.thread_count_total(total),
      ].join(' · '),
      AgentThreadState.needsYou => [
        needs > 1
            ? l10n.thread_count_needs_you(needs)
            : l10n.thread_state_needs_you,
        ...rest,
      ].join(' · '),
      AgentThreadState.failed => [
        l10n.thread_count_failed(failed),
        ...rest,
      ].join(' · '),
      _ => [l10n.thread_pill_running(running), ...rest].join(' · '),
    };
  }

  String _secondLine(BuildContext context) {
    final top = summary.threads.first;
    String? first(String? text) {
      final line = text?.trim().split('\n').first.trim() ?? '';
      return line.isEmpty ? null : line;
    }

    if (summary.allEnded) {
      final newest = summary.inStartOrder.last;
      return newest.resultLine ??
          first(newest.summary) ??
          threadTitle(context, newest);
    }
    return switch (top.state) {
      AgentThreadState.needsYou =>
        first(top.pendingQuestion?.text) ?? threadTitle(context, top),
      AgentThreadState.failed =>
        top.resultLine ?? first(top.summary) ?? threadTitle(context, top),
      _ => () {
        // The newest step: the latest-started running thread's.
        final runningThreads = [
          for (final thread in summary.inStartOrder)
            if (thread.state == AgentThreadState.running) thread,
        ];
        final newest = runningThreads.isEmpty ? top : runningThreads.last;
        return newest.currentAction(now ?? DateTime.now()) ??
            threadTitle(context, newest);
      }(),
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (target, ink) = colors(context, summary);
    final first = _firstLine(context);
    final second = _secondLine(context);
    final answerTarget = summary.top == AgentThreadState.needsYou
        ? summary.threads.first
        : null;
    final answer = answerTarget == null ? null : onAnswer;
    return Semantics(
      container: true,
      button: true,
      label: '$first. $second',
      hint: context.l10n.thread_pill_hint,
      onTap: onTap,
      // A change of urgency cross-fades the colour (D11).
      child: TweenAnimationBuilder<Color?>(
        tween: ColorTween(end: target),
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 250),
        builder: (context, animated, _) {
          final background = animated ?? target;
          return Padding(
            padding: const EdgeInsets.fromLTRB(22, 0, 22, 0),
            child: Material(
              key: pillKey,
              color: background,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(20),
                bottom: Radius.circular(8),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onTap,
                child: Padding(
                  // The bottom [_TuckedUnderComposer.overlap] runs on under
                  // the composer card; 8 dp shows under the text and marks,
                  // as above them.
                  padding: const EdgeInsets.fromLTRB(
                    10,
                    8,
                    10,
                    8 + _TuckedUnderComposer.overlap,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          ThreadMarkStack(
                            threads: summary.threads,
                            background: background,
                            ink: ink,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ExcludeSemantics(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    first,
                                    key: firstLineKey,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: ink,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    second,
                                    key: secondLineKey,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: ink.withValues(alpha: 0.85),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (answer != null && answerTarget != null)
                            ThreadAnswerButton(
                              onPressed: () => answer(answerTarget),
                            )
                          else
                            Icon(
                              open ? Icons.expand_more : Icons.expand_less,
                              color: ink,
                            ),
                        ],
                      ),
                      if (summary.threads.length > 3) ...[
                        const SizedBox(height: 7),
                        ThreadStateBar(threads: summary.inStartOrder),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// The instruction Retry sends to a failed thread (D8). It goes to the
/// model, not to the screen, so it is not translated.
String threadRetryInstruction(AgentThread thread) {
  final error = thread.resultLine ?? thread.outcome ?? 'it stopped';
  return 'Your last attempt failed: $error. '
      'Try again from where you stopped.';
}

/// The tray raised from the composer (D6, artboards 17, 19, 22): the chat's
/// threads in sections by urgency, finished ones folded into one row, with
/// Answer, option buttons and Retry inline.
class ThreadComposerTray extends StatefulWidget {
  const ThreadComposerTray({
    required this.summary,
    required this.finished,
    required this.now,
    required this.onClose,
    this.onOpen,
    this.onAnswer,
    this.onReply,
    this.onRetry,
    this.onExpand,
    this.roundStart,
    super.key,
  });

  /// The threads the pill counts (active, or ended unseen).
  final ThreadComposerSummary summary;

  /// When the latest user message started its turn: the tray's header, bar,
  /// counts and sections cover threads started since then, plus older ones
  /// still active, needing the user, or failed and unseen (artboard 29).
  /// Null (no user message loaded) counts every thread as this round's.
  final DateTime? roundStart;

  /// The chat's other ended threads, for the folded finished row.
  final List<AgentThread> finished;
  final DateTime now;
  final VoidCallback onClose;
  final ValueChanged<AgentThread>? onOpen;

  /// Opens the answer sheet for a thread's question.
  final ValueChanged<AgentThread>? onAnswer;

  /// Sends [text] as the answer to a thread's question (an option button).
  final void Function(AgentThread thread, String text)? onReply;

  /// Null when the gateway cannot continue threads: failed rows offer Open.
  final ValueChanged<AgentThread>? onRetry;

  /// Opens the full Threads sheet (the handle).
  final VoidCallback? onExpand;

  static const trayKey = ValueKey<String>('thread-composer-tray');
  static const handleKey = ValueKey<String>('thread-tray-handle');
  static const finishedKey = ValueKey<String>('thread-tray-finished');
  static const moreDoneKey = ValueKey<String>('thread-tray-more-done');

  /// This round's finished threads listed before "+N more".
  static const doneShown = 2;

  /// Past this many threads, rows are two lines each.
  static const fullRowLimit = 4;

  @override
  State<ThreadComposerTray> createState() => _ThreadComposerTrayState();
}

class _ThreadComposerTrayState extends State<ThreadComposerTray> {
  bool _showFinished = false;
  bool _showAllDone = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final background = Color.lerp(
      scheme.surfaceContainerHigh,
      scheme.primaryContainer,
      0.18,
    )!;
    final summary = widget.summary;
    final shown = {for (final thread in summary.threads) thread.id};
    final everyone = [
      ...summary.inStartOrder,
      for (final thread in widget.finished)
        if (!shown.contains(thread.id)) thread,
    ];
    final roundStart = widget.roundStart;
    bool inRound(AgentThread thread) {
      if (roundStart == null || thread.state.isActive) return true;
      if (thread.state == AgentThreadState.failed &&
          shown.contains(thread.id)) {
        return true;
      }
      final at = thread.spawnedAt ?? thread.startedAt;
      return at != null && !at.isBefore(roundStart);
    }

    final round = [
      for (final thread in everyone)
        if (inRound(thread)) thread,
    ];
    // In start order, for the state bar.
    final order = {for (final (i, t) in everyone.indexed) t.id: i};
    DateTime? at(AgentThread t) => t.spawnedAt ?? t.startedAt;
    round.sort((a, b) {
      final ta = at(a);
      final tb = at(b);
      if (ta != null && tb != null && ta != tb) return ta.compareTo(tb);
      return order[a.id]!.compareTo(order[b.id]!);
    });
    final earlier = [
      for (final thread in everyone)
        if (!inRound(thread)) thread,
    ];
    final active = byUrgency([
      for (final thread in round)
        if (thread.state.isActive || thread.state == AgentThreadState.failed)
          thread,
    ]);
    final ended = [
      for (final thread in round)
        if (thread.state.isFinished && thread.state != AgentThreadState.failed)
          thread,
    ];
    final all = round;
    // Finished threads fold into one row, so only the open ones count.
    final compact = active.length > ThreadComposerTray.fullRowLimit;
    VoidCallback? bind(ValueChanged<AgentThread>? action, AgentThread t) =>
        action == null ? null : () => action(t);

    Widget row(AgentThread thread) {
      if (compact) {
        return ThreadCompactRow(
          thread: thread,
          now: widget.now,
          ringColor: background,
          onOpen: bind(widget.onOpen, thread),
          onAnswer: bind(widget.onAnswer, thread),
          onRetry: bind(widget.onRetry, thread),
        );
      }
      return ThreadFullRow(
        thread: thread,
        now: widget.now,
        ringColor: background,
        onOpen: bind(widget.onOpen, thread),
        onAnswer: bind(widget.onAnswer, thread),
        onReply: widget.onReply == null
            ? null
            : (text) => widget.onReply!(thread, text),
        onRetry: bind(widget.onRetry, thread),
      );
    }

    final sections = <(String, Color, List<AgentThread>)>[
      for (final state in const [
        AgentThreadState.needsYou,
        AgentThreadState.failed,
        AgentThreadState.running,
        AgentThreadState.queued,
      ])
        (
          threadStateLabel(context, state),
          state == AgentThreadState.running || state == AgentThreadState.queued
              ? scheme.outline
              : threadStateColor(context, state),
          [
            for (final thread in active)
              if (thread.state == state) thread,
          ],
        ),
    ];
    final maxHeight = MediaQuery.sizeOf(context).height * 0.66;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
      child: Material(
        key: ThreadComposerTray.trayKey,
        color: background,
        elevation: 2,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(24),
          bottom: Radius.circular(8),
        ),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                button: true,
                label: l10n.thread_tray_close,
                child: InkWell(
                  onTap: widget.onClose,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 12, 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                l10n.thread_tray_round(all.length),
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Icon(
                              Icons.expand_more,
                              color: scheme.onSurfaceVariant,
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ThreadStateBar(threads: all),
                        const SizedBox(height: 4),
                        Text(
                          threadCountsLine(context, all),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final (label, color, threads) in sections)
                        if (threads.isNotEmpty) ...[
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 2),
                            child: Text(
                              '${label.toUpperCase()}  ${threads.length}',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: color,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                          for (final thread in threads) row(thread),
                        ],
                      if (ended.isNotEmpty) ...[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 2),
                          child: Text(
                            '${threadStateLabel(context, AgentThreadState.done).toUpperCase()}  ${ended.length}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: scheme.outline,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                        for (final thread
                            in _showAllDone
                                ? ended
                                : ended.take(ThreadComposerTray.doneShown))
                          ThreadCompactRow(
                            thread: thread,
                            now: widget.now,
                            ringColor: background,
                            onOpen: bind(widget.onOpen, thread),
                          ),
                        if (!_showAllDone &&
                            ended.length > ThreadComposerTray.doneShown)
                          InkWell(
                            key: ThreadComposerTray.moreDoneKey,
                            onTap: () => setState(() => _showAllDone = true),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 40),
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  60,
                                  8,
                                  16,
                                  8,
                                ),
                                child: Align(
                                  alignment: AlignmentDirectional.centerStart,
                                  child: Text(
                                    l10n.thread_tray_more(
                                      ended.length -
                                          ThreadComposerTray.doneShown,
                                    ),
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                      if (earlier.isNotEmpty) ...[
                        Divider(
                          height: 9,
                          indent: 14,
                          endIndent: 14,
                          color: scheme.outlineVariant,
                        ),
                        InkWell(
                          key: ThreadComposerTray.finishedKey,
                          onTap: () =>
                              setState(() => _showFinished = !_showFinished),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 48),
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.schedule_rounded,
                                    size: 18,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      l10n.thread_tray_earlier(earlier.length),
                                      style: theme.textTheme.bodyMedium
                                          ?.copyWith(
                                            color: scheme.onSurfaceVariant,
                                          ),
                                    ),
                                  ),
                                  Text(
                                    _showFinished
                                        ? MaterialLocalizations.of(
                                            context,
                                          ).closeButtonLabel
                                        : l10n.thread_show,
                                    style: theme.textTheme.labelLarge?.copyWith(
                                      color: scheme.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        if (_showFinished)
                          for (final thread in earlier)
                            ThreadCompactRow(
                              thread: thread,
                              now: widget.now,
                              ringColor: background,
                              onOpen: bind(widget.onOpen, thread),
                            ),
                      ],
                    ],
                  ),
                ),
              ),
              if (widget.onExpand != null)
                GestureDetector(
                  key: ThreadComposerTray.handleKey,
                  behavior: HitTestBehavior.opaque,
                  onTap: widget.onExpand,
                  onVerticalDragEnd: (details) {
                    if ((details.primaryVelocity ?? 0) < 0) widget.onExpand!();
                  },
                  child: SizedBox(
                    height: 24,
                    child: Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(
                          color: scheme.outlineVariant,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                  ),
                ),
              // What runs on under the composer card, so the last row or
              // the handle is not on the card's edge.
              const SizedBox(height: _TuckedUnderComposer.overlap),
            ],
          ),
        ),
      ),
    );
  }
}

/// A thread in full in the tray (four threads or fewer): title, its
/// question, error or step, the step's rail, meta, and its actions.
class ThreadFullRow extends StatelessWidget {
  const ThreadFullRow({
    required this.thread,
    required this.now,
    required this.ringColor,
    this.onOpen,
    this.onAnswer,
    this.onReply,
    this.onRetry,
    this.extraActions = const [],
    this.trailing,
    super.key,
  });

  final AgentThread thread;
  final DateTime now;
  final Color ringColor;
  final VoidCallback? onOpen;
  final VoidCallback? onAnswer;
  final ValueChanged<String>? onReply;
  final VoidCallback? onRetry;

  /// More actions after the row's own.
  final List<Widget> extraActions;

  /// Replaces the row's chevron (the sheet's Stop).
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final warning = HermesTokens.of(context).warning;
    final needs = thread.state == AgentThreadState.needsYou;
    final failed = thread.state == AgentThreadState.failed;
    final options = thread.pendingQuestion?.options ?? const <String>[];
    // Compact to look at, 48 dp to touch (D11).
    ButtonStyle filled(Color color) => FilledButton.styleFrom(
      backgroundColor: color,
      foregroundColor: scheme.surface,
      minimumSize: const Size(48, 36),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      tapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
    );
    ButtonStyle outlined(Color color) => OutlinedButton.styleFrom(
      foregroundColor: color,
      minimumSize: const Size(48, 36),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      tapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
    );
    final actions = <Widget>[
      if (needs && onReply != null)
        for (final option in options)
          FilledButton(
            key: ValueKey<String>('thread-option-$option'),
            onPressed: () => onReply!(option),
            style: filled(warning),
            child: Text(option),
          ),
      if (needs && onAnswer != null)
        options.isEmpty
            ? ThreadAnswerButton(onPressed: onAnswer!)
            : OutlinedButton(
                key: const ValueKey<String>('thread-reply-more'),
                onPressed: onAnswer,
                style: outlined(warning),
                child: Text(l10n.thread_reply_more),
              ),
      if (failed && onRetry != null)
        FilledButton(
          key: const ValueKey<String>('thread-retry'),
          onPressed: onRetry,
          style: filled(scheme.error),
          child: Text(l10n.thread_retry),
        ),
      if (failed && onOpen != null)
        OutlinedButton(
          onPressed: onOpen,
          style: outlined(scheme.error),
          child: Text(l10n.thread_open),
        ),
      ...extraActions,
    ];
    final row = StartedThreadRow(
      key: ValueKey<String>('thread-row-${thread.id}'),
      thread: thread,
      now: now,
      onTap: onOpen,
      trailing: trailing,
    );
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        row,
        if (actions.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(66, 0, 8, 6),
            child: Wrap(spacing: 6, runSpacing: 0, children: actions),
          ),
      ],
    );
    if (!needs) return body;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: Color.lerp(warning, scheme.surface, 0.86),
        borderRadius: BorderRadius.circular(18),
      ),
      child: body,
    );
  }
}
