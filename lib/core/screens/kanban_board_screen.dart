import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:flutter/material.dart';

import '../expressive/expressive.dart';
import '../l10n/l10n.dart';
import '../models/kanban_board.dart';
import '../services/kanban_board_source.dart';
import '../surfaces/a2ui/a2ui_surface_renderer.dart';
import '../surfaces/surface_renderer.dart';
import '../theme/hermes_theme.dart';
import '../utils/kanban_board_a2ui.dart';
import '../widgets/hermes_components.dart';
import '../widgets/surface_card.dart';

/// Where the list pane ends and the detail pane starts, or `null` for one
/// pane. Two panes only when the detail gets at least [minDetailWidth]; a
/// separating hinge (or a half-open fold) becomes the gap, so no pane sits
/// under it. A flat fold with no width obstructs nothing and is ignored.
({double listWidth, double gap})? kanbanPaneSplit(
  double width,
  List<DisplayFeature> features, {
  double minListWidth = 280,
  double minDetailWidth = 320,
}) {
  if (width < 600) return null;
  for (final feature in features) {
    final bounds = feature.bounds;
    final vertical = bounds.height >= bounds.width;
    final separating =
        feature.type == DisplayFeatureType.hinge ||
        (feature.type == DisplayFeatureType.fold &&
            feature.state == DisplayFeatureState.postureHalfOpened);
    if (!vertical || !separating) continue;
    if (bounds.left <= 0 || bounds.right >= width) continue;
    if (bounds.left < minListWidth || width - bounds.right < minDetailWidth) {
      return null;
    }
    return (listWidth: bounds.left, gap: bounds.width);
  }
  final listWidth = (width * 0.42).clamp(300.0, 400.0);
  if (width - listWidth < minDetailWidth) return null;
  return (listWidth: listWidth, gap: 0);
}

/// The Hermes Kanban execution board: every card on the board, filtered by
/// lane, with a selected card's details. Read only.
///
/// On a cover screen it is one column of lane-filtered cards; tapping one
/// replaces the list with its details and Back returns to the list. When
/// the window is wide enough it becomes list-detail, side by side. The
/// selected card and lane live in this state, so they survive folding,
/// resizing and Back.
class KanbanBoardScreen extends StatefulWidget {
  const KanbanBoardScreen({required this.source, super.key});

  final KanbanBoardSource source;

  static const listKey = Key('kanban-board-list');
  static const detailKey = Key('kanban-board-detail');
  static const previewBannerKey = Key('kanban-board-preview-banner');
  static const summaryKey = Key('kanban-board-summary');
  static const selectPromptKey = Key('kanban-board-select-prompt');
  static const loadingKey = Key('kanban-board-loading');
  static const emptyKey = Key('kanban-board-empty');
  static const laneEmptyKey = Key('kanban-board-lane-empty');
  static const unavailableKey = Key('kanban-board-unavailable');
  static const errorKey = Key('kanban-board-error');
  static const refreshKey = Key('kanban-board-refresh');

  static Key laneKey(KanbanLaneFilter lane) =>
      ValueKey<String>('kanban-board-lane-${lane.name}');
  static Key cardKey(String id) => ValueKey<String>('kanban-board-card-$id');

  @override
  State<KanbanBoardScreen> createState() => _KanbanBoardScreenState();
}

class _KanbanBoardScreenState extends State<KanbanBoardScreen> {
  KanbanBoardSnapshot? _board;
  Object? _error;
  bool _loading = false;
  int _generation = 0;
  KanbanLaneFilter _lane = KanbanLaneFilter.active;
  String? _selectedId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(KanbanBoardScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Another board: nothing read from the old one may show as this one's.
    if (!identical(oldWidget.source, widget.source)) {
      _board = null;
      _error = null;
      _selectedId = null;
      _load();
    }
  }

  Future<void> _load() async {
    final generation = ++_generation;
    setState(() => _loading = true);
    try {
      final board = await widget.source.read();
      if (!mounted || generation != _generation) return;
      setState(() {
        _board = board;
        _error = null;
        if (board.taskById(_selectedId) == null) _selectedId = null;
      });
    } catch (error) {
      if (!mounted || generation != _generation) return;
      setState(() => _error = error);
    } finally {
      if (mounted && generation == _generation) {
        setState(() => _loading = false);
      }
    }
  }

