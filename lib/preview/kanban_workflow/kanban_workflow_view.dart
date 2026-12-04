// Preview-only Workflow view for the Kanban board
// (openspec/changes/android-kanban-workflow-view). Not reachable from app
// navigation; it runs on the synthetic walkthrough only.
import 'dart:math' as math;
import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../core/expressive/expressive.dart';
import '../../core/l10n/l10n.dart';
import '../../core/models/kanban_board.dart';
import '../../core/screens/kanban_board_screen.dart';
import '../../core/surfaces/a2ui/a2ui_surface_renderer.dart';
import '../../core/surfaces/surface_renderer.dart';
import '../../core/theme/hermes_theme.dart';
import '../../core/widgets/hermes_components.dart';
import '../../core/widgets/surface_card.dart';
import 'kanban_workflow_a2ui.dart';
import 'kanban_workflow_models.dart';

/// Where the graph pane ends and the detail pane starts, or `null` for one
/// column. A separating hinge (or half-open fold) becomes the gap; a flat
/// fold obstructs nothing.
({double graphWidth, double gap})? kanbanWorkflowPaneSplit(
  double width,
  List<DisplayFeature> features, {
  double minGraphWidth = 340,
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
    if (bounds.left < minGraphWidth || width - bounds.right < minDetailWidth) {
      return null;
    }
    return (graphWidth: bounds.left, gap: bounds.width);
  }
  final detail = (width * 0.42).clamp(minDetailWidth, 420.0);
  if (width - detail < minGraphWidth) return null;
  return (graphWidth: width - detail, gap: 0);
}

/// Whether the graph pane shows the list instead: a narrow pane or large
/// text, where nodes would not stay legible.
bool kanbanWorkflowUsesList(double paneWidth, double textScale) =>
    textScale > 1.3 || paneWidth < 340;

bool _reduceMotion(BuildContext context) =>
    MediaQuery.maybeDisableAnimationsOf(context) ?? false;

