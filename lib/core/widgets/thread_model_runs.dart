import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../expressive/expressive.dart';
import '../l10n/l10n.dart';
import '../models/model_run.dart';
import '../theme/hermes_theme.dart';
import 'turn_fold.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

/// The thread page's "Models" card (canvas artboard 32): one line per model
/// CLI run the thread made. The model that actually answered is in large
/// type, the ID that was asked for under it. A check means they match, an
/// amber "Different" chip means another model (or thinking level) answered,
/// and a dash means the CLI kept no record, which is never shown as the
/// requested model. A tap opens where the answer came from, and any
/// warnings the CLI's record carried.
class ThreadModelRunsCard extends StatefulWidget {
  const ThreadModelRunsCard({required this.runs, super.key});

  final List<ModelRun> runs;

  static const cardKey = Key('thread-model-runs');
  static const differentCountKey = Key('thread-model-runs-different');
  static Key rowKey(String runId) => ValueKey<String>('model-run-$runId');
  static Key detailKey(String runId) =>
      ValueKey<String>('model-run-detail-$runId');

  @override
  State<ThreadModelRunsCard> createState() => _ThreadModelRunsCardState();
}

class _ThreadModelRunsCardState extends State<ThreadModelRunsCard> {
  /// The run whose detail is open; one at a time, as in the mock.
  String? _open;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final runs = widget.runs;
    final different = runs
        .where((run) => run.match == ModelRunMatch.different)
        .length;

