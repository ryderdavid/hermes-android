import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/project_board.dart';
import 'package:hermes_android/core/screens/project_board_screen.dart';
import 'package:hermes_android/core/screens/project_execution_screen.dart';
import 'package:hermes_android/core/services/project_board_client.dart';
import 'package:hermes_android/core/services/project_board_controller.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/widgets/project_board_parts.dart';
import 'package:hermes_android/core/widgets/project_issue_view.dart';
import 'package:hermes_android/l10n/app_localizations.dart';

import 'support/project_board_fixtures.dart';

/// The project board (hmy-cc3m): the gateway's replies as the server shapes
/// them, a fake transport, and the board's promises: grouped as Beads says,
/// live issues marked from Hermes's phase, never a step back, honest states.

Widget _app(Widget child) => MaterialApp(
  theme: hermesTheme(Brightness.dark),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: MediaQuery(
    data: const MediaQueryData(disableAnimations: true),
    child: child,
  ),
);

void main() {
  group('models', () {
    test(
      'a reply missing a shown field is a FormatException, not half a board',
      () {
        final bad = pbBoard()
          ..['issues'] = [
            {'id': 'x', 'status': 'open'},
          ];
        expect(() => ProjectBoard.fromJson(bad), throwsFormatException);
      },
    );

    test(
      'phase keys map to the seven board phases; an unknown key keeps its label',
      () {
        expect(livePhaseOf('running'), LivePhase.working);
        expect(livePhaseOf('integrating'), LivePhase.landing);
        expect(livePhaseOf('parked'), LivePhase.needsYou);
        expect(livePhaseOf('something_new'), LivePhase.other);
      },
    );

    test('a journey step without a state is not reported, never done', () {
      final journey = CardJourney.fromJson({
        ...pbCard('hp-1', 'done', live: false),
        'picked_up': {'state': 'done', 'at': pbNow},
        'attempts': <Object>[],
        'handoff': <String, Object>{},
        'verification': {'state': 'not_reported'},
        'landing': {'state': 'done', 'sha': 'abc'},
        'closed_in_beads': {'state': 'pending'},
        'cursor': 3,
      });
      expect(journey.handoff, JourneyState.notReported);
      expect(journey.verification, JourneyState.notReported);
      expect(journey.landing, JourneyState.done);
      expect(journey.closed, JourneyState.pending);
    });
  });

  group('controller', () {
    test(
      'groups as the server reported and lays the live card over its issue',
      () async {
        final gw = FakeGateway()
          ..answer('projects.beads', pbBoard())
          ..answer('epic_runs.live', pbLive());
        final board = ProjectBoardController(
          client: ProjectBoardClient(gw.call),
          projectId: 'p1',
          clock: pbClock,
        );
        await board.refresh();
        expect(board.load, BoardLoad.ready);
        expect(board.issues(BoardColumn.blocked).map((r) => r.id), ['hp-2']);
        expect(board.cardFor('hp-1')?.phase, LivePhase.verifying);
        expect(board.hasLiveCards, isTrue);
        board.dispose();
      },
    );

    test('an older live reply never steps a card back', () async {
      final gw = FakeGateway()
        ..answer('projects.beads', pbBoard())
        ..answer('epic_runs.live', pbLive(cursor: 20, phase: 'integrating'))
        ..answer('epic_runs.live', pbLive(cursor: 12, phase: 'running'));
      final board = ProjectBoardController(
        client: ProjectBoardClient(gw.call),
        projectId: 'p1',
        clock: pbClock,
      );
      await board.refresh();
      await board.refresh();
      expect(board.cardFor('hp-1')?.phase, LivePhase.landing);
      board.dispose();
    });

    test('a failed refresh keeps the board and says since when', () async {
      final gw = FakeGateway()
        ..answer('projects.beads', pbBoard())
        ..answer('projects.beads', 5064)
        ..answer('epic_runs.live', pbLive());
      final board = ProjectBoardController(
        client: ProjectBoardClient(gw.call),
        projectId: 'p1',
        clock: pbClock,
      );
      await board.refresh();
      await board.refresh();
      expect(board.load, BoardLoad.ready);
      expect(board.board, isNotNull);
      expect(board.staleSince, isNotNull);
      board.dispose();
    });

    test(
      'an older Hermes is "not available", and is not asked about runs as if it had them',
      () async {
        final gw = FakeGateway();
        final board = ProjectBoardController(
          client: ProjectBoardClient(gw.call),
          projectId: 'p1',
          clock: pbClock,
        );
        await board.refresh();
        expect(board.load, BoardLoad.unsupported);
        expect(board.live.cards, isEmpty);
        board.dispose();
      },
    );

    test('no .beads is its own state', () async {
      final gw = FakeGateway()
        ..answer('projects.beads', pbBoard(present: false));
      final board = ProjectBoardController(
        client: ProjectBoardClient(gw.call),
        projectId: 'p1',
        clock: pbClock,
      );
      await board.refresh();
      expect(board.load, BoardLoad.noBeads);
      board.dispose();
    });

    testWidgets('refreshes only while shown and while a card is live', (
      tester,
    ) async {
      final gw = FakeGateway()
        ..answer('projects.beads', pbBoard())
        ..answer('epic_runs.live', pbLive());
      final board = ProjectBoardController(
        client: ProjectBoardClient(gw.call),
        projectId: 'p1',
        clock: pbClock,
        interval: const Duration(seconds: 15),
      );
      board.setVisible(true);
      await board.refresh();
      final first = gw.calls.length;
      await tester.pump(const Duration(seconds: 16));
      await tester.pump();
      expect(
        gw.calls.length,
        greaterThan(first),
        reason: 'live and shown: it refreshes',
      );
      board.setVisible(false);
      final hidden = gw.calls.length;
      await tester.pump(const Duration(minutes: 2));
      expect(gw.calls.length, hidden, reason: 'never in the background');
      board.dispose();
    });

    test('the run filter shows only that run\'s issues', () async {
      final gw = FakeGateway()
        ..answer('projects.beads', pbBoard())
        ..answer('epic_runs.live', pbLive());
      final board = ProjectBoardController(
        client: ProjectBoardClient(gw.call),
        projectId: 'p1',
        clock: pbClock,
      );
      await board.refresh();
      board.setRunFilter('er_1');
      expect(board.issues(BoardColumn.inProgress).map((r) => r.id), ['hp-1']);
      expect(board.issues(BoardColumn.ready), isEmpty);
      board.dispose();
    });
  });

  group('board screen', () {
    testWidgets(
      'sections, the run strip and a live tile with Hermes\'s phase',
      (tester) async {
        final gw = FakeGateway()
          ..answer('projects.beads', pbBoard())
          ..answer('epic_runs.live', pbLive());
        await tester.pumpWidget(
          _app(
            ProjectBoardScreen(
              client: ProjectBoardClient(gw.call),
              projectId: 'p1',
              projectName: 'Hermes Android',
              clock: pbClock,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Board'), findsOneWidget);
        expect(find.text('Epic run · fold8-polish'), findsOneWidget);
        expect(find.byKey(ProjectBoardTile.liveKey), findsOneWidget);
        expect(find.textContaining('Verifying'), findsWidgets);
        expect(find.textContaining('gpt-6.2-sol'), findsWidgets);
        expect(find.text('Title of hp-2'), findsOneWidget);
        expect(
          find.text('Title of hp-4'),
          findsNothing,
          reason: 'Done stays behind its chip',
        );
      },
    );

    testWidgets('an older Hermes says so and shows no issues', (tester) async {
      await tester.pumpWidget(
        _app(
          ProjectBoardScreen(
            client: ProjectBoardClient(FakeGateway().call),
            projectId: 'p1',
            projectName: 'X',
            clock: pbClock,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Not available on this Hermes yet'), findsOneWidget);
      expect(find.byType(ProjectBoardTile), findsNothing);
    });

    testWidgets('Needs you is still and shows Hermes\'s reason', (
      tester,
    ) async {
      final gw = FakeGateway()
        ..answer('projects.beads', pbBoard())
        ..answer('epic_runs.live', {
          ...pbLive(),
          'cards': [pbCard('hp-1', 'parked', live: false, needsYou: true)],
        });
      await tester.pumpWidget(
        _app(
          ProjectBoardScreen(
            client: ProjectBoardClient(gw.call),
            projectId: 'p1',
            projectName: 'X',
            clock: pbClock,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(ProjectBoardTile.liveKey), findsNothing);
      expect(find.textContaining('Needs you'), findsOneWidget);
      expect(find.textContaining('model-call cap'), findsOneWidget);
    });
  });

  group('issue sheet', () {
    testWidgets(
      'a criterion is met only when the handoff named it, with its source',
      (tester) async {
        final gw = FakeGateway()
          ..answer('projects.beads.issue', {
            'project_id': 'p1',
            'issue': {
              ...pbRow('hp-1', 'in_progress', 'in_progress'),
              'description': 'Long text',
              'design': null,
              'acceptance_criteria':
                  '- Read at 0 stays a wave\n- Percent above 0',
              'acceptance_items': ['Read at 0 stays a wave', 'Percent above 0'],
              'notes': null,
              'created_at': '2026-12-03T00:00:00Z',
              'close_reason': null,
              'comment_count': 0,
              'waiting_on_issues': <Object>[],
              'unlocks_issues': [
                {'id': 'hp-2', 'title': 'Title of hp-2', 'status': 'open'},
              ],
              'parent': null,
            },
          })
          ..answer('epic_runs.card', {
            ...pbCard('hp-1', 'verifying'),
            'picked_up': {'state': 'done', 'at': pbNow - 600},
            'attempts': <Object>[],
            'handoff': {
              'state': 'done',
              'evidence': [
                {
                  'criterion': 'Read at 0 stays a wave',
                  'evidence': 'model_progress_test passed',
                },
              ],
            },
            'verification': {'state': 'active'},
            'landing': {'state': 'pending'},
            'closed_in_beads': {'state': 'pending'},
            'cursor': 4,
          });
        final row = BeadRow.fromJson(
          pbRow('hp-1', 'in_progress', 'in_progress'),
        );
        final card = LiveCard.fromJson(pbCard('hp-1', 'verifying'));
        await tester.pumpWidget(
          _app(
            Scaffold(
              body: ProjectIssueView(
                client: ProjectBoardClient(gw.call),
                projectId: 'p1',
                row: row,
                card: card,
                epicTitle: 'fold8-polish',
                now: pbClock(),
                onOpenExecution: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Now · fold8-polish'), findsOneWidget);
        expect(find.text('Open execution'), findsOneWidget);
        expect(find.text('1 of 2 shown met'), findsOneWidget);
        expect(
          find.text('Handoff evidence · model_progress_test passed'),
          findsOneWidget,
        );
        expect(find.text('No evidence yet'), findsOneWidget);
        expect(find.textContaining('hp-2'), findsOneWidget);
      },
    );
  });

  group('execution', () {
    testWidgets('landed is not closed, and a missing step says Not reported', (
      tester,
    ) async {
      final gw = FakeGateway()
        ..answer('epic_runs.card', {
          ...pbCard('hp-1', 'integrated', live: false),
          'picked_up': {
            'state': 'done',
            'at': pbNow - 3600,
            'base_sha': '1d7632a0ffff',
          },
          'attempts': [
            {
              'n': 1,
              'status': 'crashed',
              'outcome': 'crashed',
              'started_at': pbNow - 3600,
              'ended_at': pbNow - 3300,
              'error': 'worker lost',
              'route': null,
            },
            {
              'n': 2,
              'status': 'done',
              'outcome': 'completed',
              'started_at': pbNow - 3000,
              'ended_at': pbNow - 2000,
              'error': null,
              'route': null,
            },
          ],
          'handoff': {
            'state': 'done',
            'evidence': <Object>[],
            'changed_paths': 4,
          },
          'verification': {'state': 'not_reported'},
          'landing': {'state': 'done', 'sha': 'abcdef1234567890'},
          'closed_in_beads': {'state': 'pending'},
          'cursor': 9,
        });
      await tester.pumpWidget(
        _app(
          ProjectExecutionScreen(
            client: ProjectBoardClient(gw.call),
            projectId: 'p1',
            issueTitle: 'Title of hp-1',
            card: LiveCard.fromJson(pbCard('hp-1', 'integrated', live: false)),
            clock: pbClock,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Attempt 1 · crashed'), findsOneWidget);
      expect(find.text('Attempt 2 · completed'), findsOneWidget);
      expect(find.text('Not reported'), findsOneWidget);
      expect(find.text('Integrated at abcdef123456'), findsOneWidget);
      expect(
        find.text('Hermes closes the issue in Beads only after it lands'),
        findsOneWidget,
      );
    });
  });
}