  void _select(String id) => setState(() => _selectedId = id);
  void _clearSelection() => setState(() => _selectedId = null);
  void _pickLane(KanbanLaneFilter lane) => setState(() => _lane = lane);

  bool get _synthetic =>
      widget.source.provenance != KanbanBoardProvenance.gatewayRead;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final split = kanbanPaneSplit(
          constraints.maxWidth,
          MediaQuery.displayFeaturesOf(context),
        );
        final selected = _board?.taskById(_selectedId);
        final detailOnly = split == null && selected != null;
        return PopScope(
          // One pane showing a card: Back returns to the list first.
          canPop: !detailOnly,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && detailOnly) _clearSelection();
          },
          child: Scaffold(
            appBar: _appBar(context, detailOnly: detailOnly),
            body: SafeArea(
              top: false,
              child: split == null
                  ? _singlePane(context, selected)
                  : _twoPane(context, split, selected),
            ),
          ),
        );
      },
    );
  }

  PreferredSizeWidget _appBar(
    BuildContext context, {
    required bool detailOnly,
  }) {
    final l10n = context.l10n;
    final tokens = HermesTokens.of(context);
    final subtitle = _synthetic
        ? l10n.kanban_board_preview_subtitle
        : _board?.boardName;
    return AppBar(
      leading: detailOnly
          ? BackButton(onPressed: _clearSelection)
          : (Navigator.of(context).canPop() ? const BackButton() : null),
      titleSpacing: detailOnly || Navigator.of(context).canPop() ? 0 : null,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(l10n.kanban_board_title, maxLines: 1),
          if (subtitle != null)
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(
                context,
              ).textTheme.labelMedium?.copyWith(color: tokens.muted),
            ),
        ],
      ),
      actions: [
        IconButton(
          key: KanbanBoardScreen.refreshKey,
          tooltip: l10n.kanban_board_refresh,
          onPressed: _loading ? null : _load,
          icon: const Icon(Icons.refresh_rounded),
        ),
      ],
      bottom: _loading && _board != null && !_reduceMotion(context)
          ? const PreferredSize(
              preferredSize: Size.fromHeight(2),
              child: LinearProgressIndicator(minHeight: 2),
            )
          : null,
    );
  }

  Widget _singlePane(BuildContext context, KanbanBoardTask? selected) {
    final child = selected == null
        ? _listPane(context, split: false)
        : _detailScroll(context, selected);
    if (_reduceMotion(context)) return child;
    return AnimatedSwitcher(
      duration: HermesMotion.standard,
      switchInCurve: HermesMotion.curve,
      switchOutCurve: HermesMotion.curve,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween(
            begin: const Offset(0, 0.02),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        ),
      ),
      child: KeyedSubtree(key: ValueKey<String?>(selected?.id), child: child),
    );
  }

  Widget _twoPane(
    BuildContext context,
    ({double listWidth, double gap}) split,
    KanbanBoardTask? selected,
  ) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: split.listWidth,
          child: _listPane(context, split: true),
        ),
        SizedBox(width: split.gap),
        Expanded(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              split.gap > 0 ? HermesSpacing.lg : HermesSpacing.xs,
              HermesSpacing.sm,
              HermesSpacing.lg,
              HermesSpacing.lg,
            ),
            child: Material(
              color: scheme.surfaceContainerLow,
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.all(
                  Radius.circular(HermesRadius.xlPlus),
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: selected == null
                  ? _placeholder(context)
                  : _detailScroll(context, selected),
            ),
          ),
        ),
      ],
    );
  }

  // ── List pane ──────────────────────────────────────────────────────────

  Widget _listPane(BuildContext context, {required bool split}) {
    final board = _board;
    final children = <Widget>[
      if (_synthetic) const _PreviewBanner(),
      if (board == null)
        _stateFor(context)
      else ...[
        _LaneFilters(board: board, selected: _lane, onSelected: _pickLane),
        ..._sections(context, board, split: split),
      ],
    ];
    return ListView(
      key: KanbanBoardScreen.listKey,
      padding: const EdgeInsets.fromLTRB(
        HermesSpacing.lg,
        HermesSpacing.sm,
        HermesSpacing.lg,
        HermesSpacing.xxl,
      ),
      children: children,
    );
  }

  Widget _stateFor(BuildContext context) {
    final l10n = context.l10n;
    final error = _error;
    if (error is KanbanBoardUnavailable) {
      return ErrorState.unsupported(
        key: KanbanBoardScreen.unavailableKey,
        title: l10n.kanban_board_unavailable_title,
        message: l10n.kanban_board_unavailable_body,
      );
    }
    if (error != null) {
      return ErrorState(
        key: KanbanBoardScreen.errorKey,
        title: l10n.kanban_board_error_title,
        message: l10n.kanban_board_error_body,
        onRetry: _load,
      );
    }
    return const _LoadingState();
  }

  List<Widget> _sections(
    BuildContext context,
    KanbanBoardSnapshot board, {
    required bool split,
  }) {
    final l10n = context.l10n;
    if (board.tasks.isEmpty) {
      return [
        EmptyState(
          key: KanbanBoardScreen.emptyKey,
          icon: Icons.view_kanban_outlined,
          title: l10n.kanban_board_empty_title,
          message: l10n.kanban_board_empty_body,
        ),
      ];
    }
    final sections = kanbanLaneSections(board, _lane);
    if (sections.isEmpty) {
      return [
        EmptyState(
          key: KanbanBoardScreen.laneEmptyKey,
          icon: kanbanLaneIcon(_lane),
          title: l10n.kanban_board_lane_empty_title(
            kanbanLaneLabel(context, _lane),
          ),
          message: l10n.kanban_board_lane_empty_body,
          actionLabel: _lane == KanbanLaneFilter.active
              ? null
              : l10n.kanban_board_show_active,
          onAction: () => _pickLane(KanbanLaneFilter.active),
        ),
      ];
    }
    return [
      for (final (column, tasks) in sections) ...[
        _SectionHeader(column: column, count: tasks.length),
        for (final task in tasks)
          Padding(
            padding: const EdgeInsets.only(bottom: HermesSpacing.sm),
            child: KanbanBoardCardTile(
              key: KanbanBoardScreen.cardKey(task.id),
              task: task,
              selected: split && task.id == _selectedId,
              onTap: () => _select(task.id),
            ),
          ),
      ],
    ];
  }

  // ── Detail pane ────────────────────────────────────────────────────────

  Widget _detailScroll(BuildContext context, KanbanBoardTask task) {
    return SelectionArea(
      child: ListView(
        key: KanbanBoardScreen.detailKey,
        padding: const EdgeInsets.fromLTRB(
          HermesSpacing.xl,
          HermesSpacing.lg,
          HermesSpacing.xl,
          HermesSpacing.xxl,
        ),
        children: [
          KanbanBoardCardDetail(
            task: task,
            synthetic: _synthetic,
            boardName: _board?.boardName,
            readAt: _board?.readAt,
          ),
        ],
      ),
    );
  }

  Widget _placeholder(BuildContext context) {
    final l10n = context.l10n;
    final tokens = HermesTokens.of(context);
    final board = _board;
    return ListView(
      key: KanbanBoardScreen.selectPromptKey,
      padding: const EdgeInsets.all(HermesSpacing.xl),
      children: [
        Icon(Icons.touch_app_outlined, size: 32, color: tokens.muted),
        const SizedBox(height: HermesSpacing.md),
        Semantics(
          header: true,
          child: Text(
            l10n.kanban_board_select_title,
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        const SizedBox(height: HermesSpacing.xs),
        Text(
          l10n.kanban_board_select_body,
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: tokens.muted),
        ),
        if (board != null && board.tasks.isNotEmpty) ...[
          const SizedBox(height: HermesSpacing.xl),
          KanbanBoardSummaryModule(board: board),
        ],
      ],
    );
  }
}

