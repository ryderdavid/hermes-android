import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../models/agent_thread.dart';
import '../theme/hermes_theme.dart';
import '../utils/thread_worker_identity.dart';
import 'thread_state.dart';

// The attached worker page's compact header and its "Task from the
// coordinator" disclosure (hmy-cjq0, approved mock
// `thread-view-expressive-v2`). The header follows the main chat's
// two-line title (`ChatTitleBlock`): the goal in the chat name's style,
// then the parent chat behind a branch glyph and the thread's actual state
// with the started-worker card's Expressive mark.

/// The header's worker line for [identity]: agent, model and effort joined
/// by " · ", each as reported. A value the worker has not reported yet but
/// the task asked for is marked as requested. `null` when nothing is known.
String? threadWorkerHeaderLine(
  BuildContext context,
  ThreadWorkerIdentity? identity,
) {
  if (identity == null || identity.isEmpty) return null;
  final l10n = context.l10n;
  final model = identity.model;
  final effort = identity.effort;
  final parts = [
    ?identity.agentName,
    if (model != null)
      identity.modelProvenance == ThreadModelProvenance.requestedOnly
          ? l10n.thread_worker_requested(model)
          : model,
    if (effort != null)
      identity.effortProvenance == ThreadEffortProvenance.requestedOnly
          ? l10n.thread_worker_requested(effort)
          : effort,
  ];
  return parts.isEmpty ? null : parts.join(' · ');
}

/// The task disclosure's worker facts for [identity], one per line, each
/// saying where its value came from. Requested settings are listed apart
/// from what the worker reports.
List<String> threadWorkerDetailLines(
  BuildContext context,
  ThreadWorkerIdentity? identity,
) {
  if (identity == null) return const [];
  final l10n = context.l10n;
  final agent = identity.agentName;
  final version = identity.agentVersion;
  final model = identity.model;
  final effort = identity.effort;
  final requestedModel = identity.requestedModel;
  final requestedEffort = identity.requestedEffort;
  return [
    if (agent != null) version == null ? agent : '$agent $version',
    if (model != null)
      switch (identity.modelProvenance) {
        ThreadModelProvenance.confirmed => l10n.thread_worker_model_confirmed(
          model,
        ),
        ThreadModelProvenance.workerDefault => l10n.thread_worker_model_default(
          model,
        ),
        ThreadModelProvenance.configured => l10n.thread_worker_model_configured(
          model,
        ),
        ThreadModelProvenance.requestedOnly =>
          l10n.thread_worker_model_requested_only(model),
        ThreadModelProvenance.unknown => l10n.thread_worker_model_plain(model),
      },
    if (requestedModel != null &&
        identity.modelProvenance != ThreadModelProvenance.requestedOnly)
      l10n.thread_worker_model_requested(requestedModel),
    if (identity.effortProvenance == ThreadEffortProvenance.unavailable)
      l10n.thread_worker_effort_unavailable
    else if (effort != null)
      switch (identity.effortProvenance) {
        ThreadEffortProvenance.acknowledged =>
          l10n.thread_worker_effort_acknowledged(effort),
        ThreadEffortProvenance.workerDefault =>
          l10n.thread_worker_effort_default(effort),
        ThreadEffortProvenance.configured =>
          l10n.thread_worker_effort_configured(effort),
        ThreadEffortProvenance.requestedOnly =>
          l10n.thread_worker_effort_requested_only(effort),
        ThreadEffortProvenance.unknown || ThreadEffortProvenance.unavailable =>
          l10n.thread_worker_effort_plain(effort),
      },
    if (requestedEffort != null &&
        identity.effortProvenance != ThreadEffortProvenance.requestedOnly)
      l10n.thread_worker_effort_requested(requestedEffort),
  ];
}

/// Two-line title of a worker page: [goal] on line one; [parent] (the
/// parent chat's name) behind a branch glyph, then [state], on line two.
///
/// This is the approved parent header: line two always names the parent
/// chat. Who runs the worker (agent, model, effort) is shown apart from it,
/// in [ThreadWorkerIdentityRow] at the top of the transcript, so neither
/// replaces the other (hmy-al2t integration).
///
/// The state word never gives way to the parent name: as width runs out
/// the parent ellipsizes first and then drops; the state ellipsizes only
/// when it alone is wider than the line.
class ThreadWorkerTitle extends StatelessWidget {
  const ThreadWorkerTitle({
    required this.goal,
    required this.parent,
    required this.state,
    super.key,
  });