double _textScale(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(16) / 16;

/// The Workflow view of one board, focused on a card. Read only.
///
/// Tapping a related card refocuses the view on it; Back returns through
/// the cards visited, then leaves Workflow. On a compact window it is one
/// column; on an unfolded one a focused graph sits beside the card's
/// details, clear of a separating hinge.
class KanbanWorkflowScreen extends StatefulWidget {
  const KanbanWorkflowScreen({
    required this.source,
    required this.focusId,
    this.reloadWhen,
    this.clock,
    super.key,
  });

  final KanbanWorkflowSource source;
  final String focusId;

  /// The phone clock, for the age of an older read; tests fix it.
  final DateTime Function()? clock;

  /// Re-reads the board and shown cards on each notification, keeping the
  /// focus and trail while their ids are still on the board.
  final Listenable? reloadWhen;

  static const listKey = Key('kanban-workflow-list');
  static const graphPaneKey = Key('kanban-workflow-graph-pane');
  static const graphKey = Key('kanban-workflow-graph');
  static const detailPaneKey = Key('kanban-workflow-detail-pane');
  static const relationsKey = Key('kanban-workflow-relations');
  static const toggleListKey = Key('kanban-workflow-toggle-list');
  static const earlierToggleKey = Key('kanban-workflow-earlier-toggle');
  static const satisfiedToggleKey = Key('kanban-workflow-satisfied-toggle');
  static const boardKey = Key('kanban-workflow-back-to-board');
  static const refreshKey = Key('kanban-workflow-refresh');
  static const staleKey = Key('kanban-workflow-stale');
  static const readinessKey = Key('kanban-workflow-readiness');
  static const batchKey = Key('kanban-workflow-batch');
  static const noBeadsKey = Key('kanban-workflow-no-beads');
  static const attemptsKey = Key('kanban-workflow-attempts');
  static const handoffKey = Key('kanban-workflow-handoff');
  static const integrationKey = Key('kanban-workflow-integration');
  static const checkpointsKey = Key('kanban-workflow-checkpoints');

  static Key linkKey(String relation, String id) =>
      ValueKey<String>('kanban-workflow-link-$relation-$id');
  static Key nodeKey(String id) => ValueKey<String>('kanban-workflow-node-$id');
  static Key attemptKey(int runId) =>
      ValueKey<String>('kanban-workflow-attempt-$runId');
  static Key detailStateKey(String id) =>
      ValueKey<String>('kanban-workflow-detail-state-$id');

  @override
  State<KanbanWorkflowScreen> createState() => _KanbanWorkflowScreenState();
}

class _Entry {
  KanbanTaskDetail? detail;
  Object? error;
  int loadedGen = -1;
  int loadingGen = -1;
}

class _KanbanWorkflowScreenState extends State<KanbanWorkflowScreen> {
  late List<String> _trail = [widget.focusId];
  KanbanWorkflowBoard? _board;
  Object? _boardError;
  bool _stale = false;
  bool _loading = false;
  int _generation = 0;
  final Map<String, _Entry> _entries = {};
  bool _showEarlier = false;
  bool _preferList = false;
  bool? _satisfiedOpen;
  final Set<int> _openRuns = {};
  final _focusNodeKey = GlobalKey();
  String? _centeredFor;

  String get _focus => _trail.last;

  bool get _synthetic =>
      widget.source.provenance != KanbanBoardProvenance.gatewayRead;

  @override
  void initState() {
    super.initState();
    widget.reloadWhen?.addListener(_refresh);
    _refresh();
  }

  @override
  void didUpdateWidget(KanbanWorkflowScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.reloadWhen, widget.reloadWhen)) {
      oldWidget.reloadWhen?.removeListener(_refresh);
      widget.reloadWhen?.addListener(_refresh);
    }
    // Another connection or board: nothing from the old one may show.
    if (oldWidget.source.scope != widget.source.scope) {
      _trail = [widget.focusId];
      _board = null;
      _boardError = null;
      _stale = false;
      _entries.clear();
      _openRuns.clear();
      _refresh();
      return;
    }
    if (oldWidget.focusId != widget.focusId) {
      _trail = [widget.focusId];
      _showEarlier = false;
      _satisfiedOpen = null;
    }
    // The same board through a new client (a reconnect): re-read it and
    // keep the focus and trail.
    if (!identical(oldWidget.source, widget.source)) {
      _refresh();
    } else if (oldWidget.focusId != widget.focusId) {
      _ensureDetails();
    }
  }

  @override
  void dispose() {
    widget.reloadWhen?.removeListener(_refresh);
    super.dispose();
  }

  Future<void> _refresh() async {
    if (!mounted) return;
    final generation = ++_generation;
    setState(() => _loading = true);
    try {
      final board = await widget.source.readBoard();
      if (!mounted || generation != _generation) return;
      setState(() {
        _board = board;
        _boardError = null;
        _stale = false;
      });
      _ensureDetails();
    } catch (error) {
      if (!mounted || generation != _generation) return;
      setState(() {
        if (_board == null) {
          _boardError = error;
        } else {
          _stale = true;
        }
      });
    } finally {
      if (mounted && generation == _generation) {
        setState(() => _loading = false);
      }
    }
  }

  /// The focus, and once its details are in, its direct links: their
  /// details give evidence (prerequisites) and peers (dependents).
  void _ensureDetails() {
    final ids = <String>{_focus};
    final focus = _entries[_focus]?.detail;
    if (focus != null) {
      ids
        ..addAll(focus.parentIds)
        ..addAll(focus.childIds);
    }
    for (final id in ids) {
      final entry = _entries.putIfAbsent(id, _Entry.new);
      if (entry.loadedGen != _generation && entry.loadingGen != _generation) {
        _loadDetail(id, entry);
      }
    }
  }

  Future<void> _loadDetail(String id, _Entry entry) async {
    final generation = _generation;
    entry.loadingGen = generation;
    try {
      final detail = await widget.source.readTask(id);
      if (!mounted || generation != _generation) return;
      setState(() {
        entry
          ..detail = detail
          ..error = null
          ..loadedGen = generation;
      });
      if (id == _focus) _ensureDetails();
    } catch (error) {
      if (!mounted || generation != _generation) return;
      setState(() {
        entry
          ..error = error
          ..loadedGen = generation;
        // A refusal or a missing card replaces what was shown; a failed
        // read keeps the previous details, labeled as an older read.
        if (error is KanbanTaskNotFound || error is KanbanReadDenied) {
          entry.detail = null;
        }
      });
    } finally {
      if (entry.loadingGen == generation) entry.loadingGen = -1;
    }
  }

  void _retry(String id) {
    final entry = _entries.putIfAbsent(id, _Entry.new)..loadedGen = -1;
    setState(() {});
    _loadDetail(id, entry);
  }

  void _refocus(String id) {
    if (id == _focus) return;
    setState(() {
      _trail = [..._trail, id];
      _showEarlier = false;
      _satisfiedOpen = null;
    });
    _ensureDetails();
  }

  void _back() {
    if (_trail.length > 1) {
      setState(() {
        _trail = _trail.sublist(0, _trail.length - 1);
        _showEarlier = false;
        _satisfiedOpen = null;
      });
      _ensureDetails();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  void _toggleRun(int id) => setState(() {
    if (!_openRuns.remove(id)) _openRuns.add(id);
  });

  KanbanTaskDetail? _detail(String id) => _entries[id]?.detail;

  Map<String, KanbanTaskDetail> get _details => {
    for (final entry in _entries.entries) entry.key: ?entry.value.detail,
  };

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final features = MediaQuery.displayFeaturesOf(context);
        final split = kanbanWorkflowPaneSplit(constraints.maxWidth, features);
        return PopScope(
          canPop: _trail.length <= 1,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _back();
          },
          child: Scaffold(
            appBar: _appBar(context),
            body: SafeArea(
              top: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Pinned: an older read stays labeled at any scroll.
                  if (_stale)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        HermesSpacing.lg,
                        HermesSpacing.sm,
                        HermesSpacing.lg,
                        0,
                      ),
                      child: _StaleNote(
                        key: KanbanWorkflowScreen.staleKey,
                        readAt: _board?.board.readAt,
                        now: (widget.clock ?? DateTime.now)(),
                      ),
                    ),
                  Expanded(
                    child: split == null
                        ? _singlePane(context)
                        : _twoPane(context, split),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  PreferredSizeWidget _appBar(BuildContext context) {
    final l10n = context.l10n;
    final tokens = HermesTokens.of(context);
    final subtitle = _synthetic
        ? l10n.kanban_board_preview_subtitle
        : _board?.board.boardName;
    return AppBar(
      leading: BackButton(onPressed: _back),
      titleSpacing: 0,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(l10n.kanban_workflow_title, maxLines: 1),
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
          key: KanbanWorkflowScreen.refreshKey,
          tooltip: l10n.kanban_board_refresh,
          onPressed: _loading ? null : _refresh,
          icon: const Icon(Icons.refresh_rounded),
        ),
        IconButton(
          key: KanbanWorkflowScreen.boardKey,
          tooltip: l10n.kanban_workflow_back_to_board,
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.view_kanban_outlined),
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

  List<Widget> _notes(BuildContext context) => [
    if (_synthetic) const _SyntheticNote(),
  ];

  Widget _singlePane(BuildContext context) {
    _centeredFor = null;
    final board = _board;
    final children = board == null
        ? [..._notes(context), _boardState(context)]
        : [
            ..._notes(context),
            ..._focusContent(context, includeRelations: true),
          ];
    final list = ListView(
      key: KanbanWorkflowScreen.listKey,
      padding: const EdgeInsets.fromLTRB(
        HermesSpacing.lg,
        HermesSpacing.sm,
        HermesSpacing.lg,
        HermesSpacing.xxl,
      ),
      children: children,
    );
    if (_reduceMotion(context)) return list;
    return AnimatedSwitcher(
      duration: HermesMotion.standard,
      switchInCurve: HermesMotion.curve,
      switchOutCurve: HermesMotion.curve,
      child: KeyedSubtree(key: ValueKey(_focus), child: list),
    );
  }

  Widget _twoPane(
    BuildContext context,
    ({double graphWidth, double gap}) split,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final board = _board;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          key: KanbanWorkflowScreen.graphPaneKey,
          width: split.graphWidth,
          child: board == null
              ? ListView(
                  padding: const EdgeInsets.all(HermesSpacing.lg),
                  children: [..._notes(context), _boardState(context)],
                )
              : _graphPane(context, split.graphWidth),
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
              key: KanbanWorkflowScreen.detailPaneKey,
              color: scheme.surfaceContainerLow,
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.all(
                  Radius.circular(HermesRadius.xlPlus),
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  HermesSpacing.xl,
                  HermesSpacing.lg,
                  HermesSpacing.xl,
                  HermesSpacing.xxl,
                ),
                children: board == null
                    ? const []
                    : _focusContent(context, includeRelations: false),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _boardState(BuildContext context) {
    final l10n = context.l10n;
    final error = _boardError;
    if (error == null) return const _LoadingDetails();
    return ErrorState(
      title: l10n.kanban_board_error_title,
      message: l10n.kanban_board_error_body,
      onRetry: _refresh,
    );
  }

  // ── Graph pane ─────────────────────────────────────────────────────────

  Widget _graphPane(BuildContext context, double width) {
    final l10n = context.l10n;
    final focus = _detail(_focus);
    final textScale = _textScale(context);
    final forcedList = kanbanWorkflowUsesList(width, textScale);
    final useList = _preferList || forcedList;
    final graph = focus == null
        ? null
        : kanbanFocusGraph(
            focus: focus,
            details: _details,
            board: _board,
            showEarlier: _showEarlier,
          );
    final header = Padding(
      padding: const EdgeInsets.fromLTRB(
        HermesSpacing.lg,
        HermesSpacing.sm,
        HermesSpacing.sm,
        0,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              graph == null
                  ? l10n.kanban_workflow_title
                  : l10n.kanban_workflow_links_summary(
                      graph.prerequisites.length,
                      graph.dependents.length,
                    ),
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ),
          if (!forcedList)
            TextButton.icon(
              key: KanbanWorkflowScreen.toggleListKey,
              onPressed: () => setState(() => _preferList = !_preferList),
              icon: Icon(
                useList ? Icons.account_tree_outlined : Icons.list_rounded,
              ),
              label: Text(
                useList
                    ? l10n.kanban_workflow_show_graph
                    : l10n.kanban_workflow_show_list,
              ),
            ),
        ],
      ),
    );
    final Widget body;
    if (focus == null || graph == null) {
      body = ListView(
        padding: const EdgeInsets.all(HermesSpacing.lg),
        children: [..._notes(context), _focusState(context)],
      );
    } else if (useList) {
      body = ListView(
        padding: const EdgeInsets.fromLTRB(
          HermesSpacing.lg,
          HermesSpacing.sm,
          HermesSpacing.lg,
          HermesSpacing.xxl,
        ),
        children: [..._notes(context), _relations(context, focus, graph)],
      );
    } else {
      body = ListView(
        padding: const EdgeInsets.fromLTRB(
          HermesSpacing.lg,
          HermesSpacing.sm,
          HermesSpacing.lg,
          HermesSpacing.xxl,
        ),
        children: [
          ..._notes(context),
          _FocusGraphView(
            key: KanbanWorkflowScreen.graphKey,
            focusKey: _focusNodeKey,
            graph: graph,
            width: width - 2 * HermesSpacing.lg,
            textScale: textScale,
            evidence: _evidenceMap(focus),
            onFocus: _refocus,
          ),
          const SizedBox(height: HermesSpacing.md),
          Text(
            l10n.kanban_workflow_graph_hint,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: HermesTokens.of(context).muted,
            ),
          ),
        ],
      );
    }
    // Centre the focus whenever the graph's shape changes: a new focus, an
    // opened earlier stage, or details that arrived after the first frame.
    final shape = graph == null
        ? null
        : '$_focus|$_showEarlier|${graph.all.length}';
    if (useList || graph == null) {
      _centeredFor = null;
    } else if (_centeredFor != shape) {
      _centeredFor = shape;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final target = _focusNodeKey.currentContext;
        if (!mounted || target == null) return;
        Scrollable.ensureVisible(
          target,
          // With nothing below, keep more of the upstream in view.
          alignment: graph.dependents.isEmpty ? 0.85 : 0.5,
          duration: _reduceMotion(context)
              ? Duration.zero
              : HermesMotion.standard,
          curve: HermesMotion.curve,
        );
      });
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        header,
        // Pinned with the header: the graph scrolls to centre the focus.
        if (!useList &&
            graph != null &&
            (graph.earlierAvailable > 0 || _showEarlier))
          Padding(
            padding: const EdgeInsetsDirectional.only(start: HermesSpacing.sm),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: _earlierToggle(context, graph),
            ),
          ),
        Expanded(child: body),
      ],
    );
  }

  Widget _earlierToggle(BuildContext context, KanbanFocusGraph graph) {
    final l10n = context.l10n;
    return TextButton.icon(
      key: KanbanWorkflowScreen.earlierToggleKey,
      onPressed: () {
        setState(() => _showEarlier = !_showEarlier);
        _ensureDetails();
      },
      icon: Icon(
        _showEarlier ? Icons.unfold_less_rounded : Icons.unfold_more_rounded,
      ),
      label: Text(
        _showEarlier
            ? l10n.kanban_workflow_hide_earlier
            : l10n.kanban_workflow_show_earlier(graph.earlierAvailable),
      ),
    );
  }

  // ── Focus content ──────────────────────────────────────────────────────

  Widget _focusState(BuildContext context) {
    final l10n = context.l10n;
    final entry = _entries[_focus];
    final error = entry?.error;
    final key = KanbanWorkflowScreen.detailStateKey(_focus);
    if (error is KanbanTaskNotFound) {
      return EmptyState(
        key: key,
        icon: Icons.search_off_rounded,
        title: l10n.kanban_workflow_card_not_found_title,
        message: l10n.kanban_workflow_card_not_found_body,
      );
    }
    if (error is KanbanReadDenied) {
      return ErrorState.unsupported(
        key: key,
        title: l10n.kanban_workflow_card_denied_title,
        message: l10n.kanban_workflow_card_denied_body,
      );
    }
    if (error != null) {
      return ErrorState(
        key: key,
        title: l10n.kanban_workflow_card_failed_title,
        message: l10n.kanban_workflow_card_failed_body,
        onRetry: () => _retry(_focus),
      );
    }
    return _LoadingDetails(key: key);
  }

  List<Widget> _focusContent(
    BuildContext context, {
    required bool includeRelations,
  }) {
    final detail = _detail(_focus);
    final board = _board;
    final boardTask = board?.board.taskById(_focus);
    if (detail == null) {
      return [
        if (boardTask != null)
          KanbanBoardCardDetail(
            task: boardTask,
            synthetic: _synthetic,
            boardName: board?.board.boardName,
            readAt: board?.board.readAt,
            extras: _focusState(context),
          )
        else
          _focusState(context),
      ];
    }
    final sections = _sections(context, detail, includeRelations);
    if (detail.state == KanbanCardState.archived) {
      return [
        _ArchivedHeader(detail: detail, synthetic: _synthetic),
        const SizedBox(height: HermesSpacing.lg),
        sections,
      ];
    }
    return [
      KanbanBoardCardDetail(
        task: detail.task,
        synthetic: _synthetic,
        boardName: board?.board.boardName,
        readAt: board?.board.readAt,
        extras: sections,
      ),
    ];
  }

  Map<String, KanbanEvidenceAssessment> _evidenceMap(KanbanTaskDetail focus) {
    if (!_requiresHandoffs(focus)) return const {};
    final pin = widget.source.batchFor(focus.id)?.pinnedBase;
    return {
      for (final id in focus.parentIds)
        if (focus.linked[id] case final parent?)
          id: kanbanAssessHandoff(
            parent,
            _entries[id]?.error is KanbanReadDenied ||
                    _entries[id]?.error is KanbanTaskNotFound
                ? null
                : _detail(id),
            pinnedBase: pin,
          ),
    };
  }

  /// Whether the focus consumes its prerequisites' handoffs: an
  /// integration lane in the coordinator record, or a card whose own
  /// attempts recorded integration evidence. Never guessed from a title.
  bool _requiresHandoffs(KanbanTaskDetail focus) =>
      widget.source.batchFor(focus.id)?.laneOf(focus.id)?.role ==
          KanbanLaneRole.integration ||
      focus.integration != null;

  Widget _sections(
    BuildContext context,
    KanbanTaskDetail detail,
    bool includeRelations,
  ) {
    final batch = widget.source.batchFor(detail.id);
    final lane = batch?.laneOf(detail.id);
    final evidence = _evidenceMap(detail);
    final integration = _requiresHandoffs(detail);
    final readiness = kanbanReadiness(detail);
    final graph = kanbanFocusGraph(
      focus: detail,
      details: _details,
      board: _board,
      showEarlier: _showEarlier,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_readinessAddsInformation(readiness, integration))
          _ReadinessCard(
            key: KanbanWorkflowScreen.readinessKey,
            detail: detail,
            readiness: readiness,
            evidence: evidence,
            integration: integration,
            statusOf: (card) => _linkStatus(context, card),
          ),
        if (batch != null && lane != null)
          _BatchBlock(
            key: KanbanWorkflowScreen.batchKey,
            batch: batch,
            lane: lane,
          )
        else
          _InfoLine(
            key: KanbanWorkflowScreen.noBeadsKey,
            icon: Icons.link_off_rounded,
            text: context.l10n.kanban_workflow_no_beads_link,
          ),
        if (detail.fromChat)
          _InfoLine(
            icon: Icons.forum_outlined,
            text: context.l10n.kanban_workflow_chat_origin,
          ),
        if (includeRelations) ...[
          _relations(context, detail, graph),
          const SizedBox(height: HermesSpacing.md),
        ],
        _AttemptsBlock(
          key: KanbanWorkflowScreen.attemptsKey,
          detail: detail,
          readAt: _board?.board.readAt,
          openRuns: _openRuns,
          onToggle: _toggleRun,
        ),
        if (integration)
          _CheckpointSummary(
            key: KanbanWorkflowScreen.checkpointsKey,
            rows: kanbanCheckpointRows(
              context.l10n,
              detail: detail,
              evidence: evidence,
              batch: batch,
            ),
            caption: _synthetic
                ? context.l10n.kanban_workflow_checkpoints_caption_fixture
                : context.l10n.kanban_workflow_checkpoints_caption_live,
          ),
        if (integration)
          _IntegrationBlock(
            key: KanbanWorkflowScreen.integrationKey,
            detail: detail,
            batch: batch,
            evidence: evidence,
            synthetic: _synthetic,
          )
        else
          _HandoffBlock(key: KanbanWorkflowScreen.handoffKey, detail: detail),
      ],
    );
  }

  /// A linked card's exact status, with its intake hold or block kind
  /// when its own details say so.
  String _linkStatus(BuildContext context, KanbanLinkedCard card) {
    final detail = _detail(card.id);
    final state = detail?.state ?? card.state;
    final suffix = detail == null
        ? null
        : switch (kanbanReadiness(detail).kind) {
            KanbanReadinessKind.intakeHold =>
              context.l10n.kanban_workflow_held_short,
            KanbanReadinessKind.blocked => kanbanBlockLabel(
              context,
              detail.task.blockKind,
            ),
            _ => null,
          };
    return [kanbanCardStateLabel(context, state), ?suffix].join(' · ');
  }

  Widget _relations(
    BuildContext context,
    KanbanTaskDetail focus,
    KanbanFocusGraph graph,
  ) {
    final l10n = context.l10n;
    final evidence = _evidenceMap(focus);
    final open = graph.prerequisites
        .where((node) => !node.state.satisfiesScheduler)
        .toList();
    final satisfied = graph.prerequisites
        .where((node) => node.state.satisfiesScheduler)
        .toList();
    final satisfiedOpen = _satisfiedOpen ?? open.isEmpty;
    final titles = {for (final node in graph.all) node.id: node.title};
    String feeds(String id) => [
      for (final edge in graph.edges)
        if (edge.parentId == id && !edge.direct) titles[edge.childId] ?? '',
    ].join(', ');

    Widget tile(KanbanGraphNode node, String relation, {String? note}) =>
        _LinkTile(
          key: KanbanWorkflowScreen.linkKey(relation, node.id),
          node: node,
          detail: _detail(node.id),
          error: _entries[node.id]?.error,
          note: note,
          evidence: evidence[node.id],
          onTap: () => _refocus(node.id),
          onRetry: () => _retry(node.id),
        );

    return Column(
      key: KanbanWorkflowScreen.relationsKey,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _GroupHeader(
          icon: Icons.call_merge_rounded,
          label: l10n.kanban_workflow_waiting_on,
          count: graph.prerequisites.length,
        ),
        if (graph.prerequisites.isEmpty)
          _EmptyGroup(text: l10n.kanban_workflow_no_prerequisites),
        if (open.isNotEmpty) ...[
          _SubHeader(text: l10n.kanban_workflow_still_open(open.length)),
          for (final node in open) tile(node, 'prerequisite'),
        ],
        if (satisfied.isNotEmpty) ...[
          _DisclosureRow(
            key: KanbanWorkflowScreen.satisfiedToggleKey,
            label: l10n.kanban_workflow_satisfied(satisfied.length),
            open: satisfiedOpen,
            onTap: () => setState(() => _satisfiedOpen = !satisfiedOpen),
          ),
          if (satisfiedOpen)
            for (final node in satisfied) tile(node, 'prerequisite'),
        ],
        if (graph.hiddenPrerequisites > 0)
          _EmptyGroup(
            text: l10n.kanban_workflow_not_shown(graph.hiddenPrerequisites),
          ),
        if (graph.earlierAvailable > 0 || _showEarlier) ...[
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: _earlierToggle(context, graph),
          ),
          if (_showEarlier)
            for (final node in graph.earlier)
              tile(
                node,
                'earlier',
                note: l10n.kanban_workflow_feeds(feeds(node.id)),
              ),
        ],
        _GroupHeader(
          icon: Icons.call_split_rounded,
          label: l10n.kanban_workflow_unlocks,
          count: graph.dependents.length,
        ),
        if (graph.dependents.isEmpty)
          _EmptyGroup(text: l10n.kanban_workflow_no_dependents),
        for (final node in graph.dependents)
          tile(
            node,
            'dependent',
            note: _dependentNote(l10n, graph.otherPrerequisites[node.id]),
          ),
        if (graph.hiddenDependents > 0)
          _EmptyGroup(
            text: l10n.kanban_workflow_not_shown(graph.hiddenDependents),
          ),
        if (graph.peers.isNotEmpty) ...[
          _GroupHeader(
            icon: Icons.view_week_outlined,
            label: l10n.kanban_workflow_in_parallel,
            count: graph.peers.length,
          ),
          for (final node in graph.peers)
            tile(
              node,
              'peer',
              note: l10n.kanban_workflow_also_feeds(feeds(node.id)),
            ),
        ],
      ],
    );
  }
}

