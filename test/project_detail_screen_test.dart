/// The project detail screen: what a project card opens into.
///
/// `ProjectsRepository.projectSessions` and the `projects.project_sessions`
/// contract under it were both delivered, but nothing rendered them — a
/// project card had nowhere to go. This is that screen, and the rules pinned
/// here are the ones the roadmap's Phase 1 acceptance depends on:
///
/// - the four designed states (skeleton, empty, offline, retryable error) are
///   expressed the same way `HomePane` and `ActivityPane` express them, so the
///   three panes never disagree about the same failure;
/// - a *first* read that fails is retryable, while a *later* failure keeps the
///   chats already on screen behind an offline notice — losing the network
///   must never blank a screen the user is reading;
/// - a gateway that predates the drill-in explains itself instead of showing a
///   dead end, and never claims the project is empty;
/// - Overview reports what the server counted, never what the lanes happen to
///   hold, so a hydrated-empty tier cannot make a project read as zero chats;
/// - opening a chat reports the session the server sent, so the existing chat
///   route is reused rather than a second one invented.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/hermes_project.dart';
import 'package:hermes_android/core/models/project_sessions_tree.dart';
import 'package:hermes_android/core/models/session.dart';
import 'package:hermes_android/core/chat_icons/chat_mark.dart';
import 'package:hermes_android/core/expressive/buttons.dart';
import 'package:hermes_android/core/expressive/shapes.dart';
import 'package:hermes_android/core/screens/workspace_sessions_screen.dart';
import 'package:hermes_android/core/services/projects_repository.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/widgets/hermes_components.dart';
import 'package:hermes_android/core/widgets/hermes_shell.dart';
import 'package:hermes_android/core/widgets/project_detail_screen.dart';
import 'package:hermes_android/l10n/app_localizations.dart';

import 'support/animation_settle.dart';

/// Every test reads time from this pinned clock, so fixtures written as
/// "5 minutes ago" can never cross midnight and land in Yesterday.
final _now = DateTime(2026, 11, 29, 12);

double _ago(Duration age) => _now.subtract(age).millisecondsSinceEpoch / 1000;

Session _session({
  String id = 's1',
  String title = 'Ship the Files browser',
  double startedAt = 1750000000,
  bool isActive = true,
  double? lastActive,
  bool archived = false,
}) => Session(
  id: id,
  title: title,
  model: 'claude-opus-5',
  preview: 'Ran flutter analyze',
  startedAt: startedAt,
  source: 'cli',
  messageCount: 3,
  isActive: isActive,
  lastActive: lastActive ?? startedAt,
  archived: archived,
);

ProjectSessionsTree _tree({
  String id = 'p1',
  String label = 'Hermes Android',
  List<Session> sessions = const [],
  int? sessionCount,
}) => ProjectSessionsTree(
  id: id,
  label: label,
  path: '/home/carlos/dev/hermes-android',
  sessionCount: sessionCount ?? sessions.length,
  lastActive: 1750000900,
  repos: [
    ProjectRepo(
      id: '/home/carlos/dev/hermes-android',
      label: 'hermes-android',
      path: '/home/carlos/dev/hermes-android',
      sessionCount: sessions.length,
      lanes: [
        ProjectLane(
          id: 'main',
          label: 'main',
          isMain: true,
          sessions: sessions,
        ),
      ],
    ),
  ],
);

/// Pumps the screen with a scripted loader, so every state is deterministic.
Future<void> _pump(
  WidgetTester tester, {
  required Future<ProjectSessionsView> Function({required bool refresh}) load,
  String projectId = 'p1',
  String projectName = 'Hermes Android',
  FutureOr<void> Function(Session session)? onOpenSession,
  Future<void> Function()? onNewChat,
  List<HermesProject> projects = const [],
  ProjectSessionMover? onMoveSession,
  Future<void> Function(String name)? onRenameProject,
  Future<void> Function()? onArchiveProject,
  Future<void> Function()? onDeleteProject,
  bool pushed = false,
}) async {
  // The test window defaults to 800x600, which is past the 720dp rail
  // breakpoint. Unless a test chose its own size, use a phone so the
  // bottom-bar layout is the one under test.
  final view = tester.view;
  if (view.physicalSize / view.devicePixelRatio == const Size(800, 600)) {
    view.devicePixelRatio = 1;
    view.physicalSize = const Size(412, 892);
    addTearDown(view.reset);
  }
  final screen = ProjectDetailScreen(
    projectId: projectId,
    projectName: projectName,
    loadSessions: load,
    onOpenSession: onOpenSession,
    onNewChat: onNewChat,
    projects: projects,
    onMoveSession: onMoveSession,
    onRenameProject: onRenameProject,
    onArchiveProject: onArchiveProject,
    onDeleteProject: onDeleteProject,
    clock: () => _now,
  );
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: hermesTheme(Brightness.dark),
      // `pushed` mounts the detail as a route above a stand-in Projects
      // screen, the way the app opens it, so Back has somewhere to go.
      home: pushed
          ? Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: TextButton(
                    onPressed: () => Navigator.of(
                      context,
                    ).push(MaterialPageRoute<void>(builder: (_) => screen)),
                    child: const Text('Open project'),
                  ),
                ),
              ),
            )
          : screen,
    ),
  );
  if (pushed) {
    await tester.tap(find.text('Open project'));
    await settle(tester);
  }
}

Future<void> _go(WidgetTester tester, ProjectDestination destination) async {
  await tester.tap(find.byKey(destination.navKey));
  await settle(tester);
}

Future<void> _openSearch(WidgetTester tester) async {
  await tester.tap(find.byKey(kProjectSearchToggleKey));
  await settle(tester);
}

Future<void> _chooseFilter(WidgetTester tester, String label) async {
  await tester.tap(find.byKey(kProjectFilterButtonKey));
  await settle(tester);
  await tester.tap(
    find.descendant(of: find.byType(BottomSheet), matching: find.text(label)),
  );
  await settle(tester);
}

String _title(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(kProjectTitleKey)).data!;

/// Opens a chat row's overflow menu, the same pattern as the main Chats list.
Future<void> _openRowMenu(WidgetTester tester, String sessionId) async {
  await tester.tap(find.byKey(Key('session-actions-$sessionId')));
  await settle(tester);
}

ProjectSessionsView _threeChats() {
  final sessions = [
    _session(id: 's1', title: 'Ship the Files browser'),
    _session(id: 's2', title: 'Review the draft'),
    _session(id: 's3', title: 'Pushed the release tag'),
  ];
  return ProjectSessionsView(
    projectId: 'p1',
    tree: _tree(sessions: sessions),
    sessions: sessions,
    support: ProjectsSupport.native,
  );
}

/// A project whose gateway reports a repository with two work lanes, the
/// deepest hierarchy the Files breadcrumb can walk.
ProjectSessionsView _laneView() {
  final sessions = [_session()];
  return ProjectSessionsView(
    projectId: 'p1',
    tree: ProjectSessionsTree(
      id: 'p1',
      label: 'Hermes Android',
      path: '/home/carlos/dev',
      sessionCount: 1,
      repos: [
        ProjectRepo(
          id: 'repo-app',
          label: 'hermes-android',
          path: '/home/carlos/dev/hermes-android',
          sessionCount: 1,
          lanes: [
            ProjectLane(
              id: 'main',
              label: 'main',
              isMain: true,
              path: '/home/carlos/dev/hermes-android',
              sessions: sessions,
            ),
            const ProjectLane(
              id: 'nav',
              label: 'feat/project-nav',
              path: '/home/carlos/dev/worktrees/project-nav',
            ),
            // No path: not a folder, so Files must not list it.
            const ProjectLane(id: 'kanban', label: 'kanban', isKanban: true),
          ],
        ),
      ],
    ),
    sessions: sessions,
    support: ProjectsSupport.native,
  );
}