bool _reduceMotion(BuildContext context) =>
    MediaQuery.maybeDisableAnimationsOf(context) ?? false;

// ── Labels and marks ─────────────────────────────────────────────────────

String kanbanColumnLabel(BuildContext context, KanbanColumn column) {
  final l10n = context.l10n;
  return switch (column) {
    KanbanColumn.triage => l10n.kanban_board_column_triage,
    KanbanColumn.todo => l10n.kanban_board_column_todo,
    KanbanColumn.scheduled => l10n.kanban_board_column_scheduled,
    KanbanColumn.ready => l10n.kanban_board_column_ready,
    KanbanColumn.running => l10n.kanban_status_running,
    KanbanColumn.blocked => l10n.kanban_status_blocked,
    KanbanColumn.review => l10n.kanban_status_review,
    KanbanColumn.done => l10n.kanban_status_done,
  };
}

String kanbanLaneLabel(BuildContext context, KanbanLaneFilter lane) {
  final l10n = context.l10n;
  return switch (lane) {
    KanbanLaneFilter.active => l10n.kanban_board_lane_active,
    KanbanLaneFilter.blocked => l10n.kanban_status_blocked,
    KanbanLaneFilter.review => l10n.kanban_status_review,
    KanbanLaneFilter.running => l10n.kanban_status_running,
    KanbanLaneFilter.queued => l10n.kanban_board_lane_queued,
    KanbanLaneFilter.done => l10n.kanban_status_done,
  };
}

