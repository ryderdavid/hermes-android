// An Antigravity worker's confirmed identity and its own reported plan, as
// the real gateway (hermes-agent 548eb13f5b) emits them, consumed live, on
// reconnect, and on a history-only reopen with a fresh controller.
//
// The fixture is the exact payload lifecycle of
// tests/tools/test_antigravity_outcome_identity.py; see its `_provenance`.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/agent_thread.dart';
import 'package:hermes_android/core/screens/thread_screen.dart';
import 'package:hermes_android/core/services/agent_threads_controller.dart';
import 'package:hermes_android/core/services/thread_wire.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/utils/thread_worker_identity.dart';
import 'package:hermes_android/core/widgets/activity_row.dart';
import 'package:hermes_android/core/widgets/thread_cards.dart';
import 'package:hermes_android/core/widgets/thread_worker_header.dart';
import 'package:hermes_android/core/widgets/thread_worker_plan.dart';
import 'package:hermes_android/l10n/app_localizations.dart';

import 'support/fake_threads_gateway.dart';
import 'support/thread_chat_harness.dart';

const _fixturePath =
    'test/fixtures/antigravity_outcome_identity_lifecycle.json';

final Map<String, dynamic> _fixture =
    jsonDecode(File(_fixturePath).readAsStringSync()) as Map<String, dynamic>;

List<Map<String, dynamic>> get _events => [
  for (final event in _fixture['events'] as List)
    Map<String, dynamic>.from(event as Map),
];

List<Map<String, dynamic>> get _rosterRows => [
  for (final row in _fixture['roster_rows'] as List)
    Map<String, dynamic>.from(row as Map),
];

Map<String, dynamic> get _completionMetadata =>
    Map<String, dynamic>.from(_fixture['completion_display_metadata'] as Map);

const _steps = [
  AgentThreadPlanStep(text: 'Inspect repo', rawStatus: 'done'),
  AgentThreadPlanStep(text: 'Harden checks', rawStatus: 'in_progress'),
];
const _identity = 'Antigravity · gemini-4-carbon · medium';
const _planNote = 'plan: [done] Inspect repo; [in_progress] Harden checks';

String get _subagentId => _events.first['payload']['subagent_id'] as String;

/// The same lifecycle without any `plan` (a worker that never planned, or a
/// gateway before the plan was additive).
List<Map<String, dynamic>> _withoutPlan(List<Map<String, dynamic>> events) => [
  for (final event in events)
    {
      'type': event['type'],
      'payload': Map<String, dynamic>.from(event['payload'] as Map)
        ..remove('plan'),
    },
];

void _replay(
  AgentThreadsController threads,
  Iterable<Map<String, dynamic>> events,
) {
  for (final event in events) {
    threads.applyEvent(
      event['type'] as String,
      Map<String, dynamic>.from(event['payload'] as Map),
    );
  }
}

ThreadRosterSnapshot _roster(Map<String, dynamic> row) =>
    ThreadRosterSnapshot.parse({
      'subagents': [row],
    });

// A live tail as the gateway's delegation_live_log writes it, including the
// worker's `plan` line (which must not become a second plan in the page).
const _tail =
    '''
16:02:50 user     | kickoff: use-steps then reply
16:02:51 tool     | -> update_steps({"steps": 2})
16:02:51 result   | update_steps ok 0.0s: {}
16:02:51 plan     | $_planNote
16:02:52 tool     | -> antigravity.other(status=completed)
''';

Future<AgentThreadsController> _pumpScreen(
  WidgetTester tester, {
  required FakeThreadsGateway gateway,
  void Function(AgentThreadsController threads)? before,
}) async {
  final threads = AgentThreadsController(gateway: gateway);
  addTearDown(threads.dispose);
  await threads.seed();
  before?.call(threads);
  await tester.pumpWidget(
    MaterialApp(
      theme: hermesTheme(Brightness.light),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: ThreadScreen(
        threads: threads,
        threadId: _subagentId,
        chatTitle: 'Release 3.2 planning',
        loadHistory: (id, {required limit, required offset}) async => const [],
      ),
    ),
  );
  await threadFrames(tester);
  addTearDown(() => tester.pumpWidget(const SizedBox.shrink()));
  return threads;
}

String _identityText(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(ThreadWorkerIdentityRow.textKey)).data!;

void _expectPlanCard(WidgetTester tester) {
  expect(find.byKey(ThreadWorkerPlanCard.cardKey), findsOneWidget);
  expect(find.text('Worker plan'), findsOneWidget);
  expect(
    tester.widget<Text>(find.byKey(ThreadWorkerPlanCard.progressKey)).data,
    '1 of 2 done',
  );
  expect(
    find.descendant(
      of: find.byKey(ThreadWorkerPlanCard.cardKey),
      matching: find.text('Inspect repo', findRichText: true),
    ),
    findsOneWidget,
  );
  expect(
    find.descendant(
      of: find.byKey(ThreadWorkerPlanCard.cardKey),
      matching: find.text('Harden checks', findRichText: true),
    ),
    findsOneWidget,
  );
  // One plan: the gateway's one-line note is not rendered beside it.
  expect(find.textContaining('plan: [', findRichText: true), findsNothing);
}

