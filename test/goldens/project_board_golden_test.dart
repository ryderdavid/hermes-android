import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/project_board.dart';
import 'package:hermes_android/core/screens/project_board_screen.dart';
import 'package:hermes_android/core/screens/project_execution_screen.dart';
import 'package:hermes_android/core/services/project_board_client.dart';
import 'package:hermes_android/core/widgets/project_issue_view.dart';

import '../support/project_board_fixtures.dart';
import 'golden_harness.dart';

/// The project board's screens (hmy-cc3m): cover board with a live issue,
/// the issue sheet with evidence, the execution journey, and the unfolded
/// two-pane board. Live parts animate, so frames are fixed, not settled.

FakeGateway _gateway() {
  final issue = {
    'project_id': 'p1',
    'issue': {
      ...pbRow('hp-1', 'in_progress', 'in_progress'),
      'title': 'Show the real reading % for local models',
      'labels': ['needs-device-check'],
      'description':
          'The gateway now sends model.progress read values between 0 and 1 from LM Studio\'s live log. '
          'Show the percent and a filling wave once a value above 0 arrives, and cover the chat list too.',
      'design': null,
      'acceptance_criteria': null,
      'acceptance_items': [
        'A read at 0 stays a travelling wave',
        'Above 0, the percent shows over a filling wave',
        'Chat list ring and subtitle cover reading',
      ],
      'notes': null,
      'created_at': '2026-12-03T00:00:00Z',
      'close_reason': null,
      'comment_count': 0,
      'waiting_on_issues': <Object>[],
      'unlocks_issues': [
        {'id': 'hp-2', 'title': 'Wavy bar ends', 'status': 'open'},
      ],
      'parent': null,
    },
  };
  final journey = {
    ...pbCard('hp-1', 'verifying'),
    'picked_up': {
      'state': 'done',
      'at': pbNow - 22 * 60,
      'base_sha': '1d7632a0cafe',
      'route': {'provider': 'openai-codex', 'model': 'gpt-6.2-sol'},
    },
    'attempts': [
      {
        'n': 1,
        'status': 'crashed',
        'outcome': 'crashed',
        'started_at': pbNow - 22 * 60,
        'ended_at': pbNow - 16 * 60,
        'error': 'worker lost',
        'route': {'provider': 'openai-codex', 'model': 'gpt-6.2-sol'},
      },
      {
        'n': 2,
        'status': 'done',
        'outcome': 'completed',
        'started_at': pbNow - 16 * 60,
        'ended_at': pbNow - 2 * 60,
        'error': null,
        'route': {'provider': 'openai-codex', 'model': 'gpt-6.2-sol'},
      },
    ],
    'handoff': {
      'state': 'done',
      'at': pbNow - 120,
      'summary': 'Reading shows a real percent once LM Studio reports one.',
      'evidence': [
        {
          'criterion': 'A read at 0 stays a travelling wave',
          'evidence': 'model_progress_test passed',
        },
        {
          'criterion': 'Above 0, the percent shows over a filling wave',
          'evidence': '13 widget tests passed',
        },
      ],
      'changed_paths': 4,
    },
    'verification': {
      'state': 'active',
      'checks': <Object>[],
      'probes': <Object>[],
    },
    'landing': {'state': 'pending'},
    'closed_in_beads': {'state': 'pending'},
    'cursor': 12,
  };
  final board = pbBoard();
  (board['issues'] as List)[0] = {
    ...pbRow('hp-1', 'in_progress', 'in_progress'),
    'title': 'Show the real reading % for local models',
  };
  return FakeGateway()
    ..answer('projects.beads', board)
    ..answer('epic_runs.live', pbLive())
    ..answer('projects.beads.issue', issue)
    ..answer('epic_runs.card', journey);
}

void main() {
  final lightDark = goldenMatrix.where(
    (v) => v.name == 'light_blue' || v.name == 'dark_blue',
  );
  for (final variant in lightDark) {
    testWidgets('project board cover ${variant.name}', (tester) async {
      await pumpGolden(
        tester,
        ProjectBoardScreen(
          client: ProjectBoardClient(_gateway().call),
          projectId: 'p1',
          projectName: 'Hermes Android',
          clock: pbClock,
        ),
        variant: variant,
        settle: false,
      );
      await tester.pump(const Duration(milliseconds: 300));
      await matchGolden(
        tester,
        'screens/project_board_cover_${variant.name}.png',
      );
    });

    testWidgets('project issue sheet ${variant.name}', (tester) async {
      final row = BeadRow.fromJson({
        ...pbRow('hp-1', 'in_progress', 'in_progress'),
        'title': 'Show the real reading % for local models',
      });
      await pumpGolden(
        tester,
        Scaffold(
          appBar: AppBar(),
          body: ProjectIssueView(
            client: ProjectBoardClient(_gateway().call),
            projectId: 'p1',
            row: row,
            card: LiveCard.fromJson(pbCard('hp-1', 'verifying')),
            epicTitle: 'fold8-polish',
            now: pbClock(),
            onOpenExecution: () {},
          ),
        ),
        variant: variant,
        settle: false,
      );
      await tester.pump(const Duration(milliseconds: 300));
      await matchGolden(
        tester,
        'screens/project_issue_sheet_${variant.name}.png',
      );
    });

    testWidgets('project execution ${variant.name}', (tester) async {
      await pumpGolden(
        tester,
        ProjectExecutionScreen(
          client: ProjectBoardClient(_gateway().call),
          projectId: 'p1',
          issueTitle: 'Show the real reading % for local models',
          card: LiveCard.fromJson(pbCard('hp-1', 'verifying')),
          clock: pbClock,
        ),
        variant: variant,
        settle: false,
      );
      await tester.pump(const Duration(milliseconds: 300));
      await matchGolden(
        tester,
        'screens/project_execution_${variant.name}.png',
      );
    });
  }

  final dark = goldenMatrix.firstWhere((v) => v.name == 'dark_blue');
  testWidgets('project board unfolded dark_blue', (tester) async {
    await pumpGolden(
      tester,
      ProjectBoardScreen(
        client: ProjectBoardClient(_gateway().call),
        projectId: 'p1',
        projectName: 'Hermes Android',
        clock: pbClock,
      ),
      variant: dark,
      size: const Size(884, 844),
      settle: false,
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(
      find.text('Show the real reading % for local models').first,
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    await matchGolden(tester, 'screens/project_board_unfolded_dark_blue.png');
  });
}