/// Whether the readiness card says more than the status header already
/// does.
bool _readinessAddsInformation(KanbanReadiness readiness, bool integration) =>
    switch (readiness.kind) {
      KanbanReadinessKind.review ||
      KanbanReadinessKind.scheduled ||
      KanbanReadinessKind.unknown => false,
      KanbanReadinessKind.done => integration,
      _ => true,
    };

String? _dependentNote(
  AppLocalizations l10n,
  ({int count, bool known})? others,
) {
  if (others == null) return null;
  if (!others.known) {
    return l10n.kanban_workflow_others_not_loaded(others.count);
  }
  return others.count == 0
      ? l10n.kanban_workflow_released_by_this
      : l10n.kanban_workflow_also_waits_on(others.count);
}

// ── Labels ───────────────────────────────────────────────────────────────

String kanbanCardStateLabel(BuildContext context, KanbanCardState state) {
  final l10n = context.l10n;
  if (state.column case final column?) {
    return kanbanColumnLabel(context, column);
  }
  return state == KanbanCardState.archived
      ? l10n.kanban_workflow_state_archived
      : l10n.kanban_workflow_state_unknown;
}

String kanbanRunOutcomeLabel(BuildContext context, KanbanRunOutcome outcome) {
  final l10n = context.l10n;
  return switch (outcome) {
    KanbanRunOutcome.running => l10n.kanban_workflow_outcome_running,
    KanbanRunOutcome.completed => l10n.kanban_workflow_outcome_completed,
    KanbanRunOutcome.blocked => l10n.kanban_workflow_outcome_blocked,
    KanbanRunOutcome.crashed => l10n.kanban_workflow_outcome_crashed,
    KanbanRunOutcome.timedOut => l10n.kanban_workflow_outcome_timed_out,
    KanbanRunOutcome.reclaimed => l10n.kanban_workflow_outcome_reclaimed,
    KanbanRunOutcome.spawnFailed => l10n.kanban_workflow_outcome_spawn_failed,
    KanbanRunOutcome.gaveUp => l10n.kanban_workflow_outcome_gave_up,
    KanbanRunOutcome.stale => l10n.kanban_workflow_outcome_stale,
    KanbanRunOutcome.reviewRequested => l10n.kanban_workflow_outcome_review,
    KanbanRunOutcome.changesRequested => l10n.kanban_workflow_outcome_changes,
    KanbanRunOutcome.scheduled => l10n.kanban_workflow_outcome_scheduled,
    KanbanRunOutcome.unknown => l10n.kanban_workflow_outcome_unknown,
  };
}

IconData _outcomeIcon(KanbanRunOutcome outcome) => switch (outcome) {
  KanbanRunOutcome.running => Icons.sync_rounded,
  KanbanRunOutcome.completed => Icons.check_circle_outline_rounded,
  KanbanRunOutcome.blocked => Icons.block_rounded,
  KanbanRunOutcome.crashed ||
  KanbanRunOutcome.spawnFailed => Icons.error_outline_rounded,
  KanbanRunOutcome.timedOut => Icons.timer_off_outlined,
  KanbanRunOutcome.reclaimed => Icons.undo_rounded,
  KanbanRunOutcome.gaveUp => Icons.do_not_disturb_on_outlined,
  KanbanRunOutcome.stale => Icons.hourglass_disabled_outlined,
  KanbanRunOutcome.reviewRequested => Icons.rate_review_outlined,
  KanbanRunOutcome.changesRequested => Icons.edit_note_rounded,
  KanbanRunOutcome.scheduled => Icons.schedule_rounded,
  KanbanRunOutcome.unknown => Icons.help_outline_rounded,
};

String kanbanEvidenceLabel(
  BuildContext context,
  KanbanEvidenceAssessment assessment,
) {
  final l10n = context.l10n;
  return switch (assessment.state) {
    KanbanEvidenceState.reported => l10n.kanban_workflow_evidence_reported(
      assessment.run?.id ?? 0,
    ),
    KanbanEvidenceState.incomplete => l10n.kanban_workflow_evidence_incomplete(
      assessment.missing.map((f) => _fieldLabel(l10n, f)).join(', '),
    ),
    KanbanEvidenceState.checksFailed =>
      l10n.kanban_workflow_evidence_checks_failed,
    KanbanEvidenceState.baseMismatch =>
      l10n.kanban_workflow_evidence_base_mismatch,
    KanbanEvidenceState.archivedNoHandoff =>
      l10n.kanban_workflow_evidence_archived,
    KanbanEvidenceState.noHandoff => l10n.kanban_workflow_evidence_none,
    KanbanEvidenceState.notYet => l10n.kanban_workflow_evidence_not_yet,
    KanbanEvidenceState.unknown => l10n.kanban_workflow_evidence_unknown,
  };
}