String? kanbanBlockLabel(BuildContext context, KanbanBlockKind? kind) {
  final l10n = context.l10n;
  return switch (kind) {
    KanbanBlockKind.dependency => l10n.kanban_board_block_dependency,
    KanbanBlockKind.needsInput => l10n.kanban_board_block_needs_input,
    KanbanBlockKind.capability => l10n.kanban_board_block_capability,
    KanbanBlockKind.transient => l10n.kanban_board_block_transient,
    KanbanBlockKind.unknown || null => null,
  };
}

/// [at] relative to the board read's clock [readAt] (the server's `now`),
/// so a phone clock that drifts cannot age a card; the local date and time
/// when the read carried no clock.
String kanbanWhen(BuildContext context, DateTime at, DateTime? readAt) {
  final l10n = context.l10n;
  if (readAt == null) {
    final material = MaterialLocalizations.of(context);
    final local = at.toLocal();
    return '${material.formatShortDate(local)} · '
        '${material.formatTimeOfDay(TimeOfDay.fromDateTime(local))}';
  }
  final age = readAt.difference(at);
  if (age.inMinutes < 1) return l10n.kanban_board_ago_now;
  if (age.inHours < 1) return l10n.kanban_board_ago_minutes(age.inMinutes);
  if (age.inDays < 1) return l10n.kanban_board_ago_hours(age.inHours);
  return l10n.kanban_board_ago_days(age.inDays);
}

IconData kanbanColumnIcon(KanbanColumn column) => switch (column) {
  KanbanColumn.triage => Icons.filter_list_rounded,
  KanbanColumn.todo => Icons.radio_button_unchecked_rounded,
  KanbanColumn.scheduled => Icons.schedule_rounded,
  KanbanColumn.ready => Icons.play_arrow_rounded,
  KanbanColumn.running => Icons.sync_rounded,
  KanbanColumn.blocked => Icons.block_rounded,
  KanbanColumn.review => Icons.rate_review_outlined,
  KanbanColumn.done => Icons.check_rounded,
};

IconData kanbanLaneIcon(KanbanLaneFilter lane) => switch (lane) {
  KanbanLaneFilter.active => Icons.view_agenda_outlined,
  KanbanLaneFilter.blocked => Icons.block_rounded,
  KanbanLaneFilter.review => Icons.rate_review_outlined,
  KanbanLaneFilter.running => Icons.sync_rounded,
  KanbanLaneFilter.queued => Icons.queue_rounded,
  KanbanLaneFilter.done => Icons.check_rounded,
};

