/// The project detail screen: Chats, Overview, Files, Assets and Activity for
/// one server-owned project.
///
/// `ProjectsRepository.projectSessions` and the `projects.project_sessions`
/// RPC beneath it were both delivered before anything rendered them, so a
/// project card in [ProjectsPane] had nowhere to go. This screen is that
/// destination.
///
/// Layout (hmy-1um, reframed by app-shell-polish hmy-oed6.6): one app bar in
/// the shared header pattern (Back, the project name as an emphasized title,
/// then the selected destination's own actions, Board and the overflow
/// menu), with no second title in the body, and five stable, labelled
/// destinations: a bottom bar below 720dp, a full-height navigation rail on
/// the leading edge at 720dp and over. There are no top tabs, so the screen
/// never stacks two nav systems.
///
/// Two decisions are worth stating because they are easy to get wrong later:
///
/// * **Counts come from the server, never from the rows on screen.** The
///   overview tier of `projects.tree` deliberately ships lanes with their
///   session rows emptied, so deriving a count from what is rendered would
///   make every project report zero chats.
/// * **A failed re-read is not a failed screen.** The first read owns the
///   error state; every later failure keeps the chats already visible behind
///   an offline notice, because losing the network must never blank a screen
///   the user is reading.
///
/// See `docs/ANDROID_DAILY_DRIVER_ROADMAP.md` (Phase 1).
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:flutter/services.dart';

import 'model_progress_line.dart';
import '../chat_icons/chat_mark.dart';
import '../expressive/buttons.dart';
import '../expressive/segmented_list.dart';
import '../expressive/shapes.dart';
import '../screens/workspace_sessions_screen.dart';

import '../models/hermes_project.dart';
import '../models/project_sessions_tree.dart';
import '../models/session.dart';
import '../services/app_notices.dart';
import '../services/projects_repository.dart';
import '../theme/hermes_theme.dart';
import '../utils/relative_time.dart';
import 'hermes_components.dart';
import 'hermes_shell.dart'
    show HermesNavigationTheme, HermesShell, hermesNavigationSemanticLabel;

import 'package:hermes_android/core/l10n/l10n.dart';

import 'approval_notice.dart';
import '../expressive/loading.dart';

import 'package:hermes_android/core/theme/hermes_icons.dart';

/// Reads one project's chats. Mirrors `ProjectsRepository.projectSessions` so
/// the screen can be driven by a fake in tests without a gateway.
typedef ProjectSessionsLoader = Future<ProjectSessionsView> Function({
  required bool refresh,
});
typedef ProjectSessionMover = Future<String?> Function(
  Session session,
  String? projectId,
);
typedef ProjectRenamer = Future<void> Function(String name);
typedef ProjectArchiver = Future<void> Function();
typedef ProjectDeleter = Future<void> Function();

const kProjectNewChatButtonKey = Key('project-detail-new-chat');
const kProjectSearchFieldKey = Key('project-detail-search');
const kProjectSearchToggleKey = Key('project-detail-search-toggle');
const kProjectFilterButtonKey = Key('project-detail-filter');
const kProjectShowAllKey = Key('project-detail-show-all');
const kProjectNavigationBarKey = Key('project-detail-navigation');
const kProjectNavigationRailKey = Key('project-detail-rail');
const kProjectTitleKey = Key('project-detail-title');
const kProjectFolderPathKey = Key('project-detail-folder-path');

/// The project's destinations, in bar (and rail) order.
///
/// This is the single place a destination is declared: its label, icons and
/// test key live here, and [_ProjectDetailScreenState] switches over the
/// enum to build its body. A future destination (for example a Board) is one
/// more value plus one more case in that switch; nothing else indexes the
/// destinations by position.
enum ProjectDestination {
  chats(HermesIcons.forum, HermesIcons.forumFill),
  overview(HermesIcons.dashboard, HermesIcons.dashboardFill),
  files(HermesIcons.folder, HermesIcons.folderFill),
  assets(HermesIcons.photoLibrary, HermesIcons.photoLibraryFill),
  // The main Activity tab's glyph pair (HermesDestination.activity), so
  // the same idea never wears two icons.
  activity(HermesIcons.bolt, HermesIcons.boltFill);

  const ProjectDestination(this.icon, this.selectedIcon);

  final IconData icon;
  final IconData selectedIcon;

  /// Key of this destination's bottom-bar or rail item.
  Key get navKey => Key('project-destination-$name');

  String label(AppLocalizations l10n) => switch (this) {
    ProjectDestination.chats => l10n.chats,
    ProjectDestination.overview => l10n.overview,
    ProjectDestination.files => l10n.files,
    ProjectDestination.assets => l10n.assets,
    ProjectDestination.activity => l10n.activity,
  };
}

class ProjectDetailScreen extends StatefulWidget {
  final String projectId;

  /// Shown in the app bar before the first read lands, so the screen never
  /// opens on the word "Untitled".
  final String projectName;

  final ProjectSessionsLoader loadSessions;

  /// Opens one chat. When null the rows are drawn inert rather than
  /// fake-tappable. When it returns a Future that completes as the chat
  /// closes, the screen re-reads its chats then: the chat may have left or
  /// joined this Project while it was open (hmy-s90m).
  final FutureOr<void> Function(Session session)? onOpenSession;

  /// Starts a chat already scoped to this Project.
  final Future<void> Function()? onNewChat;

  /// Server Projects offered as move destinations for existing chats.
  final List<HermesProject> projects;
  final ProjectSessionMover? onMoveSession;

  /// Reversible Project administration backed by the Gateway.
  final ProjectRenamer? onRenameProject;
  final ProjectArchiver? onArchiveProject;

  /// Permanently removes this server Project. Its chat sessions survive and
  /// become Unassigned because the Gateway deletes only their assignments.
  final ProjectDeleter? onDeleteProject;

  /// Opens this project's Beads board (hmy-cc3m); no Board button when null.
  final VoidCallback? onOpenBoard;

  /// The current time, for date groups, the Recent filter and relative
  /// times. Tests pin it so a fixture never crosses midnight.
  final DateTime Function() clock;

  const ProjectDetailScreen({
    required this.projectId,
    required this.projectName,
    required this.loadSessions,
    this.onOpenSession,
    this.onNewChat,
    this.projects = const [],
    this.onMoveSession,
    this.onRenameProject,
    this.onArchiveProject,
    this.onDeleteProject,
    this.onOpenBoard,
    this.clock = DateTime.now,
    super.key,
  });

  @override
  State<ProjectDetailScreen> createState() => _ProjectDetailScreenState();
}

class _ProjectDetailScreenState extends State<ProjectDetailScreen> {
  ProjectSessionsView? _view;

  /// True until the first read resolves, which is what separates a retryable
  /// first failure from a refresh failure over content.
  bool _loading = true;

