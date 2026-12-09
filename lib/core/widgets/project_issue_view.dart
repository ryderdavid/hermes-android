import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../expressive/loading.dart';
import '../l10n/l10n.dart';
import '../models/project_board.dart';
import '../services/app_notices.dart';
import '../services/project_board_client.dart';
import '../theme/hermes_theme.dart';
import 'project_board_parts.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

/// The issue sheet (hmy-cc3m.5): identity, a Now panel while live, the
/// acceptance criteria with the run's evidence, folded text, dependencies.
/// Reads the issue (and, while live, its card journey for evidence) itself;
/// used as the unfolded right pane and inside the cover screen's route.
class ProjectIssueView extends StatefulWidget {
  const ProjectIssueView({
    required this.client,
    required this.projectId,
    required this.row,
    this.card,
    this.epicTitle,
    this.onOpenExecution,
    this.onOpenIssue,
    this.now,
    super.key,
  });

  final ProjectBoardClient client;
  final String projectId;

  /// The board's row, shown at once while the full issue loads.
  final BeadRow row;
  final LiveCard? card;
  final String? epicTitle;
  final VoidCallback? onOpenExecution;
  final ValueChanged<String>? onOpenIssue;
  final DateTime? now;

  @override
  State<ProjectIssueView> createState() => _ProjectIssueViewState();
}

