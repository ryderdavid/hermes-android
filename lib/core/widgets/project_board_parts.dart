import 'package:material_ui/material_ui.dart';

import '../expressive/loading.dart';
import '../expressive/shapes.dart';
import '../l10n/l10n.dart';
import '../models/project_board.dart';
import '../theme/hermes_theme.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

/// Shared pieces of the project board (hmy-cc3m): the live tile, the run
/// strip, phase words and the board's honest states.

bool reduceMotion(BuildContext context) =>
    MediaQuery.maybeDisableAnimationsOf(context) ?? false;

/// A live issue's container: the primary container blended toward the
/// surface, so it reads as active without shouting.
Color liveFill(ColorScheme scheme) => Color.alphaBlend(
  scheme.primaryContainer.withValues(alpha: 0.42),
  scheme.surfaceContainerLow,
);

String phaseLabel(BuildContext context, LiveCard card) {
  final l10n = context.l10n;
  return switch (card.phase) {
    LivePhase.queued => l10n.project_board_phase_queued,
    LivePhase.working => l10n.project_board_phase_working,
    LivePhase.handedOff => l10n.project_board_phase_handed_off,
    LivePhase.verifying => l10n.project_board_phase_verifying,
    LivePhase.landing => l10n.project_board_phase_landing,
    LivePhase.landed => l10n.project_board_phase_landed,
    LivePhase.done => l10n.project_board_phase_done,
    LivePhase.needsYou => l10n.project_board_phase_needs_you,
    LivePhase.other => card.phaseLabel,
  };
}

/// "Codex gpt-6.2-sol · attempt 2 · 9 min": what Hermes reports, nothing guessed.
String phaseDetail(BuildContext context, LiveCard card, DateTime now) {
  final l10n = context.l10n;
  final parts = <String>[
    if (card.route != null) card.route!.model,
    if (card.attempt != null && card.attempt! > 1)
      l10n.project_board_attempt(card.attempt!),
    if (card.live && card.attemptStartedAt != null)
      l10n.project_board_minutes(
        ((now.millisecondsSinceEpoch ~/ 1000 - card.attemptStartedAt!) ~/ 60)
            .clamp(0, 99999),
      ),
  ];
  if (card.needsYou && card.detail != null) return card.detail!;
  return parts.join(' · ');
}

String columnLabel(BuildContext context, BoardColumn column) {
  final l10n = context.l10n;
  return switch (column) {
    BoardColumn.inProgress => l10n.project_board_col_in_progress,
    BoardColumn.ready => l10n.project_board_col_ready,
    BoardColumn.blocked => l10n.project_board_col_blocked,
    BoardColumn.done => l10n.project_board_col_done,
    BoardColumn.other => l10n.project_board_col_other,
  };
}

IconData columnIcon(BoardColumn column) => switch (column) {
  BoardColumn.inProgress => HermesIcons.autorenew,
  BoardColumn.ready => HermesIcons.playCircle,
  BoardColumn.blocked => HermesIcons.block,
  BoardColumn.done => HermesIcons.checkCircle,
  BoardColumn.other => HermesIcons.radioButtonUnchecked,
};

IconData typeIcon(String? type) => switch (type) {
  'bug' => HermesIcons.bugReport,
  'feature' => HermesIcons.autoAwesome,
  'epic' => HermesIcons.accountTree,
  'chore' => HermesIcons.build,
  _ => HermesIcons.taskAlt,
};

/// The issue's mark: the M3 Expressive busy shape (morphing and turning)
/// while live, a still shape otherwise.
class IssueMark extends StatelessWidget {
  const IssueMark({required this.row, this.card, this.size = 40, super.key});

  final BeadRow row;
  final LiveCard? card;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final live = card?.live ?? false;
    final needsYou = card?.needsYou ?? false;
    final (fill, ink) = needsYou
        ? (scheme.errorContainer, scheme.onErrorContainer)
        : live
        ? (scheme.primary, scheme.onPrimary)
        : (scheme.surfaceContainerHighest, scheme.onSurfaceVariant);
    return ShapeMark(
      style: MarkStyle(
        live ? ExpressiveShape.cookie : ExpressiveShape.soft,
        MarkTone.primary,
      ),
      icon: live
          ? HermesIcons.sync
          : (needsYou ? HermesIcons.priorityHigh : columnIcon(row.column)),
      size: size,
      colors: (fill, ink),
      motion: live && !reduceMotion(context)
          ? MarkMotion.morph
          : MarkMotion.none,
    );
  }
}

/// One issue on the board. A live issue gets the tinted container, the busy
/// mark, a phase line and the wave along its foot; everything else is still.
class ProjectBoardTile extends StatelessWidget {
  const ProjectBoardTile({
    required this.row,
    required this.onTap,
    this.card,
    this.selected = false,
    this.now,
    super.key,
  });

  final BeadRow row;
  final LiveCard? card;
  final bool selected;
  final VoidCallback onTap;
  final DateTime? now;

