import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/chat_icons/chat_mark.dart';
import 'package:hermes_android/core/expressive/shapes.dart';
import 'package:hermes_android/core/models/approval_card_record.dart';
import 'package:hermes_android/core/models/gateway_approval.dart';
import 'package:hermes_android/core/services/approval_card_controller.dart';
import 'package:hermes_android/core/screens/chat_screen.dart';
import 'package:hermes_android/core/screens/thread_screen.dart';
import 'package:hermes_android/core/services/agent_threads_controller.dart';
import 'package:hermes_android/core/services/thread_wire.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/utils/chat_header.dart';
import 'package:hermes_android/core/widgets/chat_title_block.dart';
import 'package:hermes_android/core/widgets/floating_composer.dart';
import 'package:hermes_android/core/widgets/terminal_approval_card.dart';
import 'package:hermes_android/core/models/agent_thread.dart';
import 'package:hermes_android/core/widgets/thread_cards.dart';
import 'package:hermes_android/core/widgets/thread_model_runs.dart';
import 'package:hermes_android/core/widgets/thread_tray.dart';
import 'package:hermes_android/core/widgets/threads_sheet.dart';

import '../support/composer_harness.dart';
import '../support/fake_threads_gateway.dart';
import 'golden_harness.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

/// The coordinator-threads surfaces, drawn with the real widgets over the
/// same chat chrome `ChatScreen` builds. Thread data and the clock are fixed.
final _now = DateTime.utc(2026, 11, 11, 14, 34);
double _ago(Duration age) => _now.subtract(age).millisecondsSinceEpoch / 1000;

const _licences = 'Audit dependency licences';
const _notes = 'Draft release notes';
const _ci = 'Check CI matrix';

const _ask =
    'Plan the 3.2 release: audit our dependency licences, draft the release '
    'notes, and check the CI matrix.';

/// Three threads: one waiting on the user, one done, one running.
AgentThreadsController _controller({FakeThreadsGateway? gateway}) {
  final fake = gateway ?? FakeThreadsGateway(support: ThreadSupport.full);
  fake
    ..roster = ThreadRosterSnapshot(
      threads: [
        rosterRow(
          'licences',
          goal: _licences,
          tools: 7,
          model: 'claude-sonnet-5-5',
          startedAt: _ago(const Duration(minutes: 2)),
          question: {
            'question_id': 'q1',
            'text': 'Drop the two AGPL packages, or flag them for legal?',
          },
        ),
        rosterRow(
          'notes',
          goal: _notes,
          tools: 12,
          startedAt: _ago(const Duration(minutes: 4)),
        ),
        rosterRow(
          'ci',
          goal: _ci,
          tools: 3,
          model: 'claude-sonnet-5-5',
          startedAt: _ago(const Duration(minutes: 1)),
        ),
      ],
    )
    ..status = const DelegationStatusSnapshot(
      activeCount: 2,
      paused: false,
      maxConcurrent: 3,
      model: 'claude-sonnet-5-5',
    );
  final controller = AgentThreadsController(gateway: fake, clock: () => _now);
  addTearDown(controller.dispose);
  return controller;
}

Future<AgentThreadsController> _seeded({
  FakeThreadsGateway? gateway,
  bool ciFailed = false,
}) async {
  final controller = _controller(gateway: gateway);
  await controller.seed();
  controller.applyEvent(ThreadEventType.complete, {
    'subagent_id': 'notes',
    'goal': _notes,
    'status': 'completed',
    'tool_count': 12,
    'duration_seconds': 240.0,
  });
  if (ciFailed) {
    controller.applyEvent(ThreadEventType.complete, {
      'subagent_id': 'ci',
      'goal': _ci,
      'status': 'error',
      'tool_count': 3,
      'duration_seconds': 61.0,
    });
  }
  return controller;
}

/// The chat app bar as `ChatScreen` builds it: the connection-treated mark
/// and the title block, with no thread counts (thread-composer-tray D10).
/// Its overflow button opens the Threads sheet, as the menu's Threads does.
PreferredSizeWidget _chatBar(
  BuildContext context, {
  required AgentThreadsController controller,
  required HeaderConnection connection,
}) {
  const title = 'Release 3.2 planning';
  final theme = Theme.of(context);
  void openSheet() =>
      showThreadsSheet(context, controller: controller, onOpenThread: (_) {});
  return AppBar(
    centerTitle: false,
    titleSpacing: 0,
    toolbarHeight: ChatTitleBlock.baseToolbarHeight,
    title: Row(
      children: [
        ChatMark(
          sessionId: 'mock',
          title: title,
          letterStyle: MarkStyle.forKey('hermes-android'),
          letterLabel: 'hermes-android',
          size: 40,
          colors: connectionMarkColors(
            connection,
            theme.colorScheme,
            HermesTokens.of(context),
          ),
          motion: connection == HeaderConnection.reconnecting
              ? MarkMotion.morph
              : null,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ChatTitleBlock(
            chatName: title,
            project: 'hermes-android',
            connection: connection,
            counts: null,
          ),
        ),
      ],
    ),
    actions: [
      IconButton(
        key: const Key('golden-threads-menu'),
        onPressed: openSheet,
        icon: const Icon(HermesIcons.moreVert),
      ),
    ],
  );
}