class _ProjectIssueViewState extends State<ProjectIssueView> {
  BeadDetail? _detail;
  CardJourney? _journey;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _read();
  }

  @override
  void didUpdateWidget(ProjectIssueView old) {
    super.didUpdateWidget(old);
    if (old.row.id != widget.row.id ||
        old.card?.phaseKey != widget.card?.phaseKey) {
      _read();
    }
  }

  Future<void> _read() async {
    final id = widget.row.id;
    final card = widget.card;
    try {
      final detail = await widget.client.issue(widget.projectId, id);
      CardJourney? journey;
      if (card != null) {
        try {
          journey = await widget.client.card(widget.projectId, card.runId, id);
        } catch (_) {
          journey = null;
        }
      }
      if (!mounted || widget.row.id != id) return;
      setState(() {
        _detail = detail;
        _journey = journey;
        _failed = false;
      });
    } catch (_) {
      if (mounted && widget.row.id == id) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final l10n = context.l10n;
    final row = _detail?.row ?? widget.row;
    final detail = _detail;
    final card = widget.card;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        HermesSpacing.lg,
        HermesSpacing.sm,
        HermesSpacing.lg,
        HermesSpacing.xxl,
      ),
      children: [
        Row(
          children: [
            Icon(
              typeIcon(row.issueType),
              size: 16,
              color: scheme.onSurfaceVariant,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                [
                  row.id,
                  ?row.issueType,
                  if (row.priority != null) 'P${row.priority}',
                ].join(' · '),
                style: text.labelLarge?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
            IconButton(
              tooltip: l10n.project_issue_copy_id,
              icon: const Icon(HermesIcons.contentCopy, size: 20),
              onPressed: () {
                Clipboard.setData(ClipboardData(text: row.id));
                appNotices.success(l10n.project_issue_copied);
              },
            ),
          ],
        ),
        Text(
          row.title,
          style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: HermesSpacing.md),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            _Chip(
              label: columnLabel(context, row.column),
              icon: columnIcon(row.column),
              strong: true,
            ),
            for (final label in row.labels) _Chip(label: label),
          ],
        ),
        if (card != null && (card.live || card.needsYou)) ...[
          const SizedBox(height: HermesSpacing.lg),
          _NowPanel(
            card: card,
            epic: widget.epicTitle,
            now: widget.now ?? DateTime.now(),
            onOpen: widget.onOpenExecution,
          ),
        ] else if (card != null && widget.onOpenExecution != null) ...[
          const SizedBox(height: HermesSpacing.md),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: widget.onOpenExecution,
              icon: const Icon(HermesIcons.timeline),
              label: Text(
                '${phaseLabel(context, card)} · ${l10n.project_issue_open_execution}',
              ),
            ),
          ),
        ],
        const SizedBox(height: HermesSpacing.lg),
        if (_failed && detail == null)
          BoardStatePanel(
            icon: HermesIcons.error,
            title: l10n.project_issue_failed,
            onRetry: _read,
          )
        else if (detail == null)
          const Padding(
            padding: EdgeInsets.all(HermesSpacing.xl),
            child: Center(child: WavyProgressIndicator(height: 10)),
          )
        else ...[
          if (detail.acceptanceItems.isNotEmpty)
            _Acceptance(items: detail.acceptanceItems, journey: _journey),
          for (final (title, body) in [
            (l10n.project_issue_description, detail.description),
            (l10n.project_issue_design, detail.design),
            (l10n.project_issue_notes, detail.notes),
          ])
            if (body != null) _Folded(title: title, body: body),
          _Links(detail: detail, onOpen: widget.onOpenIssue),
          if (detail.closeReason != null)
            Padding(
              padding: const EdgeInsets.only(top: HermesSpacing.md),
              child: Text(
                l10n.project_issue_closed_because(detail.closeReason!),
                style: text.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          _Details(detail: detail),
        ],
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, this.icon, this.strong = false});
  final String label;
  final IconData? icon;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Container(
      height: 28,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: strong ? scheme.secondaryContainer : null,
        border: strong ? null : Border.all(color: scheme.outlineVariant),
        borderRadius: BorderRadius.circular(HermesRadius.sm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(
              icon,
              size: 14,
              color: strong
                  ? scheme.onSecondaryContainer
                  : scheme.onSurfaceVariant,
            ),
            const SizedBox(width: 6),
          ],
          Text(
            label,
            style: text.labelMedium?.copyWith(
              color: strong
                  ? scheme.onSecondaryContainer
                  : scheme.onSurfaceVariant,
              fontWeight: strong ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _NowPanel extends StatelessWidget {
  const _NowPanel({
    required this.card,
    required this.now,
    this.epic,
    this.onOpen,
  });
  final LiveCard card;
  final DateTime now;
  final String? epic;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final l10n = context.l10n;
    return Material(
      color: card.needsYou
          ? Color.alphaBlend(
              scheme.errorContainer.withValues(alpha: 0.4),
              scheme.surfaceContainerLow,
            )
          : liveFill(scheme),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(HermesRadius.xl),
      ),
      child: Padding(
        padding: const EdgeInsets.all(HermesSpacing.md + 2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.project_issue_now(epic ?? card.runId),
              style: text.labelMedium?.copyWith(
                color: card.needsYou ? scheme.error : scheme.primary,
              ),
            ),
            const SizedBox(height: 6),
            PhaseLine(card: card, now: now),
            if (onOpen != null) ...[
              const SizedBox(height: HermesSpacing.md),
              FilledButton.icon(
                onPressed: onOpen,
                icon: const Icon(HermesIcons.chevronRight),
                iconAlignment: IconAlignment.end,
                label: Text(l10n.project_issue_open_execution),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The criteria, each ticked only when the handoff named it, with its source;
/// Hermes's own probe result shown when verification recorded one.
class _Acceptance extends StatelessWidget {
  const _Acceptance({required this.items, this.journey});
  final List<String> items;
  final CardJourney? journey;

  static String _norm(String s) =>
      s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final l10n = context.l10n;
    final evidence = {
      for (final e in journey?.evidence ?? const <CriterionEvidence>[])
        _norm(e.criterion): e.evidence,
    };
    final probes = {
      for (final p in journey?.probes ?? const <MapEntry<String, bool?>>[])
        _norm(p.key): p.value,
    };
    final met = items.where((i) => evidence.containsKey(_norm(i))).length;
    return _Section(
      title: l10n.project_issue_acceptance,
      trailing: journey == null
          ? null
          : l10n.project_issue_acceptance_met(met, items.length),
      children: [
        for (final item in items)
          Builder(
            builder: (context) {
              final key = _norm(item);
              final proof = evidence[key];
              final probe = probes[key];
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: proof != null ? scheme.primary : null,
                        shape: BoxShape.circle,
                        border: proof != null
                            ? null
                            : Border.all(color: scheme.outline, width: 2),
                      ),
                      child: proof != null
                          ? Icon(
                              HermesIcons.check,
                              size: 16,
                              color: scheme.onPrimary,
                            )
                          : null,
                    ),
                    const SizedBox(width: HermesSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item, style: text.bodyMedium),
                          if (journey != null)
                            Text(
                              [
                                proof != null
                                    ? l10n.project_issue_evidence(proof)
                                    : l10n.project_issue_no_evidence,
                                if (probe == true) l10n.project_issue_verified,
                                if (probe == false)
                                  l10n.project_issue_check_failed,
                              ].join(' · '),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: text.bodySmall?.copyWith(
                                color: probe == false
                                    ? scheme.error
                                    : scheme.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children, this.trailing});
  final String title;
  final String? trailing;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: HermesSpacing.md),
      child: Material(
        color: scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(HermesRadius.lgPlus),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            HermesSpacing.lg,
            HermesSpacing.md + 2,
            HermesSpacing.lg,
            HermesSpacing.md,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: text.labelLarge?.copyWith(
                        color: scheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (trailing != null)
                    Text(
                      trailing!,
                      style: text.labelMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              ...children,
            ],
          ),
        ),
      ),
    );
  }
}

class _Folded extends StatefulWidget {
  const _Folded({required this.title, required this.body});
  final String title;
  final String body;

  @override
  State<_Folded> createState() => _FoldedState();
}

class _FoldedState extends State<_Folded> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final l10n = context.l10n;
    final style = text.bodyMedium?.copyWith(
      color: scheme.onSurfaceVariant,
      height: 1.45,
    );
    return _Section(
      title: widget.title,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final painter = TextPainter(
              text: TextSpan(text: widget.body, style: style),
              maxLines: 3,
              textDirection: Directionality.of(context),
              textScaler: MediaQuery.textScalerOf(context),
            )..layout(maxWidth: constraints.maxWidth);
            final long = painter.didExceedMaxLines;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AnimatedSize(
                  duration: reduceMotion(context)
                      ? Duration.zero
                      : HermesMotion.standard,
                  curve: HermesMotion.curve,
                  alignment: Alignment.topCenter,
                  child: Text(
                    widget.body,
                    maxLines: _open ? null : 3,
                    overflow: _open ? null : TextOverflow.ellipsis,
                    style: style,
                  ),
                ),
                if (long)
                  TextButton(
                    style: TextButton.styleFrom(padding: EdgeInsets.zero),
                    onPressed: () => setState(() => _open = !_open),
                    child: Text(
                      _open
                          ? l10n.project_issue_show_less
                          : l10n.project_issue_show_more,
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _Links extends StatelessWidget {
  const _Links({required this.detail, this.onOpen});
  final BeadDetail detail;
  final ValueChanged<String>? onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final groups = [
      (l10n.project_issue_waiting_on, detail.waitingOnIssues),
      (l10n.project_issue_unlocks, detail.unlocksIssues),
      (l10n.project_issue_part_of, [?detail.parent]),
    ];
    if (groups.every((g) => g.$2.isEmpty)) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: HermesSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (label, links) in groups)
            if (links.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      label,
                      style: text.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    for (final link in links)
                      ActionChip(
                        onPressed: onOpen == null
                            ? null
                            : () => onOpen!(link.id),
                        label: Text(
                          link.title == null
                              ? link.id
                              : '${link.id} · ${link.title}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({required this.detail});
  final BeadDetail detail;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final rows = [
      (
        l10n.project_issue_assignee,
        detail.row.assignee ?? l10n.project_board_unassigned,
      ),
      if (detail.createdAt != null)
        (l10n.project_issue_created, detail.createdAt!.split('T').first),
      if (detail.commentCount > 0)
        (l10n.project_issue_comments, '${detail.commentCount}'),
    ];
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return _Section(
      title: l10n.project_issue_details,
      children: [
        for (final (label, value) in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                SizedBox(
                  width: 110,
                  child: Text(
                    label,
                    style: text.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
                Expanded(child: Text(value, style: text.bodyMedium)),
              ],
            ),
          ),
      ],
    );
  }
}