/// The column's expressive mark: shape and glyph differ per column, so the
/// state reads without color. A running card's mark morphs unless the
/// system asks for reduced motion.
class KanbanColumnMark extends StatelessWidget {
  const KanbanColumnMark(this.column, {this.size = 40, super.key});

  final KanbanColumn column;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tokens = HermesTokens.of(context);
    (Color, Color) tint(Color hue) {
      final fill = Color.alphaBlend(
        hue.withValues(alpha: 0.22),
        scheme.surfaceContainerHigh,
      );
      return (fill, legibleOn(hue, fill, ink: scheme.onSurface));
    }

    final (shape, colors) = switch (column) {
      KanbanColumn.blocked => (ExpressiveShape.cookie4, tint(tokens.blocked)),
      KanbanColumn.review => (
        ExpressiveShape.flower,
        (scheme.tertiaryContainer, scheme.onTertiaryContainer),
      ),
      KanbanColumn.running => (
        ExpressiveShape.cookie,
        (scheme.primaryContainer, scheme.onPrimaryContainer),
      ),
      KanbanColumn.done => (ExpressiveShape.cookie6, tint(tokens.success)),
      KanbanColumn.ready => (
        ExpressiveShape.soft,
        (scheme.secondaryContainer, scheme.onSecondaryContainer),
      ),
      KanbanColumn.scheduled => (
        ExpressiveShape.sunny,
        (scheme.secondaryContainer, scheme.onSecondaryContainer),
      ),
      KanbanColumn.todo || KanbanColumn.triage => (
        ExpressiveShape.soft,
        (scheme.surfaceContainerHighest, scheme.onSurfaceVariant),
      ),
    };
    final morph = column == KanbanColumn.running && !_reduceMotion(context);
    return ShapeMark(
      style: MarkStyle(shape, MarkTone.secondary),
      icon: kanbanColumnIcon(column),
      size: size,
      iconScale: 0.5,
      colors: colors,
      motion: morph ? MarkMotion.morph : MarkMotion.none,
    );
  }
}

// ── Pieces ───────────────────────────────────────────────────────────────