/// A graph node's one-line evidence state; the node's TalkBack label
/// carries the full [kanbanEvidenceLabel].
String kanbanEvidenceShortLabel(
  BuildContext context,
  KanbanEvidenceAssessment assessment,
) {
  final l10n = context.l10n;
  return switch (assessment.state) {
    KanbanEvidenceState.reported => l10n.kanban_workflow_ev_reported,
    KanbanEvidenceState.incomplete => l10n.kanban_workflow_ev_missing(
      assessment.missing.map((f) => _fieldLabel(l10n, f)).join(', '),
    ),
    KanbanEvidenceState.checksFailed => l10n.kanban_workflow_ev_failed,
    KanbanEvidenceState.baseMismatch => l10n.kanban_workflow_ev_base,
    KanbanEvidenceState.archivedNoHandoff => l10n.kanban_workflow_ev_archived,
    KanbanEvidenceState.noHandoff => l10n.kanban_workflow_ev_none,
    KanbanEvidenceState.notYet => l10n.kanban_workflow_ev_not_yet,
    KanbanEvidenceState.unknown => l10n.kanban_workflow_ev_unknown,
  };
}

IconData _evidenceIcon(KanbanEvidenceState state) => switch (state) {
  KanbanEvidenceState.reported => Icons.task_alt_rounded,
  KanbanEvidenceState.incomplete => Icons.rule_rounded,
  KanbanEvidenceState.checksFailed => Icons.cancel_outlined,
  KanbanEvidenceState.baseMismatch => Icons.compare_arrows_rounded,
  KanbanEvidenceState.archivedNoHandoff => Icons.inventory_2_outlined,
  KanbanEvidenceState.noHandoff => Icons.do_not_disturb_on_outlined,
  KanbanEvidenceState.notYet => Icons.hourglass_empty_rounded,
  KanbanEvidenceState.unknown => Icons.help_outline_rounded,
};

String _fieldLabel(AppLocalizations l10n, KanbanEvidenceField field) =>
    switch (field) {
      KanbanEvidenceField.branch => l10n.kanban_workflow_field_branch,
      KanbanEvidenceField.baseSha => l10n.kanban_workflow_field_base,
      KanbanEvidenceField.resultSha => l10n.kanban_workflow_field_result,
      KanbanEvidenceField.changedPaths => l10n.kanban_workflow_field_paths,
      KanbanEvidenceField.checks => l10n.kanban_workflow_field_checks,
    };

String _relationLabel(AppLocalizations l10n, KanbanGraphRelation relation) =>
    switch (relation) {
      KanbanGraphRelation.focus => l10n.kanban_workflow_relation_focus,
      KanbanGraphRelation.prerequisite =>
        l10n.kanban_workflow_relation_prerequisite,
      KanbanGraphRelation.earlier => l10n.kanban_workflow_relation_earlier,
      KanbanGraphRelation.dependent => l10n.kanban_workflow_relation_dependent,
      KanbanGraphRelation.peer => l10n.kanban_workflow_relation_peer,
    };

/// A card state's mark: the board's column mark, or a quiet archive mark.
class KanbanCardStateMark extends StatelessWidget {
  const KanbanCardStateMark(this.state, {this.size = 40, super.key});

  final KanbanCardState state;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (state.column case final column?) {
      return KanbanColumnMark(column, size: size);
    }
    final scheme = Theme.of(context).colorScheme;
    return ShapeMark(
      style: const MarkStyle(ExpressiveShape.pentagon, MarkTone.secondary),
      icon: state == KanbanCardState.archived
          ? Icons.inventory_2_outlined
          : Icons.help_outline_rounded,
      size: size,
      iconScale: 0.5,
      colors: (scheme.surfaceContainerHighest, scheme.onSurfaceVariant),
      motion: MarkMotion.none,
    );
  }
}

// ── Small pieces ─────────────────────────────────────────────────────────