  static const liveKey = Key('project-board-tile-live');

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final tokens = HermesTokens.of(context);
    final l10n = context.l10n;
    final card = this.card;
    final live = card?.live ?? false;
    final needsYou = card?.needsYou ?? false;
    // Selection is an outline, so a selected live card keeps its live tint.
    final fill = needsYou
        ? Color.alphaBlend(
            scheme.errorContainer.withValues(alpha: 0.35),
            scheme.surfaceContainerLow,
          )
        : live
        ? liveFill(scheme)
        : selected
        ? scheme.secondaryContainer
        : scheme.surfaceContainerLow;
    final accent = live
        ? scheme.primary
        : (needsYou ? scheme.error : tokens.muted);
    final meta = <String>[
      if (row.assignee != null)
        row.assignee!
      else
        l10n.project_board_unassigned,
      if (row.waitingOn > 0) l10n.project_board_waiting_on(row.waitingOn),
      if (row.unlocks > 0) l10n.project_board_unlocks(row.unlocks),
    ].join(' · ');
    return Semantics(
      button: true,
      selected: selected,
      label: [
        row.id,
        row.title,
        if (card != null)
          phaseLabel(context, card)
        else
          columnLabel(context, row.column),
      ].join(', '),
      excludeSemantics: true,
      child: Material(
        key: live ? liveKey : null,
        color: fill,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(HermesRadius.lgPlus),
          side: selected && (live || needsYou)
              ? BorderSide(color: scheme.primary, width: 2)
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              HermesSpacing.md + 2,
              HermesSpacing.md + 2,
              HermesSpacing.md + 2,
              HermesSpacing.md,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    IssueMark(row: row, card: card),
                    const SizedBox(width: HermesSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                typeIcon(row.issueType),
                                size: 14,
                                color: accent,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  row.id,
                                  overflow: TextOverflow.ellipsis,
                                  style: text.labelMedium?.copyWith(
                                    color: accent,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ),
                              if (row.priority != null)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 1,
                                  ),
                                  decoration: BoxDecoration(
                                    color: live
                                        ? scheme.primaryContainer
                                        : scheme.surfaceContainerHighest,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    'P${row.priority}',
                                    style: text.labelSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: live
                                          ? scheme.onPrimaryContainer
                                          : scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            row.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: text.titleMedium?.copyWith(
                              fontWeight: FontWeight.w500,
                              height: 1.3,
                            ),
                          ),
                          if (card == null || !(live || needsYou)) ...[
                            const SizedBox(height: 4),
                            Text(
                              meta,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.bodySmall?.copyWith(
                                color: tokens.muted,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                if (card != null && (live || needsYou))
                  Padding(
                    padding: const EdgeInsets.only(
                      left: 52,
                      top: HermesSpacing.sm,
                    ),
                    child: PhaseLine(card: card, now: now ?? DateTime.now()),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "Verifying · gpt-6.2-sol · 14 min" over the wave (live), or "Needs you"
/// with Hermes's reason, still.
class PhaseLine extends StatelessWidget {
  const PhaseLine({required this.card, required this.now, super.key});

  final LiveCard card;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final color = card.needsYou ? scheme.error : scheme.primary;
    final detail = phaseDetail(context, card, now);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: phaseLabel(context, card),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              if (detail.isNotEmpty)
                TextSpan(
                  text: ' · $detail',
                  style: TextStyle(color: color),
                ),
            ],
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: text.bodyMedium?.copyWith(
            color: card.needsYou ? scheme.onErrorContainer : scheme.onSurface,
          ),
        ),
        if (card.live) ...[
          const SizedBox(height: HermesSpacing.sm),
          WavyProgressIndicator(
            animate: !reduceMotion(context),
            height: 10,
            color: scheme.primary,
            trackColor: scheme.primary.withValues(alpha: 0.16),
          ),
        ],
      ],
    );
  }
}

/// The run above the board: "Epic run · fold8-polish", progress, and a
/// button that filters the board to the run's issues.
class RunStrip extends StatelessWidget {
  const RunStrip({
    required this.run,
    required this.filtered,
    required this.onToggle,
    super.key,
  });

  final EpicRunSummary run;
  final bool filtered;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final l10n = context.l10n;
    final live = run.live > 0;
    return Material(
      color: live ? liveFill(scheme) : scheme.surfaceContainerLow,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onToggle,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
          child: Row(
            children: [
              ShapeMark(
                style: const MarkStyle(
                  ExpressiveShape.cookie,
                  MarkTone.primary,
                ),
                icon: HermesIcons.bolt,
                size: 36,
                colors: (scheme.primary, scheme.onPrimary),
                motion: live && !reduceMotion(context)
                    ? MarkMotion.morph
                    : MarkMotion.none,
              ),
              const SizedBox(width: HermesSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.project_board_run_title(run.epicId),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      [
                        l10n.project_board_run_progress(
                          run.done,
                          run.total,
                          run.live,
                        ),
                        if (run.needsYou > 0)
                          l10n.project_board_run_needs_you(run.needsYou),
                      ].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall?.copyWith(
                        color: run.needsYou > 0 ? scheme.error : scheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: HermesSpacing.sm),
              FilledButton.tonal(
                onPressed: onToggle,
                child: Text(
                  filtered
                      ? l10n.project_board_run_show_all
                      : l10n.project_board_run_watch,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A plain, honest state in place of the board: not available, no Beads,
/// or a failed first read with Retry.
class BoardStatePanel extends StatelessWidget {
  const BoardStatePanel({
    required this.icon,
    required this.title,
    this.body,
    this.onRetry,
    super.key,
  });

  final IconData icon;
  final String title;
  final String? body;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.all(HermesSpacing.lg),
      child: Material(
        color: scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(HermesRadius.lgPlus),
        ),
        child: Padding(
          padding: const EdgeInsets.all(HermesSpacing.lg),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: scheme.primary),
              const SizedBox(width: HermesSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: text.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (body != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        body!,
                        style: text.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    if (onRetry != null) ...[
                      const SizedBox(height: HermesSpacing.md),
                      FilledButton.tonal(
                        onPressed: onRetry,
                        child: Text(context.l10n.project_board_retry),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