  /// The visible destination. Every destination stays mounted (see
  /// [_buildDestinations]), so switching keeps each one's scroll position,
  /// search, filter and folder.
  ProjectDestination _destination = ProjectDestination.chats;

  /// One scroll controller per destination, so the views never share the
  /// primary controller and Chats can reveal its search field.
  final Map<ProjectDestination, ScrollController> _scrollControllers = {
    for (final destination in ProjectDestination.values)
      destination: ScrollController(),
  };

  /// Per-Project search: filters the sessions the server already returned.
  /// The field opens on demand from the Chats title row.
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocus = FocusNode(debugLabel: 'project-search');
  bool _searchOpen = false;
  String _searchQuery = '';
  WorkspaceChatsFilter _filter = WorkspaceChatsFilter.all;

  /// The project view's filter options. Unassigned cannot occur here — every
  /// row is claimed by this project — so that option is not offered.
  static const _projectFilters = [
    WorkspaceChatsFilter.all,
    WorkspaceChatsFilter.recent,
    WorkspaceChatsFilter.archived,
  ];

  /// The Files breadcrumb below the project folder: node ids, outermost
  /// first. Empty means the project folder itself.
  List<String> _folderTrail = const [];

  bool _deleting = false;
  bool _managing = false;
  late String _projectName;

