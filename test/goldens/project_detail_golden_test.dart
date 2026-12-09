import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/project_sessions_tree.dart';
import 'package:hermes_android/core/models/session.dart';
import 'package:hermes_android/core/services/projects_repository.dart';
import 'package:hermes_android/core/widgets/project_detail_screen.dart';

import 'golden_harness.dart';

/// The project detail redesign (hmy-1um): every bottom destination in light
/// and dark, the Chats search + filter state, and a folded cover screen with
/// large text. Data is server-shaped sample data; the clock is pinned so the
/// date groups and relative times never move.
final _now = DateTime(2026, 11, 29, 12);

double _ago(Duration age) => _now.subtract(age).millisecondsSinceEpoch / 1000;

Session _session(
  String id,
  String title,
  String preview,
  Duration age, {
  bool active = false,
}) => Session(
  id: id,
  title: title,
  model: 'claude-opus-5',
  preview: preview,
  startedAt: _ago(age),
  source: 'cli',
  messageCount: 4,
  isActive: active,
  lastActive: _ago(age),
);

final _sessions = [
  _session(
    'model',
    'Confirm which AI model is responding',
    'Can you confirm what model you are using to reply?',
    const Duration(hours: 1),
    active: true,
  ),
  _session(
    'billing',
    'Verify the Codex billing plan',
    'This is just a test to see which plan is active.',
    const Duration(hours: 3),
  ),
  _session(
    'picker',
    'Fix the model picker scrolling',
    'The model selector jumps when I scroll.',
    const Duration(days: 1),
  ),
  _session(
    'notes',
    'Draft release notes for Projects',
    'Summarize the navigation changes for review.',
    const Duration(days: 12),
  ),
];

ProjectSessionsView _view() => ProjectSessionsView(
  projectId: 'p1',
  tree: ProjectSessionsTree(
    id: 'p1',
    label: 'Hermes Android',
    path: '/home/carlos/dev',
    sessionCount: 14,
    repos: [
      ProjectRepo(
        id: 'repo-app',
        label: 'hermes-android',
        path: '/home/carlos/dev/hermes-android',
        sessionCount: 12,
        lanes: [
          ProjectLane(
            id: 'main',
            label: 'main',
            isMain: true,
            path: '/home/carlos/dev/hermes-android',
            sessions: _sessions,
          ),
          const ProjectLane(
            id: 'nav',
            label: 'feat/project-nav',
            path: '/home/carlos/dev/worktrees/project-nav',
          ),
        ],
      ),
      const ProjectRepo(
        id: 'repo-gateway',
        label: 'hermes-gateway',
        path: '/home/carlos/dev/hermes-gateway',
        sessionCount: 2,
      ),
    ],
  ),
  sessions: _sessions,
  support: ProjectsSupport.native,
);

/// Opens the detail as a pushed route, the way the app does, so the app bar
/// shows its real Back button.
class _Pushed extends StatefulWidget {
  const _Pushed();

  @override
  State<_Pushed> createState() => _PushedState();
}

class _PushedState extends State<_Pushed> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Navigator.of(context).push(
        PageRouteBuilder<void>(
          pageBuilder: (_, _, _) => _screen(),
          transitionDuration: Duration.zero,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) => const Scaffold();
}

Widget _screen() => ProjectDetailScreen(
  projectId: 'p1',
  projectName: 'Hermes Android',
  loadSessions: ({required refresh}) async => _view(),
  onOpenSession: (_) {},
  onNewChat: () async {},
  onMoveSession: (_, _) async => null,
  onRenameProject: (_) async {},
  onArchiveProject: () async {},
  onDeleteProject: () async {},
  clock: () => _now,
);

/// A busy chat mark morphs forever, so advance fixed frames instead of
/// settling.
Future<void> _frames(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 150));
  }
}

const _variants = ['light_blue', 'dark_blue'];

void main() {
  for (final variant in goldenMatrix.where((v) => _variants.contains(v.name))) {
    for (final destination in ProjectDestination.values) {
      testWidgets('project ${destination.name} ${variant.name}', (
        tester,
      ) async {
        await pumpGolden(
          tester,
          const _Pushed(),
          variant: variant,
          settle: false,
        );
        await _frames(tester);
        if (destination != ProjectDestination.chats) {
          await tester.tap(find.byKey(destination.navKey));
          await _frames(tester);
        }
        await matchGolden(
          tester,
          'project_detail/project_${destination.name}_${variant.name}.png',
        );
      });
    }

    testWidgets('project chats search and filter ${variant.name}', (
      tester,
    ) async {
      await pumpGolden(
        tester,
        const _Pushed(),
        variant: variant,
        settle: false,
      );
      await _frames(tester);
      await tester.tap(find.byKey(kProjectFilterButtonKey));
      await _frames(tester);
      await tester.tap(find.text('Recent'));
      await _frames(tester);
      await tester.tap(find.byKey(kProjectSearchToggleKey));
      await _frames(tester);
      await tester.enterText(find.byType(TextField), 'model');
      await _frames(tester);
      await matchGolden(
        tester,
        'project_detail/project_chats_search_filter_${variant.name}.png',
      );
    });

    testWidgets('project files lane ${variant.name}', (tester) async {
      await pumpGolden(
        tester,
        const _Pushed(),
        variant: variant,
        settle: false,
      );
      await _frames(tester);
      await tester.tap(find.byKey(ProjectDestination.files.navKey));
      await _frames(tester);
      await tester.tap(find.byKey(const Key('project-folder-repo-app')));
      await _frames(tester);
      await matchGolden(
        tester,
        'project_detail/project_files_repo_${variant.name}.png',
      );
    });

    // The unfolded Fold8 inner screen: a full-height rail on the leading
    // edge instead of the bottom bar (app-shell-polish, hmy-oed6.6).
    for (final destination in [
      ProjectDestination.chats,
      ProjectDestination.activity,
    ]) {
      testWidgets('project ${destination.name} unfolded ${variant.name}', (
        tester,
      ) async {
        await pumpGolden(
          tester,
          const _Pushed(),
          variant: variant,
          size: const Size(1000, 860),
          settle: false,
        );
        await _frames(tester);
        if (destination != ProjectDestination.chats) {
          await tester.tap(find.byKey(destination.navKey));
          await _frames(tester);
        }
        await matchGolden(
          tester,
          'project_detail/project_${destination.name}_unfolded_${variant.name}.png',
        );
      });
    }
  }

  // A folded phone's cover screen with 1.5x text: the narrowest width the
  // bar and titles must hold.
  final dark = goldenMatrix.firstWhere((v) => v.name == 'dark_blue');
  for (final destination in [
    ProjectDestination.chats,
    ProjectDestination.overview,
  ]) {
    testWidgets('project ${destination.name} cover large text', (tester) async {
      await pumpGolden(
        tester,
        const _Pushed(),
        variant: dark,
        size: const Size(320, 720),
        textScale: 1.5,
        settle: false,
      );
      await _frames(tester);
      if (destination != ProjectDestination.chats) {
        await tester.tap(find.byKey(destination.navKey));
        await _frames(tester);
      }
      await matchGolden(
        tester,
        'project_detail/project_${destination.name}_cover_large_text_dark_blue.png',
      );
    });
  }
}
