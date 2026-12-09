import 'package:material_ui/material_ui.dart';

import '../expressive/loading.dart';
import '../expressive/shapes.dart';
import '../l10n/l10n.dart';
import '../models/agent_thread.dart';
import '../theme/hermes_theme.dart';
import 'turn_fold.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

/// The state mark of a thread: a spinner while it runs, an icon otherwise.
///
/// With [expressiveRunning] a running thread shows the Material 3
/// Expressive loading mark ([ThreadRunningMark]) in the same footprint
/// instead of the stock ring. Only the started-workers card opts in.
class ThreadStateIcon extends StatelessWidget {
  const ThreadStateIcon(
    this.state, {
    this.size = 16,
    this.expressiveRunning = false,
    super.key,
  });

  final AgentThreadState state;
  final double size;
  final bool expressiveRunning;

  @override
  Widget build(BuildContext context) {
    final tokens = HermesTokens.of(context);
    final (icon, color) = switch (state) {
      AgentThreadState.running => (null, null),
      AgentThreadState.needsYou => (HermesIcons.help, tokens.warning),
      AgentThreadState.done => (HermesIcons.checkCircle, tokens.success),
      AgentThreadState.failed => (HermesIcons.error, tokens.danger),
      AgentThreadState.stopped => (HermesIcons.stopCircle, tokens.muted),
      AgentThreadState.queued => (HermesIcons.schedule, tokens.muted),
    };
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size + 2,
        child: icon == null
            ? expressiveRunning
                  ? ThreadRunningMark(dimension: size + 2)
                  : Padding(
                      padding: const EdgeInsets.all(1),
                      child: ExpressiveLoadingIndicator(contained: false),
                    )
            : Icon(icon, size: size + 2, color: color),
      ),
    );
  }
}

/// The uncontained Material 3 Expressive loading mark of a running worker
/// row, in primary, centred in a [dimension] box. The shape takes about
/// 0.63 of the box (11dp in the 18dp row slot), as in the approved mock.
///
/// Under reduced motion it is one still, solid shape; the row's Running
/// text carries the state either way.
class ThreadRunningMark extends StatelessWidget {
  const ThreadRunningMark({required this.dimension, super.key});

  final double dimension;

  static const markKey = Key('thread-running-mark');
  static const staticKey = Key('thread-running-mark-static');

  @override
  Widget build(BuildContext context) {
    final shape = dimension * 0.63;
    final color = Theme.of(context).colorScheme.primary;
    final reduced = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return SizedBox.square(
      key: markKey,
      dimension: dimension,
      child: Center(
        child: reduced
            ? SizedBox.square(
                key: staticKey,
                dimension: shape,
                child: CustomPaint(
                  painter: ExpressiveMorphPainter.still(color: color),
                ),
              )
            : ExpressiveLoadingIndicator(
                size: shape,
                contained: false,
                color: color,
              ),
      ),
    );
  }
}

String threadStateLabel(BuildContext context, AgentThreadState state) {
  final l10n = context.l10n;
  return switch (state) {
    AgentThreadState.running => l10n.thread_state_running,
    AgentThreadState.needsYou => l10n.thread_state_needs_you,
    AgentThreadState.done => l10n.thread_state_done,
    AgentThreadState.failed => l10n.thread_state_failed,
    AgentThreadState.stopped => l10n.thread_state_stopped,
    AgentThreadState.queued => l10n.thread_state_queued,
  };
}

/// The thread's goal, or a generic name while the gateway has not said.
String threadGoalLabel(BuildContext context, String? goal) {
  final trimmed = goal?.trim() ?? '';
  return trimmed.isEmpty ? context.l10n.thread_untitled : trimmed;
}

/// "Running · 7 tools · 2m 4s", with [model] appended when [withModel].
///
/// Without [withState] the state word is left out ("7 tools · 2m 4s"), for
/// a surface that already shows the state next to it.
String threadMetaLine(
  BuildContext context,
  AgentThread thread, {
  required DateTime now,
  bool withModel = false,
  bool withState = true,
}) {
  final elapsed = thread.elapsed(now);
  return [
    if (withState) threadStateLabel(context, thread.state),
    if (thread.toolCount > 0) context.l10n.thread_tools_count(thread.toolCount),
    if (elapsed != null && thread.state != AgentThreadState.queued)
      formatTurnDuration(context, elapsed),
    if (withModel && (thread.model?.isNotEmpty ?? false)) thread.model!,
  ].join(' · ');
}