void main() {
  testWidgets('Project chat refreshes the detail after its route returns', (
    tester,
  ) async {
    final chatClosed = Completer<void>();
    var refreshes = 0;
    await _pump(
      tester,
      load: ({required refresh}) async {
        if (refresh) refreshes++;
        return ProjectSessionsView(
          projectId: 'p1',
          tree: _tree(sessions: refresh ? [_session()] : const []),
          sessions: refresh ? [_session()] : const [],
          support: ProjectsSupport.native,
        );
      },
      onNewChat: () => chatClosed.future,
    );
    await settle(tester);
    expect(find.text('No chats yet'), findsOneWidget);

    await tester.tap(find.byKey(kProjectNewChatButtonKey));
    await tester.pump();
    expect(refreshes, 0);

    chatClosed.complete();
    await settle(tester);
    expect(refreshes, 1);
    expect(find.text('Ship the Files browser'), findsOneWidget);
  });

  testWidgets('holds a skeleton until the first read lands', (tester) async {
    final gate = Completer<ProjectSessionsView>();
    await _pump(tester, load: ({required refresh}) => gate.future);
    await tester.pump();

    expect(find.byType(LoadingSkeleton), findsOneWidget);
    expect(find.byType(EmptyState), findsNothing);

    gate.complete(
      ProjectSessionsView(
        projectId: 'p1',
        tree: _tree(sessions: [_session()]),
        sessions: [_session()],
        support: ProjectsSupport.native,
      ),
    );
    await settle(tester);

    expect(find.byType(LoadingSkeleton), findsNothing);
    expect(find.text('Ship the Files browser'), findsOneWidget);
  });

  testWidgets('a project with no chats states so instead of looking broken', (
    tester,
  ) async {
    await _pump(
      tester,
      load: ({required refresh}) async => ProjectSessionsView(
        projectId: 'p1',
        tree: _tree(),
        support: ProjectsSupport.native,
      ),
    );
    await settle(tester);

    expect(find.byType(EmptyState), findsOneWidget);
    expect(find.textContaining('No chats'), findsOneWidget);
  });

  testWidgets('a failed first read is retryable', (tester) async {
    var attempts = 0;
    await _pump(
      tester,
      load: ({required refresh}) async {
        attempts++;
        if (attempts == 1) {
          return ProjectSessionsView(
            projectId: 'p1',
            support: ProjectsSupport.native,
            error: Exception('socket closed'),
          );
        }
        return ProjectSessionsView(
          projectId: 'p1',
          tree: _tree(sessions: [_session()]),
          sessions: [_session()],
          support: ProjectsSupport.native,
        );
      },
    );
    await settle(tester);

    expect(find.byType(ErrorState), findsOneWidget);

    await tester.tap(find.text('Retry'));
    await settle(tester);

    expect(find.text('Ship the Files workspace'), findsNothing);
    expect(find.text('Ship the Files browser'), findsOneWidget);
    expect(attempts, 2);
  });

  testWidgets('a later failure keeps the chats behind an offline notice', (
    tester,
  ) async {
    var attempts = 0;
    await _pump(
      tester,
      load: ({required refresh}) async {
        attempts++;
        if (attempts == 1) {
          return ProjectSessionsView(
            projectId: 'p1',
            tree: _tree(sessions: [_session()]),
            sessions: [_session()],
            support: ProjectsSupport.native,
          );
        }
        return ProjectSessionsView(
          projectId: 'p1',
          tree: _tree(sessions: [_session()]),
          sessions: [_session()],
          support: ProjectsSupport.native,
          isStale: true,
          error: Exception('offline'),
        );
      },
    );
    await settle(tester);

    await tester.drag(find.byType(CustomScrollView), const Offset(0, 320));
    await settle(tester);

    // The chat the user was reading survives the failed refresh.
    expect(find.text('Ship the Files browser'), findsOneWidget);
    expect(find.byType(ErrorState), findsNothing);
    expect(find.textContaining('Offline'), findsOneWidget);
  });

  testWidgets('an older gateway explains itself and claims nothing', (
    tester,
  ) async {
    await _pump(
      tester,
      load: ({required refresh}) async => const ProjectSessionsView(
        projectId: 'p1',
        support: ProjectsSupport.unsupported,
      ),
    );
    await settle(tester);

    // Never the empty state: "no chats" would be a claim this gateway cannot
    // support, and a red error would blame the user for an old server.
    expect(find.byType(EmptyState), findsNothing);
    expect(find.byType(ErrorState), findsOneWidget);
    expect(find.textContaining('does not support'), findsOneWidget);
  });

  testWidgets('Overview reports the counts the server sent', (tester) async {
    await _pump(
      tester,
      load: ({required refresh}) async => ProjectSessionsView(
        projectId: 'p1',
        // The server counts 12 chats but hydrated only the two lanes rows.
        tree: _tree(sessions: [_session()], sessionCount: 12),
        sessions: [_session()],
        support: ProjectsSupport.native,
      ),
    );
    await settle(tester);

    await _go(tester, ProjectDestination.overview);

    // Deriving the count from the rows on screen would report 1.
    expect(find.text('12'), findsOneWidget);
    expect(find.textContaining('hermes-android'), findsWidgets);
  });

  testWidgets('Files tab lists the server folder paths', (tester) async {
    await _pump(
      tester,
      load: ({required refresh}) async => ProjectSessionsView(
        projectId: 'p1',
        tree: _tree(sessions: [_session()]),
        sessions: [_session()],
        support: ProjectsSupport.native,
      ),
    );
    await settle(tester);

    await _go(tester, ProjectDestination.files);

    expect(find.text('/home/carlos/dev/hermes-android'), findsWidgets);
    expect(find.textContaining('hermes-android'), findsWidgets);
  });

  testWidgets('Assets tab explains the missing server index', (tester) async {
    await _pump(
      tester,
      load: ({required refresh}) async => ProjectSessionsView(
        projectId: 'p1',
        tree: _tree(sessions: [_session()]),
        sessions: [_session()],
        support: ProjectsSupport.native,
      ),
    );
    await settle(tester);

    await _go(tester, ProjectDestination.assets);

    expect(
      find.textContaining('server-authoritative Assets index'),
      findsOneWidget,
    );
  });

  testWidgets('Activity tab shows the project chat activity', (tester) async {
    await _pump(
      tester,
      load: ({required refresh}) async => ProjectSessionsView(
        projectId: 'p1',
        tree: _tree(
          sessions: [
            _session(id: 's-run', title: 'Running build'),
            _session(
              id: 's-done',
              title: 'Finished task',
              startedAt: 1749990000,
              isActive: false,
            ),
          ],
        ),
        sessions: [
          _session(id: 's-run', title: 'Running build'),
          _session(
            id: 's-done',
            title: 'Finished task',
            startedAt: 1749990000,
            isActive: false,
          ),
        ],
        support: ProjectsSupport.native,
      ),
    );
    await settle(tester);

    await _go(tester, ProjectDestination.activity);

    expect(find.text('Running'), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);
  });

  testWidgets('opening a chat reports the session the server sent', (
    tester,
  ) async {
    Session? opened;
    await _pump(
      tester,
      load: ({required refresh}) async => ProjectSessionsView(
        projectId: 'p1',
        tree: _tree(sessions: [_session(id: 's-42')]),
        sessions: [_session(id: 's-42')],
        support: ProjectsSupport.native,
      ),
      onOpenSession: (session) => opened = session,
    );
    await settle(tester);

    await tester.tap(find.text('Ship the Files browser'));
    await settle(tester);

    expect(opened, isNotNull);
    expect(opened!.id, 's-42');
  });

  testWidgets('re-reads the chats when an opened chat closes (hmy-s90m)', (
    tester,
  ) async {
    // The chat was moved out of this Project while it was open.
    final refreshes = <bool>[];
    final chatClosed = Completer<void>();
    await _pump(
      tester,
      load: ({required refresh}) async {
        refreshes.add(refresh);
        final sessions = refreshes.length == 1
            ? [_session(id: 's-42')]
            : <Session>[];
        return ProjectSessionsView(
          projectId: 'p1',
          tree: _tree(sessions: sessions),
          sessions: sessions,
          support: ProjectsSupport.native,
        );
      },
      onOpenSession: (_) => chatClosed.future,
    );
    await settle(tester);
    expect(find.text('Ship the Files browser'), findsOneWidget);

    await tester.tap(find.text('Ship the Files browser'));
    await settle(tester);
    expect(refreshes, [false]);

    chatClosed.complete();
    await settle(tester);
    expect(refreshes, [false, true]);
    expect(find.text('Ship the Files browser'), findsNothing);
  });

  testWidgets('moves a chat to another Project and refreshes the list', (
    tester,
  ) async {
    final moves = <String?>[];
    final refreshes = <bool>[];
    await _pump(
      tester,
      load: ({required refresh}) async {
        refreshes.add(refresh);
        return ProjectSessionsView(
          projectId: 'p1',
          tree: _tree(sessions: [_session(id: 's-42')]),
          sessions: [_session(id: 's-42')],
          support: ProjectsSupport.native,
        );
      },
      projects: const [
        HermesProject(id: 'p1', slug: 'android', name: 'Hermes Android'),
        HermesProject(id: 'p2', slug: 'scripthive', name: 'ScriptHive'),
      ],
      onMoveSession: (session, projectId) async {
        expect(session.id, 's-42');
        moves.add(projectId);
        return null;
      },
    );
    await settle(tester);

    await _openRowMenu(tester, 's-42');
    await tester.tap(find.byKey(const Key('move-session-s-42')));
    await settle(tester);
    expect(find.text('Move conversation'), findsOneWidget);
    expect(find.text('Unassigned'), findsOneWidget);
    expect(find.text('ScriptHive'), findsOneWidget);
    // The current Project remains only in the app bar, never as a destination.
    expect(find.text('Hermes Android'), findsOneWidget);

    await tester.tap(find.text('ScriptHive'));
    await settle(tester);

    expect(moves, ['p2']);
    expect(refreshes, [false, true]);
    expect(find.text('Moved to ScriptHive'), findsOneWidget);
  });

  testWidgets('move sheet scrolls to the final destination on a short screen', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 640);
    addTearDown(tester.view.reset);
    final moves = <String?>[];
    final session = _session(id: 's-42');
    await _pump(
      tester,
      load: ({required refresh}) async => ProjectSessionsView(
        projectId: 'p1',
        tree: _tree(sessions: [session]),
        sessions: [session],
        support: ProjectsSupport.native,
      ),
      projects: List.generate(
        12,
        (i) => HermesProject(
          id: 'destination-$i',
          slug: 'destination-$i',
          name: 'Destination $i',
        ),
      ),
      onMoveSession: (_, projectId) async {
        moves.add(projectId);
        return null;
      },
    );
    await settle(tester);
    await _openRowMenu(tester, 's-42');
    await tester.tap(find.byKey(const Key('move-session-s-42')));
    await settle(tester);

    expect(tester.takeException(), isNull);
    final last = find.text('Destination 11').hitTestable();
    expect(last, findsNothing);
    final first = find.text('Destination 0').hitTestable();
    expect(first, findsOneWidget);
    final list = find.descendant(
      of: find.byKey(const Key('move-conversation-destinations')),
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(
      find.text('Destination 11'),
      140,
      scrollable: list,
    );
    expect(last, findsOneWidget);
    expect(find.text('Move conversation').hitTestable(), findsOneWidget);
    await tester.tap(last);
    await settle(tester);
    expect(moves, ['destination-11']);
  });

  testWidgets('project destinations clear gesture and three-button insets', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 640);
    addTearDown(tester.view.reset);
    for (final (padding, gesture, reserved) in [
      (0.0, 24.0, 24.0),
      (48.0, 24.0, 48.0),
    ]) {
      tester.view.padding = FakeViewPadding(bottom: padding);
      tester.view.viewPadding = tester.view.padding;
      tester.view.systemGestureInsets = FakeViewPadding(bottom: gesture);
      await _pump(
        tester,
        load: ({required refresh}) async => ProjectSessionsView(
          projectId: 'p1',
          tree: _tree(),
          support: ProjectsSupport.native,
        ),
      );
      await settle(tester);
      final navigation = find.byKey(kProjectNavigationBarKey);
      final bar = tester.getRect(navigation);
      final background = find.descendant(
        of: navigation,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Material &&
              widget.color ==
                  hermesTheme(Brightness.dark).colorScheme.surfaceContainer,
        ),
      );
      expect(tester.getRect(background), bar);
      expect(tester.widget<Material>(background).color!.a, 1);
      expect(bar.bottom, 640);
      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(tester.getRect(find.byWidget(scaffold.body!)).bottom, bar.top);
      for (final destination in ProjectDestination.values) {
        final target = tester.getRect(find.byKey(destination.navKey));
        expect(target.bottom, closeTo(bar.bottom - reserved, 0.01));
      }
    }
  });

  testWidgets('whole-screen project state still backs the gesture area', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 640);
    tester.view.systemGestureInsets = const FakeViewPadding(bottom: 24);
    addTearDown(tester.view.reset);
    await _pump(
      tester,
      load: ({required refresh}) async => ProjectSessionsView(
        projectId: 'p1',
        support: ProjectsSupport.unsupported,
      ),
    );
    await settle(tester);

    expect(find.byKey(kProjectNavigationBarKey), findsNothing);
    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    final backdrop = scaffold.bottomNavigationBar! as ColoredBox;
    expect(backdrop.color.a, 1);
    expect(
      tester.getRect(find.byWidget(backdrop)),
      const Rect.fromLTWH(0, 616, 360, 24),
    );
    expect(tester.getRect(find.byWidget(scaffold.body!)).bottom, 616);
  });

  testWidgets('project actions rename and archive through explicit flows', (
    tester,
  ) async {
    final renamed = <String>[];
    var archives = 0;
    await _pump(
      tester,
      load: ({required refresh}) async => ProjectSessionsView(
        projectId: 'p1',
        tree: _tree(),
        support: ProjectsSupport.native,
      ),
      onRenameProject: (name) async => renamed.add(name),
      onArchiveProject: () async => archives++,
    );
    await settle(tester);

    await tester.tap(find.byTooltip('Project actions'));
    await settle(tester);
    await tester.tap(find.text('Rename project'));
    await settle(tester);
    await tester.enterText(
      find.byKey(const Key('rename-project-name')),
      'Mobile',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Rename'));
    await settle(tester);
    expect(renamed, ['Mobile']);
    expect(find.text('Mobile'), findsOneWidget);

    await tester.tap(find.byTooltip('Project actions'));
    await settle(tester);
    await tester.tap(find.text('Archive project'));
    await settle(tester);
    expect(find.text('Archive Mobile?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Archive'));
    await settle(tester);
    expect(archives, 1);
  });

  testWidgets('delete requires confirmation and preserves chats', (
    tester,
  ) async {
    var deletions = 0;
    await _pump(
      tester,
      load: ({required refresh}) async => ProjectSessionsView(
        projectId: 'p1',
        tree: _tree(sessions: [_session()]),
        sessions: [_session()],
        support: ProjectsSupport.native,
      ),
      onDeleteProject: () async => deletions++,
    );
    await settle(tester);

    await tester.tap(find.byTooltip('Project actions'));
    await settle(tester);
    await tester.tap(find.text('Delete project'));
    await settle(tester);

    expect(find.text('Delete Hermes Android?'), findsOneWidget);
    expect(find.textContaining('Chats will not be deleted'), findsOneWidget);
    expect(find.textContaining('Unassigned'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await settle(tester);
    expect(deletions, 0);

    await tester.tap(find.byTooltip('Project actions'));
    await settle(tester);
    await tester.tap(find.text('Delete project'));
    await settle(tester);
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await settle(tester);

    expect(deletions, 1);
  });

  testWidgets('a failed delete keeps the project open with a retry action', (
    tester,
  ) async {
    await _pump(
      tester,
      load: ({required refresh}) async => ProjectSessionsView(
        projectId: 'p1',
        tree: _tree(),
        support: ProjectsSupport.native,
      ),
      onDeleteProject: () async => throw Exception('offline'),
    );
    await settle(tester);

    await tester.tap(find.byTooltip('Project actions'));
    await settle(tester);
    await tester.tap(find.text('Delete project'));
    await settle(tester);
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await settle(tester);

    expect(find.byType(ProjectDetailScreen), findsOneWidget);
    expect(find.text('Couldn’t delete project'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('pull to refresh forces a live read', (tester) async {
    final refreshes = <bool>[];
    await _pump(
      tester,
      load: ({required refresh}) async {
        refreshes.add(refresh);
        return ProjectSessionsView(
          projectId: 'p1',
          tree: _tree(sessions: [_session()]),
          sessions: [_session()],
          support: ProjectsSupport.native,
        );
      },
    );
    await settle(tester);

    expect(refreshes, [false]);

    await tester.fling(
      find.byType(CustomScrollView),
      const Offset(0, 400),
      800,
    );
    await settle(tester);

    // The first open may use the cache; an explicit pull must not.
    expect(refreshes, [false, true]);
  });

  group('per-Project search', () {
    Finder searchField() => find.descendant(
      of: find.byKey(kProjectSearchFieldKey),
      matching: find.byType(TextField),
    );

    Future<void> pumpThree(
      WidgetTester tester, {
      ValueChanged<Session>? onOpenSession,
    }) async {
      await _pump(
        tester,
        load: ({required refresh}) async => _threeChats(),
        onOpenSession: onOpenSession,
      );
      await settle(tester);
      await _openSearch(tester);
    }

    testWidgets(
      'chats render in the M3E workspace style: marks, status chips, date groups',
      (tester) async {
        await _pump(
          tester,
          load: ({required refresh}) async => ProjectSessionsView(
            projectId: 'p1',
            tree: _tree(),
            sessions: [
              _session(
                id: 's1',
                title: 'Ship the Files browser',
                isActive: true,
                lastActive: _ago(const Duration(minutes: 5)),
              ),
              _session(
                id: 's2',
                title: 'Review the draft',
                isActive: false,
                lastActive: _ago(const Duration(days: 30)),
              ),
            ],
            support: ProjectsSupport.native,
          ),
        );
        await settle(tester);

        // One expressive mark per row; the active row's mark morphs (busy).
        expect(find.byType(ChatMark), findsNWidgets(2));
        ChatMark markFor(String title) => tester.widget<ChatMark>(
          find.descendant(
            of: find.ancestor(
              of: find.text(title),
              matching: find.byType(HermesCard),
            ),
            matching: find.byType(ChatMark),
          ),
        );
        expect(markFor('Ship the Files browser').busy, isTrue);
        expect(markFor('Review the draft').busy, isFalse);

        // Tonal status chips plus relative time, as on the main Chats list.
        expect(find.text('Running'), findsOneWidget);
        expect(find.text('Done'), findsOneWidget);

        // Date group headers, not a flat list.
        expect(find.text('Today'), findsOneWidget);
        expect(find.text('Earlier'), findsOneWidget);

        // The app-bar project mark gives way to the name on a phone; see
        // the adaptive layout tests for where it shows.
        expect(_title(tester), 'Hermes Android');

        // The connected filter segment, now behind the on-demand filter.
        expect(
          find.byType(ConnectedButtonGroup<WorkspaceChatsFilter>),
          findsNothing,
        );
        await tester.tap(find.byKey(kProjectFilterButtonKey));
        await settle(tester);
        expect(
          find.byType(ConnectedButtonGroup<WorkspaceChatsFilter>),
          findsOneWidget,
        );
        expect(find.text('All'), findsOneWidget);
        expect(find.text('Recent'), findsOneWidget);
        expect(find.text('Archived'), findsOneWidget);
        // Unassigned cannot occur inside a project, so it is not offered.
        expect(find.text('Unassigned'), findsNothing);
      },
    );

    testWidgets('the Recent filter narrows the list to the recent window', (
      tester,
    ) async {
      await _pump(
        tester,
        load: ({required refresh}) async => ProjectSessionsView(
          projectId: 'p1',
          tree: _tree(),
          sessions: [
            _session(
              id: 's1',
              title: 'Ship the Files browser',
              lastActive: _ago(const Duration(minutes: 5)),
            ),
            _session(
              id: 's2',
              title: 'Review the draft',
              lastActive: _ago(const Duration(days: 30)),
            ),
          ],
          support: ProjectsSupport.native,
        ),
      );
      await settle(tester);

      await _chooseFilter(tester, 'Recent');

      expect(find.text('Ship the Files browser'), findsOneWidget);
      expect(find.text('Review the draft'), findsNothing);
    });

    testWidgets('typing narrows the chats to the matches', (tester) async {
      await pumpThree(tester);

      expect(find.byKey(kProjectSearchFieldKey), findsOneWidget);
      expect(find.text('Ship the Files browser'), findsOneWidget);
      expect(find.text('Review the draft'), findsOneWidget);
      expect(find.text('Pushed the release tag'), findsOneWidget);

      await tester.enterText(searchField(), 'ship');
      await settle(tester);

      expect(find.text('Ship the Files browser'), findsOneWidget);
      expect(find.text('Review the draft'), findsNothing);
      expect(find.text('Pushed the release tag'), findsNothing);
      expect(find.byType(EmptyState), findsNothing);
    });

    testWidgets('clearing the search restores every chat', (tester) async {
      await pumpThree(tester);

      await tester.enterText(searchField(), 'draft');
      await settle(tester);
      expect(find.text('Review the draft'), findsOneWidget);
      expect(find.text('Ship the Files browser'), findsNothing);

      await tester.tap(find.byTooltip('Clear search'));
      await settle(tester);

      expect(find.text('Ship the Files browser'), findsOneWidget);
      expect(find.text('Review the draft'), findsOneWidget);
      expect(find.text('Pushed the release tag'), findsOneWidget);
    });

    testWidgets('an empty project shows no search field and keeps its state', (
      tester,
    ) async {
      await _pump(
        tester,
        load: ({required refresh}) async => ProjectSessionsView(
          projectId: 'p1',
          tree: _tree(),
          support: ProjectsSupport.native,
        ),
      );
      await settle(tester);

      expect(find.byKey(kProjectSearchFieldKey), findsNothing);
      expect(find.byKey(kProjectSearchToggleKey), findsNothing);
      expect(find.byKey(kProjectFilterButtonKey), findsNothing);
      expect(find.byType(EmptyState), findsOneWidget);
      expect(find.textContaining('No chats'), findsOneWidget);
    });

    testWidgets('a query with no match shows a distinct no-match state', (
      tester,
    ) async {
      await pumpThree(tester);

      await tester.enterText(searchField(), 'zzz-no-such-chat');
      await settle(tester);

      expect(find.byType(EmptyState), findsOneWidget);
      expect(find.text('No matches'), findsOneWidget);
      // Never the "empty project" claim: the chat may exist elsewhere.
      expect(find.textContaining('No chats yet'), findsNothing);
    });

    testWidgets('a filtered row still opens its chat', (tester) async {
      Session? opened;
      await pumpThree(tester, onOpenSession: (session) => opened = session);

      await tester.enterText(searchField(), 'release');
      await settle(tester);

      await tester.tap(find.text('Pushed the release tag'));
      await settle(tester);

      expect(opened, isNotNull);
      expect(opened!.id, 's3');
    });
  });

  group('bottom destinations', () {
    testWidgets('no top tabs: five labelled bottom destinations, Chats first', (
      tester,
    ) async {
      await _pump(tester, load: ({required refresh}) async => _threeChats());
      await settle(tester);

      // The legacy TabBar is gone; the bottom bar is the only navigation.
      expect(find.byType(TabBar), findsNothing);
      expect(find.byType(TabBarView), findsNothing);
      expect(find.byType(NavigationBar), findsOneWidget);

      final bar = tester.widget<NavigationBar>(
        find.byKey(kProjectNavigationBarKey),
      );
      expect(bar.selectedIndex, ProjectDestination.chats.index);
      expect(
        bar.destinations
            .cast<NavigationDestination>()
            .map((destination) => destination.label)
            .toList(),
        ['Chats', 'Overview', 'Files', 'Assets', 'Activity'],
      );
      // Labels always show, so the icons are never the only cue.
      expect(
        Theme.of(
          tester.element(find.byType(NavigationBar)),
        ).navigationBarTheme.labelBehavior,
        NavigationDestinationLabelBehavior.alwaysShow,
      );
      for (final destination in ProjectDestination.values) {
        expect(find.byKey(destination.navKey), findsOneWidget);
      }
      // The bar sits at the bottom of the screen, below the content.
      expect(
        tester.getBottomLeft(find.byType(NavigationBar)).dy,
        tester.getSize(find.byType(MaterialApp)).height,
      );
    });

    testWidgets('one app-bar title, no second large title in the body', (
      tester,
    ) async {
      await _pump(
        tester,
        load: ({required refresh}) async => _threeChats(),
        onNewChat: () async {},
      );
      await settle(tester);

      final appBar = find.byType(AppBar);
      final theme = Theme.of(tester.element(appBar));
      // The project name is the page title, emphasized, in the app bar.
      expect(
        find.descendant(of: appBar, matching: find.byKey(kProjectTitleKey)),
        findsOneWidget,
      );
      expect(_title(tester), 'Hermes Android');
      expect(
        tester.widget<Text>(find.byKey(kProjectTitleKey)).style?.fontSize,
        theme.textTheme.headlineSmall!.fontSize,
      );
      for (final destination in ProjectDestination.values) {
        if (destination != ProjectDestination.chats) {
          await _go(tester, destination);
        }
        expect(
          tester
              .widget<NavigationBar>(find.byKey(kProjectNavigationBarKey))
              .selectedIndex,
          destination.index,
        );
        expect(_title(tester), 'Hermes Android');
        // No large section title (a destination name) in the body.
        final labels = {
          for (final d in ProjectDestination.values) d.label(_l10n),
        };
        final large = find.byWidgetPredicate(
          (widget) =>
              widget is Text &&
              labels.contains(widget.data) &&
              (widget.style?.fontSize ?? 0) >=
                  theme.textTheme.headlineMedium!.fontSize!,
        );
        expect(large.hitTestable(), findsNothing, reason: destination.name);
        // Chats' search and filter live in the app bar, and only on Chats.
        final chats = destination == ProjectDestination.chats;
        expect(
          find.descendant(
            of: appBar,
            matching: find.byKey(kProjectSearchToggleKey),
          ),
          chats ? findsOneWidget : findsNothing,
        );
        expect(
          find.descendant(
            of: appBar,
            matching: find.byKey(kProjectFilterButtonKey),
          ),
          chats ? findsOneWidget : findsNothing,
        );
        // New chat belongs to Chats only.
        expect(
          find.byKey(kProjectNewChatButtonKey),
          chats ? findsOneWidget : findsNothing,
        );
      }

      await _go(tester, ProjectDestination.chats);
      expect(find.byKey(kProjectNewChatButtonKey), findsOneWidget);
      // The New chat button floats above the bar, never over it.
      expect(
        tester.getRect(find.byKey(kProjectNewChatButtonKey)).bottom,
        lessThanOrEqualTo(tester.getRect(find.byType(NavigationBar)).top),
      );
    });

    testWidgets('each destination keeps its own state across switches', (
      tester,
    ) async {
      await _pump(tester, load: ({required refresh}) async => _laneView());
      await settle(tester);

      // Chats: a query.
      await _openSearch(tester);
      await tester.enterText(
        find.descendant(
          of: find.byKey(kProjectSearchFieldKey),
          matching: find.byType(TextField),
        ),
        'zzz',
      );
      await settle(tester);
      expect(find.text('No matches'), findsOneWidget);

      // Files: a folder two levels down.
      await _go(tester, ProjectDestination.files);
      await tester.tap(find.byKey(const Key('project-folder-repo-app')));
      await settle(tester);
      await tester.tap(find.byKey(const Key('project-folder-nav')));
      await settle(tester);
      expect(
        tester.widget<Text>(find.byKey(kProjectFolderPathKey)).data,
        '/home/carlos/dev/worktrees/project-nav',
      );

      await _go(tester, ProjectDestination.chats);
      expect(find.byKey(kProjectSearchFieldKey), findsOneWidget);
      expect(find.text('No matches'), findsOneWidget);

      await _go(tester, ProjectDestination.files);
      expect(
        tester.widget<Text>(find.byKey(kProjectFolderPathKey)).data,
        '/home/carlos/dev/worktrees/project-nav',
      );
    });

    testWidgets('Files walks only the hierarchy the gateway reported', (
      tester,
    ) async {
      await _pump(tester, load: ({required refresh}) async => _laneView());
      await settle(tester);
      await _go(tester, ProjectDestination.files);

      // Project folder: its path, and the repository below it.
      expect(
        tester.widget<Text>(find.byKey(kProjectFolderPathKey)).data,
        '/home/carlos/dev',
      );
      expect(find.text('Hermes Android'), findsWidgets);
      expect(find.byKey(const Key('project-folder-repo-app')), findsOneWidget);

      await tester.tap(find.byKey(const Key('project-folder-repo-app')));
      await settle(tester);

      // Repository: a breadcrumb back to the project and its work lanes.
      expect(find.byKey(const Key('project-crumb-0')), findsOneWidget);
      expect(find.byKey(const Key('project-folder-main')), findsOneWidget);
      expect(find.byKey(const Key('project-folder-nav')), findsOneWidget);
      // A lane without a path is not a folder.
      expect(find.byKey(const Key('project-folder-kanban')), findsNothing);

      await tester.tap(find.byKey(const Key('project-crumb-0')));
      await settle(tester);
      expect(
        tester.widget<Text>(find.byKey(kProjectFolderPathKey)).data,
        '/home/carlos/dev',
      );
    });

    testWidgets('a Files folder with no reported subfolders says what Files '
        'lists', (tester) async {
      var reads = 0;
      await _pump(
        tester,
        load: ({required refresh}) async {
          reads++;
          return _laneView();
        },
      );
      await settle(tester);
      await _go(tester, ProjectDestination.files);

      // Folders with reported children carry no leaf explanation.
      expect(find.text('No reported subfolders'), findsNothing);

      await tester.tap(find.byKey(const Key('project-folder-repo-app')));
      await settle(tester);
      await tester.tap(find.byKey(const Key('project-folder-nav')));
      await settle(tester);

      // The leaf: its path, its breadcrumb, and an honest explanation that
      // these are gateway-reported paths, not a filesystem listing.
      expect(
        tester.widget<Text>(find.byKey(kProjectFolderPathKey)).data,
        '/home/carlos/dev/worktrees/project-nav',
      );
      expect(find.text('No reported subfolders'), findsOneWidget);
      expect(
        find.text(
          'Files shows the folder paths the gateway reports, not the '
          'contents of the host filesystem.',
        ),
        findsOneWidget,
      );
      expect(find.text('No folders yet'), findsNothing);
      expect(find.byKey(const Key('project-crumb-1')), findsOneWidget);

      // Refreshing keeps the leaf and its explanation.
      await tester.fling(find.byType(ListView), const Offset(0, 400), 800);
      await settle(tester);
      expect(reads, 2);
      expect(
        tester.widget<Text>(find.byKey(kProjectFolderPathKey)).data,
        '/home/carlos/dev/worktrees/project-nav',
      );
      expect(find.text('No reported subfolders'), findsOneWidget);

      // The breadcrumb still goes back to the real folder above.
      await tester.tap(find.byKey(const Key('project-crumb-1')));
      await settle(tester);
      expect(find.byKey(const Key('project-folder-nav')), findsOneWidget);
      expect(find.text('No reported subfolders'), findsNothing);
    });

    testWidgets('a repository on Overview opens in Files', (tester) async {
      await _pump(tester, load: ({required refresh}) async => _laneView());
      await settle(tester);
      await _go(tester, ProjectDestination.overview);

      await tester.tap(find.text('hermes-android'));
      await settle(tester);

      expect(
        tester
            .widget<NavigationBar>(find.byKey(kProjectNavigationBarKey))
            .selectedIndex,
        ProjectDestination.files.index,
      );
      expect(
        tester.widget<Text>(find.byKey(kProjectFolderPathKey)).data,
        '/home/carlos/dev/hermes-android',
      );
    });

    testWidgets('Activity is a newest-first timeline that opens chats', (
      tester,
    ) async {
      Session? opened;
      final sessions = [
        _session(
          id: 'old',
          title: 'Older chat',
          isActive: false,
          lastActive: _ago(const Duration(days: 3)),
        ),
        _session(
          id: 'new',
          title: 'Newer chat',
          lastActive: _ago(const Duration(minutes: 2)),
        ),
      ];
      await _pump(
        tester,
        load: ({required refresh}) async => ProjectSessionsView(
          projectId: 'p1',
          tree: _tree(sessions: sessions),
          sessions: sessions,
          support: ProjectsSupport.native,
        ),
        onOpenSession: (session) => opened = session,
      );
      await settle(tester);
      await _go(tester, ProjectDestination.activity);

      expect(
        tester.getTopLeft(find.text('Newer chat')).dy,
        lessThan(tester.getTopLeft(find.text('Older chat')).dy),
      );
      expect(find.text('2m'), findsOneWidget);
      expect(find.text('3d'), findsOneWidget);

      await tester.tap(find.text('Older chat'));
      await settle(tester);
      expect(opened?.id, 'old');
    });

    testWidgets('destinations keep their honest empty and offline states', (
      tester,
    ) async {
      var attempts = 0;
      await _pump(
        tester,
        load: ({required refresh}) async {
          attempts++;
          // No folders and no chats reported; the second read is offline.
          return ProjectSessionsView(
            projectId: 'p1',
            tree: const ProjectSessionsTree(id: 'p1', label: 'Hermes Android'),
            support: ProjectsSupport.native,
            isStale: attempts > 1,
            error: attempts > 1 ? Exception('offline') : null,
          );
        },
      );
      await settle(tester);

      await _go(tester, ProjectDestination.files);
      expect(find.text('No folders yet'), findsOneWidget);
      expect(find.byKey(kProjectFolderPathKey), findsNothing);

      await _go(tester, ProjectDestination.activity);
      expect(find.text('No activity yet'), findsOneWidget);

      // Pull to refresh works on every destination, and a failed re-read
      // keeps the destination behind the offline notice.
      await tester.fling(find.byType(ListView), const Offset(0, 400), 800);
      await settle(tester);
      expect(attempts, 2);
      expect(find.textContaining('Offline'), findsOneWidget);
      expect(find.text('No activity yet'), findsOneWidget);
      expect(find.byType(NavigationBar), findsOneWidget);
    });

    testWidgets('whole-screen states replace the bar instead of sitting '
        'under it', (tester) async {
      await _pump(
        tester,
        load: ({required refresh}) async => const ProjectSessionsView(
          projectId: 'p1',
          support: ProjectsSupport.unsupported,
        ),
      );
      await settle(tester);

      expect(find.byType(ErrorState), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
    });

    testWidgets('Back, project actions and destinations are accessible', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await _pump(
        tester,
        load: ({required refresh}) async => _threeChats(),
        onRenameProject: (_) async {},
        pushed: true,
      );
      await settle(tester);

      expect(find.byTooltip('Back'), findsOneWidget);
      expect(find.byTooltip('Project actions'), findsOneWidget);
      expect(
        tester.getSemantics(find.byKey(ProjectDestination.chats.navKey)),
        isSemantics(label: 'Chats\nTab 1 of 5', isSelected: true),
      );
      expect(
        tester.getSemantics(find.byKey(ProjectDestination.files.navKey)),
        isSemantics(label: 'Files\nTab 3 of 5', isSelected: false),
      );
      // The project title is announced as a heading.
      expect(
        tester.getSemantics(find.byKey(kProjectTitleKey)),
        isSemantics(label: 'Hermes Android', isHeader: true),
      );

      // Back leaves the project for the screen that opened it.
      await tester.tap(find.byTooltip('Back'));
      await settle(tester);
      expect(find.byType(ProjectDetailScreen), findsNothing);
      expect(find.text('Open project'), findsOneWidget);
      semantics.dispose();
    });
  });

  group('on-demand search and filter', () {
    Finder searchField() => find.descendant(
      of: find.byKey(kProjectSearchFieldKey),
      matching: find.byType(TextField),
    );

    EditableTextState editable(WidgetTester tester) =>
        tester.state<EditableTextState>(
          find.descendant(
            of: find.byKey(kProjectSearchFieldKey),
            matching: find.byType(EditableText),
          ),
        );

    testWidgets('search opens focused on request and closes cleared', (
      tester,
    ) async {
      await _pump(tester, load: ({required refresh}) async => _threeChats());
      await settle(tester);

      expect(find.byKey(kProjectSearchFieldKey), findsNothing);
      expect(find.byTooltip('Search chats'), findsOneWidget);

      await _openSearch(tester);
      expect(find.byKey(kProjectSearchFieldKey), findsOneWidget);
      expect(editable(tester).widget.focusNode.hasFocus, isTrue);
      expect(find.byTooltip('Close search'), findsOneWidget);

      await tester.enterText(searchField(), 'draft');
      await settle(tester);
      expect(find.text('Ship the Files browser'), findsNothing);

      await tester.tap(find.byTooltip('Close search'));
      await settle(tester);
      expect(find.byKey(kProjectSearchFieldKey), findsNothing);
      // A hidden query never keeps narrowing the list.
      expect(find.text('Ship the Files browser'), findsOneWidget);
      expect(find.text('Review the draft'), findsOneWidget);

      // Reopening starts empty.
      await _openSearch(tester);
      expect(editable(tester).textEditingValue.text, isEmpty);
    });

    testWidgets('system Back closes the search before leaving the project', (
      tester,
    ) async {
      await _pump(
        tester,
        load: ({required refresh}) async => _threeChats(),
        pushed: true,
      );
      await _openSearch(tester);
      await tester.enterText(searchField(), 'draft');
      await settle(tester);

      await tester.binding.handlePopRoute();
      await tester.pump();
      await settle(tester);
      expect(find.byType(ProjectDetailScreen), findsOneWidget);
      expect(find.byKey(kProjectSearchFieldKey), findsNothing);
      expect(find.text('Ship the Files browser'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pump();
      await settle(tester);
      expect(find.byType(ProjectDetailScreen), findsNothing);
    });

    Future<void> systemBack(WidgetTester tester) async {
      await tester.binding.handlePopRoute();
      await tester.pump();
      await settle(tester);
    }

    testWidgets('system Back never waits on a search hidden behind another '
        'destination', (tester) async {
      await _pump(
        tester,
        load: ({required refresh}) async => _threeChats(),
        pushed: true,
      );
      await _openSearch(tester);
      await tester.enterText(searchField(), 'draft');
      await settle(tester);

      await _go(tester, ProjectDestination.files);
      expect(find.byKey(kProjectSearchFieldKey), findsNothing);

      // The first real Back leaves: nothing visible is there to dismiss.
      await systemBack(tester);
      expect(find.byType(ProjectDetailScreen), findsNothing);
      expect(find.text('Open project'), findsOneWidget);
    });

    testWidgets('a search kept across destinations still closes first on '
        'Chats', (tester) async {
      await _pump(
        tester,
        load: ({required refresh}) async => _threeChats(),
        pushed: true,
      );
      await _openSearch(tester);
      await tester.enterText(searchField(), 'draft');
      await settle(tester);

      await _go(tester, ProjectDestination.files);
      await _go(tester, ProjectDestination.chats);
      expect(editable(tester).textEditingValue.text, 'draft');

      await systemBack(tester);
      expect(find.byType(ProjectDetailScreen), findsOneWidget);
      expect(find.byKey(kProjectSearchFieldKey), findsNothing);

      await systemBack(tester);
      expect(find.byType(ProjectDetailScreen), findsNothing);
    });

    testWidgets('a refresh that drops the last chat releases system Back', (
      tester,
    ) async {
      await _pump(
        tester,
        load: ({required refresh}) async => refresh
            ? ProjectSessionsView(
                projectId: 'p1',
                tree: _tree(),
                support: ProjectsSupport.native,
              )
            : _threeChats(),
        pushed: true,
      );
      await _openSearch(tester);
      await tester.enterText(searchField(), 'draft');
      await settle(tester);

      await tester.fling(
        find.byType(CustomScrollView),
        const Offset(0, 400),
        800,
      );
      await settle(tester);
      expect(find.text('No chats yet'), findsOneWidget);
      expect(find.byKey(kProjectSearchFieldKey), findsNothing);

      await systemBack(tester);
      expect(find.byType(ProjectDetailScreen), findsNothing);
    });

    testWidgets('app-bar Back leaves the project from any destination, '
        'search or not', (tester) async {
      await _pump(
        tester,
        load: ({required refresh}) async => _threeChats(),
        pushed: true,
      );
      await _openSearch(tester);
      await _go(tester, ProjectDestination.files);

      await tester.tap(find.byTooltip('Back'));
      await settle(tester);
      expect(find.byType(ProjectDetailScreen), findsNothing);

      // Reopened with the search visible on Chats: the app-bar Back is the
      // explicit way out (as in the approved prototype); system Back and the
      // search's own Close are what dismiss the search.
      await tester.tap(find.text('Open project'));
      await settle(tester);
      await _openSearch(tester);
      expect(find.byKey(kProjectSearchFieldKey), findsOneWidget);

      await tester.tap(find.byTooltip('Back'));
      await settle(tester);
      expect(find.byType(ProjectDetailScreen), findsNothing);
      expect(find.text('Open project'), findsOneWidget);
    });

    testWidgets('a filter that matches nothing says so and offers a way out', (
      tester,
    ) async {
      await _pump(
        tester,
        load: ({required refresh}) async => ProjectSessionsView(
          projectId: 'p1',
          tree: _tree(),
          sessions: [
            _session(
              id: 's1',
              title: 'Review the draft',
              lastActive: _ago(const Duration(days: 30)),
            ),
          ],
          support: ProjectsSupport.native,
        ),
      );
      await settle(tester);

      await _chooseFilter(tester, 'Archived');

      expect(find.byType(EmptyState), findsOneWidget);
      expect(find.text('No chats in this filter'), findsOneWidget);
      expect(find.text('Choose another filter.'), findsOneWidget);
      // Never the query state: there is no query to quote.
      expect(find.text('No matches'), findsNothing);
      expect(find.textContaining('“”'), findsNothing);

      // The suggested action opens the filter choice.
      await tester.tap(
        find.descendant(
          of: find.byType(EmptyState),
          matching: find.widgetWithText(FilledButton, 'Filter chats'),
        ),
      );
      await settle(tester);
      expect(find.byType(BottomSheet), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text('All'),
        ),
      );
      await settle(tester);
      expect(find.byType(EmptyState), findsNothing);
      expect(find.text('Review the draft'), findsOneWidget);
    });

    testWidgets('a project with only archived chats is empty on All without '
        'promising a Show all that is not there', (tester) async {
      await _pump(
        tester,
        load: ({required refresh}) async => ProjectSessionsView(
          projectId: 'p1',
          tree: _tree(),
          sessions: [
            _session(
              id: 's1',
              title: 'Old archived plan',
              lastActive: _ago(const Duration(days: 30)),
              archived: true,
            ),
          ],
          support: ProjectsSupport.native,
        ),
      );
      await settle(tester);

      // All hides archived chats, so the default view is already filtered
      // empty — but All is the filter in use, so there is no Show all note
      // and the copy must not point at one.
      expect(find.byType(EmptyState), findsOneWidget);
      expect(find.text('No chats in this filter'), findsOneWidget);
      expect(find.text('Choose another filter.'), findsOneWidget);
      expect(find.textContaining('show all', findRichText: true), findsNothing);
      expect(find.text('Show all'), findsNothing);
      expect(find.text('No chats yet'), findsNothing);

      // The filter sheet is the way to the archived chat.
      await tester.tap(
        find.descendant(
          of: find.byType(EmptyState),
          matching: find.widgetWithText(FilledButton, 'Filter chats'),
        ),
      );
      await settle(tester);
      expect(find.byType(BottomSheet), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text('Archived'),
        ),
      );
      await settle(tester);
      expect(find.byType(EmptyState), findsNothing);
      expect(find.text('Old archived plan'), findsOneWidget);
    });

    testWidgets('a query with no match keeps its own state under a filter', (
      tester,
    ) async {
      await _pump(tester, load: ({required refresh}) async => _threeChats());
      await settle(tester);
      await _chooseFilter(tester, 'Recent');
      await _openSearch(tester);
      await tester.enterText(searchField(), 'zzz');
      await settle(tester);

      expect(find.text('No matches'), findsOneWidget);
      expect(
        find.text('No chats in this project match “zzz”.'),
        findsOneWidget,
      );
      expect(find.text('No chats in this filter'), findsNothing);
    });

    testWidgets('Escape closes the search from the keyboard', (tester) async {
      await _pump(tester, load: ({required refresh}) async => _threeChats());
      await settle(tester);
      await _openSearch(tester);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await settle(tester);
      expect(find.byKey(kProjectSearchFieldKey), findsNothing);
    });

    testWidgets('a non-default filter shows itself with Show all', (
      tester,
    ) async {
      await _pump(
        tester,
        load: ({required refresh}) async => ProjectSessionsView(
          projectId: 'p1',
          tree: _tree(),
          sessions: [
            _session(
              id: 's1',
              title: 'Ship the Files browser',
              lastActive: _ago(const Duration(minutes: 5)),
            ),
            _session(
              id: 's2',
              title: 'Review the draft',
              lastActive: _ago(const Duration(days: 30)),
            ),
          ],
          support: ProjectsSupport.native,
        ),
      );
      await settle(tester);

      // Default: no filter indication at all.
      expect(find.byKey(kProjectShowAllKey), findsNothing);

      await _chooseFilter(tester, 'Recent');
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.byKey(kProjectShowAllKey), findsOneWidget);
      expect(find.text('Recent'), findsOneWidget);
      expect(find.text('Review the draft'), findsNothing);

      await tester.tap(find.byKey(kProjectShowAllKey));
      await settle(tester);
      expect(find.byKey(kProjectShowAllKey), findsNothing);
      expect(find.text('Review the draft'), findsOneWidget);
    });

    testWidgets('the keyboard hides New chat and the bar, keeping focus', (
      tester,
    ) async {
      addTearDown(tester.view.reset);
      await _pump(
        tester,
        load: ({required refresh}) async => _threeChats(),
        onNewChat: () async {},
      );
      await settle(tester);
      await _openSearch(tester);
      final field = editable(tester);

      tester.view.viewInsets = const FakeViewPadding(bottom: 400);
      await settle(tester);

      expect(find.byKey(kProjectNewChatButtonKey), findsNothing);
      expect(find.byType(NavigationBar), findsNothing);
      expect(editable(tester), same(field));
      expect(field.widget.focusNode.hasFocus, isTrue);
      expect(tester.takeException(), isNull);

      tester.view.resetViewInsets();
      await settle(tester);
      expect(find.byKey(kProjectNewChatButtonKey), findsOneWidget);
      expect(find.byType(NavigationBar), findsOneWidget);
    });
  });

  group('adaptive layout', () {
    Future<void> visitAll(WidgetTester tester) async {
      for (final destination in ProjectDestination.values) {
        await _go(tester, destination);
        expect(tester.takeException(), isNull, reason: destination.name);
        expect(_title(tester), isNotEmpty);
      }
    }

    testWidgets('a folded cover screen at 2x text lays out every destination', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await _pump(
        tester,
        load: ({required refresh}) async => _laneView(),
        onNewChat: () async {},
        onRenameProject: (_) async {},
      );
      await settle(tester);
      expect(tester.takeException(), isNull);

      // The project mark gives way so the name keeps room to read.
      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.byType(ShapeMark),
        ),
        findsNothing,
      );
      await visitAll(tester);
      expect(find.byType(NavigationBar), findsOneWidget);
    });

    testWidgets('a short landscape window keeps every destination usable', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(840, 380);
      tester.view.padding = const FakeViewPadding(left: 48, bottom: 24);
      addTearDown(tester.view.reset);

      await _pump(
        tester,
        load: ({required refresh}) async => _laneView(),
        onNewChat: () async {},
      );
      await settle(tester);
      expect(tester.takeException(), isNull);

      // 840dp wide: the rail, which clears the landscape cutout on the
      // leading edge, with the title beside it.
      expect(find.byType(NavigationBar), findsNothing);
      final rail = tester.getRect(find.byKey(kProjectNavigationRailKey));
      expect(rail.left, 0);
      expect(
        tester.getTopLeft(find.byKey(kProjectTitleKey)).dx,
        greaterThanOrEqualTo(rail.right),
      );
      expect(
        tester.getRect(find.byKey(kProjectNewChatButtonKey)).bottom,
        lessThanOrEqualTo(380),
      );
      await visitAll(tester);
    });

    for (final (width, rail) in [
      (719.0, false),
      (720.0, true),
      (1224.0, true),
    ]) {
      testWidgets(
        '${width.toInt()}dp uses ${rail ? 'a rail' : 'the bottom bar'}',
        (tester) async {
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = Size(width, 900);
          addTearDown(tester.view.reset);
          await _pump(
            tester,
            load: ({required refresh}) async => _laneView(),
            onNewChat: () async {},
          );
          await settle(tester);
          expect(tester.takeException(), isNull);

          expect(
            find.byKey(kProjectNavigationRailKey),
            rail ? findsOneWidget : findsNothing,
          );
          expect(
            find.byKey(kProjectNavigationBarKey),
            rail ? findsNothing : findsOneWidget,
          );
          if (!rail) return;

          // Full height on the leading edge, labels shown, styled by the
          // app theme rather than locally.
          final railRect = tester.getRect(
            find.byKey(kProjectNavigationRailKey),
          );
          expect(railRect.left, 0);
          expect(railRect.top, 0);
          expect(railRect.bottom, 900);
          final widget = tester.widget<NavigationRail>(
            find.byKey(kProjectNavigationRailKey),
          );
          expect(widget.labelType, NavigationRailLabelType.all);
          // With room to spare the project mark sits beside the name.
          expect(
            find.descendant(
              of: find.byType(AppBar),
              matching: find.byType(ShapeMark),
            ),
            findsOneWidget,
          );
          expect(widget.backgroundColor, isNull);
          expect(widget.useIndicator, isNull);
          expect(widget.selectedIndex, ProjectDestination.chats.index);
          for (final destination in ProjectDestination.values) {
            expect(find.text(destination.label(_l10n)), findsWidgets);
          }

          // Switching on the rail keeps each destination's state.
          await _openSearch(tester);
          await tester.enterText(
            find.descendant(
              of: find.byKey(kProjectSearchFieldKey),
              matching: find.byType(TextField),
            ),
            'zzz',
          );
          await settle(tester);
          await _go(tester, ProjectDestination.files);
          expect(
            tester
                .widget<NavigationRail>(find.byKey(kProjectNavigationRailKey))
                .selectedIndex,
            ProjectDestination.files.index,
          );
          await tester.tap(find.byKey(const Key('project-folder-repo-app')));
          await settle(tester);
          await _go(tester, ProjectDestination.chats);
          expect(find.text('No matches'), findsOneWidget);
          await _go(tester, ProjectDestination.files);
          expect(
            tester.widget<Text>(find.byKey(kProjectFolderPathKey)).data,
            '/home/carlos/dev/hermes-android',
          );
        },
      );
    }

    testWidgets('opening the fold keeps the destination and its state', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(400, 900);
      addTearDown(tester.view.reset);
      await _pump(tester, load: ({required refresh}) async => _laneView());
      await settle(tester);
      await _go(tester, ProjectDestination.files);
      await tester.tap(find.byKey(const Key('project-folder-repo-app')));
      await settle(tester);

      tester.view.physicalSize = const Size(1224, 900);
      await settle(tester);
      expect(find.byKey(kProjectNavigationRailKey), findsOneWidget);
      expect(
        tester
            .widget<NavigationRail>(find.byKey(kProjectNavigationRailKey))
            .selectedIndex,
        ProjectDestination.files.index,
      );
      expect(
        tester.widget<Text>(find.byKey(kProjectFolderPathKey)).data,
        '/home/carlos/dev/hermes-android',
      );
    });
  });

  group('shared patterns', () {
    testWidgets('a chat row ends in the Chats overflow menu with Move', (
      tester,
    ) async {
      await _pump(
        tester,
        load: ({required refresh}) async => _threeChats(),
        onMoveSession: (_, _) async => null,
      );
      await settle(tester);

      // No one-off move icon on the row.
      expect(find.byIcon(HermesIcons.driveFileMove), findsNothing);
      final menu = find.byKey(const Key('session-actions-s1'));
      expect(menu, findsOneWidget);
      expect(
        find.descendant(of: menu, matching: find.byIcon(HermesIcons.moreVert)),
        findsOneWidget,
      );
      expect(
        tester.widget<PopupMenuButton<String>>(menu).tooltip,
        'Chat actions',
      );

      await _openRowMenu(tester, 's1');
      expect(find.byKey(const Key('move-session-s1')), findsOneWidget);
      expect(find.text('Move to project'), findsOneWidget);
      await tester.tap(find.text('Move to project'));
      await settle(tester);
      // The existing move flow follows.
      expect(find.text('Move conversation'), findsOneWidget);
    });

    testWidgets('no row menu when chats cannot be moved', (tester) async {
      await _pump(tester, load: ({required refresh}) async => _threeChats());
      await settle(tester);
      expect(find.byKey(const Key('session-actions-s1')), findsNothing);
    });

    testWidgets('Activity wears the main Activity tab glyphs', (tester) async {
      expect(ProjectDestination.activity.icon, HermesDestination.activity.icon);
      expect(
        ProjectDestination.activity.selectedIcon,
        HermesDestination.activity.selectedIcon,
      );

      await _pump(tester, load: ({required refresh}) async => _threeChats());
      await settle(tester);
      expect(
        find.descendant(
          of: find.byKey(kProjectNavigationBarKey),
          matching: find.byIcon(HermesDestination.activity.icon),
        ),
        findsOneWidget,
      );
      await _go(tester, ProjectDestination.activity);
      expect(
        find.descendant(
          of: find.byKey(kProjectNavigationBarKey),
          matching: find.byIcon(HermesDestination.activity.selectedIcon),
        ),
        findsOneWidget,
      );
    });
  });
}

final _l10n = lookupAppLocalizations(const Locale('en'));