Widget _user(String text) => MessageBubble(content: text, isUser: true);
Widget _bot(String text) => MessageBubble(content: text, isUser: false);

class _Chat extends StatelessWidget {
  const _Chat({
    required this.controller,
    required this.body,
    this.connection = HeaderConnection.normal,
  });

  final AgentThreadsController controller;
  final List<Widget> Function(BuildContext context) body;
  final HeaderConnection connection;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _chatBar(context, controller: controller, connection: connection),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: body(context),
            ),
          ),
          // The pill joined to the top of the composer (thread-composer-tray).
          Builder(
            builder: (context) {
              final summary = ThreadComposerSummary.of(
                'golden',
                controller.threadsInStartOrder,
              );
              return ThreadComposerSlot(
                child: summary.isEmpty
                    ? null
                    : ThreadComposerPill(
                        summary: summary,
                        onTap: () {},
                        onAnswer: (_) {},
                      ),
              );
            },
          ),
          ComposerHost().build(),
        ],
      ),
    );
  }
}

List<Widget> _coordinatorTurn(AgentThreadsController controller) => [
  _user(_ask),
  _bot(
    "On it. I've split this into three threads so we can keep talking "
    'while they work. What date are you aiming to publish?',
  ),
  ThreadGroupMarker(
    id: 'golden-marker',
    threads: controller.threadsInStartOrder,
    now: _now,
    onOpen: (_) {},
    onAnswer: (_) {},
  ),
  _user('Friday, and skip the Office preview work.'),
  _bot(
    "Friday it is. I've told the release-notes thread to leave the Office "
    'previews out.',
  ),
];

/// Lets the widget under test go before the binding checks for timers.
Future<void> _dispose(WidgetTester tester) =>
    tester.pumpWidget(const SizedBox.shrink());