  final String goal;
  final String parent;

  /// Null while the gateway has not reported the thread.
  final AgentThreadState? state;

  static const double iconSize = 16;
  static const double iconGap = 4;

  /// Plain space between the parent group and the state.
  static const double groupGap = 12;

  /// Narrowest parent name worth showing; below it only the state stays.
  static const double minParentWidth = 24;

  /// The text scale cap [AppBar] applies to its title (Flutter's
  /// `_kMaxTitleTextScaleFactor`).
  static const double appBarTitleMaxScale = 1.34;

  static const goalKey = Key('thread-header-goal');
  static const parentKey = Key('thread-header-parent');
  static const branchKey = Key('thread-header-branch');
  static const stateKey = Key('thread-header-state');
  static const stateIconKey = Key('thread-header-state-icon');

  static TextStyle? goalStyle(ThemeData theme) =>
      theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600);

  static TextStyle? parentStyle(ThemeData theme) =>
      theme.textTheme.bodySmall?.copyWith(
        fontWeight: FontWeight.w500,
        color: theme.colorScheme.onSurfaceVariant,
      );

  /// Toolbar height that fits both lines at the current text scale, never
  /// below the main chat header's 64dp.
  static double toolbarHeightOf(BuildContext context) {
    final theme = Theme.of(context);
    // AppBar caps its title's text scale; measure at the scale it paints.
    final scaler = MediaQuery.textScalerOf(
      context,
    ).clamp(maxScaleFactor: appBarTitleMaxScale);
    final direction = Directionality.of(context);
    double height(TextStyle? style) {
      final painter = TextPainter(
        text: TextSpan(text: 'Ag', style: style),
        maxLines: 1,
        textScaler: scaler,
        textDirection: direction,
      )..layout();
      final value = painter.height;
      painter.dispose();
      return value;
    }

    final lines =
        height(goalStyle(theme)) +
        2 +
        math.max(iconSize, height(parentStyle(theme)));
    return math.max(64.0, lines + 20);
  }

  static Color stateColor(BuildContext context, AgentThreadState state) {
    final scheme = Theme.of(context).colorScheme;
    final tokens = HermesTokens.of(context);
    return switch (state) {
      AgentThreadState.running => scheme.primary,
      AgentThreadState.needsYou => tokens.warning,
      AgentThreadState.done => tokens.success,
      AgentThreadState.failed => tokens.danger,
      AgentThreadState.stopped ||
      AgentThreadState.queued => scheme.onSurfaceVariant,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    final state = this.state;
    final nameStyle = goalStyle(theme);
    final lineStyle = parentStyle(theme);
    final stateLabel = state == null ? null : threadStateLabel(context, state);
    final stateStyle = state == null
        ? null
        : lineStyle?.copyWith(
            fontWeight: FontWeight.w600,
            color: stateColor(context, state),
          );

    double measure(String text, TextStyle? style) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: style),
        maxLines: 1,
        textScaler: scaler,
        textDirection: direction,
      )..layout();
      final width = painter.width;
      painter.dispose();
      return width;
    }

    final semantics = [
      goal,
      l10n.thread_of_chat(parent),
      ?stateLabel,
    ].join(', ');

    return Semantics(
      container: true,
      header: true,
      label: semantics,
      excludeSemantics: true,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final available = math.max(0.0, constraints.maxWidth - 16);
          final stateWidth = stateLabel == null
              ? 0.0
              : iconSize + iconGap + measure(stateLabel, stateStyle);
          final parentMax = math.max(
            0.0,
            available -
                (stateLabel == null ? 0 : stateWidth + groupGap) -
                iconSize -
                iconGap,
          );
          final showParent = parentMax >= minParentWidth || stateLabel == null;
          // With the parent shown the state fits at its natural width;
          // alone, it may ellipsize only if it is wider than the line.
          final stateTextMax = showParent
              ? double.infinity
              : math.max(0.0, available - iconSize - iconGap);

          final parentGroup = Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.fork_right_rounded,
                key: branchKey,
                size: iconSize,
                color: scheme.onSurfaceVariant,
              ),
              const SizedBox(width: iconGap),
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: parentMax),
                child: Text(
                  parent,
                  key: parentKey,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  style: lineStyle,
                ),
              ),
            ],
          );

          final stateGroup = state == null
              ? null
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox.square(
                      key: stateIconKey,
                      dimension: iconSize,
                      // Motion stays off the title layer; reduced motion
                      // gets the mark's still shape.
                      child: RepaintBoundary(
                        child: Center(
                          child: ThreadStateIcon(
                            state,
                            size: iconSize - 2,
                            expressiveRunning: true,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: iconGap),
                    ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: stateTextMax),
                      child: Text(
                        stateLabel!,
                        key: stateKey,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.ellipsis,
                        style: stateStyle,
                      ),
                    ),
                  ],
                );

          return Padding(
            padding: const EdgeInsetsDirectional.only(end: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  goal,
                  key: goalKey,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: nameStyle,
                ),
                const SizedBox(height: 2),
                Row(
                  key: const Key('thread-header-line-two'),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (showParent) parentGroup,
                    if (showParent && stateGroup != null)
                      const SizedBox(width: groupGap),
                    ?stateGroup,
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Who runs the worker, as the gateway reported it (agent · model · effort),
/// with the thread's state beside it. It sits at the top of the worker
/// transcript, apart from the header, so the parent chat keeps its place in
/// the approved two-line title. Tapping it opens the task disclosure, where
/// each value says where it came from.
///
/// The identity wraps to two lines and then ellipsizes; the state word never
/// truncates: on a narrow line it moves below the identity instead.
class ThreadWorkerIdentityRow extends StatelessWidget {
  const ThreadWorkerIdentityRow({
    required this.identity,
    required this.state,
    required this.onTap,
    super.key,
  });

  /// One line from [threadWorkerHeaderLine].
  final String identity;

  /// Null while the gateway has not reported the thread.
  final AgentThreadState? state;
  final VoidCallback onTap;

  static const rowKey = Key('thread-worker-identity');
  static const textKey = Key('thread-worker-identity-text');
  static const iconKey = Key('thread-worker-identity-icon');
  static const stateKey = Key('thread-worker-identity-state');

  static const double _iconSize = 20;
  static const double _innerInset = 12;
  static const double _outerInset = 16;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final state = this.state;
    final stateLabel = state == null ? null : threadStateLabel(context, state);
    final textStyle = theme.textTheme.bodyMedium?.copyWith(
      color: scheme.onSurface,
      fontWeight: FontWeight.w500,
    );
    final stateStyle = state == null
        ? null
        : theme.textTheme.labelMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: ThreadWorkerTitle.stateColor(context, state),
          );

    return Padding(
      padding: const EdgeInsets.fromLTRB(_outerInset, 0, _outerInset, 4),
      child: Semantics(
        key: rowKey,
        container: true,
        button: true,
        excludeSemantics: true,
        label: [identity, ?stateLabel].join(', '),
        onTapHint: context.l10n.activity_show_details,
        onTap: onTap,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: ThreadTaskDisclosure.lineMinHeight,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: _innerInset,
                vertical: 6,
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.smart_toy_outlined,
                    key: iconKey,
                    size: _iconSize,
                    color: scheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: HermesSpacing.md),
                  Expanded(
                    child: Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: HermesSpacing.md,
                      runSpacing: 2,
                      children: [
                        Text(
                          identity,
                          key: textKey,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: textStyle,
                        ),
                        if (state != null)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ThreadStateIcon(
                                state,
                                size: 14,
                                expressiveRunning: true,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                stateLabel!,
                                key: stateKey,
                                maxLines: 1,
                                softWrap: false,
                                style: stateStyle,
                              ),
                            ],
                          ),
                      ],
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

/// The coordinator's assignment and the run details of a worker, folded
/// into one tonal line until opened.
///
/// Opened, it shows the exact [task] text (selectable), then [details]
/// (tool count, elapsed time, model; never the state, which the header
/// shows) and, only while the thread is [live], a Live mark. With no
/// [task] the details still open, without any task text.
///
/// The disclosure keeps no state: the page owns [expanded], so it survives
/// live updates and rebuilds of the transcript.
class ThreadTaskDisclosure extends StatelessWidget {
  const ThreadTaskDisclosure({
    required this.task,
    required this.details,
    required this.live,
    required this.expanded,
    required this.onToggle,
    this.workerDetails = const [],
    super.key,
  });

  final String? task;
  final String details;

  /// Who runs the worker, one fact per line, each saying where its value
  /// came from (confirmed, the worker's default, requested, ...).
  final List<String> workerDetails;
  final bool live;
  final bool expanded;
  final VoidCallback onToggle;

  /// The tappable line's minimum height (a full touch target).
  static const double lineMinHeight = 48;

  /// With [_outerInset] it puts the icon at the tool rows' 28dp inset, like
  /// the improvement bubble.
  static const double _innerInset = 12;
  static const double _outerInset = 16;
  static const double _iconSize = 20;

  static const toggleKey = Key('thread-task-toggle');
  static const taskKey = Key('thread-task-text');
  static const detailsKey = Key('thread-task-details');
  static const workerKey = Key('thread-task-worker');
  static const liveKey = Key('thread-live');
  static const contentKey = Key('thread-task-content');

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = HermesTokens.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final motion = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 200);
    final task = this.task;
    final metaStyle = theme.textTheme.labelMedium?.copyWith(
      color: tokens.muted,
    );

    final line = Semantics(
      container: true,
      button: true,
      expanded: expanded,
      excludeSemantics: true,
      label: l10n.thread_task_title,
      onTapHint: expanded
          ? l10n.activity_hide_details
          : l10n.activity_show_details,
      onTap: onToggle,
      child: InkWell(
        key: toggleKey,
        onTap: onToggle,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: lineMinHeight),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: _innerInset),
            child: Row(
              children: [
                Icon(
                  Icons.assignment_outlined,
                  size: _iconSize,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(width: HermesSpacing.md),
                Expanded(
                  child: Text(
                    l10n.thread_task_title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: HermesSpacing.sm),
                AnimatedRotation(
                  turns: expanded ? 0.5 : 0,
                  duration: motion,
                  child: Icon(Icons.expand_more, size: 18, color: tokens.muted),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    final hasDetails = details.isNotEmpty || live || workerDetails.isNotEmpty;
    final content = Padding(
      key: contentKey,
      padding: const EdgeInsets.fromLTRB(
        _innerInset + _iconSize + HermesSpacing.md,
        0,
        HermesSpacing.lg,
        HermesSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (task != null)
            SelectionArea(
              child: Text(
                task,
                key: taskKey,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          if (task != null && hasDetails)
            const SizedBox(height: HermesSpacing.sm),
          if (details.isNotEmpty || live)
            Wrap(
              spacing: HermesSpacing.sm,
              runSpacing: HermesSpacing.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (details.isNotEmpty)
                  SelectionArea(
                    child: Text(details, key: detailsKey, style: metaStyle),
                  ),
                if (live)
                  Row(
                    key: liveKey,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.fiber_manual_record,
                        size: 10,
                        color: tokens.success,
                      ),
                      const SizedBox(width: HermesSpacing.xs),
                      Text(
                        l10n.thread_live,
                        style: metaStyle?.copyWith(color: tokens.success),
                      ),
                    ],
                  ),
              ],
            ),
          if (workerDetails.isNotEmpty && (details.isNotEmpty || live))
            const SizedBox(height: HermesSpacing.xs),
          if (workerDetails.isNotEmpty)
            SelectionArea(
              child: Column(
                key: workerKey,
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final line in workerDetails)
                    Text(line, style: metaStyle),
                ],
              ),
            ),
        ],
      ),
    );

    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [line, if (expanded) content],
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: _outerInset, vertical: 4),
      child: Material(
        key: const Key('thread-task'),
        color: scheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(HermesRadius.lg),
        ),
        clipBehavior: Clip.antiAlias,
        // Reduced motion opens and closes at once; an AnimatedSize with a
        // zero duration would re-dirty itself during layout.
        child: reduceMotion
            ? body
            : AnimatedSize(
                duration: motion,
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: body,
              ),
      ),
    );
  }
}