    // An M3 Expressive segmented list (kit SegmentedListGroup): the group
    // title, then one tile per run with 2 dp gaps and 24 / 4 dp corners on
    // a surface-container role (hmy-prd9).
    return Padding(
      key: ThreadModelRunsCard.cardKey,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        child: SegmentedListGroup(
          title: l10n.thread_models_header(runs.length),
          trailing: different > 0
              ? _WarningChip(
                  key: ThreadModelRunsCard.differentCountKey,
                  text: l10n.thread_models_different_count(different),
                )
              : null,
          children: [
            for (final run in runs)
              _RunTile(
                key: ValueKey<String>(run.runId),
                child: _RunRow(
                  run: run,
                  open: _open == run.runId,
                  onToggle: () => setState(
                    () => _open = _open == run.runId ? null : run.runId,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// One run's tile in the segmented group: its corners come from where it
/// sits (SegmentScope).
class _RunTile extends StatelessWidget {
  const _RunTile({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final position = SegmentScope.maybeOf(context) ?? SegmentPosition.only;
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerHigh,
      borderRadius: position.radius(),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}

class _RunRow extends StatelessWidget {
  const _RunRow({
    required this.run,
    required this.open,
    required this.onToggle,
  });

  final ModelRun run;
  final bool open;
  final VoidCallback onToggle;

  static const double _cliWidth = 52;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = HermesTokens.of(context);
    final match = run.match;
    final servedName = run.servedName ?? l10n.thread_model_not_reported;
    final servedColor = switch (match) {
      ModelRunMatch.same => scheme.onSurface,
      ModelRunMatch.different => tokens.warning,
      ModelRunMatch.notReported => tokens.muted,
    };
    final mono = theme.textTheme.labelSmall?.copyWith(
      fontFamily: 'monospace',
      fontFamilyFallback: const ['RobotoMono', 'Roboto Mono'],
    );
    // "asked for <id>", the ID in monospace wherever the language puts it.
    TextSpan askedFor(String text) {
      final at = text.indexOf(run.requested);
      if (at < 0) return TextSpan(text: text);
      return TextSpan(
        children: [
          TextSpan(text: text.substring(0, at)),
          TextSpan(text: run.requested, style: mono),
          TextSpan(text: text.substring(at + run.requested.length)),
        ],
      );
    }

    final status = switch (match) {
      ModelRunMatch.same => l10n.thread_model_same,
      ModelRunMatch.different => l10n.thread_model_different,
      ModelRunMatch.notReported => l10n.thread_model_not_reported,
    };

    final line = Semantics(
      button: true,
      expanded: open,
      excludeSemantics: true,
      label: [
        run.cli,
        servedName,
        l10n.thread_model_asked_for(run.requested),
        if (match != ModelRunMatch.notReported) status,
        if (run.warnings.isNotEmpty)
          l10n.thread_model_warning_count(run.warnings.length),
      ].join(', '),
      onTapHint: open ? l10n.activity_hide_details : l10n.activity_show_details,
      onTap: onToggle,
      child: InkWell(
        key: ThreadModelRunsCard.rowKey(run.runId),
        onTap: onToggle,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              HermesSpacing.lg,
              HermesSpacing.sm,
              HermesSpacing.md,
              HermesSpacing.sm,
            ),
            child: Row(
              children: [
                Container(
                  width: _cliWidth,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 2,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest,
                    // M3 corner radius scale: small (8 dp).
                    borderRadius: BorderRadius.circular(HermesRadius.sm),
                  ),
                  child: Text(
                    run.cli,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: mono?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(width: HermesSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        servedName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: servedColor,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text.rich(
                        askedFor(l10n.thread_model_asked_for(run.requested)),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: tokens.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: HermesSpacing.sm),
                if (run.warnings.isNotEmpty &&
                    match != ModelRunMatch.different) ...[
                  Icon(
                    HermesIcons.warningAmber,
                    size: 18,
                    color: tokens.warning,
                  ),
                  const SizedBox(width: HermesSpacing.xs),
                ],
                switch (match) {
                  ModelRunMatch.same => Icon(
                    HermesIcons.checkCircle,
                    size: 20,
                    color: scheme.primary,
                  ),
                  ModelRunMatch.different => _WarningChip(
                    text: l10n.thread_model_different,
                    icon: true,
                  ),
                  ModelRunMatch.notReported => Icon(
                    HermesIcons.removeCircle,
                    size: 20,
                    color: tokens.muted,
                  ),
                },
                const SizedBox(width: HermesSpacing.xs),
                SpringValueBuilder(
                  value: open ? math.pi : 0,
                  builder: (context, angle, child) =>
                      Transform.rotate(angle: angle, child: child),
                  child: Icon(
                    HermesIcons.expandMore,
                    size: 18,
                    color: tokens.muted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    final duration = run.duration;
    final meta = [
      if (duration != null)
        l10n.thread_model_ran(formatTurnDuration(context, duration)),
      if (run.ok == false) l10n.thread_model_unfinished,
    ].join(' · ');
    final detail = Padding(
      key: ThreadModelRunsCard.detailKey(run.runId),
      padding: const EdgeInsets.fromLTRB(
        HermesSpacing.lg + _cliWidth + HermesSpacing.md,
        0,
        HermesSpacing.lg,
        HermesSpacing.md,
      ),
      child: SelectionArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _detail(context),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            for (final warning in run.warnings) ...[
              const SizedBox(height: HermesSpacing.xs),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Icon(
                      HermesIcons.warningAmber,
                      size: 16,
                      color: tokens.warning,
                    ),
                  ),
                  const SizedBox(width: HermesSpacing.xs),
                  Expanded(
                    child: Text(
                      warning,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            if (meta.isNotEmpty) ...[
              const SizedBox(height: HermesSpacing.xs),
              Text(
                meta,
                style: theme.textTheme.bodySmall?.copyWith(color: tokens.muted),
              ),
            ],
          ],
        ),
      ),
    );

    // The detail opens on the default spatial spring and retargets if
    // tapped again mid-way.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        line,
        SpringReveal(open: open, child: detail),
      ],
    );
  }

  /// Where the served model came from, and what that means for this run.
  String _detail(BuildContext context) {
    final l10n = context.l10n;
    if (run.match == ModelRunMatch.notReported) {
      return l10n.thread_model_no_record;
    }
    final from = switch (run.source) {
      'model_usage' => l10n.thread_model_source_usage,
      'api_response' => l10n.thread_model_source_response,
      'conversation_db' => l10n.thread_model_source_store,
      _ => l10n.thread_model_source_other,
    };
    if (run.match != ModelRunMatch.different) return from;
    return '$from ${l10n.thread_model_answered_instead(run.servedName!, run.requested)}';
  }
}

/// The amber chip that marks a different model.
class _WarningChip extends StatelessWidget {
  const _WarningChip({required this.text, this.icon = false, super.key});

  final String text;
  final bool icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = HermesTokens.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: tokens.warningContainer,
        borderRadius: BorderRadius.circular(HermesRadius.sm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon) ...[
            Icon(
              HermesIcons.warningAmber,
              size: 14,
              color: tokens.onWarningContainer,
            ),
            const SizedBox(width: HermesSpacing.xs),
          ],
          Text(
            text,
            style: theme.textTheme.labelMedium?.copyWith(
              color: tokens.onWarningContainer,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
