import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/model_run.dart';
import 'package:hermes_android/core/screens/thread_screen.dart';
import 'package:hermes_android/core/services/agent_threads_controller.dart';
import 'package:hermes_android/core/services/thread_wire.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/widgets/thread_model_runs.dart';
import 'package:hermes_android/l10n/app_localizations.dart';

import 'support/fake_threads_gateway.dart';
import 'support/thread_chat_harness.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

final _now = DateTime.utc(2026, 12, 5, 14, 34);

/// The three runs of canvas artboard 32, as the gateway sends them.
const _carbon = {
  'run_id': 'acp:s1:1',
  'cli': 'agy acp',
  'requested': 'gemini-4-carbon',
  'served': ['gemini-4-carbon'],
  'served_label': 'Gemini 4 Carbon (High)',
  'source': 'conversation_db',
  'mismatch': false,
  'ok': true,
  'duration_seconds': 192.0,
};
const _codex = {
  'run_id': 'c0d3x',
  'cli': 'codex',
  'requested': 'gpt-6.2-sol',
  'served': ['gpt-5.6-luna'],
  'source': 'api_response',
  'mismatch': true,
  'ok': true,
  'duration_seconds': 108.0,
};
const _hydrogen = {
  'run_id': 'acp:s2:1',
  'cli': 'agy acp',
  'requested': 'gemini-4-hydrogen',
  'served': null,
  'mismatch': null,
  'ok': false,
  'warnings': ['agy reported capacity limits; retried twice'],
};

