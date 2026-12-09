import 'package:material_ui/material_ui.dart';

import '../expressive/loading.dart';
import '../l10n/l10n.dart';
import '../models/project_board.dart';
import '../services/project_board_client.dart';
import '../services/project_board_controller.dart';
import '../theme/hermes_theme.dart';
import '../widgets/project_board_parts.dart';
import '../widgets/project_issue_view.dart';
import 'project_execution_screen.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

/// Which issues the board lists.
enum BoardFilter { open, ready, blocked, done }

/// The project board (hmy-cc3m.2): the project's Beads issues by status,
/// live epic-run issues highlighted, read-only. Cover screens show one list
/// and push the issue sheet; wide screens (unfolded) show the list beside
/// the sheet, clear of the hinge.
class ProjectBoardScreen extends StatefulWidget {
  const ProjectBoardScreen({
    required this.client,
    required this.projectId,
    required this.projectName,
    this.controller,
    this.clock = DateTime.now,
    super.key,
  });

  final ProjectBoardClient client;
  final String projectId;
  final String projectName;

  /// For tests; made from [client] otherwise.
  final ProjectBoardController? controller;
  final DateTime Function() clock;

  /// Pane width from which the sheet sits beside the list.
  static const double twoPaneFrom = 840;

  @override
  State<ProjectBoardScreen> createState() => _ProjectBoardScreenState();
}