Future<void> _frames(WidgetTester tester) async {
  for (var frame = 0; frame < 12; frame++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  setUp(ThreadSeenStore.reset);
  for (final variant in goldenMatrix) {
    for (final (state, connection, ciFailed) in [
      ('connected', HeaderConnection.normal, true),
      ('reconnecting', HeaderConnection.reconnecting, false),
      ('disconnected', HeaderConnection.disconnected, false),
    ]) {
      testWidgets('chat title block $state ${variant.name}', (tester) async {
        final controller = await _seeded(ciFailed: ciFailed);
        await pumpGolden(
          tester,
          _Chat(
            controller: controller,
            connection: connection,
            body: (_) => _coordinatorTurn(controller),
          ),
          variant: variant,
          settle: false,
        );
        await _frames(tester);
        await matchGolden(
          tester,
          'threads/chat_title_block_${state}_${variant.name}.png',
        );
        await _dispose(tester);
      });
    }

    testWidgets('chat title block no threads ${variant.name}', (tester) async {
      final controller = _controller();
      await pumpGolden(
        tester,
        _Chat(
          controller: controller,
          body: (_) => [
            _user('Friday, and skip the Office preview work.'),
            _bot("Friday it is. I'll leave the Office previews out."),
          ],
        ),
        variant: variant,
        settle: false,
      );
      await matchGolden(
        tester,
        'threads/chat_title_block_no_threads_${variant.name}.png',
      );
    });

    testWidgets('threads sheet ${variant.name}', (tester) async {
      final controller = await _seeded();
      await pumpGolden(
        tester,
        _Chat(
          controller: controller,
          body: (_) => _coordinatorTurn(controller),
        ),
        variant: variant,
        settle: false,
      );
      await tester.tap(find.byKey(const Key('golden-threads-menu')));
      await _frames(tester);
      await tester.tap(find.byKey(const Key('threads-earlier')));
      await _frames(tester);
      await matchGolden(tester, 'threads/threads_sheet_${variant.name}.png');
    });

    testWidgets('thread view ${variant.name}', (tester) async {
      final gateway = FakeThreadsGateway(support: ThreadSupport.full)
        ..tailSnapshot = const ThreadTailSnapshot(
          available: true,
          text: '''
14:32:01 user     | kickoff: List every runtime dependency with its licence. Flag anything copyleft. Exclude dev-only packages.
14:32:02 start    | Audit dependency licences
14:32:05 tool     | -> terminal({"command": "flutter pub deps --json"})
14:32:08 result   | terminal ok 3.1s: {"packages": []}
14:32:09 tool     | -> read_file({"path": "pubspec.lock"})
14:32:09 result   | read_file ok 0.2s: sdks:
14:32:12 tool     | -> web_search({"query": "pdfx_core licence"})
14:32:14 result   | web_search ok 2.4s: AGPL-3.0
14:32:20 assistant| 41 of 48 runtime packages are MIT/BSD/Apache. Two are AGPL-3.0; checking whether either ships in the release APK.
14:32:21 tool     | -> terminal({"command": "rg -l AGPL ~/.pub-cache"})
''',
        );
      final controller = await _seeded(gateway: gateway);
      // Answered: the thread runs again and takes steering.
      controller.applyEvent(ThreadEventType.question, {
        'subagent_id': 'licences',
        'question_id': 'q1',
        'status': 'answered',
        'answered_by': 'user',
        'answer': 'Flag them for legal',
      });
      await pumpGolden(
        tester,
        ThreadScreen(
          threads: controller,
          threadId: 'licences',
          chatTitle: 'Release 3.2 planning',
          loadHistory: null,
        ),
        variant: variant,
        settle: false,
      );
      await tester.enterText(
        find.byKey(const Key('thread-steer-field')),
        'Skip dev-only dependencies',
      );
      await _frames(tester);
      await matchGolden(tester, 'threads/thread_view_${variant.name}.png');
      await _dispose(tester);
    });

    // Artboard 10: a gateway with the structured transcript shows the
    // step's live card and past-tense rows (hmy-gz1l.8).
    testWidgets('thread view live ${variant.name}', (tester) async {
      const step1 = {
        'id': '1',
        'text':
            "I'll load the relevant skills and your screenshot, then set up the worktree.",
        'calls': 3,
      };
      const step2 = {
        'id': '2',
        'text': 'Setting up a worktree from the you.76 tag.',
        'calls': 2,
      };
      const step3 = {
        'id': '3',
        'text': 'Reading how messages handle long-press today',
        'calls': 3,
      };
      Map<String, dynamic> row(
        String id,
        String name,
        String done,
        Map<String, Object> step,
      ) => {
        'role': 'tool',
        'name': name,
        'tool_call_id': id,
        'purpose': done,
        'purpose_done': done,
        'step': step,
      };
      final gateway =
          FakeThreadsGateway(
              support: const ThreadSupport(
                roster: true,
                steer: true,
                messages: true,
                continueThreads: true,
                approvals: true,
                coordinatorMode: true,
                transcript: true,
              ),
            )
            ..transcriptSnapshot = ThreadTranscriptSnapshot.parse({
              'available': true,
              'messages': [
                {
                  'role': 'user',
                  'text': 'Add a long-press copy menu for my own messages.',
                },
                {'role': 'assistant', 'text': step1['text']},
                row('c1', 'skill_view', 'Read the chat rendering skill', step1),
                row('c2', 'skill_view', 'Read the fork release skill', step1),
                row(
                  'c3',
                  'vision_analyze',
                  'Looked at your screenshot of the popup',
                  step1,
                ),
                {'role': 'assistant', 'text': step2['text']},
                row('c4', 'terminal', 'Fetched from the remote', step2),
                row(
                  'c5',
                  'terminal',
                  'Created the worktree feat/user-bubble-copy',
                  step2,
                ),
                {'role': 'assistant', 'text': step3['text']},
                row('c6', 'read_file', 'Read message_bubble.dart', step3),
              ],
              'live': {
                'step': step3,
                'tools': [
                  {
                    'tool_id': 'c7',
                    'name': 'search_files',
                    'purpose': 'Searching for onLongPress',
                    'args': {'pattern': 'onLongPress'},
                    'step': step3,
                  },
                ],
              },
            });
      final controller = await _seeded(gateway: gateway);
      controller.applyEvent(ThreadEventType.question, {
        'subagent_id': 'licences',
        'question_id': 'q1',
        'status': 'answered',
        'answered_by': 'user',
        'answer': 'Flag them for legal',
      });
      // Its generated title, as the gateway sends it (hermes-agent-1ag.15).
      controller.applyEvent(ThreadEventType.tool, {
        'subagent_id': 'licences',
        'goal': _licences,
        'title': 'Long-press copy menu for your messages',
        'tool_name': 'search_files',
      });
      await pumpGolden(
        tester,
        ThreadScreen(
          threads: controller,
          threadId: 'licences',
          chatTitle: 'Release 3.2 planning',
          loadHistory: null,
        ),
        variant: variant,
        settle: false,
      );
      await _frames(tester);
      await _frames(tester);
      await matchGolden(tester, 'threads/thread_view_live_${variant.name}.png');
      await _dispose(tester);
    });

    testWidgets('thread view folded ${variant.name}', (tester) async {
      final gateway = FakeThreadsGateway(support: ThreadSupport.full)
        ..tailSnapshot = const ThreadTailSnapshot(
          available: true,
          text: '''
14:32:01 user     | kickoff: List every runtime dependency with its licence. Flag anything copyleft. Exclude dev-only packages.
14:32:02 start    | Audit dependency licences
14:32:05 tool     | -> terminal({"command": "flutter pub deps --json"})
14:32:08 result   | terminal ok 3.1s: {"packages": []}
14:32:09 tool     | -> read_file({"path": "pubspec.lock"})
14:32:09 result   | read_file ok 0.2s: sdks:
14:32:12 tool     | -> web_search({"query": "pdfx_core licence"})
14:32:14 result   | web_search ok 2.4s: AGPL-3.0
14:32:20 assistant| 41 of 48 runtime packages are MIT/BSD/Apache. Two are AGPL-3.0; checking whether either ships in the release APK.
14:32:21 tool     | -> terminal({"command": "rg -l AGPL ~/.pub-cache"})
''',
        );
      final controller = await _seeded(gateway: gateway);
      // Answered: the thread runs again and takes steering.
      controller.applyEvent(ThreadEventType.question, {
        'subagent_id': 'licences',
        'question_id': 'q1',
        'status': 'answered',
        'answered_by': 'user',
        'answer': 'Flag them for legal',
      });
      await pumpGolden(
        tester,
        ThreadScreen(
          threads: controller,
          threadId: 'licences',
          chatTitle: 'Release 3.2 planning',
          loadHistory: null,
        ),
        variant: variant,
        settle: false,
      );
      await tester.enterText(
        find.byKey(const Key('thread-steer-field')),
        'Skip dev-only dependencies',
      );
      // Reading the worker (D8): the field gives up focus and the steer bar
      // folds to one row with the draft's first line, Stop and Steer.
      FocusManager.instance.primaryFocus?.unfocus();
      await _frames(tester);
      expect(
        find.descendant(
          of: find.byKey(const Key('thread-steer-card')),
          matching: find.byKey(ComposerTextField.foldedPreviewKey),
        ),
        findsOneWidget,
      );
      await matchGolden(
        tester,
        'threads/thread_view_folded_${variant.name}.png',
      );
      await _dispose(tester);
    });

    // Artboard 32 (hmy-5zkh): which model actually answered each model CLI
    // run, with the different one opened.
    testWidgets('thread view models ${variant.name}', (tester) async {
      final gateway = FakeThreadsGateway(support: ThreadSupport.full)
        ..tailSnapshot = const ThreadTailSnapshot(
          available: true,
          text: '''
14:32:01 user     | kickoff: Review the tray code with three models.
14:32:05 tool     | -> terminal({"command": "model_cli.py run agy acp"})
14:32:20 assistant| All three reviews are in.
''',
        );
      final controller = await _seeded(gateway: gateway);
      controller.applyEvent(ThreadEventType.tool, {
        'subagent_id': 'licences',
        'tool_name': 'terminal',
        'model_runs': [
          {
            'run_id': 'acp:s1:1',
            'cli': 'agy acp',
            'requested': 'gemini-4-carbon',
            'served': ['gemini-4-carbon'],
            'served_label': 'Gemini 4 Carbon (High)',
            'source': 'conversation_db',
            'mismatch': false,
            'ok': true,
            'duration_seconds': 192.0,
          },
          {
            'run_id': 'c0d3x',
            'cli': 'codex',
            'requested': 'gpt-6.2-sol',
            'served': ['gpt-5.6-luna'],
            'source': 'api_response',
            'mismatch': true,
            'ok': true,
            'duration_seconds': 108.0,
          },
          {
            'run_id': 'acp:s2:1',
            'cli': 'agy acp',
            'requested': 'gemini-4-hydrogen',
            'served': null,
            'warnings': ['agy reported capacity limits; retried twice'],
          },
        ],
      });
      await pumpGolden(
        tester,
        ThreadScreen(
          threads: controller,
          threadId: 'licences',
          chatTitle: 'Calmer thread UI',
          loadHistory: null,
        ),
        variant: variant,
        settle: false,
      );
      await tester.tap(find.byKey(ThreadModelRunsCard.rowKey('c0d3x')));
      await _frames(tester);
      await matchGolden(
        tester,
        'threads/thread_view_models_${variant.name}.png',
      );
      await _dispose(tester);
    });

    // hmy-cjq0: the task disclosure opened, with the run details and Live.
    testWidgets('thread view task open ${variant.name}', (tester) async {
      final gateway = FakeThreadsGateway(support: ThreadSupport.full)
        ..tailSnapshot = const ThreadTailSnapshot(
          available: true,
          text: '''
14:32:01 user     | kickoff: List every runtime dependency with its licence. Flag anything copyleft. Exclude dev-only packages.
14:32:02 start    | Audit dependency licences
14:32:05 tool     | -> terminal({"command": "flutter pub deps --json"})
14:32:08 result   | terminal ok 3.1s: {"packages": []}
14:32:09 tool     | -> read_file({"path": "pubspec.lock"})
14:32:09 result   | read_file ok 0.2s: sdks:
14:32:20 assistant| 41 of 48 runtime packages are MIT/BSD/Apache. Two are AGPL-3.0; checking whether either ships in the release APK.
14:32:21 tool     | -> terminal({"command": "rg -l AGPL ~/.pub-cache"})
''',
        );
      final controller = await _seeded(gateway: gateway);
      controller.applyEvent(ThreadEventType.question, {
        'subagent_id': 'licences',
        'question_id': 'q1',
        'status': 'answered',
        'answered_by': 'user',
        'answer': 'Flag them for legal',
      });
      await pumpGolden(
        tester,
        ThreadScreen(
          threads: controller,
          threadId: 'licences',
          chatTitle: 'Release 3.2 planning',
          loadHistory: null,
        ),
        variant: variant,
        settle: false,
      );
      await tester.tap(find.byKey(const Key('thread-task-toggle')));
      await _frames(tester);
      await matchGolden(
        tester,
        'threads/thread_view_task_open_${variant.name}.png',
      );
      await _dispose(tester);
    });

    testWidgets('thread report card ${variant.name}', (tester) async {
      final controller = await _seeded();
      await pumpGolden(
        tester,
        _Chat(
          controller: controller,
          body: (_) => [
            _user('Friday, and skip the Office preview work.'),
            _bot("Friday it is. I've told the release-notes thread."),
            // Artboard 30: a batch arrives folded to one line ...
            const ThreadReportCard(
              report: ThreadReportAnnotation(
                entries: [
                  ThreadReportEntry(
                    goal: 'Post-mortem from Gemini 4 Carbon',
                    status: 'completed',
                    durationSeconds: 233,
                  ),
                  ThreadReportEntry(
                    goal: 'Post-mortem from Claude Opus 5.5',
                    status: 'completed',
                    durationSeconds: 62,
                  ),
                  ThreadReportEntry(
                    goal: 'Post-mortem from GPT-6.2 Astra',
                    status: 'completed',
                    durationSeconds: 138,
                  ),
                ],
              ),
            ),
            // ... and one opened shows its five-line summary.
            ThreadReportCard(
              initiallyOpen: true,
              report: const ThreadReportAnnotation(
                delegationId: 'deleg_1',
                entries: [
                  ThreadReportEntry(
                    subagentId: 'notes',
                    goal: _notes,
                    status: 'completed',
                    toolCount: 12,
                    durationSeconds: 240,
                    summary:
                        'Drafted `docs/releases/v3.2.0-you.1.md`: **9 '
                        'user-facing changes** grouped under Chat, Settings '
                        'and Notifications.\n'
                        '- **Needs screenshots:** 2 items before publishing.\n'
                        '- **Checks:** `flutter analyze` is clean.',
                  ),
                ],
              ),
              onOpenThread: (_) {},
              onContinue: (_, _) {},
            ),
            _bot(
              'The release notes are drafted. Two entries need screenshots; '
              'I can capture them from the emulator once the CI thread '
              'finishes.',
            ),
            const ThreadReportCard(
              report: ThreadReportAnnotation(
                entries: [
                  ThreadReportEntry(
                    goal: _ci,
                    status: 'error',
                    toolCount: 3,
                    durationSeconds: 61,
                    summary: 'gh is not installed on the runner.',
                  ),
                ],
              ),
            ),
          ],
        ),
        variant: variant,
        settle: false,
      );
      await matchGolden(
        tester,
        'threads/thread_report_card_${variant.name}.png',
      );
    });

    testWidgets('thread message card ${variant.name}', (tester) async {
      final controller = await _seeded();
      const question = ThreadMessageAnnotation(
        messageId: 'dmsg_2',
        kind: ThreadMessageKind.question,
        subagentId: 'licences',
        goal: _licences,
        questionId: 'q1',
        text:
            'Two transitive packages are AGPL-3.0 (pdfx_core, ffmpeg_lite). '
            'Should I drop them from the release build or flag them for '
            'legal?',
      );
      await pumpGolden(
        tester,
        _Chat(
          controller: controller,
          body: (_) => [
            _bot(
              "Friday it is. I've told the release-notes thread to leave "
              'the Office previews out.',
            ),
            ThreadMessageCard(
              message: const ThreadMessageAnnotation(
                messageId: 'dmsg_1',
                kind: ThreadMessageKind.update,
                subagentId: 'ci',
                goal: _ci,
                text:
                    '2 of 5 jobs fail on Android API 35: golden drift in '
                    'settings_dark_blue. Still checking the other three.',
              ),
              onOpenThread: () {},
            ),
            ThreadMessageCard(
              message: question,
              question: controller.questionRecord('licences', 'q1'),
              onOpenThread: () {},
              onReply: (_) {},
              onLetCoordinatorDecide: () {},
            ),
            const ThreadMessageCard(
              message: ThreadMessageAnnotation(
                messageId: 'dmsg_0',
                kind: ThreadMessageKind.question,
                subagentId: 'notes',
                goal: _notes,
                questionId: 'q0',
                text: 'Include the Office preview work?',
              ),
              question: ThreadQuestionRecord(
                subagentId: 'notes',
                state: ThreadQuestionState.answered,
                answer: 'No, leave it out.',
                answeredBy: ThreadAnsweredBy.user,
              ),
            ),
          ],
        ),
        variant: variant,
        settle: false,
      );
      await matchGolden(
        tester,
        'threads/thread_message_card_${variant.name}.png',
      );
    });

    testWidgets('approval card raised by a thread ${variant.name}', (
      tester,
    ) async {
      final controller = await _seeded();
      final request = GatewayApprovalRequest.fromEventData({
        'server_request_id': '1.1:srq-ci',
        'description': 'Re-run the failing Android jobs.',
        'command': 'gh run rerun 18734 --failed',
        'choices': ['once', 'session', 'always', 'deny'],
        'subagent_id': 'ci',
        'goal': _ci,
      });
      await pumpGolden(
        tester,
        _Chat(
          controller: controller,
          body: (context) => [
            ..._coordinatorTurn(controller),
            // Inline in the parent chat's transcript, naming the thread.
            TerminalApprovalCard(
              key: const Key('thread-approval-card'),
              record: ApprovalCardRecord.open(
                request,
                requestKey: '1.1:srq-ci',
                createdAt: DateTime.utc(2026, 11, 30, 12),
              ),
              command: request.command,
              phase: ApprovalCardPhase.live,
              onChoose: (_) {},
            ),
          ],
        ),
        variant: variant,
        settle: false,
      );
      // The taller floating composer leaves less list: bring the card at the
      // end of the turn into view first.
      await tester.scrollUntilVisible(
        find.byKey(const Key('thread-approval-card')),
        200,
        scrollable: find
            .ancestor(
              of: find.byType(ThreadGroupMarker),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await _frames(tester);
      // The fixture must show the inline card it is named for (the approval
      // card supersedes the legacy sheet golden).
      expect(find.byKey(const Key('thread-approval-card')), findsOneWidget);
      expect(find.byType(BottomSheet), findsNothing);
      await matchGolden(
        tester,
        'threads/approval_card_thread_${variant.name}.png',
      );
    });

    testWidgets('composer pill states ${variant.name}', (tester) async {
      ThreadSeenStore.reset();
      await pumpGolden(
        tester,
        const _PillStates(),
        variant: variant,
        settle: false,
      );
      await _frames(tester);
      await matchGolden(
        tester,
        'threads/composer_pill_states_${variant.name}.png',
      );
      await _dispose(tester);
    });

    testWidgets('threads tray mixed ${variant.name}', (tester) async {
      ThreadSeenStore.reset();
      await pumpGolden(
        tester,
        _TrayScene(threads: _mixedThreads()),
        variant: variant,
        settle: false,
      );
      await _frames(tester);
      await matchGolden(
        tester,
        'threads/threads_tray_mixed_${variant.name}.png',
      );
      await _dispose(tester);
    });

    testWidgets('threads tray eight ${variant.name}', (tester) async {
      ThreadSeenStore.reset();
      await pumpGolden(
        tester,
        _TrayScene(threads: _eightThreads()),
        variant: variant,
        settle: false,
      );
      await _frames(tester);
      await matchGolden(
        tester,
        'threads/threads_tray_eight_${variant.name}.png',
      );
      await _dispose(tester);
    });

    testWidgets('thread markers ${variant.name}', (tester) async {
      ThreadSeenStore.reset();
      ThreadGroupMarker.resetFoldChoices();
      await pumpGolden(
        tester,
        const _MarkerScene(),
        variant: variant,
        settle: false,
      );
      await tester.tap(find.byKey(ThreadGroupMarker.headerKey));
      await _frames(tester);
      await matchGolden(tester, 'threads/thread_markers_${variant.name}.png');
      await _dispose(tester);
    });
  }

  // Unfolded: the pill and the tray keep the composer's width on the chat
  // pane (D12).
  for (final variant in goldenMatrix.take(2)) {
    testWidgets('composer pill states unfolded ${variant.name}', (
      tester,
    ) async {
      await pumpGolden(
        tester,
        const _PillStates(),
        variant: variant,
        size: const Size(884, 1104),
        settle: false,
      );
      await _frames(tester);
      await matchGolden(
        tester,
        'threads/composer_pill_states_unfolded_${variant.name}.png',
      );
      await _dispose(tester);
    });

    testWidgets('thread markers unfolded ${variant.name}', (tester) async {
      ThreadGroupMarker.resetFoldChoices();
      await pumpGolden(
        tester,
        const _MarkerScene(),
        variant: variant,
        size: const Size(884, 1104),
        settle: false,
      );
      await tester.tap(find.byKey(ThreadGroupMarker.headerKey));
      await _frames(tester);
      await matchGolden(
        tester,
        'threads/thread_markers_unfolded_${variant.name}.png',
      );
      await _dispose(tester);
    });

    testWidgets('chat with threads unfolded ${variant.name}', (tester) async {
      final controller = await _seeded(ciFailed: true);
      await pumpGolden(
        tester,
        _Chat(
          controller: controller,
          body: (_) => _coordinatorTurn(controller),
        ),
        variant: variant,
        size: const Size(884, 1104),
        settle: false,
      );
      await _frames(tester);
      await matchGolden(
        tester,
        'threads/chat_with_threads_unfolded_${variant.name}.png',
      );
      await _dispose(tester);
    });

    testWidgets('threads tray unfolded ${variant.name}', (tester) async {
      ThreadSeenStore.reset();
      await pumpGolden(
        tester,
        _TrayScene(threads: _mixedThreads()),
        variant: variant,
        size: const Size(884, 1104),
        settle: false,
      );
      await _frames(tester);
      await matchGolden(
        tester,
        'threads/threads_tray_unfolded_${variant.name}.png',
      );
      await _dispose(tester);
    });
  }
}

AgentThread _t(
  String id,
  String title,
  AgentThreadState state, {
  String? question,
  List<String> options = const [],
  String? result,
  String? step,
  int calls = 0,
  Duration age = const Duration(minutes: 2),
}) => AgentThread(
  id: id,
  goal: title,
  title: title,
  state: state,
  toolCount: calls * 3,
  startedAt: _now.subtract(age),
  durationSeconds: state.isFinished ? age.inSeconds.toDouble() : null,
  pendingQuestion: question == null
      ? null
      : AgentThreadQuestion(
          questionId: 'q-$id',
          text: question,
          options: options,
        ),
  resultLine: result,
  runningPurpose: state == AgentThreadState.running ? step : null,
  step: step == null
      ? null
      : AgentThreadStep(id: '1', text: step, calls: calls),
);

/// Artboard 19: one needs you, one failed, two running.
List<AgentThread> _mixedThreads() => [
  _t(
    'copy',
    'Long-press copy menu for your messages',
    AgentThreadState.needsYou,
    question:
        'Push the branch to origin, or keep it local until you have tried it?',
    options: ['Push now', 'Keep local'],
  ),
  _t(
    'build',
    'Cut a signed Fold8 release',
    AgentThreadState.failed,
    result: 'Signing key not found in the release keystore',
  ),
  _t(
    'tests',
    'Run the widget tests on the copy pill',
    AgentThreadState.running,
    step: 'Running the bubble tests',
    calls: 3,
    age: const Duration(minutes: 3),
  ),
  _t(
    'notes',
    'Write the you.82 release notes',
    AgentThreadState.running,
    step: 'Reading the commits since you.81',
    calls: 2,
    age: const Duration(seconds: 41),
  ),
];

/// Artboard 22: eight threads.
List<AgentThread> _eightThreads() => [
  ..._mixedThreads().take(2),
  _t(
    'key',
    'Rotate the Fold8 signing key',
    AgentThreadState.needsYou,
    question: 'Which keystore: release or upload?',
  ),
  ..._mixedThreads().skip(2),
  _t(
    'goldens',
    'Regenerate the thread goldens',
    AgentThreadState.running,
    step: 'Updating 72 golden images',
    calls: 2,
  ),
  _t(
    'bug',
    'Trace the cover-screen keyboard bug',
    AgentThreadState.running,
    step: 'Reading MainActivity.kt',
    calls: 1,
    age: const Duration(minutes: 5),
  ),
  _t(
    'upstream',
    'Check upstream for new commits',
    AgentThreadState.done,
    result: 'Upstream has 3 new commits; no conflicts',
    age: const Duration(seconds: 58),
  ),
];

/// Every thread first seen running, so ended ones are news.
ThreadComposerSummary _fresh(String chat, List<AgentThread> threads) {
  ThreadSeenStore.observe(chat, [
    for (final thread in threads)
      AgentThread(id: thread.id, goal: '', state: AgentThreadState.running),
  ]);
  return ThreadComposerSummary.of(chat, threads);
}

/// Artboard 18: the pill in each state, each over a composer.
class _PillStates extends StatelessWidget {
  const _PillStates();

  @override
  Widget build(BuildContext context) {
    final states = <(String, List<AgentThread>)>[
      (
        'running',
        [
          _t(
            'a',
            'Write the notes',
            AgentThreadState.running,
            step: 'Reading notes',
            calls: 1,
          ),
          _t(
            'b',
            'Cut a build',
            AgentThreadState.running,
            step: 'Signing the APK',
            calls: 1,
          ),
          _t(
            'c',
            'Run the tests',
            AgentThreadState.running,
            step: 'Running the bubble tests',
            calls: 1,
          ),
        ],
      ),
      (
        'needs',
        [
          _t(
            'q',
            'Long-press copy menu',
            AgentThreadState.needsYou,
            question: 'Push to origin, or keep it local?',
          ),
          _t('d', 'Cut a build', AgentThreadState.running, calls: 1),
          _t('e', 'Run the tests', AgentThreadState.running, calls: 1),
        ],
      ),
      (
        'failed',
        [
          _t(
            'f',
            'Cut a signed Fold8 release',
            AgentThreadState.failed,
            result: 'Release build: signing key not found',
          ),
          _t('g', 'Run the tests', AgentThreadState.running, calls: 1),
        ],
      ),
      (
        'done',
        [
          _t(
            'h',
            'Write the notes',
            AgentThreadState.done,
            result: 'Notes written',
          ),
          _t(
            'i',
            'Cut a build',
            AgentThreadState.done,
            result: 'Built and signed you.82; tests pass',
          ),
        ],
      ),
      ('eight', _eightThreads()),
    ];
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 12),
          children: [
            for (final (name, threads) in states) ...[
              ThreadComposerPill(
                summary: _fresh('pill-$name', threads),
                onTap: () {},
                onAnswer: (_) {},
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 14),
                child: Container(
                  height: 48,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Artboards 19 and 22: the tray raised over the composer.
class _TrayScene extends StatelessWidget {
  const _TrayScene({required this.threads});

  final List<AgentThread> threads;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          const Spacer(),
          ThreadComposerSlot(
            child: ThreadComposerTray(
              summary: _fresh('tray', threads),
              finished: [
                _t(
                  'done1',
                  'Trace the cover-screen bug',
                  AgentThreadState.done,
                  result: 'Found the inset bug',
                ),
              ],
              now: _now,
              onClose: () {},
              onOpen: (_) {},
              onAnswer: (_) {},
              onReply: (_, _) {},
              onRetry: (_) {},
              onExpand: () {},
            ),
          ),
          ComposerHost().build(),
        ],
      ),
    );
  }
}

/// Artboards 20 and 24: a single marker in each state, and a grouped one.
class _MarkerScene extends StatelessWidget {
  const _MarkerScene();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 8),
          children: [
            for (final thread in [
              _mixedThreads()[0],
              _mixedThreads()[1],
              _mixedThreads()[2],
              _t(
                'stop',
                'Trace the cover-screen bug',
                AgentThreadState.stopped,
                age: const Duration(minutes: 4, seconds: 2),
              ),
            ])
              ThreadMarker(
                thread: thread,
                now: _now,
                onOpen: () {},
                onAnswer: () {},
              ),
            const SizedBox(height: 8),
            ThreadGroupMarker(
              id: 'eight',
              threads: _eightThreads(),
              now: _now,
              onOpen: (_) {},
              onAnswer: (_) {},
              onRetry: (_) {},
            ),
          ],
        ),
      ),
    );
  }
}