class _SyntheticNote extends StatelessWidget {
  const _SyntheticNote();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: HermesSpacing.md),
      child: MergeSemantics(
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: HermesSpacing.md,
            vertical: HermesSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: scheme.tertiaryContainer,
            borderRadius: HermesRadius.card,
          ),
          child: Row(
            children: [
              Icon(
                Icons.science_outlined,
                size: 18,
                color: scheme.onTertiaryContainer,
              ),
              const SizedBox(width: HermesSpacing.sm),
              Expanded(
                child: Text(
                  context.l10n.kanban_workflow_synthetic_note,
                  style: text.bodySmall?.copyWith(
                    color: scheme.onTertiaryContainer,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StaleNote extends StatelessWidget {
  const _StaleNote({required this.now, this.readAt, super.key});

  final DateTime? readAt;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final when = readAt == null ? null : kanbanWhen(context, readAt!, now);
    return Padding(
      padding: const EdgeInsets.only(bottom: HermesSpacing.md),
      child: Semantics(
        liveRegion: true,
        child: Container(
          padding: const EdgeInsets.all(HermesSpacing.md),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHighest,
            borderRadius: HermesRadius.card,
          ),
          child: Row(
            children: [
              Icon(Icons.cloud_off_rounded, size: 18, color: scheme.onSurface),
              const SizedBox(width: HermesSpacing.sm),
              Expanded(
                child: Text(
                  when == null
                      ? l10n.kanban_workflow_stale
                      : l10n.kanban_workflow_stale_at(when),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LoadingDetails extends StatelessWidget {
  const _LoadingDetails({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: HermesSpacing.xl),
      child: Semantics(
        liveRegion: true,
        label: l10n.kanban_workflow_loading,
        child: ExcludeSemantics(
          child: Column(
            children: [
              _reduceMotion(context)
                  ? const KanbanColumnMark(KanbanColumn.running, size: 40)
                  : const ExpressiveLoadingIndicator(),
              const SizedBox(height: HermesSpacing.md),
              Text(
                l10n.kanban_workflow_loading,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: HermesTokens.of(context).muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.icon, required this.text, super.key});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final tokens = HermesTokens.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: HermesSpacing.md),
      child: MergeSemantics(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: tokens.muted),
            const SizedBox(width: HermesSpacing.sm),
            Expanded(
              child: Text(
                text,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: tokens.muted),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A tonal block like the board detail's handoff block.
class _Block extends StatelessWidget {
  const _Block({
    required this.icon,
    required this.title,
    required this.children,
    this.tag,
  });

  final IconData icon;
  final String title;
  final String? tag;
  final List<Widget> children;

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
                  if (tag != null) ...[
                    const SizedBox(width: HermesSpacing.sm),
                    _Tag(text: tag!),
                  ],
                ],
              ),
            ),
            const SizedBox(height: HermesSpacing.sm),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Flexible(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: scheme.tertiaryContainer,
          borderRadius: BorderRadius.circular(HermesRadius.sm),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(
              context,
            ).textTheme.labelSmall?.copyWith(color: scheme.onTertiaryContainer),
          ),
        ),
      ),
    );
  }
}

/// One label/value line; [mono] for SHAs, refs and paths.
class _Fact extends StatelessWidget {
  const _Fact({
    required this.label,
    required this.value,
    this.mono = false,
    this.icon,
  });

  final String label;
  final String value;
  final bool mono;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final tokens = HermesTokens.of(context);
    final text = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 2,
              child: Text(
                label,
                style: text.bodySmall?.copyWith(color: tokens.muted),
              ),
            ),
            const SizedBox(width: HermesSpacing.sm),
            Expanded(
              flex: 3,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (icon != null) ...[
                    Padding(
                      padding: const EdgeInsets.only(top: 1),
                      child: Icon(icon, size: 14),
                    ),
                    const SizedBox(width: 4),
                  ],
                  Expanded(
                    child: Text(
                      value,
                      style: mono
                          ? tokens.typography.mono.copyWith(fontSize: 12)
                          : text.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GroupHeader extends StatelessWidget {
  const _GroupHeader({
    required this.icon,
    required this.label,
    required this.count,
  });

  final IconData icon;
  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    final tokens = HermesTokens.of(context);
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        HermesSpacing.xs,
        HermesSpacing.md,
        HermesSpacing.xs,
        HermesSpacing.sm,
      ),
      child: Semantics(
        header: true,
        label: context.l10n.kanban_board_lane_count(label, count),
        excludeSemantics: true,
        child: Row(
          children: [
            Icon(icon, size: 18, color: tokens.muted),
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

class _SubHeader extends StatelessWidget {
  const _SubHeader({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      HermesSpacing.xs,
      0,
      HermesSpacing.xs,
      HermesSpacing.xs,
    ),
    child: Text(
      text,
      style: Theme.of(context).textTheme.labelMedium?.copyWith(
        color: HermesTokens.of(context).muted,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

class _EmptyGroup extends StatelessWidget {
  const _EmptyGroup({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      HermesSpacing.xs,
      0,
      HermesSpacing.xs,
      HermesSpacing.sm,
    ),
    child: Text(
      text,
      style: Theme.of(
        context,
      ).textTheme.bodyMedium?.copyWith(color: HermesTokens.of(context).muted),
    ),
  );
}

/// A 48dp disclosure row for an expandable group.
class _DisclosureRow extends StatelessWidget {
  const _DisclosureRow({
    required this.label,
    required this.open,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = HermesTokens.of(context);
    return Semantics(
      button: true,
      expanded: open,
      child: InkWell(
        onTap: onTap,
        borderRadius: HermesRadius.card,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: HermesSpacing.xs),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: tokens.muted,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Icon(
                  open ? Icons.expand_less_rounded : Icons.expand_more_rounded,
                  color: tokens.muted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A related card in the list: its mark, title, exact status, how it
/// relates, and its handoff state when the focus needs it.
class _LinkTile extends StatelessWidget {
  const _LinkTile({
    required this.node,
    required this.onTap,
    required this.onRetry,
    this.detail,
    this.error,
    this.note,
    this.evidence,
    super.key,
  });

  final KanbanGraphNode node;
  final KanbanTaskDetail? detail;
  final Object? error;
  final String? note;
  final KanbanEvidenceAssessment? evidence;
  final VoidCallback onTap;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final tokens = HermesTokens.of(context);
    final text = Theme.of(context).textTheme;
    final blockLabel = node.state == KanbanCardState.blocked
        ? kanbanBlockLabel(context, detail?.task.blockKind)
        : null;
    final held =
        detail != null &&
        kanbanReadiness(detail!).kind == KanbanReadinessKind.intakeHold;
    final status = [
      kanbanCardStateLabel(context, node.state),
      if (held) l10n.kanban_workflow_held_short else ?blockLabel,
    ].join(' · ');
    final readError = switch (error) {
      KanbanReadDenied() => l10n.kanban_workflow_card_denied_title,
      KanbanTaskNotFound() => l10n.kanban_workflow_card_not_found_title,
      null => null,
      _ => l10n.kanban_workflow_card_failed_title,
    };
    final evidenceText = evidence == null
        ? null
        : kanbanEvidenceLabel(context, evidence!);
    return Padding(
      padding: const EdgeInsets.only(bottom: HermesSpacing.sm),
      child: MergeSemantics(
        child: Semantics(
          button: true,
          onTapHint: l10n.kanban_workflow_focus_hint,
          child: Material(
            color: scheme.surfaceContainerLow,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(HermesRadius.lgPlus),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 64),
                child: Padding(
                  padding: const EdgeInsets.all(HermesSpacing.md),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      KanbanCardStateMark(node.state, size: 32),
                      const SizedBox(width: HermesSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              node.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: text.titleSmall?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              status,
                              style: text.labelMedium?.copyWith(
                                color: tokens.muted,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (note != null) ...[
                              const SizedBox(height: 2),
                              Text(
                                note!,
                                style: text.bodySmall?.copyWith(
                                  color: tokens.muted,
                                ),
                              ),
                            ],
                            if (evidenceText != null) ...[
                              const SizedBox(height: HermesSpacing.xs),
                              _EvidenceLine(
                                state: evidence!.state,
                                text: evidenceText,
                              ),
                            ],
                            if (readError != null) ...[
                              const SizedBox(height: HermesSpacing.xs),
                              Text(
                                readError,
                                style: text.bodySmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (error != null &&
                          error is! KanbanReadDenied &&
                          error is! KanbanTaskNotFound)
                        IconButton(
                          tooltip: l10n.kanban_workflow_retry_card,
                          onPressed: onRetry,
                          icon: const Icon(Icons.refresh_rounded),
                        )
                      else
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Icon(
                            Icons.chevron_right_rounded,
                            color: tokens.muted,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EvidenceLine extends StatelessWidget {
  const _EvidenceLine({required this.state, required this.text});

  final KanbanEvidenceState state;
  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final strong =
        state != KanbanEvidenceState.reported &&
        state != KanbanEvidenceState.notYet;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(
            _evidenceIcon(state),
            size: 14,
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(width: HermesSpacing.xs),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: scheme.onSurfaceVariant,
              fontWeight: strong ? FontWeight.w700 : null,
            ),
          ),
        ),
      ],
    );
  }
}

// ── Sections ─────────────────────────────────────────────────────────────

class _ArchivedHeader extends StatelessWidget {
  const _ArchivedHeader({required this.detail, required this.synthetic});

  final KanbanTaskDetail detail;
  final bool synthetic;

  @override
  Widget build(BuildContext context) {
    final tokens = HermesTokens.of(context);
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            KanbanCardStateMark(detail.state, size: 48),
            const SizedBox(width: HermesSpacing.md),
            Text(
              kanbanCardStateLabel(context, detail.state),
              style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
          ],
        ),
        const SizedBox(height: HermesSpacing.lg),
        Semantics(
          header: true,
          child: Text(
            detail.task.title,
            style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(height: HermesSpacing.xs),
        Text(
          detail.id,
          style: tokens.typography.mono.copyWith(
            color: tokens.muted,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}

/// The one readiness reason, and for an integration card whether being
/// schedulable says anything about its evidence (it does not).
class _ReadinessCard extends StatelessWidget {
  const _ReadinessCard({
    required this.detail,
    required this.readiness,
    required this.evidence,
    required this.integration,
    required this.statusOf,
    super.key,
  });

  final KanbanTaskDetail detail;
  final KanbanReadiness readiness;
  final Map<String, KanbanEvidenceAssessment> evidence;
  final bool integration;
  final String Function(KanbanLinkedCard card) statusOf;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final run = detail.activeRun;
    final attempt = run == null ? 0 : detail.runs.indexOf(run) + 1;
    final (
      IconData icon,
      String title,
      String? body,
    ) = switch (readiness.kind) {
      KanbanReadinessKind.intakeHold => (
        Icons.pan_tool_outlined,
        l10n.kanban_workflow_ready_intake_hold,
        l10n.kanban_workflow_ready_intake_hold_body,
      ),
      KanbanReadinessKind.waiting => (
        Icons.hourglass_top_rounded,
        l10n.kanban_workflow_ready_waiting(readiness.openParents.length),
        readiness.openParents
            .map((p) => '${p.title} (${statusOf(p)})')
            .join('\n'),
      ),
      KanbanReadinessKind.todo => (
        Icons.radio_button_unchecked_rounded,
        l10n.kanban_workflow_ready_todo,
        null,
      ),
      KanbanReadinessKind.readyUnclaimed => (
        Icons.play_arrow_rounded,
        l10n.kanban_workflow_ready_unclaimed,
        l10n.kanban_workflow_ready_unclaimed_body,
      ),
      KanbanReadinessKind.readyPaused => (
        Icons.pause_circle_outline_rounded,
        l10n.kanban_workflow_ready_paused,
        readiness.pauseEvent == 'rate_limited'
            ? l10n.kanban_workflow_pause_rate_limited
            : l10n.kanban_workflow_pause_spawn_failed,
      ),
      KanbanReadinessKind.scheduled => (
        Icons.schedule_rounded,
        kanbanColumnLabel(context, KanbanColumn.scheduled),
        null,
      ),
      KanbanReadinessKind.triage => (
        Icons.filter_list_rounded,
        l10n.kanban_workflow_ready_triage,
        null,
      ),
      KanbanReadinessKind.running => (
        Icons.sync_rounded,
        run == null
            ? kanbanColumnLabel(context, KanbanColumn.running)
            : l10n.kanban_workflow_ready_running(attempt, run.id),
        run?.profile == null
            ? null
            : l10n.kanban_workflow_ran_as(run!.profile!),
      ),
      KanbanReadinessKind.blocked => (
        Icons.block_rounded,
        [
          kanbanColumnLabel(context, KanbanColumn.blocked),
          ?kanbanBlockLabel(context, readiness.blockKind),
        ].join(' · '),
        detail.task.lastFailureError,
      ),
      KanbanReadinessKind.review => (
        Icons.rate_review_outlined,
        kanbanColumnLabel(context, KanbanColumn.review),
        null,
      ),
      KanbanReadinessKind.changesRequested => (
        Icons.edit_note_rounded,
        l10n.kanban_workflow_ready_changes,
        null,
      ),
      KanbanReadinessKind.done => (
        Icons.check_rounded,
        kanbanColumnLabel(context, KanbanColumn.done),
        integration ? l10n.kanban_workflow_done_not_accepted : null,
      ),
      KanbanReadinessKind.archived => (
        Icons.inventory_2_outlined,
        l10n.kanban_workflow_state_archived,
        l10n.kanban_workflow_archived_body,
      ),
      KanbanReadinessKind.unknown => (
        Icons.help_outline_rounded,
        l10n.kanban_workflow_state_unknown,
        null,
      ),
    };
    final schedulable =
        readiness.kind == KanbanReadinessKind.readyUnclaimed ||
        readiness.kind == KanbanReadinessKind.readyPaused;
    final evidenceGap =
        integration &&
        evidence.values.any((e) => e.state != KanbanEvidenceState.reported);
    return Padding(
      padding: const EdgeInsets.only(bottom: HermesSpacing.md),
      child: MergeSemantics(
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(HermesSpacing.lg),
          decoration: BoxDecoration(
            color: scheme.secondaryContainer,
            borderRadius: HermesRadius.card,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 20, color: scheme.onSecondaryContainer),
              const SizedBox(width: HermesSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: text.titleSmall?.copyWith(
                        color: scheme.onSecondaryContainer,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (body != null && body.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        body,
                        style: text.bodySmall?.copyWith(
                          color: scheme.onSecondaryContainer,
                        ),
                      ),
                    ],
                    if (schedulable && evidenceGap) ...[
                      const SizedBox(height: HermesSpacing.xs),
                      Text(
                        l10n.kanban_workflow_schedulable_not_evidence,
                        style: text.bodySmall?.copyWith(
                          color: scheme.onSecondaryContainer,
                          fontWeight: FontWeight.w700,
                        ),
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

class _BatchBlock extends StatelessWidget {
  const _BatchBlock({required this.batch, required this.lane, super.key});

  final KanbanBatchRecord batch;
  final KanbanBatchLane lane;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return _Block(
      icon: Icons.link_rounded,
      title: l10n.kanban_workflow_batch_title,
      tag: l10n.kanban_workflow_tag_fixture_proposed,
      children: [
        _Fact(label: l10n.kanban_workflow_batch_issue, value: batch.issueId),
        _Fact(label: l10n.kanban_workflow_batch_batch, value: batch.batchId),
        _Fact(
          label: l10n.kanban_workflow_batch_lane,
          value: () {
            final role = lane.role == KanbanLaneRole.integration
                ? l10n.kanban_workflow_role_integration
                : l10n.kanban_workflow_role_writer;
            return lane.key == role ? role : '${lane.key} · $role';
          }(),
        ),
        _Fact(
          label: l10n.kanban_workflow_batch_coordinator,
          value: batch.coordinator,
        ),
        if (batch.pinnedBase case final pin?)
          _Fact(label: l10n.kanban_workflow_batch_pin, value: pin, mono: true),
        _Fact(
          label: l10n.kanban_workflow_batch_link,
          icon: lane.linkVerified
              ? Icons.check_rounded
              : Icons.priority_high_rounded,
          value: lane.linkVerified
              ? l10n.kanban_workflow_batch_link_verified
              : l10n.kanban_workflow_batch_link_missing,
        ),
        for (final note in batch.recovery) ...[
          const SizedBox(height: HermesSpacing.xs),
          _InfoLine(icon: Icons.restore_rounded, text: note),
        ],
      ],
    );
  }
}

class _AttemptsBlock extends StatelessWidget {
  const _AttemptsBlock({
    required this.detail,
    required this.readAt,
    required this.openRuns,
    required this.onToggle,
    super.key,
  });

  final KanbanTaskDetail detail;
  final DateTime? readAt;
  final Set<int> openRuns;
  final ValueChanged<int> onToggle;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final runs = detail.runs;
    return _Block(
      icon: Icons.history_rounded,
      title: l10n.kanban_workflow_attempts(runs.length),
      children: [
        if (runs.isEmpty)
          Text(
            l10n.kanban_workflow_no_attempts,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        if (runs.length > 1)
          Padding(
            padding: const EdgeInsets.only(bottom: HermesSpacing.xs),
            child: Text(
              l10n.kanban_workflow_same_card(detail.id, runs.length),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: HermesTokens.of(context).muted,
              ),
            ),
          ),
        for (final (index, run) in runs.indexed)
          _AttemptRow(
            key: KanbanWorkflowScreen.attemptKey(run.id),
            index: index + 1,
            run: run,
            assignee: detail.task.assignee,
            readAt: readAt,
            open: openRuns.contains(run.id),
            onToggle: () => onToggle(run.id),
          ),
      ],
    );
  }
}

class _AttemptRow extends StatelessWidget {
  const _AttemptRow({
    required this.index,
    required this.run,
    required this.assignee,
    required this.readAt,
    required this.open,
    required this.onToggle,
    super.key,
  });

  final int index;
  final KanbanRunAttempt run;
  final String? assignee;
  final DateTime? readAt;
  final bool open;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tokens = HermesTokens.of(context);
    final text = Theme.of(context).textTheme;
    final when = run.active
        ? l10n.kanban_workflow_attempt_started(
            kanbanWhen(context, run.startedAt, readAt),
          )
        : kanbanWhen(context, run.endedAt!, readAt);
    final status = run.active
        ? l10n.kanban_workflow_attempt_active
        : kanbanRunOutcomeLabel(context, run.outcome);
    final ranAs = run.profile != null && run.profile != assignee
        ? l10n.kanban_workflow_ran_as(run.profile!)
        : null;
    final check = run.workspaceCheck;
    final evidence = run.handoff;
    final rows = <Widget>[
      if (run.summary case final summary?)
        Padding(
          padding: const EdgeInsets.only(bottom: HermesSpacing.xs),
          child: Text(summary, style: text.bodySmall),
        ),
      if (run.error case final error?)
        _Fact(label: l10n.kanban_board_last_error, value: error),
      if (check != null && check.mismatch) ...[
        _Fact(
          label: l10n.kanban_workflow_expected_base,
          value: check.expectedBase!,
          mono: true,
        ),
        _Fact(
          label: l10n.kanban_workflow_observed_base,
          value: check.observedBase!,
          mono: true,
        ),
        _Fact(
          label: l10n.kanban_workflow_writes,
          icon: Icons.edit_off_outlined,
          value: check.wrote == false
              ? l10n.kanban_workflow_no_write
              : l10n.kanban_workflow_write_unknown,
        ),
      ],
      if (evidence != null) _EvidenceFields(evidence: evidence),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MergeSemantics(
          child: Semantics(
            button: rows.isNotEmpty,
            expanded: rows.isEmpty ? null : open,
            child: InkWell(
              onTap: rows.isEmpty ? null : onToggle,
              borderRadius: HermesRadius.card,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 56),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Icon(_outcomeIcon(run.outcome), size: 20),
                      ),
                      const SizedBox(width: HermesSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.kanban_workflow_attempt_title(index, run.id),
                              style: text.titleSmall,
                            ),
                            Text(
                              '$status · $when',
                              style: text.labelMedium?.copyWith(
                                color: tokens.muted,
                                fontWeight:
                                    run.active || check?.mismatch == true
                                    ? FontWeight.w700
                                    : null,
                              ),
                            ),
                            if (check != null && check.mismatch)
                              Text(
                                l10n.kanban_workflow_workspace_refused,
                                style: text.labelMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            if (ranAs != null)
                              Text(
                                ranAs,
                                style: text.labelMedium?.copyWith(
                                  color: tokens.muted,
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (rows.isNotEmpty)
                        Icon(
                          open
                              ? Icons.expand_less_rounded
                              : Icons.expand_more_rounded,
                          color: tokens.muted,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        if (open && rows.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(
              left: 20 + HermesSpacing.md,
              bottom: HermesSpacing.sm,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: rows,
            ),
          ),
      ],
    );
  }
}

class _EvidenceFields extends StatelessWidget {
  const _EvidenceFields({required this.evidence});

  final KanbanHandoffEvidence evidence;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    String orMissing(String? value) =>
        value ?? l10n.kanban_workflow_not_reported;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Fact(
          label: l10n.kanban_workflow_field_branch,
          value: orMissing(evidence.branch),
          mono: evidence.branch != null,
        ),
        _Fact(
          label: l10n.kanban_workflow_field_base,
          value: orMissing(evidence.baseSha),
          mono: evidence.baseSha != null,
        ),
        _Fact(
          label: l10n.kanban_workflow_field_result,
          value: orMissing(evidence.resultSha),
          mono: evidence.resultSha != null,
        ),
        _Fact(
          label: l10n.kanban_workflow_field_paths,
          value: evidence.changedPaths.isEmpty
              ? l10n.kanban_workflow_not_reported
              : evidence.changedPaths.join('\n'),
          mono: evidence.changedPaths.isNotEmpty,
        ),
        if (evidence.checks.isEmpty)
          _Fact(
            label: l10n.kanban_workflow_field_checks,
            icon: Icons.priority_high_rounded,
            value: l10n.kanban_workflow_not_reported,
          )
        else
          for (final check in evidence.checks)
            _CheckFact(label: l10n.kanban_workflow_field_checks, check: check),
      ],
    );
  }
}

class _CheckFact extends StatelessWidget {
  const _CheckFact({required this.label, required this.check});

  final String label;
  final KanbanCheckOutcome check;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final (icon, outcome) = switch (check.result) {
      KanbanCheckResult.passed => (
        Icons.check_rounded,
        l10n.kanban_workflow_check_passed,
      ),
      KanbanCheckResult.failed => (
        Icons.close_rounded,
        l10n.kanban_workflow_check_failed,
      ),
      KanbanCheckResult.unknown => (
        Icons.help_outline_rounded,
        l10n.kanban_workflow_check_unknown,
      ),
    };
    return _Fact(label: label, icon: icon, value: '$outcome · ${check.name}');
  }
}

/// The focus's own reported handoff, from its newest completed attempt.
class _HandoffBlock extends StatelessWidget {
  const _HandoffBlock({required this.detail, super.key});

  final KanbanTaskDetail detail;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final run = detail.latestCompletedRun;
    final evidence = run?.handoff;
    return _Block(
      icon: Icons.fact_check_outlined,
      title: l10n.kanban_workflow_handoff_title,
      tag: evidence == null ? null : l10n.kanban_workflow_tag_fixture_proposed,
      children: [
        if (detail.state == KanbanCardState.archived)
          Text(l10n.kanban_workflow_evidence_archived)
        else if (run == null)
          Text(
            detail.state == KanbanCardState.done
                ? l10n.kanban_workflow_evidence_none
                : l10n.kanban_workflow_handoff_not_yet,
          )
        else if (evidence == null)
          Text(l10n.kanban_workflow_handoff_unstructured)
        else ...[
          _EvidenceFields(evidence: evidence),
          const SizedBox(height: HermesSpacing.xs),
          Text(
            l10n.kanban_workflow_provenance(
              detail.runs.indexOf(run) + 1,
              run.id,
            ),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: HermesTokens.of(context).muted,
            ),
          ),
        ],
      ],
    );
  }
}

/// Inputs, combined verification, landing, publication and issue closure,
/// each on its own line with its own source.
class _IntegrationBlock extends StatelessWidget {
  const _IntegrationBlock({
    required this.detail,
    required this.batch,
    required this.evidence,
    required this.synthetic,
    super.key,
  });

  final KanbanTaskDetail detail;
  final KanbanBatchRecord? batch;
  final Map<String, KanbanEvidenceAssessment> evidence;
  final bool synthetic;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final tokens = HermesTokens.of(context);
    final record = detail.integration;
    final running = detail.state == KanbanCardState.running;
    String combined() {
      if (record == null) {
        return running
            ? l10n.kanban_workflow_combined_in_progress
            : l10n.kanban_workflow_combined_not_run;
      }
      if (record.checks.isEmpty) return l10n.kanban_workflow_unknown_value;
      return record.checks.any((c) => c.result == KanbanCheckResult.failed)
          ? l10n.kanban_workflow_combined_failed
          : record.checks.every((c) => c.result == KanbanCheckResult.passed)
          ? l10n.kanban_workflow_combined_passed
          : l10n.kanban_workflow_unknown_value;
    }

    String landing() => switch (record?.landing) {
      null => l10n.kanban_workflow_landing_not_attempted,
      KanbanLandingOutcome.notAttempted =>
        l10n.kanban_workflow_landing_not_attempted,
      KanbanLandingOutcome.landed => l10n.kanban_workflow_landing_landed,
      KanbanLandingOutcome.refusedMoved => l10n.kanban_workflow_landing_moved,
      KanbanLandingOutcome.unknown => l10n.kanban_workflow_unknown_value,
    };

    final closure = switch (batch?.acceptance) {
      null ||
      KanbanIssueAcceptance.unknown => l10n.kanban_workflow_closure_unavailable,
      KanbanIssueAcceptance.open => l10n.kanban_workflow_closure_open,
      KanbanIssueAcceptance.accepted => l10n.kanban_workflow_closure_accepted(
        batch!.coordinator,
        batch!.acceptedRevision ?? '',
      ),
    };

    Widget sub(String label) => Padding(
      padding: const EdgeInsets.only(top: HermesSpacing.md, bottom: 2),
      child: Semantics(
        header: true,
        child: Text(
          label,
          style: text.labelLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
    );

    return _Block(
      icon: Icons.merge_rounded,
      title: l10n.kanban_workflow_integration_title,
      tag: l10n.kanban_workflow_tag_fixture_proposed,
      children: [
        sub(l10n.kanban_workflow_inputs),
        for (final id in detail.parentIds)
          _InputFact(
            title: detail.linked[id]?.title ?? id,
            state: detail.linked[id]?.state ?? KanbanCardState.unknown,
            assessment: evidence[id],
            input: record?.inputFor(id),
          ),
        sub(l10n.kanban_workflow_combined),
        _Fact(label: l10n.kanban_workflow_outcome, value: combined()),
        if (record?.checkout case final checkout?)
          _Fact(
            label: l10n.kanban_workflow_checkout,
            value: checkout,
            mono: true,
          ),
        if (record?.combinedSha case final sha?)
          _Fact(
            label: l10n.kanban_workflow_combined_sha,
            value: sha,
            mono: true,
          ),
        if (record != null)
          for (final check in record.checks)
            _CheckFact(label: l10n.kanban_workflow_field_checks, check: check),
        if (record?.conflict case final conflict?)
          _Fact(label: l10n.kanban_workflow_conflict, value: conflict),
        sub(l10n.kanban_workflow_landing),
        _Fact(label: l10n.kanban_workflow_outcome, value: landing()),
        if (record?.destinationRef ?? batch?.destinationRef case final ref?)
          _Fact(
            label: l10n.kanban_workflow_destination,
            value: ref,
            mono: true,
          ),
        if (record?.expectedSha ?? batch?.expectedSha case final expected?)
          _Fact(
            label: l10n.kanban_workflow_expected,
            value: expected,
            mono: true,
          ),
        if (record?.observedSha case final observed?)
          _Fact(
            label: l10n.kanban_workflow_observed,
            value: observed,
            mono: true,
            icon: record!.destinationMoved
                ? Icons.priority_high_rounded
                : Icons.check_rounded,
          ),
        if (record?.landedSha case final landed?)
          _Fact(
            label: l10n.kanban_workflow_landed_sha,
            value: landed,
            mono: true,
          ),
        sub(l10n.kanban_workflow_publication),
        Text(
          record?.publication ?? l10n.kanban_workflow_not_recorded,
          style: text.bodySmall,
        ),
        if (detail.prAcceptance case final pr?) ...[
          sub(l10n.kanban_workflow_pr_head),
          Text(
            l10n.kanban_workflow_pr_head_body(
              pr.headSha ?? '?',
              pr.ok
                  ? l10n.kanban_workflow_check_passed
                  : l10n.kanban_workflow_check_failed,
            ),
            style: text.bodySmall,
          ),
        ],
        sub(l10n.kanban_workflow_issue),
        Text(closure, style: text.bodySmall),
        const SizedBox(height: HermesSpacing.md),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.lock_outline_rounded, size: 16, color: tokens.muted),
            const SizedBox(width: HermesSpacing.sm),
            Expanded(
              child: Text(
                l10n.kanban_workflow_owners,
                style: text.bodySmall?.copyWith(color: tokens.muted),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _InputFact extends StatelessWidget {
  const _InputFact({
    required this.title,
    required this.state,
    required this.assessment,
    required this.input,
  });

  final String title;
  final KanbanCardState state;
  final KanbanEvidenceAssessment? assessment;
  final KanbanIntegrationInput? input;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final tokens = HermesTokens.of(context);
    final scheduler = state.satisfiesScheduler
        ? l10n.kanban_workflow_scheduler_satisfied(
            kanbanCardStateLabel(context, state),
          )
        : l10n.kanban_workflow_scheduler_open(
            kanbanCardStateLabel(context, state),
          );
    final consumed = switch (input) {
      null => l10n.kanban_workflow_input_not_consumed,
      KanbanIntegrationInput(accepted: true) =>
        l10n.kanban_workflow_input_accepted(
          input!.sha ?? '?',
          input!.runId ?? 0,
        ),
      _ => l10n.kanban_workflow_input_rejected(input!.reason ?? '?'),
    };
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
            Text(
              scheduler,
              style: text.bodySmall?.copyWith(color: tokens.muted),
            ),
            if (assessment != null)
              _EvidenceLine(
                state: assessment!.state,
                text: kanbanEvidenceLabel(context, assessment!),
              ),
            Text(consumed, style: text.bodySmall),
          ],
        ),
      ),
    );
  }
}

/// The checkpoint rows of an integration card, worded for the A2UI
/// summary. Unknown reads as `info`, never as `error`.
List<KanbanCheckpointRow> kanbanCheckpointRows(
  AppLocalizations l10n, {
  required KanbanTaskDetail detail,
  required Map<String, KanbanEvidenceAssessment> evidence,
  required KanbanBatchRecord? batch,
}) {
  final readiness = kanbanReadiness(detail);
  final record = detail.integration;
  final running = detail.state == KanbanCardState.running;
  final scheduler = switch (readiness.kind) {
    KanbanReadinessKind.waiting => (
      'pending',
      l10n.kanban_workflow_cp_waiting(readiness.openParents.length),
    ),
    KanbanReadinessKind.intakeHold => ('pending', l10n.kanban_workflow_cp_held),
    KanbanReadinessKind.readyUnclaimed || KanbanReadinessKind.readyPaused => (
      'info',
      l10n.kanban_workflow_cp_schedulable,
    ),
    KanbanReadinessKind.running => (
      'running',
      l10n.kanban_workflow_outcome_running,
    ),
    KanbanReadinessKind.done => ('ok', l10n.kanban_workflow_cp_card_done),
    KanbanReadinessKind.blocked => (
      'warning',
      l10n.kanban_workflow_outcome_blocked,
    ),
    _ => ('info', l10n.kanban_workflow_cp_unknown),
  };
  final reported = evidence.values
      .where((e) => e.state == KanbanEvidenceState.reported)
      .length;
  final unknown = evidence.values.any(
    (e) => e.state == KanbanEvidenceState.unknown,
  );
  final handoffs = evidence.isEmpty
      ? ('info', l10n.kanban_workflow_cp_unknown)
      : reported == evidence.length
      ? ('ok', l10n.kanban_workflow_cp_handoffs(reported, evidence.length))
      : unknown
      ? (
          'info',
          l10n.kanban_workflow_cp_handoffs_unknown(reported, evidence.length),
        )
      : (
          'warning',
          l10n.kanban_workflow_cp_handoffs(reported, evidence.length),
        );
  final checks = record?.checks ?? const <KanbanCheckOutcome>[];
  final combined = record == null
      ? (
          running ? 'running' : 'pending',
          running
              ? l10n.kanban_workflow_outcome_running
              : l10n.kanban_workflow_cp_not_run,
        )
      : checks.any((c) => c.result == KanbanCheckResult.failed)
      ? ('error', l10n.kanban_workflow_combined_failed)
      : checks.isNotEmpty &&
            checks.every((c) => c.result == KanbanCheckResult.passed)
      ? ('ok', l10n.kanban_workflow_combined_passed)
      : ('info', l10n.kanban_workflow_cp_unknown);
  final landing = switch (record?.landing) {
    null || KanbanLandingOutcome.notAttempted => (
      'pending',
      l10n.kanban_workflow_landing_not_attempted,
    ),
    KanbanLandingOutcome.landed => ('ok', l10n.kanban_workflow_cp_landed),
    KanbanLandingOutcome.refusedMoved => (
      'error',
      l10n.kanban_workflow_cp_moved,
    ),
    KanbanLandingOutcome.unknown => ('info', l10n.kanban_workflow_cp_unknown),
  };
  final closure = switch (batch?.acceptance) {
    KanbanIssueAcceptance.accepted => ('ok', l10n.kanban_workflow_cp_accepted),
    KanbanIssueAcceptance.open => ('pending', l10n.kanban_workflow_cp_open),
    _ => ('info', l10n.kanban_workflow_cp_unreadable),
  };
  return [
    (
      id: 'scheduler',
      label: l10n.kanban_workflow_checkpoint_scheduler,
      status: scheduler.$1,
      detail: scheduler.$2,
    ),
    (
      id: 'handoffs',
      label: l10n.kanban_workflow_checkpoint_handoffs,
      status: handoffs.$1,
      detail: handoffs.$2,
    ),
    (
      id: 'combined',
      label: l10n.kanban_workflow_cp_combined,
      status: combined.$1,
      detail: combined.$2,
    ),
    (
      id: 'landing',
      label: l10n.kanban_workflow_cp_landing,
      status: landing.$1,
      detail: landing.$2,
    ),
    (
      id: 'publication',
      label: l10n.kanban_workflow_cp_publication,
      status: 'info',
      detail: record?.publication ?? l10n.kanban_workflow_not_recorded,
    ),
    (
      id: 'closure',
      label: l10n.kanban_workflow_cp_issue,
      status: closure.$1,
      detail: closure.$2,
    ),
  ];
}

/// The checkpoint rows drawn by the app's real A2UI renderer in the
/// standard surface card, with no action callback.
class _CheckpointSummary extends StatefulWidget {
  const _CheckpointSummary({
    required this.rows,
    required this.caption,
    super.key,
  });

  final List<KanbanCheckpointRow> rows;
  final String caption;

  @override
  State<_CheckpointSummary> createState() => _CheckpointSummaryState();
}

class _CheckpointSummaryState extends State<_CheckpointSummary> {
  final _registry = SurfaceRendererRegistry([A2uiSurfaceRenderer()]);

  @override
  Widget build(BuildContext context) {
    final envelope = kanbanCheckpointEnvelope(
      title: context.l10n.kanban_workflow_checkpoints_title,
      caption: widget.caption,
      rows: widget.rows,
    );
    return SurfaceCard(
      surfaceId: envelope.surfaceId,
      title: envelope.title,
      fallbackText: envelope.fallbackText,
      status: envelope.status,
      registry: _registry,
      envelope: envelope,
    );
  }
}

// ── Focused graph ────────────────────────────────────────────────────────

class _NodeBox {
  _NodeBox(this.node, this.rect, this.order, {required this.stacked});

  final KanbanGraphNode node;
  final Rect rect;
  final double order;

  /// In a row stacked beside the rail.
  final bool stacked;
}

/// The focused graph: rows from earlier stage to dependents, arrows from
/// prerequisite to dependent. A row that fits sits on one line; a longer
/// row stacks in one column beside a rail that carries its arrows, so no
/// arrow runs behind a node. Fixed geometry per width and text scale; it
/// scrolls with the pane and needs no pinch or drag.
class _FocusGraphView extends StatelessWidget {
  const _FocusGraphView({
    required this.graph,
    required this.width,
    required this.textScale,
    required this.evidence,
    required this.onFocus,
    this.focusKey,
    super.key,
  });

  final KanbanFocusGraph graph;
  final double width;
  final double textScale;
  final Map<String, KanbanEvidenceAssessment> evidence;
  final ValueChanged<String> onFocus;

  /// Marks the focus node, so the pane can bring it into view.
  final GlobalKey? focusKey;

  static const double gap = HermesSpacing.md;
  static const double rowGap = 40;
  static const double labelHeight = 24;
  static const double rail = 40;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scale = math.max(1.0, textScale);
    // A row on one line gives each title two lines; a stacked row is wide,
    // so its nodes are shorter.
    final nodeHeight = 112 * scale;
    final stackedHeight = 92 * scale;
    final minWidth = 156 * scale;
    final columns = math.max(
      1,
      math.min(3, ((width + gap) / (minWidth + gap)).floor()),
    );
    final lineWidth = math.min(260.0, (width - (columns - 1) * gap) / columns);

    final rows = <(String, List<KanbanGraphNode>)>[
      if (graph.earlier.isNotEmpty)
        (l10n.kanban_workflow_row_earlier, graph.earlier),
      if (graph.prerequisites.isNotEmpty)
        (l10n.kanban_workflow_waiting_on, graph.prerequisites),
      (
        graph.peers.isEmpty
            ? l10n.kanban_workflow_row_focus
            : l10n.kanban_workflow_row_focus_peers,
        [graph.focus, ...graph.peers],
      ),
      if (graph.dependents.isNotEmpty)
        (l10n.kanban_workflow_unlocks, graph.dependents),
    ];

    double order(KanbanGraphNode node, int index) => switch (node.relation) {
      KanbanGraphRelation.focus => 0,
      KanbanGraphRelation.prerequisite => 1 + index / 1000,
      KanbanGraphRelation.earlier => 2 + index / 1000,
      KanbanGraphRelation.dependent => 3 + index / 1000,
      KanbanGraphRelation.peer => 4 + index / 1000,
    };

    final boxes = <String, _NodeBox>{};
    final labels = <(String, double)>[];
    var y = 0.0;
    for (final (label, nodes) in rows) {
      labels.add((label, y));
      y += labelHeight;
      final stacked = nodes.length > columns;
      if (stacked) {
        for (final (i, node) in nodes.indexed) {
          boxes[node.id] = _NodeBox(
            node,
            Rect.fromLTWH(0, y, width - rail, stackedHeight),
            order(node, i),
            stacked: true,
          );
          y += stackedHeight + gap;
        }
      } else {
        final span = nodes.length * lineWidth + (nodes.length - 1) * gap;
        var x = (width - span) / 2;
        for (final (i, node) in nodes.indexed) {
          boxes[node.id] = _NodeBox(
            node,
            Rect.fromLTWH(x, y, lineWidth, nodeHeight),
            order(node, i),
            stacked: false,
          );
          x += lineWidth + gap;
        }
        y += nodeHeight + gap;
      }
      y += rowGap - gap;
    }
    final height = y - rowGap + gap;

    final scheme = Theme.of(context).colorScheme;
    final tokens = HermesTokens.of(context);
    return SizedBox(
      width: width,
      height: height,
      child: Semantics(
        explicitChildNodes: true,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: ExcludeSemantics(
                child: CustomPaint(
                  painter: _EdgePainter(
                    boxes: {
                      for (final e in boxes.entries)
                        e.key: (rect: e.value.rect, stacked: e.value.stacked),
                    },
                    edges: graph.edges,
                    railX: width - rail / 2,
                    direct: scheme.onSurfaceVariant,
                    secondary: scheme.outline,
                  ),
                ),
              ),
            ),
            for (final (label, top) in labels)
              Positioned(
                left: 0,
                top: top,
                right: 0,
                height: labelHeight,
                child: ExcludeSemantics(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: tokens.muted,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            for (final box in boxes.values)
              Positioned.fromRect(
                rect: box.rect,
                child: KeyedSubtree(
                  key: box.node.relation == KanbanGraphRelation.focus
                      ? focusKey
                      : null,
                  child: _GraphNodeCard(
                    key: KanbanWorkflowScreen.nodeKey(box.node.id),
                    node: box.node,
                    order: box.order,
                    note: _note(context, box.node),
                    evidence: evidence[box.node.id],
                    onTap: box.node.relation == KanbanGraphRelation.focus
                        ? null
                        : () => onFocus(box.node.id),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  String? _note(BuildContext context, KanbanGraphNode node) {
    final l10n = context.l10n;
    return switch (node.relation) {
      KanbanGraphRelation.dependent => _dependentNote(
        l10n,
        graph.otherPrerequisites[node.id],
      ),
      _ => null,
    };
  }
}

class _GraphNodeCard extends StatelessWidget {
  const _GraphNodeCard({
    required this.node,
    required this.order,
    required this.onTap,
    this.note,
    this.evidence,
    super.key,
  });

  final KanbanGraphNode node;
  final double order;
  final String? note;
  final KanbanEvidenceAssessment? evidence;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final tokens = HermesTokens.of(context);
    final text = Theme.of(context).textTheme;
    final focus = node.relation == KanbanGraphRelation.focus;
    final status = kanbanCardStateLabel(context, node.state);
    final evidenceText = evidence == null
        ? null
        : kanbanEvidenceLabel(context, evidence!);
    final secondLine = evidence == null
        ? note
        : kanbanEvidenceShortLabel(context, evidence!);
    final ink = focus ? scheme.onSecondaryContainer : scheme.onSurface;
    final muted = focus ? scheme.onSecondaryContainer : tokens.muted;
    final label = [
      '${_relationLabel(l10n, node.relation)}: ${node.title}',
      status,
      ?(evidenceText ?? note),
    ].join('. ');
    return Semantics(
      sortKey: OrdinalSortKey(order),
      container: true,
      button: !focus,
      selected: focus,
      label: label,
      onTap: onTap,
      onTapHint: focus ? null : l10n.kanban_workflow_focus_hint,
      excludeSemantics: true,
      child: Material(
        color: focus ? scheme.secondaryContainer : scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(
            focus ? HermesRadius.xlPlus : HermesRadius.lgPlus,
          ),
          side: focus
              ? BorderSide(color: scheme.secondary, width: 2)
              : BorderSide(color: scheme.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(HermesSpacing.sm + 2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    KanbanCardStateMark(node.state, size: 28),
                    const SizedBox(width: HermesSpacing.sm),
                    Expanded(
                      child: Text(
                        status,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.labelMedium?.copyWith(
                          color: muted,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Expanded(
                  child: Text(
                    node.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.labelLarge?.copyWith(
                      color: ink,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (secondLine != null) ...[
                  Row(
                    children: [
                      if (evidence != null) ...[
                        Icon(
                          _evidenceIcon(evidence!.state),
                          size: 12,
                          color: muted,
                        ),
                        const SizedBox(width: 4),
                      ],
                      Expanded(
                        child: Text(
                          secondLine,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.labelSmall?.copyWith(color: muted),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Arrows from prerequisite to dependent: solid when they touch the focus,
/// dashed between other cards. Arrows to or from a stacked row run along
/// the rail at the pane's trailing edge.
class _EdgePainter extends CustomPainter {
  _EdgePainter({
    required this.boxes,
    required this.edges,
    required this.railX,
    required this.direct,
    required this.secondary,
  });

  final Map<String, ({Rect rect, bool stacked})> boxes;
  final List<KanbanGraphEdge> edges;
  final double railX;
  final Color direct;
  final Color secondary;

  static const double _elbow = 14;

  @override
  void paint(Canvas canvas, Size size) {
    final railChildren = <String>[];
    for (final edge in edges) {
      final from = boxes[edge.parentId];
      final to = boxes[edge.childId];
      if (from == null || to == null) continue;
      final paint = Paint()
        ..color = edge.direct ? direct : secondary
        ..strokeWidth = edge.direct ? 2 : 1.5
        ..style = PaintingStyle.stroke;
      final p = from.rect;
      final c = to.rect;
      double rail() {
        if (!railChildren.contains(edge.childId)) {
          railChildren.add(edge.childId);
        }
        return railX - 6 * (railChildren.indexOf(edge.childId) % 3);
      }

      final path = Path();
      Offset end;
      Offset direction;
      if (!from.stacked && !to.stacked && p.bottom <= c.top) {
        final start = Offset(p.center.dx, p.bottom);
        end = Offset(c.center.dx, c.top - 1);
        final mid = (end.dy - start.dy) / 2;
        path
          ..moveTo(start.dx, start.dy)
          ..cubicTo(
            start.dx,
            start.dy + mid,
            end.dx,
            end.dy - mid,
            end.dx,
            end.dy,
          );
        direction = const Offset(0, 1);
      } else if (from.stacked && !to.stacked && p.bottom <= c.top) {
        final x = rail();
        end = Offset(c.center.dx, c.top - 1);
        path
          ..moveTo(p.right, p.center.dy)
          ..lineTo(x, p.center.dy)
          ..lineTo(x, c.top - _elbow)
          ..lineTo(c.center.dx, c.top - _elbow)
          ..lineTo(end.dx, end.dy);
        direction = const Offset(0, 1);
      } else if (!from.stacked && to.stacked && p.bottom <= c.top) {
        final x = rail();
        end = Offset(c.right + 1, c.center.dy);
        path
          ..moveTo(p.center.dx, p.bottom)
          ..lineTo(p.center.dx, p.bottom + _elbow)
          ..lineTo(x, p.bottom + _elbow)
          ..lineTo(x, c.center.dy)
          ..lineTo(end.dx, end.dy);
        direction = const Offset(-1, 0);
      } else if (from.stacked || to.stacked) {
        final x = rail();
        end = Offset(c.right + 1, c.center.dy);
        path
          ..moveTo(p.right, p.center.dy)
          ..lineTo(x, p.center.dy)
          ..lineTo(x, c.center.dy)
          ..lineTo(end.dx, end.dy);
        direction = const Offset(-1, 0);
      } else {
        // Two cards on one line: an arc over the top.
        final leftToRight = p.center.dx <= c.center.dx;
        final start = Offset(
          leftToRight ? p.right : p.left,
          p.center.dy - p.height / 4,
        );
        end = Offset(
          leftToRight ? c.left - 1 : c.right + 1,
          c.center.dy - c.height / 4,
        );
        final lift = math.min(p.top, c.top) - 12;
        path
          ..moveTo(start.dx, start.dy)
          ..cubicTo(start.dx, lift, end.dx, lift, end.dx, end.dy);
        direction = Offset(leftToRight ? 1 : -1, 0);
      }
      if (edge.direct) {
        canvas.drawPath(path, paint);
      } else {
        _dashed(canvas, path, paint);
      }
      _arrow(canvas, end, direction, paint.color);
    }
  }

  void _dashed(Canvas canvas, Path path, Paint paint) {
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final next = math.min(distance + 6, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance = next + 4;
      }
    }
  }

  void _arrow(Canvas canvas, Offset tip, Offset direction, Color color) {
    const length = 8.0;
    const half = 4.5;
    final back = tip - direction * length;
    final normal = Offset(-direction.dy, direction.dx);
    final head = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo(back.dx + normal.dx * half, back.dy + normal.dy * half)
      ..lineTo(back.dx - normal.dx * half, back.dy - normal.dy * half)
      ..close();
    canvas.drawPath(head, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_EdgePainter old) =>
      old.boxes != boxes ||
      old.edges != edges ||
      old.railX != railX ||
      old.direct != direct ||
      old.secondary != secondary;
}

// ── Board entry ──────────────────────────────────────────────────────────

/// The Workflow entry under a linked card's board details: counts from the
/// board read (never edges) and one action that opens Workflow on it.
class KanbanWorkflowEntry extends StatelessWidget {
  const KanbanWorkflowEntry({
    required this.parents,
    required this.children,
    required this.onOpen,
    super.key,
  });

  final int parents;
  final int children;
  final VoidCallback onOpen;

  static const openKey = Key('kanban-workflow-open');

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return _Block(
      icon: Icons.account_tree_outlined,
      title: l10n.kanban_workflow_title,
      children: [
        Text(
          l10n.kanban_workflow_links_summary(parents, children),
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: HermesSpacing.md),
        SizedBox(
          width: double.infinity,
          child: FilledButton.tonalIcon(
            key: openKey,
            onPressed: onOpen,
            style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
            icon: const Icon(Icons.account_tree_outlined),
            label: Text(l10n.kanban_workflow_open),
          ),
        ),
      ],
    );
  }
}