  @override
  void initState() {
    super.initState();
    _projectName = widget.projectName;
    _load(refresh: false);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocus.dispose();
    for (final controller in _scrollControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _onSearchChanged(String value) {
    setState(() => _searchQuery = value);
  }

  void _openSearch() {
    setState(() => _searchOpen = true);
    // The field sits at the top of the list; bring it into view before it
    // takes focus, so the keyboard never opens over an off-screen field.
    final controller = _scrollControllers[ProjectDestination.chats]!;
    if (controller.hasClients) controller.jumpTo(0);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _searchOpen) _searchFocus.requestFocus();
    });
  }

  /// Closing the search also clears it: a hidden query must never keep
  /// narrowing the list with no visible cause.
  void _closeSearch() {
    _searchFocus.unfocus();
    _searchController.clear();
    setState(() {
      _searchOpen = false;
      _searchQuery = '';
    });
  }

  void _clearSearch() {
    _searchController.clear();
    _onSearchChanged('');
    _searchFocus.requestFocus();
  }

  /// The app-bar Back: leave the project for the route that opened it.
  void _leaveProject() => Navigator.of(context).pop();

  void _selectDestination(ProjectDestination destination) {
    if (destination == _destination) return;
    // Leaving Chats drops the keyboard; the query itself is kept.
    if (_searchFocus.hasFocus) _searchFocus.unfocus();
    setState(() => _destination = destination);
  }

  Future<void> _chooseFilter() async {
    final chosen = await showModalBottomSheet<WorkspaceChatsFilter>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            HermesSpacing.xl,
            0,
            HermesSpacing.xl,
            HermesSpacing.xl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  sheetContext.l10n.project_filter_chats,
                  style: Theme.of(sheetContext).textTheme.titleLarge,
                ),
              ),
              const SizedBox(height: HermesSpacing.lg),
              ConnectedButtonGroup<WorkspaceChatsFilter>(
                semanticsLabel: sheetContext.l10n.project_filter_chats,
                selected: _filter,
                expand: true,
                height: 48,
                onSelected: (filter) => Navigator.pop(sheetContext, filter),
                buttons: [
                  for (final filter in _projectFilters)
                    ConnectedButton(
                      value: filter,
                      label: filter.label(sheetContext.l10n),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (chosen == null || !mounted) return;
    setState(() => _filter = chosen);
  }

  Future<void> _load({required bool refresh}) async {
    try {
      final view = await widget.loadSessions(refresh: refresh);
      if (!mounted) return;
      setState(() {
        _view = view;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      // The repository already reports failures inside the view; this guards
      // the loader contract itself so a throw cannot leave a stuck skeleton.
      setState(() {
        _view = ProjectSessionsView(projectId: widget.projectId, error: error);
        _loading = false;
      });
    }
  }

  Future<void> _openSession(Session session) async {
    final opened = widget.onOpenSession?.call(session);
    if (opened is! Future) return;
    await opened;
    if (mounted) await _load(refresh: true);
  }

  Future<void> _chooseMoveDestination(Session session) async {
    final target = await showModalBottomSheet<_MoveTarget>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                HermesSpacing.lg,
                HermesSpacing.lg,
                HermesSpacing.lg,
                HermesSpacing.sm,
              ),
              child: Text(context.l10n.move_conversation),
            ),
            Flexible(
              child: ListView(
                key: const Key('move-conversation-destinations'),
                shrinkWrap: true,
                primary: false,
                padding: EdgeInsets.zero,
                children: [
                  ListTile(
                    leading: const Icon(HermesIcons.inbox),
                    title: Text(context.l10n.unassigned),
                    onTap: () => Navigator.pop(
                      context,
                      _MoveTarget(
                        projectId: null,
                        label: context.l10n.unassigned,
                      ),
                    ),
                  ),
                  for (final project in widget.projects)
                    if (!project.archived && project.id != widget.projectId)
                      ListTile(
                        leading: const Icon(HermesIcons.folder),
                        title: Text(project.name),
                        onTap: () => Navigator.pop(
                          context,
                          _MoveTarget(
                            projectId: project.id,
                            label: project.name,
                          ),
                        ),
                      ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    if (target == null || !mounted) return;
    await _moveSession(session, target);
  }

  Future<void> _moveSession(Session session, _MoveTarget target) async {
    try {
      final reason = await widget.onMoveSession!(session, target.projectId);
      if (!mounted) return;
      if (reason != null) {
        // The gateway could not perform this move (e.g. a stock gateway
        // files chats by folder and cannot un-file one). Report the real
        // reason instead of a generic failure with a doomed Retry.
        appNotices.error(context.l10n.couldn_t_move_to(target.label, reason));
        return;
      }
      await _load(refresh: true);
      if (!mounted) return;
      appNotices.success(context.l10n.moved_to(target.label));
    } catch (_) {
      if (!mounted) return;
      appNotices.error(
        context.l10n.couldn_t_move_conversation,
        action: AppToastAction(
          label: context.l10n.retry,
          onPressed: () => _moveSession(session, target),
        ),
      );
    }
  }

  Future<void> _renameProject() async {
    final rename = widget.onRenameProject;
    if (rename == null || _managing) return;
    var draft = _projectName;
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(context.l10n.rename_2(_projectName)),
        content: TextFormField(
          key: const Key('rename-project-name'),
          initialValue: _projectName,
          autofocus: true,
          maxLength: 80,
          decoration: InputDecoration(labelText: context.l10n.name),
          onChanged: (value) => draft = value,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            onPressed: () {
              final value = draft.trim();
              if (value.isNotEmpty) Navigator.pop(dialogContext, value);
            },
            child: Text(context.l10n.rename),
          ),
        ],
      ),
    );
    if (name == null || !mounted || name == _projectName) return;
    setState(() => _managing = true);
    try {
      await rename(name);
      if (mounted) {
        setState(() {
          _projectName = name;
          _managing = false;
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _managing = false);
      _showManagementError('rename', _renameProject);
    }
  }

  Future<void> _confirmArchive() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(context.l10n.archive_2(_projectName)),
        content: Text(
          context.l10n.the_project_will_move_to_archived_its_chats_and_files_2,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(context.l10n.archive),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) await _archiveProject();
  }

  Future<void> _archiveProject() async {
    final archive = widget.onArchiveProject;
    if (archive == null || _managing) return;
    setState(() => _managing = true);
    try {
      await archive();
      if (!mounted) return;
      final navigator = Navigator.of(context);
      if (navigator.canPop()) {
        navigator.pop(true);
      } else {
        setState(() => _managing = false);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _managing = false);
      _showManagementError('archive', _archiveProject);
    }
  }

  void _showManagementError(String action, Future<void> Function() retry) {
    final actionLabel = switch (action) {
      'create' => context.l10n.action_create,
      'rename' => context.l10n.action_rename,
      'archive' => context.l10n.action_archive,
      'restore' => context.l10n.action_restore,
      _ => action,
    };
    appNotices.error(
      context.l10n.couldn_t_project(actionLabel),
      action: AppToastAction(label: context.l10n.retry, onPressed: retry),
    );
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(context.l10n.delete_3(_projectName)),
        content: Text(
          context
              .l10n
              .this_permanently_deletes_the_project_chats_will_not_be_deleted,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(context.l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            child: Text(context.l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) await _deleteProject();
  }

  Future<void> _deleteProject() async {
    final delete = widget.onDeleteProject;
    if (delete == null || _deleting) return;
    setState(() => _deleting = true);
    try {
      await delete();
      if (!mounted) return;
      final navigator = Navigator.of(context);
      if (navigator.canPop()) {
        navigator.pop(true);
      } else {
        // Embedders may mount the detail as their root rather than a route.
        // There is nowhere to return in that case, but the action must still
        // settle instead of leaving an infinite progress indicator.
        setState(() => _deleting = false);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _deleting = false);
      appNotices.error(
        context.l10n.couldn_t_delete_project,
        action: AppToastAction(
          label: context.l10n.retry,
          onPressed: () => _deleteProject(),
        ),
      );
    }
  }

  /// A first read that has nothing to show replaces every destination: an
  /// older gateway or a failed first read is a whole-screen state, and a
  /// bottom bar over it would offer five ways to see the same message.
  bool _isWholeScreenState(ProjectSessionsView? view) {
    if (_loading || view == null) return false;
    if (view.support == ProjectsSupport.unsupported) return true;
    return view.error != null && view.sessions.isEmpty && !view.isStale;
  }

  /// Whether the Chats list builds its search field. [_searchOpen] alone is
  /// not enough: the field is dropped while there is nothing to search (an
  /// empty project, or a refresh that removed the last chat), yet the open
  /// search and its query are kept so they return with the chats.
  bool _showsSearchField(ProjectSessionsView? view) =>
      _searchOpen &&
      !_loading &&
      view != null &&
      view.sessions.isNotEmpty &&
      !_isWholeScreenState(view);

  /// Whether the user can see the search field right now: built, and on the
  /// visible destination. The one predicate system Back consults, so Back
  /// never spends a press on a search the user cannot see.
  bool _searchVisible(ProjectSessionsView? view) =>
      _destination == ProjectDestination.chats && _showsSearchField(view);

  @override
  Widget build(BuildContext context) {
    final view = _view;
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final wholeScreen = _isWholeScreenState(view);
    final useRail =
        MediaQuery.sizeOf(context).width >= HermesShell.railBreakpoint;
    final showBar = !useRail && !wholeScreen && !keyboardOpen;
    final showRail = useRail && !wholeScreen;
    final showNewChat =
        widget.onNewChat != null &&
        _destination == ProjectDestination.chats &&
        !keyboardOpen;
    final searchVisible = _searchVisible(view);
    final rtl = Directionality.of(context) == TextDirection.rtl;

    final page = Scaffold(
      appBar: _buildAppBar(context, view),
      body: HeaderNoticeArea(
        child: SafeArea(
          top: false,
          // Beside the rail nothing at the bottom backs the gesture area, so
          // the content clears it itself.
          bottom: useRail,
          child: _buildBody(view),
        ),
      ),
      bottomNavigationBar: useRail || keyboardOpen
          ? null
          : _buildBottomChrome(context, showNavigation: showBar),
      floatingActionButton: showNewChat ? _buildNewChatButton(context) : null,
    );

    return PopScope(
      // System Back closes a visible search before it leaves the project; a
      // search kept on a hidden destination never holds Back.
      canPop: !searchVisible,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _searchVisible(_view)) _closeSearch();
      },
      // One stable tree at every width, so crossing the rail breakpoint (a
      // fold opening) keeps the page and every destination's state.
      child: Row(
        children: [
          if (showRail) ...[
            _buildRail(context),
            VerticalDivider(width: 1, color: HermesTokens.of(context).border),
          ],
          Expanded(
            key: const ValueKey('project-page'),
            // The rail already clears the leading cutout and system bar.
            child: MediaQuery.removePadding(
              context: context,
              removeLeft: showRail && !rtl,
              removeRight: showRail && rtl,
              child: page,
            ),
          ),
        ],
      ),
    );
  }

  /// New chat: the M3E small extended FAB in the primary container colour.
  Widget _buildNewChatButton(BuildContext context) {
    final label = context.l10n.new_chat_2;
    Future<void> newChat() async {
      await widget.onNewChat?.call();
      if (mounted) await _load(refresh: true);
    }

    // The library speaks only the label's first word ("New"), on top of the
    // label text itself; this keeps one whole announcement and the tap.
    return Semantics(
      key: kProjectNewChatButtonKey,
      container: true,
      button: true,
      label: label,
      onTap: newChat,
      excludeSemantics: true,
      // Past 1.5x the label would push the button off a cover screen: the
      // library sizes it to its content and does not shrink the label.
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.5,
        child: M3EExtendedFab(
          label: label,
          icon: const Icon(HermesIcons.add),
          onPressed: newChat,
        ),
      ),
    );
  }

  /// A destination's spoken label, with its position, as on the main shell.
  String _destinationSemantics(
    BuildContext context,
    ProjectDestination destination,
  ) => hermesNavigationSemanticLabel(
    context,
    label: destination.label(context.l10n),
    index: destination.index,
    count: ProjectDestination.values.length,
  );

  /// The unfolded navigation: a full-height M3E rail on the leading edge,
  /// with the main shell's selection style. It scrolls its destinations
  /// itself rather than overflowing in a short landscape window.
  Widget _buildRail(BuildContext context) {
    return HermesNavigationTheme(
      child: M3ENavigationRail(
        key: kProjectNavigationRailKey,
        type: M3ENavigationRailType.alwaysCollapse,
        selectedIndex: _destination.index,
        onDestinationSelected: (index) =>
            _selectDestination(ProjectDestination.values[index]),
        sections: [
          M3ENavigationRailSection(
            destinations: [
              for (final destination in ProjectDestination.values)
                M3ENavigationRailDestination(
                  icon: Icon(destination.icon, key: destination.navKey),
                  selectedIcon: Icon(
                    destination.selectedIcon,
                    key: destination.navKey,
                  ),
                  label: destination.label(context.l10n),
                  semanticLabel: _destinationSemantics(context, destination),
                ),
            ],
          ),
        ],
      ),
    );
  }

  /// The selected destination's own app-bar actions. Only Chats has any:
  /// search and filter, and only while there is something to search, so an
  /// empty project keeps its honest "No chats yet".
  List<Widget> _destinationActions(
    BuildContext context,
    ProjectSessionsView? view,
  ) {
    if (_destination != ProjectDestination.chats ||
        _loading ||
        view == null ||
        _isWholeScreenState(view) ||
        view.sessions.isEmpty) {
      return const [];
    }
    return [
      IconButton(
        key: kProjectSearchToggleKey,
        tooltip: _searchOpen
            ? context.l10n.project_close_search
            : context.l10n.search_chats,
        isSelected: _searchOpen,
        onPressed: _searchOpen ? _closeSearch : _openSearch,
        icon: const Icon(HermesIcons.search),
        selectedIcon: const Icon(HermesIcons.close),
      ),
      IconButton(
        key: kProjectFilterButtonKey,
        tooltip: context.l10n.project_filter_chats,
        isSelected: _filter != WorkspaceChatsFilter.all,
        onPressed: _chooseFilter,
        icon: const Icon(HermesIcons.tune),
      ),
    ];
  }

  PreferredSizeWidget _buildAppBar(
    BuildContext context,
    ProjectSessionsView? view,
  ) {
    final hasActions =
        widget.onRenameProject != null ||
        widget.onArchiveProject != null ||
        widget.onDeleteProject != null;

    // Beside Back the mark sits close; as a root screen it keeps the
    // standard leading inset instead of touching the edge.
    final route = ModalRoute.of(context);
    final hasBack = route?.impliesAppBarDismissal ?? false;
    final fullscreenDialog = route is PageRoute && route.fullscreenDialog;

    return AppBar(
      titleSpacing: hasBack ? 0 : null,
      // The app-bar Back is the explicit way out of the project, as in the
      // approved prototype: it pops the route directly instead of asking
      // the PopScope, so an open search never costs it a tap. System Back
      // keeps closing a visible search first. Only drawn over a real
      // previous route; a root mount keeps the AppBar's own (empty) leading.
      leading: !hasBack
          ? null
          : fullscreenDialog
          ? CloseButton(onPressed: _leaveProject)
          : BackButton(onPressed: _leaveProject),
      // The shared header pattern: the project name is the page title, in
      // the emphasized headline style, left-aligned.
      // Titles are already large; past 1.5x they would crowd the actions
      // off a cover screen without reading any better.
      title: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.5,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final style = HermesTypography.emphasized(
              Theme.of(context).textTheme.headlineSmall!,
            );
            // The project's expressive mark, the same shape and colour as on
            // Home and in the Projects pane, only when the whole name still
            // fits beside it: the name always wins the space.
            const markSize = 28.0;
            final name = TextPainter(
              text: TextSpan(text: _projectName, style: style),
              maxLines: 1,
              textDirection: Directionality.of(context),
              textScaler: MediaQuery.textScalerOf(context),
            )..layout();
            final showMark =
                name.width + markSize + HermesSpacing.md <=
                constraints.maxWidth;
            name.dispose();
            return Row(
              children: [
                if (showMark) ...[
                  ShapeMark(
                    style: MarkStyle.forKey(_projectName),
                    icon: HermesIcons.folder,
                    size: markSize,
                  ),
                  const SizedBox(width: HermesSpacing.md),
                ],
                Flexible(
                  child: Semantics(
                    header: true,
                    child: Text(
                      _projectName,
                      key: kProjectTitleKey,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: style,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
      actions: [
        ..._destinationActions(context, view),
        if (widget.onOpenBoard != null)
          IconButton(
            key: const Key('project-open-board'),
            tooltip: context.l10n.project_board_entry,
            icon: const Icon(HermesIcons.viewKanban),
            onPressed: widget.onOpenBoard,
          ),
        if (hasActions)
          if (_deleting || _managing)
            const Padding(
              padding: EdgeInsets.all(HermesSpacing.md),
              child: SizedBox.square(
                dimension: 20,
                child: ExpressiveLoadingIndicator(contained: false),
              ),
            )
          else
            M3EMenu(
              position: M3EMenuAnchorPosition.bottomEnd,
              anchorBuilder: (context, open) => IconButton(
                icon: const Icon(HermesIcons.moreVert),
                tooltip: context.l10n.project_actions,
                onPressed: open,
              ),
              // Acted on once the menu has closed, so a dialog never opens
              // under it.
              onSelected: (action) {
                switch (action) {
                  case 'rename':
                    _renameProject();
                  case 'archive':
                    _confirmArchive();
                  case 'delete':
                    _confirmDelete();
                }
              },
              children: [
                if (widget.onRenameProject != null)
                  M3EMenuEntry(
                    value: 'rename',
                    label: context.l10n.rename_project,
                  ),
                if (widget.onArchiveProject != null)
                  M3EMenuEntry(
                    value: 'archive',
                    label: context.l10n.archive_project,
                  ),
                if (widget.onDeleteProject != null)
                  M3EMenuEntry(
                    value: 'delete',
                    label: context.l10n.delete_project,
                    leading: const Icon(HermesIcons.delete),
                    isDestructive: true,
                  ),
              ],
            ),
        const SizedBox(width: HermesSpacing.xs),
      ],
    );
  }

  Widget _buildBottomChrome(
    BuildContext context, {
    required bool showNavigation,
  }) {
    final media = MediaQuery.of(context);
    final background = Theme.of(context).colorScheme.surfaceContainer
        .withAlpha(255);
    // Reserve the largest bottom inset once, even when edge-to-edge reports
    // the gesture area separately from padding. The M3E bar's own safe area
    // reads only the view padding, so the bar sits above this inset instead.
    final bottom = math.max(
      media.systemGestureInsets.bottom,
      math.max(media.viewPadding.bottom, media.padding.bottom),
    );
    // Keep content above the system gesture area even when a whole-screen
    // state replaces the destinations. Android can keep its system bar clear.
    if (!showNavigation) {
      return ColoredBox(
        color: background,
        child: SizedBox(height: bottom),
      );
    }
    return ColoredBox(
      color: background,
      child: Padding(
        padding: EdgeInsets.only(bottom: bottom),
        child: HermesNavigationTheme(
          barLabels: [
            for (final destination in ProjectDestination.values)
              destination.label(context.l10n),
          ],
          child: M3ENavigationBar(
            key: kProjectNavigationBarKey,
            size: M3ENavBarSize.small,
            // Vertical items at every bar width: five horizontal items overflow
            // a 600-719dp bar (the library does not shrink them), and the rail
            // takes over from 720dp.
            autoLayout: false,
            indicatorStyle: M3ENavBarIndicatorStyle.none,
            safeArea: false,
            backgroundColor: background,
            selectedIndex: _destination.index,
            onDestinationSelected: (index) =>
                _selectDestination(ProjectDestination.values[index]),
            destinations: [
              for (final destination in ProjectDestination.values)
                M3ENavigationBarDestination(
                  icon: Icon(destination.icon, key: destination.navKey),
                  selectedIcon: Icon(
                    destination.selectedIcon,
                    key: destination.navKey,
                  ),
                  label: destination.label(context.l10n),
                  semanticLabel: _destinationSemantics(context, destination),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody(ProjectSessionsView? view) {
    if (_loading || view == null) {
      // Clipped, not overflowing, in a short landscape window.
      return const SingleChildScrollView(
        physics: NeverScrollableScrollPhysics(),
        padding: EdgeInsets.only(top: HermesSpacing.lg),
        child: LoadingSkeleton(rows: 4),
      );
    }

    // An older gateway is not a crash and not an empty project: saying "no
    // chats" here would state something this gateway cannot actually know.
    if (view.support == ProjectsSupport.unsupported) {
      return _CenteredScrollable(
        child: ErrorState.unsupported(
          title: context.l10n.project_chats_unavailable,
          message: context
              .l10n
              .this_hermes_gateway_does_not_support_opening_a_project_yet,
        ),
      );
    }

    // Only a *first* read with nothing to show is an error screen.
    if (view.error != null && view.sessions.isEmpty && !view.isStale) {
      return _CenteredScrollable(
        child: ErrorState(
          title: context.l10n.could_not_open_this_project,
          message: context
              .l10n
              .check_that_the_gateway_is_running_and_reachable_then_try,
          onRetry: () => _load(refresh: true),
        ),
      );
    }

    return _buildDestinations(view);
  }

  /// Every destination stays mounted so each keeps its own scroll position
  /// and state; only the selected one is painted, hit-tested and exposed to
  /// accessibility, and the others' animations (busy chat marks) pause.
  Widget _buildDestinations(ProjectSessionsView view) {
    return IndexedStack(
      index: _destination.index,
      sizing: StackFit.expand,
      children: [
        for (final destination in ProjectDestination.values)
          TickerMode(
            enabled: destination == _destination,
            child: switch (destination) {
              ProjectDestination.chats => _buildChats(view),
              ProjectDestination.overview => _buildOverview(view),
              ProjectDestination.files => _buildFiles(view),
              ProjectDestination.assets => _buildAssets(view),
              ProjectDestination.activity => _buildActivity(view),
            },
          ),
      ],
    );
  }

  ScrollController _scrollFor(ProjectDestination destination) =>
      _scrollControllers[destination]!;

  Widget _buildChats(ProjectSessionsView view) {
    final sessions = view.sessions;
    final now = widget.clock();
    // Same machinery as the main Chats destination: filter + search,
    // most-recent-first, then date buckets.
    final filtered = filterChats(
      sessions: sessions,
      filter: _filter,
      query: _searchQuery,
      now: now,
    );
    final querying = _searchQuery.trim().isNotEmpty;
    final groups = groupChatsByDate(now, filtered);
    final pad = _horizontalPadding(context);
    final filtering = _filter != WorkspaceChatsFilter.all;

    return RefreshIndicator(
      onRefresh: () => _load(refresh: true),
      child: CustomScrollView(
        controller: _scrollFor(ProjectDestination.chats),
        // Always scrollable, so pull-to-refresh works on an empty project too.
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          if (view.isStale) const SliverToBoxAdapter(child: _OfflineNotice()),
          const SliverToBoxAdapter(child: SizedBox(height: HermesSpacing.sm)),
          // Same predicate system Back reads, so the two never disagree.
          if (_showsSearchField(view))
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(pad, 0, pad, HermesSpacing.md),
                child: CallbackShortcuts(
                  bindings: {
                    const SingleActivator(LogicalKeyboardKey.escape):
                        _closeSearch,
                  },
                  child: SearchBar(
                    key: kProjectSearchFieldKey,
                    controller: _searchController,
                    focusNode: _searchFocus,
                    onChanged: _onSearchChanged,
                    hintText: context.l10n.search_chats,
                    textInputAction: TextInputAction.search,
                    leading: const Icon(HermesIcons.search),
                    trailing: [
                      if (querying)
                        IconButton(
                          icon: const Icon(HermesIcons.close),
                          tooltip: context.l10n.clear_search,
                          onPressed: _clearSearch,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          if (filtering && sessions.isNotEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(pad, 0, pad, HermesSpacing.sm),
                child: _FilterNote(
                  label: _filter.label(context.l10n),
                  onShowAll: () =>
                      setState(() => _filter = WorkspaceChatsFilter.all),
                ),
              ),
            ),
          if (sessions.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyState(
                icon: HermesIcons.forum,
                title: context.l10n.no_chats_yet,
                message: context
                    .l10n
                    .chats_you_start_in_this_project_will_appear_here_on,
              ),
            )
          else if (filtered.isEmpty && querying)
            // A query that matches nothing is not the same as an empty
            // project: saying "No chats yet" would tell the user the chat
            // they are looking for does not exist.
            SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyState(
                icon: HermesIcons.searchOff,
                title: context.l10n.no_matches,
                message: context.l10n.no_chats_in_this_project_match(
                  _searchQuery.trim(),
                ),
              ),
            )
          else if (filtered.isEmpty)
            // No query, so only the filter emptied the list. That includes
            // the default All, which hides archived chats: a project holding
            // only archived chats lands here with no Show all note above
            // (that note appears only for a non-default filter). So say the
            // filter is empty, keep the copy filter-neutral, and offer the
            // filter sheet, which reaches Archived from any filter.
            SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyState(
                icon: HermesIcons.filterListOff,
                title: context.l10n.project_no_filtered_chats,
                message: context.l10n.project_no_filtered_chats_message,
                actionLabel: context.l10n.project_filter_chats,
                onAction: _chooseFilter,
              ),
            )
          else ...[
            // Material 3 Expressive segmented groups: one per date bucket,
            // same as the main Chats destination.
            for (final group in groups)
              SliverToBoxAdapter(
                child: SegmentedListGroup(
                  title: group.key.label(context.l10n),
                  padding: EdgeInsets.fromLTRB(pad, 0, pad, HermesSpacing.lg),
                  children: [
                    for (final session in group.value)
                      _SessionCard(
                        session: session,
                        projectName: _projectName,
                        now: now,
                        onTap: widget.onOpenSession == null
                            ? null
                            : () => _openSession(session),
                        onMove: widget.onMoveSession == null
                            ? null
                            : () => _chooseMoveDestination(session),
                      ),
                  ],
                ),
              ),
          ],
          // Room for the New chat button, so it never covers the last row.
          SliverToBoxAdapter(
            child: SizedBox(
              height: widget.onNewChat == null ? HermesSpacing.xl : 88,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOverview(ProjectSessionsView view) {
    final tree = view.tree;
    final pad = _horizontalPadding(context);
    final tokens = HermesTokens.of(context);

    return RefreshIndicator(
      onRefresh: () => _load(refresh: true),
      child: ListView(
        controller: _scrollFor(ProjectDestination.overview),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: HermesSpacing.xl),
        children: [
          if (view.isStale) const _OfflineNotice(),
          const SizedBox(height: HermesSpacing.sm),
          SegmentedListGroup(
            title: context.l10n.chats,
            padding: EdgeInsets.fromLTRB(pad, 0, pad, HermesSpacing.xl),
            children: [
              // The server's count, not the rows we happen to hold.
              _ChatCountSummary(
                count: tree?.sessionCount ?? view.sessions.length,
              ),
            ],
          ),
          if (tree != null && tree.repos.isNotEmpty)
            SegmentedListGroup(
              title: context.l10n.repositories,
              padding: EdgeInsets.fromLTRB(pad, 0, pad, HermesSpacing.xl),
              children: [
                for (final repo in tree.repos)
                  _RepoCard(
                    repo: repo,
                    onTap: _hasFolder(view, repo.id)
                        ? () => setState(() {
                            _folderTrail = [repo.id];
                            _destination = ProjectDestination.files;
                          })
                        : null,
                  ),
              ],
            ),
          if (tree?.path != null)
            SegmentedListGroup(
              title: context.l10n.location,
              padding: EdgeInsets.symmetric(horizontal: pad),
              children: [
                HermesCard(
                  child: Text(
                    tree!.path!,
                    style: tokens.typography.mono.copyWith(color: tokens.muted),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  bool _hasFolder(ProjectSessionsView view, String repoId) =>
      _FolderNode.fromView(
        view,
        _projectName,
      ).children.any((node) => node.id == repoId);

  /// The project's folders, exactly as the server described them.
  ///
  /// Paths come from `projects.project_sessions` (project, repos, lanes); the
  /// screen never scans local storage and never invents a tree of its own.
  /// The breadcrumb walks that reported hierarchy only: project folder,
  /// repository, work lane.
  Widget _buildFiles(ProjectSessionsView view) {
    final tokens = HermesTokens.of(context);
    final pad = _horizontalPadding(context);
    final root = _FolderNode.fromView(view, _projectName);

    // Resolve the trail against the latest data; a folder that disappeared on
    // refresh falls back to its nearest surviving parent.
    final chain = <_FolderNode>[root];
    for (final id in _folderTrail) {
      final next = chain.last.children.where((node) => node.id == id);
      if (next.isEmpty) break;
      chain.add(next.first);
    }
    final here = chain.last;

    return RefreshIndicator(
      onRefresh: () => _load(refresh: true),
      child: ListView(
        controller: _scrollFor(ProjectDestination.files),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: HermesSpacing.xl),
        children: [
          if (view.isStale) const _OfflineNotice(),
          const SizedBox(height: HermesSpacing.sm),
          if (!root.hasAnyPath)
            EmptyState(
              icon: HermesIcons.folderOpen,
              title: context.l10n.no_folders_yet,
              message: context
                  .l10n
                  .the_server_has_not_reported_folders_for_this_project_yet,
            )
          else ...[
            Padding(
              padding: EdgeInsets.symmetric(horizontal: pad - HermesSpacing.sm),
              child: _Breadcrumbs(
                chain: chain,
                onSelect: (depth) => setState(
                  () => _folderTrail = [
                    for (final node in chain.skip(1).take(depth)) node.id,
                  ],
                ),
              ),
            ),
            if (here.path != null)
              Padding(
                padding: EdgeInsets.fromLTRB(
                  pad,
                  HermesSpacing.xs,
                  pad,
                  HermesSpacing.lg,
                ),
                child: Text(
                  here.path!,
                  key: kProjectFolderPathKey,
                  style: tokens.typography.mono.copyWith(color: tokens.muted),
                ),
              ),
            if (here.children.isNotEmpty)
              SegmentedListGroup(
                title: context.l10n.folders,
                padding: EdgeInsets.symmetric(horizontal: pad),
                children: [
                  for (final child in here.children)
                    SegmentedTile(
                      key: Key('project-folder-${child.id}'),
                      leading: TonalIcon(
                        child.isLane
                            ? HermesIcons.callSplit
                            : HermesIcons.folder,
                      ),
                      title: child.label,
                      subtitle: child.path,
                      minHeight: 64,
                      trailing: child.children.isEmpty
                          ? null
                          : Icon(HermesIcons.chevronRight, color: tokens.muted),
                      onTap: () => setState(
                        () => _folderTrail = [
                          for (final node in chain.skip(1)) node.id,
                          child.id,
                        ],
                      ),
                    ),
                ],
              )
            else
              // A leaf of the reported hierarchy. Without this the screen
              // would end at a bare path and read as an empty folder; it is
              // only the end of what the gateway reported. The breadcrumb
              // above stays the way back.
              EmptyState(
                icon: HermesIcons.folder,
                title: context.l10n.project_no_reported_subfolders,
                message: context.l10n.project_no_reported_subfolders_message,
              ),
          ],
        ],
      ),
    );
  }

  /// Honest capability gate: no server Assets index, no fake gallery.
  Widget _buildAssets(ProjectSessionsView view) {
    return RefreshIndicator(
      onRefresh: () => _load(refresh: true),
      child: ListView(
        controller: _scrollFor(ProjectDestination.assets),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: HermesSpacing.xl),
        children: [
          if (view.isStale) const _OfflineNotice(),
          const SizedBox(height: HermesSpacing.sm),
          ErrorState.unsupported(
            title: context.l10n.assets_unavailable,
            message: context
                .l10n
                .assets_need_a_server_authoritative_assets_index_in_the_hermes,
          ),
        ],
      ),
    );
  }

  /// The project's own activity: every chat with its current state and when
  /// it was last active, newest first, as a timeline.
  Widget _buildActivity(ProjectSessionsView view) {
    final now = widget.clock();
    final pad = _horizontalPadding(context);
    final sessions = [...view.sessions]
      ..sort((a, b) => b.lastActive.compareTo(a.lastActive));

    return RefreshIndicator(
      onRefresh: () => _load(refresh: true),
      child: ListView(
        controller: _scrollFor(ProjectDestination.activity),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: HermesSpacing.xl),
        children: [
          if (view.isStale) const _OfflineNotice(),
          const SizedBox(height: HermesSpacing.sm),
          if (sessions.isEmpty)
            EmptyState(
              icon: HermesIcons.bolt,
              title: context.l10n.no_activity_yet,
              message: context
                  .l10n
                  .chats_in_this_project_will_show_their_state_and_last,
            )
          else
            for (var i = 0; i < sessions.length; i++)
              Padding(
                padding: EdgeInsets.symmetric(horizontal: pad),
                child: _ActivityTimelineRow(
                  session: sessions[i],
                  now: now,
                  first: i == 0,
                  last: i == sessions.length - 1,
                  onTap: widget.onOpenSession == null
                      ? null
                      : () => _openSession(sessions[i]),
                ),
              ),
        ],
      ),
    );
  }
}

/// Side padding that grows from 16dp on a folded cover screen to 24dp on a
/// regular phone, like the prototype's `clamp(16px, 5vw, 24px)`.
double _horizontalPadding(BuildContext context) =>
    (MediaQuery.sizeOf(context).width * 0.05).clamp(
      HermesSpacing.lg,
      HermesSpacing.xl,
    );

/// Centres a whole-screen state, and scrolls it instead of overflowing when a
/// short landscape window or large text makes it taller than the screen.
class _CenteredScrollable extends StatelessWidget {
  final Widget child;

  const _CenteredScrollable({required this.child});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(child: child),
        ),
      ),
    );
  }
}

/// The one visible trace of a non-default filter: what is applied, and the
/// way back to every chat.
class _FilterNote extends StatelessWidget {
  final String label;
  final VoidCallback onShowAll;

  const _FilterNote({required this.label, required this.onShowAll});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Row(
      children: [
        Icon(HermesIcons.filterList, size: 18, color: scheme.onSurfaceVariant),
        const SizedBox(width: HermesSpacing.sm),
        Expanded(
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ),
        TextButton(
          key: kProjectShowAllKey,
          onPressed: onShowAll,
          child: Text(context.l10n.project_show_all),
        ),
      ],
    );
  }
}

/// The server's chat count, on the primary container: the one number that
/// matters most on Overview.
class _ChatCountSummary extends StatelessWidget {
  final int count;

  const _ChatCountSummary({required this.count});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final radius = SegmentScope.maybeOf(context)?.radius() ?? HermesRadius.card;

    return Material(
      color: scheme.primaryContainer,
      borderRadius: radius,
      child: Padding(
        padding: const EdgeInsets.all(HermesSpacing.lg + 2),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.l10n.conversations_in_this_project,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(height: HermesSpacing.xs),
                  Text(
                    '$count',
                    style: theme.textTheme.displayMedium?.copyWith(
                      color: scheme.onPrimaryContainer,
                    ),
                  ),
                ],
              ),
            ),
            Icon(HermesIcons.forum, size: 28, color: scheme.onPrimaryContainer),
          ],
        ),
      ),
    );
  }
}

/// A folder in the hierarchy the gateway reported: the project folder, its
/// repositories, and their work lanes. Nothing below a lane is invented.
class _FolderNode {
  final String id;
  final String label;
  final String? path;
  final bool isLane;
  final bool isMain;
  final List<_FolderNode> children;

  const _FolderNode({
    required this.id,
    required this.label,
    this.path,
    this.isLane = false,
    this.isMain = false,
    this.children = const [],
  });

  bool get hasAnyPath =>
      path != null || children.any((child) => child.hasAnyPath);

  factory _FolderNode.fromView(ProjectSessionsView view, String projectName) {
    final tree = view.tree;
    String? clean(String? path) =>
        path == null || path.trim().isEmpty ? null : path;
    final repos = <_FolderNode>[];
    for (final repo in tree?.repos ?? const <ProjectRepo>[]) {
      final lanes = [
        for (final lane in repo.lanes)
          if (clean(lane.path) != null)
            _FolderNode(
              id: lane.id,
              label: lane.label,
              path: clean(lane.path),
              isLane: true,
              isMain: lane.isMain,
            ),
      ];
      final node = _FolderNode(
        id: repo.id,
        label: repo.label,
        path: clean(repo.path),
        children: lanes,
      );
      if (node.hasAnyPath) repos.add(node);
    }
    return _FolderNode(
      id: '',
      label: projectName,
      path: clean(tree?.path),
      children: repos,
    );
  }
}

/// The Files location: one 48dp target per ancestor, the current folder as
/// plain text.
class _Breadcrumbs extends StatelessWidget {
  final List<_FolderNode> chain;
  final ValueChanged<int> onSelect;

  const _Breadcrumbs({required this.chain, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (var i = 0; i < chain.length; i++) ...[
          if (i > 0)
            ExcludeSemantics(
              child: Icon(
                HermesIcons.chevronRight,
                size: 16,
                color: scheme.onSurfaceVariant,
              ),
            ),
          if (i < chain.length - 1)
            TextButton(
              key: Key('project-crumb-$i'),
              onPressed: () => onSelect(i),
              child: Text(chain[i].label),
            )
          else
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: HermesSpacing.sm,
                ),
                child: Align(
                  widthFactor: 1,
                  child: Semantics(
                    selected: true,
                    child: Text(
                      chain[i].label,
                      style: Theme.of(context).textTheme.labelLarge
                          ?.copyWith(color: scheme.onSurface),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ],
    );
  }
}

/// One chat on the Activity timeline: a stem with a status dot, then the
/// chat's title, when it was last active, and its state.
class _ActivityTimelineRow extends StatelessWidget {
  final Session session;
  final DateTime now;
  final bool first;
  final bool last;
  final VoidCallback? onTap;

  const _ActivityTimelineRow({
    required this.session,
    required this.now,
    required this.first,
    required this.last,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tokens = HermesTokens.of(context);
    final running = session.isActive;
    final stem = scheme.outlineVariant;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ExcludeSemantics(
            child: SizedBox(
              width: 20,
              child: Column(
                children: [
                  SizedBox(
                    height: 30,
                    child: Center(
                      child: Container(width: 2, color: first ? null : stem),
                    ),
                  ),
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: running
                          ? tokens.colorForStatus(HermesStatus.running)
                          : scheme.outline,
                    ),
                  ),
                  Expanded(
                    child: Container(width: 2, color: last ? null : stem),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: HermesSpacing.md),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: HermesSpacing.sm),
              child: HermesCard(
                onTap: onTap,
                padding: const EdgeInsets.symmetric(
                  horizontal: HermesSpacing.lg,
                  vertical: HermesSpacing.md,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            session.title.trim().isEmpty
                                ? context.l10n.untitled_chat
                                : session.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodyLarge
                                ?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: tokens.onSurface,
                                ),
                          ),
                          const SizedBox(height: HermesSpacing.xs),
                          Text(
                            formatRelativeTime(now, session.lastActive),
                            style: tokens.typography.label.copyWith(
                              color: tokens.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: HermesSpacing.sm),
                    StatusChip(
                      status: running
                          ? HermesStatus.running
                          : HermesStatus.completed,
                      label: running
                          ? context.l10n.status_running
                          : context.l10n.status_done,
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

/// States that the content is the last known good copy, not live data.
class _OfflineNotice extends StatelessWidget {
  const _OfflineNotice();

  @override
  Widget build(BuildContext context) {
    final tokens = HermesTokens.of(context);
    final pad = _horizontalPadding(context);

    return Padding(
      padding: EdgeInsets.fromLTRB(pad, HermesSpacing.md, pad, 0),
      child: Row(
        children: [
          Icon(HermesIcons.cloudOff, size: 16, color: tokens.warning),
          const SizedBox(width: HermesSpacing.sm),
          Expanded(
            child: Text(
              context.l10n.offline_showing_the_last_known_chats,
              style: tokens.typography.label.copyWith(color: tokens.warning),
            ),
          ),
        ],
      ),
    );
  }
}

class _MoveTarget {
  final String? projectId;
  final String label;

  const _MoveTarget({required this.projectId, required this.label});
}

class _SessionCard extends StatelessWidget {
  final Session session;

  /// The owning project's name: the letter-mode mark style, so a chat's
  /// mark matches the project's mark on Home and in the Projects pane.
  final String projectName;
  final DateTime now;
  final VoidCallback? onTap;
  final VoidCallback? onMove;

  const _SessionCard({
    required this.session,
    required this.projectName,
    required this.now,
    this.onTap,
    this.onMove,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = HermesTokens.of(context);

    return HermesCard(
      onTap: onTap,
      status: session.isActive ? HermesStatus.running : null,
      padding: const EdgeInsets.fromLTRB(
        HermesSpacing.lg,
        HermesSpacing.md,
        HermesSpacing.xs,
        HermesSpacing.md,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // The chat's mark: the topic shape hash-picked from the session id
          // (or the project's letter mark); while the session is active it
          // morphs like the chat screen's app-bar mark.
          // A ring around the mark while the chat's model loads (hmy-zl8d).
          ModelLoadingRing(
            sessionId: session.id,
            size: 44,
            child: ChatMark(
              sessionId: session.id,
              title: session.title,
              letterStyle: MarkStyle.forKey(projectName),
              letterIcon: session.pinned
                  ? HermesIcons.pushPin
                  : HermesIcons.chatBubble,
              badge: session.pinned ? HermesIcons.pushPin : null,
              size: 44,
              busy: session.isActive,
            ),
          ),
          const SizedBox(width: HermesSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  session.title.isEmpty
                      ? context.l10n.untitled_chat
                      : session.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: tokens.onSurface,
                  ),
                ),
                ModelLoadingSubtitle(
                  sessionId: session.id,
                  child: session.preview.isEmpty
                      ? const SizedBox.shrink()
                      : Text(
                          session.preview,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: tokens.muted),
                        ),
                ),
                const SizedBox(height: HermesSpacing.xs),
                Wrap(
                  spacing: HermesSpacing.sm,
                  runSpacing: HermesSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    StatusChip(
                      status: session.isActive
                          ? HermesStatus.running
                          : HermesStatus.completed,
                      label: session.isActive
                          ? context.l10n.status_running
                          : context.l10n.status_done,
                    ),
                    Text(
                      formatRelativeTime(now, session.lastActive),
                      style: tokens.typography.label.copyWith(
                        color: tokens.muted,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // The same overflow menu as a row on the main Chats list; Move is
          // one of its items rather than a one-off trailing icon.
          if (onMove != null) ...[
            const SizedBox(width: HermesSpacing.xs),
            M3EMenu(
              position: M3EMenuAnchorPosition.bottomEnd,
              anchorBuilder: (context, open) => IconButton(
                key: Key('session-actions-${session.id}'),
                icon: const Icon(HermesIcons.moreVert),
                tooltip: context.l10n.chat_actions,
                onPressed: open,
              ),
              onSelected: (action) {
                switch (action) {
                  case 'move':
                    onMove!();
                }
              },
              children: [
                M3EMenuEntry(
                  value: 'move',
                  label: context.l10n.move_to_project,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _RepoCard extends StatelessWidget {
  final ProjectRepo repo;

  /// Opens this repository in Files; null when the gateway reported no
  /// folder for it.
  final VoidCallback? onTap;

  const _RepoCard({required this.repo, this.onTap});

  @override
  Widget build(BuildContext context) {
    final tokens = HermesTokens.of(context);
    final lanes = repo.lanes;

    return HermesCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(HermesIcons.folder, size: 18, color: tokens.muted),
              const SizedBox(width: HermesSpacing.sm),
              Expanded(
                child: Text(
                  repo.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tokens.typography.body.copyWith(
                    color: tokens.onSurface,
                  ),
                ),
              ),
              Text(
                '${repo.sessionCount}',
                style: tokens.typography.label.copyWith(color: tokens.muted),
              ),
              if (onTap != null) ...[
                const SizedBox(width: HermesSpacing.xs),
                Icon(HermesIcons.chevronRight, size: 18, color: tokens.muted),
              ],
            ],
          ),
          if (lanes.isNotEmpty) ...[
            const SizedBox(height: HermesSpacing.sm),
            Wrap(
              spacing: HermesSpacing.sm,
              runSpacing: HermesSpacing.xs,
              children: [
                for (final lane in lanes)
                  Text(
                    lane.isMain
                        ? context.l10n.branch_main(lane.label)
                        : lane.label,
                    style: tokens.typography.label.copyWith(
                      color: lane.isMain ? tokens.accent : tokens.muted,
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