class _PreviewBanner extends StatelessWidget {
  const _PreviewBanner();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Padding(
      key: KanbanBoardScreen.previewBannerKey,
      padding: const EdgeInsets.only(bottom: HermesSpacing.md),
      child: MergeSemantics(
        child: Container(
          padding: const EdgeInsets.all(HermesSpacing.md),
          decoration: BoxDecoration(
            color: scheme.tertiaryContainer,
            borderRadius: HermesRadius.card,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.science_outlined,
                size: 20,
                color: scheme.onTertiaryContainer,
              ),
              const SizedBox(width: HermesSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.kanban_board_preview_banner_title,
                      style: text.titleSmall?.copyWith(
                        color: scheme.onTertiaryContainer,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.kanban_board_preview_banner_body,
                      style: text.bodySmall?.copyWith(
                        color: scheme.onTertiaryContainer,
                      ),
                    ),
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

class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tokens = HermesTokens.of(context);
    return Padding(
      key: KanbanBoardScreen.loadingKey,
      padding: const EdgeInsets.symmetric(vertical: HermesSpacing.xxl),
      child: Semantics(
        liveRegion: true,
        label: l10n.kanban_board_loading,
        child: ExcludeSemantics(
          child: Column(
            children: [
              _reduceMotion(context)
                  ? const KanbanColumnMark(KanbanColumn.running, size: 48)
                  : const ExpressiveLoadingIndicator(),
              const SizedBox(height: HermesSpacing.lg),
              Text(
                l10n.kanban_board_loading,
                style: tokens.typography.body.copyWith(color: tokens.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The lane filter: one wrapping group of chips, each with its count, so a
/// cover screen never needs sideways scrolling.
class _LaneFilters extends StatelessWidget {
  const _LaneFilters({
    required this.board,
    required this.selected,
    required this.onSelected,
  });

  final KanbanBoardSnapshot board;
  final KanbanLaneFilter selected;
  final ValueChanged<KanbanLaneFilter> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: l10n.kanban_board_lanes_label,
      child: Padding(
        padding: const EdgeInsets.only(bottom: HermesSpacing.xs),
        child: Wrap(
          spacing: HermesSpacing.sm,
          children: [
            for (final lane in KanbanLaneFilter.values)
              Builder(
                builder: (context) {
                  final label = kanbanLaneLabel(context, lane);
                  final count = lane.count(board);
                  final isSelected = lane == selected;
                  void pick() => onSelected(lane);
                  return Semantics(
                    container: true,
                    button: true,
                    selected: isSelected,
                    label: l10n.kanban_board_lane_count(label, count),
                    onTap: pick,
                    excludeSemantics: true,
                    child: ChoiceChip(
                      key: KanbanBoardScreen.laneKey(lane),
                      selected: isSelected,
                      onSelected: (_) => pick(),
                      materialTapTargetSize: MaterialTapTargetSize.padded,
                      avatar: isSelected
                          ? null
                          : Icon(kanbanLaneIcon(lane), size: 18),
                      label: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(text: label),
                            const TextSpan(text: '  '),
                            TextSpan(
                              text: '$count',
                              style: text.labelLarge?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.column, required this.count});

  final KanbanColumn column;
  final int count;

  @override
  Widget build(BuildContext context) {
    final tokens = HermesTokens.of(context);
    final text = Theme.of(context).textTheme;
    final label = kanbanColumnLabel(context, column);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        HermesSpacing.xs,
        HermesSpacing.lg,
        HermesSpacing.xs,
        HermesSpacing.sm,
      ),
      child: Semantics(
        header: true,
        label: context.l10n.kanban_board_lane_count(label, count),
        excludeSemantics: true,
        child: Row(
          children: [
            Icon(kanbanColumnIcon(column), size: 18, color: tokens.muted),
            const SizedBox(width: HermesSpacing.sm),
            Flexible(
              child: Text(
                label,
                style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(width: HermesSpacing.sm),
            Text(
              '$count',
              style: text.labelLarge?.copyWith(color: tokens.muted),
            ),
          ],
        ),
      ),
    );
  }
}

/// One card in the list: its column mark, title, exact state and owner.
/// Blocked and unassigned cards say so in words with their own icons.
class KanbanBoardCardTile extends StatelessWidget {
  const KanbanBoardCardTile({
    required this.task,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final KanbanBoardTask task;

  /// Shown as the open card in list-detail; never set on a single pane.
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tokens = HermesTokens.of(context);
    final text = Theme.of(context).textTheme;
    final blocked = task.column == KanbanColumn.blocked;
    final fill = selected
        ? scheme.secondaryContainer
        : blocked
        ? Color.alphaBlend(
            tokens.blocked.withValues(alpha: 0.10),
            scheme.surfaceContainerLow,
          )
        : scheme.surfaceContainerLow;
    final ink = selected ? scheme.onSecondaryContainer : scheme.onSurface;
    final muted = selected ? scheme.onSecondaryContainer : tokens.muted;
    final status = [
      kanbanColumnLabel(context, task.column),
      ?(blocked ? kanbanBlockLabel(context, task.blockKind) : null),
    ].join(' · ');
    final owner = task.isAssigned
        ? task.assignee!
        : context.l10n.kanban_board_unassigned;
    final summary = task.latestSummary;
    // The card's one TalkBack node sits outermost, so the shape animation
    // below it never splits the label from the tap action.
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: selected,
        child: TweenAnimationBuilder<double>(
          tween: Tween(
            end: selected ? HermesRadius.xlPlus : HermesRadius.lgPlus,
          ),
          duration: _reduceMotion(context)
              ? Duration.zero
              : HermesMotion.standard,
          curve: HermesMotion.curve,
          builder: (context, radius, child) => Material(
            color: fill,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(radius),
            ),
            clipBehavior: Clip.antiAlias,
            child: child,
          ),
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 72),
              child: Padding(
                padding: const EdgeInsets.all(HermesSpacing.md),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    KanbanColumnMark(task.column),
                    const SizedBox(width: HermesSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            task.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: text.titleMedium?.copyWith(
                              color: ink,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: HermesSpacing.xs),
                          Wrap(
                            spacing: HermesSpacing.md,
                            runSpacing: 2,
                            children: [
                              _MetaItem(
                                icon: kanbanColumnIcon(task.column),
                                label: status,
                                color: muted,
                                strong: blocked,
                              ),
                              _MetaItem(
                                icon: task.isAssigned
                                    ? Icons.person_outline_rounded
                                    : Icons.person_off_outlined,
                                label: owner,
                                color: muted,
                              ),
                            ],
                          ),
                          if (summary != null) ...[
                            const SizedBox(height: HermesSpacing.xs),
                            Text(
                              summary,
                              maxLines: blocked ? 2 : 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.bodySmall?.copyWith(color: muted),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MetaItem extends StatelessWidget {
  const _MetaItem({
    required this.icon,
    required this.label,
    required this.color,
    this.strong = false,
  });

  final IconData icon;
  final String label;
  final Color color;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelMedium?.copyWith(
      color: color,
      fontWeight: strong ? FontWeight.w700 : null,
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: HermesSpacing.xs),
        Flexible(
          child: Text(
            label,
            style: style,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

/// A card's details: exact state, why it is blocked or its latest handoff,
/// and its facts. Read only; the board drives the card.
class KanbanBoardCardDetail extends StatelessWidget {
  const KanbanBoardCardDetail({
    required this.task,
    required this.synthetic,
    this.boardName,
    this.readAt,
    super.key,
  });

  final KanbanBoardTask task;
  final bool synthetic;
  final String? boardName;

  /// The board read's clock; times are shown relative to it.
  final DateTime? readAt;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tokens = HermesTokens.of(context);
    final text = Theme.of(context).textTheme;
    final blocked = task.column == KanbanColumn.blocked;
    final blockLabel = kanbanBlockLabel(context, task.blockKind);
    final status = kanbanColumnLabel(context, task.column);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            KanbanColumnMark(task.column, size: 48),
            const SizedBox(width: HermesSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    status,
                    style: text.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (blocked && blockLabel != null)
                    Text(
                      blockLabel,
                      style: text.bodyMedium?.copyWith(color: tokens.muted),
                    ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: HermesSpacing.lg),
        Semantics(
          header: true,
          child: Text(
            task.title,
            style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(height: HermesSpacing.xs),
        Wrap(
          spacing: HermesSpacing.sm,
          runSpacing: HermesSpacing.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              [task.id, ?boardName].join(' · '),
              style: tokens.typography.mono.copyWith(
                color: tokens.muted,
                fontSize: 12,
              ),
            ),
            if (synthetic) _SyntheticBadge(),
          ],
        ),
        const SizedBox(height: HermesSpacing.lg),
        if (task.latestSummary case final summary?)
          _DetailBlock(
            icon: blocked ? Icons.block_rounded : Icons.forum_outlined,
            title: blocked
                ? l10n.kanban_why_blocked
                : l10n.kanban_board_latest_handoff,
            body: summary,
          )
        else if (blocked && blockLabel != null)
          _DetailBlock(
            icon: Icons.block_rounded,
            title: l10n.kanban_why_blocked,
            body: blockLabel,
          ),
        if (task.lastFailureError case final error?)
          _DetailBlock(
            icon: Icons.error_outline_rounded,
            title: l10n.kanban_board_last_error,
            body: error,
          ),
        _Facts(task: task, readAt: readAt),
        const SizedBox(height: HermesSpacing.lg),
        Row(
          children: [
            Icon(Icons.lock_outline_rounded, size: 16, color: tokens.muted),
            const SizedBox(width: HermesSpacing.sm),
            Expanded(
              child: Text(
                l10n.kanban_read_only,
                style: text.bodySmall?.copyWith(color: tokens.muted),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SyntheticBadge extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.tertiaryContainer,
        borderRadius: BorderRadius.circular(HermesRadius.sm),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.science_outlined,
              size: 14,
              color: scheme.onTertiaryContainer,
            ),
            const SizedBox(width: 4),
            Text(
              context.l10n.kanban_board_synthetic_badge,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: scheme.onTertiaryContainer,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailBlock extends StatelessWidget {
  const _DetailBlock({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: HermesSpacing.md),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(HermesSpacing.lg),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHigh,
          borderRadius: HermesRadius.card,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Row(
                children: [
                  Icon(icon, size: 18, color: scheme.onSurfaceVariant),
                  const SizedBox(width: HermesSpacing.sm),
                  Flexible(child: Text(title, style: text.titleSmall)),
                ],
              ),
            ),
            const SizedBox(height: HermesSpacing.sm),
            Text(body, style: text.bodyMedium),
          ],
        ),
      ),
    );
  }
}

class _Facts extends StatelessWidget {
  const _Facts({required this.task, this.readAt});

  final KanbanBoardTask task;
  final DateTime? readAt;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final tokens = HermesTokens.of(context);
    String when(DateTime value) => kanbanWhen(context, value, readAt);

    final facts = <(String, String)>[
      (
        l10n.kanban_board_field_assignee,
        task.isAssigned ? task.assignee! : l10n.kanban_board_unassigned,
      ),
      if (task.priority != 0)
        (l10n.kanban_board_field_priority, '${task.priority}'),
      if (task.currentRunId case final run?)
        (l10n.kanban_board_field_run, '#$run'),
      if (task.childrenTotal case final total? when total > 0)
        (
          l10n.kanban_board_field_subtasks,
          l10n.kanban_board_subtasks_progress(task.childrenDone ?? 0, total),
        ),
      if (task.consecutiveFailures > 0)
        (l10n.kanban_board_field_failures, '${task.consecutiveFailures}'),
      if (task.commentCount > 0)
        (l10n.kanban_board_field_comments, '${task.commentCount}'),
      if (task.createdAt case final created?)
        (l10n.kanban_board_field_created, when(created)),
      if (task.startedAt case final started?)
        (l10n.kanban_board_field_started, when(started)),
      if (task.completedAt case final completed?)
        (l10n.kanban_board_field_completed, when(completed)),
    ];
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: HermesSpacing.lg,
        vertical: HermesSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: HermesRadius.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: HermesSpacing.sm),
            child: Semantics(
              header: true,
              child: Text(l10n.kanban_board_details, style: text.titleSmall),
            ),
          ),
          for (final (label, value) in facts)
            MergeSemantics(
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 40),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 2,
                        child: Text(
                          label,
                          style: text.bodyMedium?.copyWith(color: tokens.muted),
                        ),
                      ),
                      const SizedBox(width: HermesSpacing.md),
                      Expanded(
                        flex: 3,
                        child: Text(value, style: text.bodyMedium),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The board summary as a native A2UI surface, drawn by the app's real A2UI
/// renderer inside the standard surface card. The card gets no action
/// callback, so nothing in it can send an action.
class KanbanBoardSummaryModule extends StatefulWidget {
  const KanbanBoardSummaryModule({required this.board, super.key});

  final KanbanBoardSnapshot board;

  @override
  State<KanbanBoardSummaryModule> createState() =>
      _KanbanBoardSummaryModuleState();
}

class _KanbanBoardSummaryModuleState extends State<KanbanBoardSummaryModule> {
  final _registry = SurfaceRendererRegistry([A2uiSurfaceRenderer()]);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final board = widget.board;
    final material = MaterialLocalizations.of(context);
    final readAt = board.readAt;
    final caption = board.isLive
        ? (readAt == null
              ? l10n.kanban_board_title
              : material.formatTimeOfDay(
                  TimeOfDay.fromDateTime(readAt.toLocal()),
                ))
        : l10n.kanban_board_summary_fixture_caption;
    final envelope = kanbanBoardSummaryEnvelope(
      board,
      title: l10n.kanban_board_summary_title,
      caption: caption,
      columnLabel: (column) => kanbanColumnLabel(context, column),
    );
    return SurfaceCard(
      key: KanbanBoardScreen.summaryKey,
      surfaceId: envelope.surfaceId,
      title: envelope.title,
      fallbackText: envelope.fallbackText,
      status: envelope.status,
      registry: _registry,
      envelope: envelope,
    );
  }
}