void main() {
  group('real gateway payloads', () {
    test('progress, roster and completion carry the same confirmed runtime '
        'and structured plan; nothing before the ACP session confirms', () {
      final parsed = [
        for (final event in _events)
          ThreadProgressEvent.parse(
            event['type'] as String,
            Map<String, dynamic>.from(event['payload'] as Map),
          ),
      ];
      final spawn = parsed.first!;
      expect(spawn.type, ThreadEventType.spawnRequested);
      expect(spawn.runtime, isNull);
      expect(spawn.plan, isNull);

      final planned = parsed.whereType<ThreadProgressEvent>().where(
        (event) => event.plan != null,
      );
      // The plan rides one progress event and the completion.
      expect(planned.map((event) => event.type), [
        ThreadEventType.progress,
        ThreadEventType.complete,
      ]);
      for (final event in planned) {
        expect(event.plan, _steps);
        expect(event.runtime!.model!.value, 'gemini-4-carbon');
        expect(event.runtime!.model!.confirmed, isTrue);
        expect(event.runtime!.effort!.state, 'acknowledged');
      }
      expect(planned.first.text, _planNote);

      final rows = [for (final row in _rosterRows) ThreadRosterRow.parse(row)!];
      // The first row predates the ACP confirmation: agent only.
      expect(rows.first.runtime!.agent, 'antigravity');
      expect(rows.first.runtime!.model, isNull);
      expect(rows.first.plan, isNull);
      expect(rows.last.plan, _steps);
      expect(rows.last.runtime!.model!.confirmed, isTrue);
    });

    test('the stored completion annotation replays runtime and plan', () {
      final report = ThreadReportAnnotation.classify(
        content: '[ASYNC DELEGATION COMPLETE — deleg_1]\nStatus: completed',
        displayKind: 'async_delegation_complete',
        displayMetadata: jsonEncode(_completionMetadata),
      )!;
      final entry = report.entries.single;
      expect(entry.subagentId, _subagentId);
      expect(entry.plan, _steps);
      expect(entry.runtime!.agent, 'antigravity');
      expect(entry.runtime!.model!.value, 'gemini-4-carbon');
      expect(entry.runtime!.effort!.value, 'medium');
    });

    test('a plan is read as sent and bounded; junk is no plan', () {
      expect(parseThreadPlan(null), isNull);
      expect(parseThreadPlan(const []), isNull);
      expect(parseThreadPlan('plan: [done] x'), isNull);
      expect(
        parseThreadPlan([
          {'status': 'done'},
          'not a step',
          {'status': 'Blocked', 'text': '  Wait\n for CI  '},
          {'text': 'No status'},
        ]),
        const [
          AgentThreadPlanStep(text: 'Wait for CI', rawStatus: 'blocked'),
          AgentThreadPlanStep(text: 'No status', rawStatus: ''),
        ],
      );
      expect(
        parseThreadPlan([
          for (var i = 0; i < 80; i++) {'status': 'pending', 'text': 's$i'},
        ])!.length,
        kMaxThreadPlanSteps,
      );
      expect(
        const AgentThreadPlanStep(text: 'a', rawStatus: 'completed').status,
        AgentThreadPlanStepStatus.done,
      );
    });
  });

  group('controller', () {
    test('live: the plan arrives with its progress event, survives later '
        'progress and the completion, with the confirmed identity', () {
      final threads = AgentThreadsController();
      addTearDown(threads.dispose);
      final events = _events;
      final planAt = events.indexWhere(
        (event) => (event['payload'] as Map).containsKey('plan'),
      );
      _replay(threads, events.take(planAt));
      expect(threads.thread(_subagentId)!.plan, isNull);

      _replay(threads, [events[planAt]]);
      final running = threads.thread(_subagentId)!;
      expect(running.state, AgentThreadState.running);
      expect(running.plan, _steps);

      _replay(threads, events.skip(planAt + 1));
      final done = threads.thread(_subagentId)!;
      expect(done.state, AgentThreadState.done);
      expect(done.plan, _steps);
      final identity = threadWorkerIdentity(done)!;
      expect(identity.agentName, 'Antigravity');
      expect(identity.model, 'gemini-4-carbon');
      expect(identity.modelProvenance, ThreadModelProvenance.confirmed);
      expect(identity.effortProvenance, ThreadEffortProvenance.acknowledged);
    });

    test('reconnect: the roster seeds the plan; a row without one keeps it; '
        'a continued run starts without the old plan', () async {
      final gateway = FakeThreadsGateway(support: ThreadSupport.full)
        ..roster = _roster(_rosterRows.last);
      final threads = AgentThreadsController(gateway: gateway);
      addTearDown(threads.dispose);
      await threads.seed();
      expect(threads.thread(_subagentId)!.plan, _steps);
      expect(
        threadWorkerIdentity(threads.thread(_subagentId)!)!.model,
        'gemini-4-carbon',
      );

      gateway.roster = _roster(_rosterRows.first);
      await threads.seed();
      expect(threads.thread(_subagentId)!.plan, _steps);

      _replay(threads, [_events.last]);
      expect(threads.thread(_subagentId)!.state, AgentThreadState.done);
      threads.applyEvent(ThreadEventType.start, {
        'subagent_id': _subagentId,
        'goal': 'use-steps then reply',
      });
      expect(threads.thread(_subagentId)!.plan, isNull);
    });

    test('no plan reported: no plan, identity unchanged', () {
      final threads = AgentThreadsController();
      addTearDown(threads.dispose);
      _replay(threads, _withoutPlan(_events));
      final done = threads.thread(_subagentId)!;
      expect(done.plan, isNull);
      expect(threadWorkerIdentity(done)!.model, 'gemini-4-carbon');
    });

    test('a fresh controller learns runtime and plan from the stored '
        'report, filling only what a known thread lacks', () {
      final report = ThreadReportAnnotation.classify(
        content: '',
        displayKind: 'async_delegation_complete',
        displayMetadata: _completionMetadata,
      )!.entries.single;
      final fresh = AgentThreadsController();
      addTearDown(fresh.dispose);
      fresh.rememberFinished(
        id: report.subagentId!,
        goal: report.goal,
        status: report.status,
        runtime: report.runtime,
        plan: report.plan,
      );
      final remembered = fresh.thread(_subagentId)!;
      expect(remembered.plan, _steps);
      expect(threadWorkerIdentity(remembered)!.model, 'gemini-4-carbon');

      final live = AgentThreadsController();
      addTearDown(live.dispose);
      _replay(live, _withoutPlan(_events));
      live.rememberFinished(
        id: _subagentId,
        runtime: report.runtime,
        plan: const [AgentThreadPlanStep(text: 'Other', rawStatus: 'done')],
      );
      // Finished without a plan of its own: the stored one fills the gap.
      expect(live.thread(_subagentId)!.plan!.single.text, 'Other');

      // A plan the events reported is never replaced by a stored one.
      final planned = AgentThreadsController();
      addTearDown(planned.dispose);
      _replay(planned, _events);
      planned.rememberFinished(
        id: _subagentId,
        plan: const [AgentThreadPlanStep(text: 'Other', rawStatus: 'done')],
      );
      expect(planned.thread(_subagentId)!.plan, _steps);
    });
  });

  group('worker page', () {
    testWidgets('live: identity row, then the plan above the folded tool '
        'activity; the tail\'s plan line is not repeated', (tester) async {
      final gateway = FakeThreadsGateway(support: ThreadSupport.full)
        ..roster = _roster(_rosterRows.first)
        ..tailSnapshot = const ThreadTailSnapshot(available: true, text: _tail);
      final threads = await _pumpScreen(tester, gateway: gateway);
      // Before the worker plans: no card, nothing invented.
      expect(find.byKey(ThreadWorkerPlanCard.cardKey), findsNothing);

      final events = _events;
      final planAt = events.indexWhere(
        (event) => (event['payload'] as Map).containsKey('plan'),
      );
      _replay(threads, events.take(planAt + 1));
      await threadFrames(tester);

      expect(_identityText(tester), _identity);
      _expectPlanCard(tester);
      // The coordinator's identity never stands in for the worker's.
      expect(find.textContaining('claude', findRichText: true), findsNothing);
      final identity = tester.getRect(
        find.byKey(ThreadWorkerIdentityRow.rowKey),
      );
      final plan = tester.getRect(find.byKey(ThreadWorkerPlanCard.cardKey));
      final firstActivity = tester.getRect(find.byType(ActivityRow).first);
      expect(plan.top, greaterThanOrEqualTo(identity.bottom));
      expect(firstActivity.top, greaterThanOrEqualTo(plan.bottom));

      // The completion keeps the plan and the identity.
      _replay(threads, events.skip(planAt + 1));
      await threadFrames(tester);
      expect(_identityText(tester), _identity);
      _expectPlanCard(tester);
    });

    testWidgets('reconnect: a fresh roster row shows the plan', (tester) async {
      final gateway = FakeThreadsGateway(support: ThreadSupport.full)
        ..roster = _roster(_rosterRows.last)
        ..tailSnapshot = const ThreadTailSnapshot(available: true, text: _tail);
      await _pumpScreen(tester, gateway: gateway);
      expect(_identityText(tester), _identity);
      _expectPlanCard(tester);
    });

    testWidgets('no plan: no card, identity and activity as before', (
      tester,
    ) async {
      final gateway = FakeThreadsGateway(support: ThreadSupport.full)
        ..roster = _roster(_rosterRows.first)
        ..tailSnapshot = const ThreadTailSnapshot(available: true, text: _tail);
      final threads = await _pumpScreen(tester, gateway: gateway);
      _replay(threads, _withoutPlan(_events));
      await threadFrames(tester);
      expect(find.byKey(ThreadWorkerPlanCard.cardKey), findsNothing);
      expect(find.text('Worker plan'), findsNothing);
      expect(_identityText(tester), _identity);
    });

    testWidgets('a long plan shows its first steps until opened', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        MaterialApp(
          theme: hermesTheme(Brightness.light),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: _Toggle(
              steps: [
                const AgentThreadPlanStep(text: 'One', rawStatus: 'done'),
                const AgentThreadPlanStep(
                  text: 'Two',
                  rawStatus: 'in_progress',
                ),
                const AgentThreadPlanStep(text: 'Three', rawStatus: 'blocked'),
                for (var i = 4; i <= 7; i++)
                  AgentThreadPlanStep(text: 'Step $i', rawStatus: 'pending'),
              ],
            ),
          ),
        ),
      );
      expect(find.byKey(ThreadWorkerPlanCard.stepKey(4)), findsOneWidget);
      expect(find.byKey(ThreadWorkerPlanCard.stepKey(5)), findsNothing);
      expect(find.text('Show all 7 steps'), findsOneWidget);
      // Status words are spoken with each step; unknown ones as sent.
      expect(find.bySemanticsLabel('Two, In progress'), findsOneWidget);
      expect(find.bySemanticsLabel('Three, blocked'), findsOneWidget);
      expect(find.bySemanticsLabel('Worker plan, 1 of 7 done'), findsOneWidget);

      await tester.tap(find.byKey(ThreadWorkerPlanCard.toggleKey));
      await tester.pump();
      expect(find.byKey(ThreadWorkerPlanCard.stepKey(6)), findsOneWidget);
      expect(find.text('Show fewer steps'), findsOneWidget);
      semantics.dispose();
    });
  });

  group('history-only reopen', () {
    List<Map<String, dynamic>> history(Map<String, dynamic> metadata) => [
      {'id': 1, 'role': 'user', 'content': 'Harden the checks'},
      {
        'id': 2,
        'role': 'user',
        'content':
            '[ASYNC DELEGATION COMPLETE — deleg_1]\n'
            'Original goal: use-steps then reply\n'
            'Status: completed   Duration: 3.68s\n'
            '--- RESULT ---\n'
            'ok',
        'display_kind': 'async_delegation_complete',
        'display_metadata': metadata,
      },
      {'id': 3, 'role': 'assistant', 'content': 'The worker finished.'},
    ];

    testWidgets('a fresh controller opens the reported worker with its '
        'confirmed identity and last plan', (tester) async {
      // Nothing live: the roster is empty and no event arrives.
      await pumpThreadChat(
        tester,
        gateway: FakeThreadsGateway(support: ThreadSupport.full),
        messages: history(_completionMetadata),
      );
      expect(find.byType(ThreadReportCard), findsOneWidget);

      await tester.tap(find.text('Open thread'));
      await threadFrames(tester);
      expect(find.byType(ThreadScreen), findsOneWidget);
      expect(_identityText(tester), _identity);
      _expectPlanCard(tester);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('a stored report without plan or runtime opens without '
        'either', (tester) async {
      final metadata = _completionMetadata;
      metadata['threads'] = [
        for (final row in metadata['threads'] as List)
          Map<String, dynamic>.from(row as Map)
            ..remove('plan')
            ..remove('runtime'),
      ];
      await pumpThreadChat(
        tester,
        gateway: FakeThreadsGateway(support: ThreadSupport.full),
        messages: history(metadata),
      );
      await tester.tap(find.text('Open thread'));
      await threadFrames(tester);
      expect(find.byType(ThreadScreen), findsOneWidget);
      expect(find.byKey(ThreadWorkerPlanCard.cardKey), findsNothing);
      expect(find.byKey(ThreadWorkerIdentityRow.rowKey), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });
}

class _Toggle extends StatefulWidget {
  const _Toggle({required this.steps});
  final List<AgentThreadPlanStep> steps;

  @override
  State<_Toggle> createState() => _ToggleState();
}

class _ToggleState extends State<_Toggle> {
  bool expanded = false;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    child: ThreadWorkerPlanCard(
      steps: widget.steps,
      expanded: expanded,
      onToggle: () => setState(() => expanded = !expanded),
    ),
  );
}
