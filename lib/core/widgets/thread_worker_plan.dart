import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../models/agent_thread.dart';
import '../theme/hermes_theme.dart';

/// The worker's own plan, compact, at the top of the worker transcript
/// (above its folded tool activity).
///
/// Shows exactly the steps the worker reported (`plan` from the gateway),
/// each with its reported status; nothing is derived from tool calls or
/// reasoning, and a worker that reported no plan shows no card at all. A
/// long plan shows its first [collapsedSteps] steps until opened; the page
/// owns [expanded], so it survives live updates.
class ThreadWorkerPlanCard extends StatelessWidget {
  const ThreadWorkerPlanCard({
    required this.steps,
    required this.expanded,
    required this.onToggle,
    super.key,
  });

  final List<AgentThreadPlanStep> steps;
  final bool expanded;
  final VoidCallback onToggle;

  /// Steps shown before "Show all".
  static const int collapsedSteps = 5;

  static const cardKey = Key('thread-worker-plan');
  static const progressKey = Key('thread-worker-plan-progress');
  static const toggleKey = Key('thread-worker-plan-toggle');
  static Key stepKey(int index) => Key('thread-worker-plan-step-$index');

  // Same insets as the identity row and the task disclosure, so the plan's
  // icons line up with theirs and with the tool rows.
  static const double _innerInset = 12;
  static const double _outerInset = 16;
  static const double _iconSize = 20;

  static String statusLabel(BuildContext context, AgentThreadPlanStep step) {
    final l10n = context.l10n;
    return switch (step.status) {
      AgentThreadPlanStepStatus.done => l10n.thread_plan_step_done,
      AgentThreadPlanStepStatus.inProgress => l10n.thread_plan_step_in_progress,
      AgentThreadPlanStepStatus.pending => l10n.thread_plan_step_pending,
      // An unknown status is named as the worker sent it.
      AgentThreadPlanStepStatus.other => step.rawStatus.replaceAll('_', ' '),
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = HermesTokens.of(context);
    final done = steps
        .where((step) => step.status == AgentThreadPlanStepStatus.done)
        .length;
    final overflow = steps.length > collapsedSteps;
    final shown = overflow && !expanded
        ? steps.take(collapsedSteps).toList()
        : steps;
    final progress = l10n.thread_plan_progress(done, steps.length);

    return Padding(
      key: cardKey,
      padding: const EdgeInsets.fromLTRB(_outerInset, 0, _outerInset, 4),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: _innerInset),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              container: true,
              header: true,
              excludeSemantics: true,
              label: '${l10n.thread_plan_title}, $progress',
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 40),
                child: Row(
                  children: [
                    Icon(
                      Icons.checklist_rounded,
                      size: _iconSize,
                      color: scheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: HermesSpacing.md),
                    Expanded(
                      child: Text(
                        l10n.thread_plan_title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: HermesSpacing.sm),
                    Text(
                      progress,
                      key: progressKey,
                      maxLines: 1,
                      softWrap: false,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: tokens.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            for (final (index, step) in shown.indexed)
              _PlanStepRow(
                key: stepKey(index),
                step: step,
                statusLabel: statusLabel(context, step),
              ),
            if (overflow)
              Semantics(
                button: true,
                expanded: expanded,
                child: InkWell(
                  key: toggleKey,
                  onTap: onToggle,
                  borderRadius: BorderRadius.circular(16),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Padding(
                      padding: const EdgeInsets.only(
                        left: _iconSize + HermesSpacing.md,
                      ),
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          expanded
                              ? l10n.thread_plan_show_less
                              : l10n.thread_plan_show_all(steps.length),
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: scheme.primary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PlanStepRow extends StatelessWidget {
  const _PlanStepRow({
    required this.step,
    required this.statusLabel,
    super.key,
  });

  final AgentThreadPlanStep step;
  final String statusLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = HermesTokens.of(context);
    // Static glyphs only: the step's word is in the accessible name, so the
    // icon is never the only cue.
    final (icon, color) = switch (step.status) {
      AgentThreadPlanStepStatus.done => (
        Icons.check_circle_rounded,
        tokens.success,
      ),
      AgentThreadPlanStepStatus.inProgress => (
        Icons.radio_button_checked_rounded,
        scheme.primary,
      ),
      AgentThreadPlanStepStatus.pending => (
        Icons.radio_button_unchecked_rounded,
        tokens.muted,
      ),
      AgentThreadPlanStepStatus.other => (Icons.circle_outlined, tokens.muted),
    };
    final isDone = step.status == AgentThreadPlanStepStatus.done;
    final other = step.status == AgentThreadPlanStepStatus.other;
    return Semantics(
      container: true,
      excludeSemantics: true,
      label: '${step.text}, $statusLabel',
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 20,
              child: Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(icon, size: 16, color: color),
              ),
            ),
            const SizedBox(width: HermesSpacing.md),
            Expanded(
              child: Text.rich(
                TextSpan(
                  text: step.text,
                  children: [
                    if (other && statusLabel.isNotEmpty)
                      TextSpan(
                        text: ' · $statusLabel',
                        style: TextStyle(color: tokens.muted),
                      ),
                  ],
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: isDone ? tokens.muted : scheme.onSurface,
                  fontWeight:
                      step.status == AgentThreadPlanStepStatus.inProgress
                      ? FontWeight.w600
                      : null,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