void main() {
  group('model_runs wire', () {
    test('a served row keeps its label, source and match', () {
      final run = parseModelRun(_carbon)!;
      expect(run.cli, 'agy acp');
      expect(run.servedName, 'Gemini 4 Carbon (High)');
      expect(run.source, 'conversation_db');
      expect(run.match, ModelRunMatch.same);
      expect(run.duration, const Duration(minutes: 3, seconds: 12));
    });

    test('a mismatch is different; served IDs stand in for a label', () {
      final run = parseModelRun(_codex)!;
      expect(run.match, ModelRunMatch.different);
      expect(run.servedName, 'gpt-5.6-luna');
    });

    test('no served model is not reported, whatever mismatch says, and '
        'never the requested ID', () {
      final run = parseModelRun({
        ..._hydrogen,
        'mismatch': true,
        'served': <String>[],
        'served_label': 'Gemini 4 Hydrogen (Low)',
      })!;
      expect(run.match, ModelRunMatch.notReported);
      expect(run.mismatch, isNull);
      expect(run.servedName, isNull);
      expect(run.servedLabel, isNull);
      expect(run.warnings, ['agy reported capacity limits; retried twice']);
      expect(run.ok, isFalse);
    });

    test('rows without a CLI or requested model drop; a missing run_id '
        'gets a stable one', () {
      final runs = parseModelRuns([
        {'cli': 'codex'},
        {'requested': 'x'},
        'junk',
        {'cli': 'claude', 'requested': 'claude-opus-5-5', 'started_at': 10},
      ])!;
      expect(runs, hasLength(1));
      expect(runs.single.runId, 'claude:claude-opus-5-5:10000');
      expect(parseModelRuns(null), isNull);
    });

    test('the roster, finished rows, events and transcript all carry it', () {
      final rows = [_carbon];
      expect(
        ThreadRosterRow.parse({
          'subagent_id': 'a',
          'model_runs': rows,
        })!.modelRuns,
        hasLength(1),
      );
      expect(
        ThreadFinishedRow.parse({
          'subagent_id': 'a',
          'model_runs': rows,
        })!.modelRuns,
        hasLength(1),
      );
      expect(
        ThreadProgressEvent.parse(ThreadEventType.complete, {
          'subagent_id': 'a',
          'model_runs': rows,
        })!.modelRuns,
        hasLength(1),
      );
      expect(
        ThreadTranscriptSnapshot.parse({
          'available': true,
          'model_runs': rows,
        }).modelRuns,
        hasLength(1),
      );
    });

    test('merge replaces a run in place by run_id and keeps the newest 32', () {
      final a = parseModelRun(_carbon)!;
      final b = parseModelRun(_codex)!;
      final b2 = parseModelRun({..._codex, 'ok': false})!;
      final merged = ModelRun.merge([a, b], [b2]);
      expect(merged, [a, b2]);
      expect(ModelRun.merge(merged, null), same(merged));
      final many = [
        for (var i = 0; i < 40; i++)
          parseModelRun({'run_id': '$i', 'cli': 'claude', 'requested': 'm'})!,
      ];
      final capped = ModelRun.merge(const [], many);
      expect(capped, hasLength(32));
      expect(capped.first.runId, '8');
    });
  });

  group('threads controller', () {
    test(
      'runs from progress, completion and finished rows accumulate',
      () async {
        final gateway = FakeThreadsGateway(support: ThreadSupport.full);
        final threads = AgentThreadsController(
          gateway: gateway,
          clock: () => _now,
        );
        addTearDown(threads.dispose);
        threads.applyEvent(ThreadEventType.start, {
          'subagent_id': 'a',
          'goal': 'Review the tray code',
        });
        threads.applyEvent(ThreadEventType.tool, {
          'subagent_id': 'a',
          'tool_name': 'terminal',
          'model_runs': [_carbon],
        });
        // A frame without model_runs leaves them.
        threads.applyEvent(ThreadEventType.tool, {
          'subagent_id': 'a',
          'tool_name': 'terminal',
        });
        expect(threads.thread('a')!.modelRuns, hasLength(1));
        threads.applyEvent(ThreadEventType.complete, {
          'subagent_id': 'a',
          'status': 'completed',
          'model_runs': [_carbon, _codex],
        });
        expect(threads.thread('a')!.modelRuns.map((r) => r.runId), [
          'acp:s1:1',
          'c0d3x',
        ]);

        gateway.roster = ThreadRosterSnapshot(
          finished: [
            ThreadFinishedRow.parse({
              'subagent_id': 'b',
              'status': 'completed',
              'model_runs': [_hydrogen],
            })!,
          ],
        );
        await threads.seed();
        expect(
          threads.thread('b')!.modelRuns.single.match,
          ModelRunMatch.notReported,
        );
      },
    );
  });

  group('thread page', () {
    Future<AgentThreadsController> pump(
      WidgetTester tester, {
      List<Map<String, Object?>> runs = const [_carbon, _codex, _hydrogen],
      FakeThreadsGateway? gateway,
    }) async {
      final fake = gateway ?? FakeThreadsGateway(support: ThreadSupport.full);
      fake.roster = ThreadRosterSnapshot(
        threads: [rosterRow('a', goal: 'Review the tray code')],
      );
      final threads = AgentThreadsController(gateway: fake, clock: () => _now);
      addTearDown(threads.dispose);
      await threads.seed();
      if (runs.isNotEmpty) {
        threads.applyEvent(ThreadEventType.tool, {
          'subagent_id': 'a',
          'tool_name': 'terminal',
          'model_runs': runs,
        });
      }
      await tester.pumpWidget(
        MaterialApp(
          theme: hermesTheme(Brightness.dark),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ThreadScreen(
            threads: threads,
            threadId: 'a',
            chatTitle: 'Calmer thread UI',
            loadHistory: null,
          ),
        ),
      );
      await threadFrames(tester);
      addTearDown(() => tester.pumpWidget(const SizedBox.shrink()));
      return threads;
    }

    testWidgets('one line per run: served model large, requested under it, '
        'and a count of differences', (tester) async {
      await pump(tester);
      expect(find.byKey(ThreadModelRunsCard.cardKey), findsOneWidget);
      expect(find.text('Models · 3 runs'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(ThreadModelRunsCard.differentCountKey),
          matching: find.text('1 different'),
        ),
        findsOneWidget,
      );
      expect(find.text('Gemini 4 Carbon (High)'), findsOneWidget);
      expect(find.text('gpt-5.6-luna'), findsOneWidget);
      expect(find.text('Different'), findsOneWidget);
      // The unrecorded run says so; it is never shown as what was asked.
      expect(find.text('Not reported'), findsOneWidget);
      expect(
        find.textContaining('gemini-4-hydrogen', findRichText: true),
        findsOneWidget,
      );
      expect(find.byIcon(HermesIcons.checkCircle), findsOneWidget);
      expect(find.byIcon(HermesIcons.removeCircle), findsOneWidget);
    });

    testWidgets('a tap opens where the answer came from, warnings and run '
        'time; a second tap closes it', (tester) async {
      await pump(tester);
      await tester.tap(find.byKey(ThreadModelRunsCard.rowKey('c0d3x')));
      await threadFrames(tester);
      expect(
        find.text(
          "From the model name in Codex's server reply. "
          'gpt-5.6-luna answered instead of gpt-6.2-sol.',
        ),
        findsOneWidget,
      );
      expect(find.text('Ran 1m 48s'), findsOneWidget);

      await tester.tap(find.byKey(ThreadModelRunsCard.rowKey('acp:s2:1')));
      await threadFrames(tester);
      expect(find.byKey(ThreadModelRunsCard.detailKey('c0d3x')), findsNothing);
      expect(find.textContaining('kept no record'), findsOneWidget);
      expect(
        find.text('agy reported capacity limits; retried twice'),
        findsOneWidget,
      );
      expect(find.text('Did not finish'), findsOneWidget);

      await tester.tap(find.byKey(ThreadModelRunsCard.rowKey('acp:s2:1')));
      await threadFrames(tester);
      expect(
        find.byKey(ThreadModelRunsCard.detailKey('acp:s2:1')),
        findsNothing,
      );
    });

    testWidgets('each run is one accessible expandable button', (tester) async {
      final handle = tester.ensureSemantics();
      await pump(tester);
      final node = tester.getSemantics(
        find.byKey(ThreadModelRunsCard.rowKey('c0d3x')),
      );
      expect(
        node,
        matchesSemantics(
          label: 'codex, gpt-5.6-luna, asked for gpt-6.2-sol, Different',
          isButton: true,
          hasExpandedState: true,
          hasTapAction: true,
        ),
      );
      handle.dispose();
    });

    testWidgets('no runs, no card', (tester) async {
      await pump(tester, runs: const []);
      expect(find.byKey(ThreadModelRunsCard.cardKey), findsNothing);
    });

    testWidgets('runs reported only by the transcript still show', (
      tester,
    ) async {
      final gateway =
          FakeThreadsGateway(
              support: const ThreadSupport(
                roster: true,
                steer: true,
                transcript: true,
              ),
            )
            ..transcriptSnapshot = ThreadTranscriptSnapshot.parse({
              'available': true,
              'messages': [
                {'role': 'assistant', 'content': 'Reviewing.'},
              ],
              'model_runs': [_codex],
            });
      await pump(tester, runs: const [], gateway: gateway);
      expect(find.text('gpt-5.6-luna'), findsOneWidget);
      expect(find.text('Models · 1 run'), findsOneWidget);
    });
  });
}
