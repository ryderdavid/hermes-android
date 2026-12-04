import 'package:flutter/material.dart';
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
import 'package:hermes_android/core/widgets/thread_cards.dart';
import 'package:hermes_android/core/widgets/thread_picker.dart';
import 'package:hermes_android/core/widgets/threads_sheet.dart';

import '../support/composer_harness.dart';
import '../support/fake_threads_gateway.dart';
import 'golden_harness.dart';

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
/// and the two-line title block, whose tap drops the thread picker.
PreferredSizeWidget _chatBar(
  BuildContext context, {
  required AgentThreadsController controller,
  required HeaderConnection connection,
}) {
  const title = 'Release 3.2 planning';
  final theme = Theme.of(context);
  final counts = controller.hasThreads
      ? threadCountsOf(controller.threads.map((thread) => thread.state))
      : null;
  void openPicker() => showThreadPicker(
    context,
    controller: controller,
    top: MediaQuery.paddingOf(context).top + ChatTitleBlock.baseToolbarHeight,
    connectionLabel: 'Home',
    onOpenThread: (_) {},
    onManage: () =>
        showThreadsSheet(context, controller: controller, onOpenThread: (_) {}),
  );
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
            counts: counts,
            onTap: counts == null ? null : openPicker,
          ),
        ),
      ],
    ),
    actions: [IconButton(onPressed: () {}, icon: const Icon(Icons.more_vert))],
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
  ThreadsStartedCard(
    threads: controller.threadsInStartOrder,
    now: _now,
    onOpenThread: (_) {},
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

    testWidgets('thread picker ${variant.name}', (tester) async {
      final controller = await _seeded(ciFailed: true);
      await pumpGolden(
        tester,
        _Chat(
          controller: controller,
          body: (_) => _coordinatorTurn(controller),
        ),
        variant: variant,
        settle: false,
      );
      await tester.tap(find.byKey(const Key('chat-title-block')));
      await _frames(tester);
      await matchGolden(tester, 'threads/thread_picker_${variant.name}.png');
      await _dispose(tester);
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
      await tester.tap(find.byKey(const Key('chat-title-block')));
      await _frames(tester);
      await tester.tap(find.byKey(const Key('thread-picker-manage')));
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
            ThreadReportCard(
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
              of: find.byType(ThreadsStartedCard),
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
  }
}