class _ProjectBoardScreenState extends State<ProjectBoardScreen>
    with WidgetsBindingObserver {
  late final ProjectBoardController _board =
      widget.controller ??
      ProjectBoardController(
        client: widget.client,
        projectId: widget.projectId,
        clock: widget.clock,
      );
  BoardFilter _filter = BoardFilter.open;
  String? _selected;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _board.addListener(_changed);
    _board.setVisible(true);
    _board.refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _board.removeListener(_changed);
    if (widget.controller == null) _board.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final shown = state == AppLifecycleState.resumed;
    _board.setVisible(shown);
    if (shown) _board.refresh();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  BeadRow? _row(String id) =>
      _board.board?.issues.where((r) => r.id == id).firstOrNull;

  String? _epicTitle(LiveCard? card) => card == null
      ? null
      : _board.live.runs
            .where((r) => r.runId == card.runId)
            .firstOrNull
            ?.epicId;

  void _open(BeadRow row, {required bool twoPane}) {
    if (twoPane) {
      setState(() => _selected = row.id);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _IssueRoute(
          board: _board,
          client: widget.client,
          projectId: widget.projectId,
          row: row,
          clock: widget.clock,
          epicTitle: _epicTitle(_board.cardFor(row.id)),
        ),
      ),
    );
  }

  void _openExecution(BeadRow row, LiveCard card) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProjectExecutionScreen(
          client: widget.client,
          projectId: widget.projectId,
          issueTitle: row.title,
          card: card,
          clock: widget.clock,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final twoPane = constraints.maxWidth >= ProjectBoardScreen.twoPaneFrom;
        final list = _BoardList(
          board: _board,
          filter: _filter,
          selected: twoPane ? _selected : null,
          now: widget.clock(),
          projectName: widget.projectName,
          onFilter: (f) => setState(() => _filter = f),
          onOpen: (row) => _open(row, twoPane: twoPane),
        );
        if (!twoPane) return Scaffold(body: list);
        final row = _selected == null ? null : _row(_selected!);
        final card = row == null ? null : _board.cardFor(row.id);
        final scheme = Theme.of(context).colorScheme;
        return Scaffold(
          body: Row(
            children: [
              SizedBox(width: (constraints.maxWidth - 24) / 2, child: list),
              const SizedBox(width: 24),
              Expanded(
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      0,
                      HermesSpacing.lg,
                      HermesSpacing.lg,
                      HermesSpacing.lg,
                    ),
                    child: Material(
                      color: scheme.surfaceContainerLowest,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          HermesRadius.xlPlus,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: row == null
                          ? Center(
                              child: Icon(
                                HermesIcons.viewKanban,
                                size: 48,
                                color: scheme.outlineVariant,
                              ),
                            )
                          : ProjectIssueView(
                              key: ValueKey(row.id),
                              client: widget.client,
                              projectId: widget.projectId,
                              row: row,
                              card: card,
                              epicTitle: _epicTitle(card),
                              now: widget.clock(),
                              onOpenExecution: card == null
                                  ? null
                                  : () => _openExecution(row, card),
                              onOpenIssue: (id) =>
                                  setState(() => _selected = id),
                            ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// The cover screen's issue route: the sheet, kept in step with the board's
/// live cards while it is open.
class _IssueRoute extends StatelessWidget {
  const _IssueRoute({
    required this.board,
    required this.client,
    required this.projectId,
    required this.row,
    required this.clock,
    this.epicTitle,
  });
  final ProjectBoardController board;
  final ProjectBoardClient client;
  final String projectId;
  final BeadRow row;
  final DateTime Function() clock;
  final String? epicTitle;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: board,
      builder: (context, _) {
        final card = board.cardFor(row.id);
        return Scaffold(
          appBar: AppBar(),
          body: ProjectIssueView(
            client: client,
            projectId: projectId,
            row: row,
            card: card,
            epicTitle: epicTitle,
            now: clock(),
            onOpenExecution: card == null
                ? null
                : () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ProjectExecutionScreen(
                        client: client,
                        projectId: projectId,
                        issueTitle: row.title,
                        card: card,
                        clock: clock,
                      ),
                    ),
                  ),
            onOpenIssue: (id) {
              final next = board.board?.issues
                  .where((r) => r.id == id)
                  .firstOrNull;
              if (next == null) return;
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => _IssueRoute(
                    board: board,
                    client: client,
                    projectId: projectId,
                    row: next,
                    clock: clock,
                    epicTitle: epicTitle,
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _BoardList extends StatelessWidget {
  const _BoardList({
    required this.board,
    required this.filter,
    required this.selected,
    required this.now,
    required this.projectName,
    required this.onFilter,
    required this.onOpen,
  });

  final ProjectBoardController board;
  final BoardFilter filter;
  final String? selected;
  final DateTime now;
  final String projectName;
  final ValueChanged<BoardFilter> onFilter;
  final ValueChanged<BeadRow> onOpen;

  static const _openColumns = [
    BoardColumn.inProgress,
    BoardColumn.ready,
    BoardColumn.blocked,
    BoardColumn.other,
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final data = board.board;
    final readAt = board.readAt;
    final age = readAt == null ? null : now.difference(readAt).inMinutes;
    final subtitle = [
      projectName,
      if (data != null)
        l10n.project_board_open_count(
          data.issues.where((i) => i.column != BoardColumn.done).length,
        ),
      if (age != null)
        age < 1
            ? l10n.project_board_updated_now
            : l10n.project_board_updated_minutes(age),
    ].join(' · ');
    return RefreshIndicator(
      onRefresh: board.refresh,
      child: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.project_board_title),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          ..._body(context),
          const SliverToBoxAdapter(child: SizedBox(height: HermesSpacing.xxl)),
        ],
      ),
    );
  }

  List<Widget> _body(BuildContext context) {
    final l10n = context.l10n;
    switch (board.load) {
      case BoardLoad.loading:
        return const [
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.all(HermesSpacing.xxl),
              child: WavyProgressIndicator(height: 10),
            ),
          ),
        ];
      case BoardLoad.unsupported:
        return [
          SliverToBoxAdapter(
            child: BoardStatePanel(
              icon: HermesIcons.info,
              title: l10n.project_board_unsupported_title,
              body: l10n.project_board_unsupported_body,
            ),
          ),
        ];
      case BoardLoad.noBeads:
        return [
          SliverToBoxAdapter(
            child: BoardStatePanel(
              icon: HermesIcons.notes,
              title: l10n.project_board_no_beads_title,
              body: l10n.project_board_no_beads_body,
            ),
          ),
        ];
      case BoardLoad.failed:
        return [
          SliverToBoxAdapter(
            child: BoardStatePanel(
              icon: HermesIcons.error,
              title: l10n.project_board_failed_title,
              body: board.error,
              onRetry: board.refresh,
            ),
          ),
        ];
      case BoardLoad.ready:
        return _ready(context);
    }
  }

  List<Widget> _ready(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final data = board.board!;
    final stale = board.staleSince;
    final columns = switch (filter) {
      BoardFilter.open => _openColumns,
      BoardFilter.ready => const [BoardColumn.ready],
      BoardFilter.blocked => const [BoardColumn.blocked],
      BoardFilter.done => const [BoardColumn.done],
    };
    final openCount = _openColumns.fold<int>(
      0,
      (n, c) => n + board.issues(c).length,
    );
    Widget chip(BoardFilter f, String label, int count) => Padding(
      padding: const EdgeInsets.only(right: HermesSpacing.sm),
      child: FilterChip(
        label: Text('$label $count'),
        selected: filter == f,
        showCheckmark: filter == f,
        onSelected: (_) => onFilter(f),
      ),
    );
    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            HermesSpacing.lg,
            0,
            HermesSpacing.lg,
            HermesSpacing.md,
          ),
          child: Column(
            children: [
              if (stale != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: HermesSpacing.md),
                  child: Material(
                    color: scheme.surfaceContainerHighest,
                    shape: const StadiumBorder(),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        HermesSpacing.lg,
                        4,
                        4,
                        4,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            HermesIcons.syncProblem,
                            size: 20,
                            color: scheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: HermesSpacing.sm),
                          Expanded(
                            child: Text(
                              l10n.project_board_stale(
                                now.difference(board.readAt ?? stale).inMinutes,
                              ),
                              style: text.bodyMedium,
                            ),
                          ),
                          TextButton(
                            onPressed: board.refresh,
                            child: Text(l10n.project_board_retry),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              for (final run in board.live.runs)
                Padding(
                  padding: const EdgeInsets.only(bottom: HermesSpacing.md),
                  child: RunStrip(
                    run: run,
                    filtered: board.runFilter == run.runId,
                    onToggle: () => board.setRunFilter(
                      board.runFilter == run.runId ? null : run.runId,
                    ),
                  ),
                ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    chip(
                      BoardFilter.open,
                      l10n.project_board_chip_open,
                      openCount,
                    ),
                    chip(
                      BoardFilter.ready,
                      l10n.project_board_col_ready,
                      board.issues(BoardColumn.ready).length,
                    ),
                    chip(
                      BoardFilter.blocked,
                      l10n.project_board_col_blocked,
                      board.issues(BoardColumn.blocked).length,
                    ),
                    chip(
                      BoardFilter.done,
                      l10n.project_board_col_done,
                      board.runFilter == null
                          ? data.doneTotal
                          : board.issues(BoardColumn.done).length,
                    ),
                  ],
                ),
              ),
              if (data.truncated)
                Padding(
                  padding: const EdgeInsets.only(top: HermesSpacing.sm),
                  child: Text(
                    l10n.project_board_truncated,
                    style: text.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      for (final column in columns)
        ..._section(context, column, showHeader: columns.length > 1),
    ];
  }

  List<Widget> _section(
    BuildContext context,
    BoardColumn column, {
    required bool showHeader,
  }) {
    final rows = board.issues(column);
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    if (rows.isEmpty && showHeader) return const [];
    return [
      if (showHeader)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              HermesSpacing.lg + 4,
              HermesSpacing.sm,
              HermesSpacing.lg,
              HermesSpacing.sm,
            ),
            child: Row(
              children: [
                Icon(
                  columnIcon(column),
                  size: 16,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(width: HermesSpacing.sm),
                Text(
                  columnLabel(context, column),
                  style: text.labelLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  '${rows.length}',
                  style: text.labelLarge?.copyWith(color: scheme.outline),
                ),
              ],
            ),
          ),
        ),
      if (rows.isEmpty)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(HermesSpacing.xl),
            child: Center(
              child: Text(
                l10n.project_board_empty_column,
                style: text.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ),
      if (column == BoardColumn.done &&
          board.board!.doneTotal > rows.length &&
          board.runFilter == null)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              HermesSpacing.lg + 4,
              0,
              HermesSpacing.lg,
              HermesSpacing.sm,
            ),
            child: Text(
              l10n.project_board_done_newest(
                rows.length,
                board.board!.doneTotal,
              ),
              style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ),
        ),
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: HermesSpacing.lg),
        sliver: SliverList.separated(
          itemCount: rows.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final row = rows[index];
            return ProjectBoardTile(
              row: row,
              card: board.cardFor(row.id),
              selected: selected == row.id,
              now: now,
              onTap: () => onOpen(row),
            );
          },
        ),
      ),
    ];
  }
}
