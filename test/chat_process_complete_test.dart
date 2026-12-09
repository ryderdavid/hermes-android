import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/screens/chat_screen.dart';
import 'package:hermes_android/core/services/agent_threads_controller.dart';
import 'package:hermes_android/core/services/thread_wire.dart';
import 'package:hermes_android/core/widgets/markdown_code_block.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_threads_gateway.dart';
import 'support/thread_chat_harness.dart';

/// What the gateway stores for a background-process completion turn
/// (`tui_gateway/session_notifications.py` `_notif_dispatch_completions`):
/// the model-facing report as a `user` row, typed `process_complete`, with a
/// compact title in `display_metadata.display_text`.
const _report =
    '[IMPORTANT: Background process proc_ab378c44ad72 completed normally '
    '(exit code 0). Started by subagent sa-0-5b969348 of delegation '
    'deleg_b2df0c58. Task: "Fix and test Hermes failed-turn UX"\n'
    'Command: cd apps/desktop && npx vitest run src/lib/chat-messages.test.ts\n'
    'Output: Tests  1 passed | 86 skipped (87)\ntsc_exit=0 ]';
const _title =
    'Background Process Finished: cd apps/desktop && npx vitest run '
    'src/lib/chat-messages.test.ts';
const _followUp = 'The desktop tests pass; tsc is clean.';

Map<String, dynamic> _processRow({
  int id = 3,
  String content = _report,
  Object? metadata = const {'display_text': _title},
}) => {
  'id': id,
  'role': 'user',
  'content': content,
  'display_kind': 'process_complete',
  'display_metadata': ?metadata,
};

List<String> _bubbles(WidgetTester tester) => tester
    .widgetList<MessageBubble>(find.byType(MessageBubble))
    .map((bubble) => '${bubble.isUser ? 'user' : 'bot'}:${bubble.content}')
    .toList();

Object? _retryPrompt(WidgetTester tester, String reply) => tester
    .widgetList<MessageBubble>(find.byType(MessageBubble))
    .singleWhere((bubble) => bubble.content == reply)
    .metadata['_retry_prompt'];

Finder _processRowFinder([int id = 3]) =>
    find.byKey(ValueKey<String>('process-complete:message:$id'));

Finder _bubble(String content) => find.byWidgetPredicate(
  (widget) => widget is MessageBubble && widget.content == content,
);

/// Opens [content]'s action sheet and reads whether it offers Regenerate,
/// then closes the sheet.
Future<bool> _offersRegenerate(WidgetTester tester, String content) async {
  final target = find.descendant(
    of: _bubble(content),
    matching: find.text(content),
  );
  // Prose selects in place on this base. Open the sheet from the selection
  // toolbar, not by long pressing the sender label or bubble padding.
  await tester.ensureVisible(target);
  await tester.pump();
  final rect = tester.getRect(target);
  await tester.longPressAt(rect.topLeft + const Offset(8, 8));
  await threadFrames(tester);
  await tester.tap(find.text('Message actions'));
  await threadFrames(tester);
  // Scoped to the sheet: the reply footer below a finished reply has its
  // own Copy.
  expect(
    find.descendant(
      of: find.byType(BottomSheet),
      matching: find.byTooltip('Copy message'),
    ),
    findsOneWidget,
  );
  final offered = find.text('Regenerate response').evaluate().isNotEmpty;
  await tester.tapAt(const Offset(10, 10));
  await threadFrames(tester);
  return offered;
}

/// The history reads of the parent chat so far.
int _parentReads(ThreadChat chat) =>
    chat.http.reads.where((id) => id == 'chat-1').length;

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({'verbose_mode': false}));

  group('background process completion', () {
    testWidgets('a stored completion is a status row, not a message from You; '
        'the Hermes follow-up stays', (tester) async {
      await pumpThreadChat(
        tester,
        messages: [
          {'id': 1, 'role': 'user', 'content': 'Run the desktop tests'},
          {'id': 2, 'role': 'assistant', 'content': 'Started them.'},
          _processRow(),
          {'id': 4, 'role': 'assistant', 'content': _followUp},
        ],
      );

      expect(_bubbles(tester), [
        'user:Run the desktop tests',
        'bot:Started them.',
        'bot:$_followUp',
      ]);
      expect(
        find.textContaining('[IMPORTANT: Background process'),
        findsNothing,
      );
      expect(find.textContaining('tsc_exit=0'), findsNothing);
      expect(_processRowFinder(), findsOneWidget);
      expect(
        find.descendant(of: _processRowFinder(), matching: find.text(_title)),
        findsOneWidget,
      );
      // The follow-up answers a gateway turn: nothing of the user's to retry
      // (Retry would otherwise resend the report as a message from You).
      expect(_retryPrompt(tester, _followUp), isNull);
    });

    testWidgets('tapping the row shows the report Hermes was sent', (
      tester,
    ) async {
      await pumpThreadChat(
        tester,
        messages: [
          _processRow(),
          {'id': 4, 'role': 'assistant', 'content': _followUp},
        ],
      );

      await tester.tap(_processRowFinder());
      await threadFrames(tester);

      expect(find.byType(BottomSheet), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.textContaining('tsc_exit=0'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text(_title),
        ),
        findsOneWidget,
      );
    });

    testWidgets('a failed process keeps its status and the follow-up', (
      tester,
    ) async {
      const failedTitle = 'Background Process Failed (exit 2): flutter test';
      await pumpThreadChat(
        tester,
        messages: [
          _processRow(
            content:
                '[IMPORTANT: Background process proc_1 exited (exit code 2).\n'
                'Command: flutter test\nOutput: Some tests failed.]',
            metadata: {'display_text': failedTitle},
          ),
          {
            'id': 4,
            'role': 'assistant',
            'content': 'Two widget tests fail; fixing them next.',
          },
        ],
      );

      expect(
        find.descendant(
          of: _processRowFinder(),
          matching: find.text(failedTitle),
        ),
        findsOneWidget,
      );
      expect(_bubbles(tester), [
        'bot:Two widget tests fail; fixing them next.',
      ]);
    });

    testWidgets('display_metadata served as JSON text, or missing, still '
        'reads as a status row', (tester) async {
      await pumpThreadChat(
        tester,
        messages: [
          _processRow(id: 3, metadata: '{"display_text": "$_title"}'),
          {'id': 4, 'role': 'assistant', 'content': 'First.'},
          _processRow(id: 5, metadata: null),
          {'id': 6, 'role': 'assistant', 'content': 'Second.'},
        ],
      );

      expect(_bubbles(tester), ['bot:First.', 'bot:Second.']);
      expect(
        find.descendant(of: _processRowFinder(3), matching: find.text(_title)),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: _processRowFinder(5),
          matching: find.text('Background process finished'),
        ),
        findsOneWidget,
      );
      expect(find.textContaining('[IMPORTANT:'), findsNothing);
    });

    testWidgets('a message the user typed that quotes a process report is '
        'still theirs', (tester) async {
      await pumpThreadChat(
        tester,
        messages: [
          {'id': 1, 'role': 'user', 'content': _report},
          {'id': 2, 'role': 'assistant', 'content': 'That run passed.'},
        ],
      );

      expect(_bubbles(tester), ['user:$_report', 'bot:That run passed.']);
      expect(_processRowFinder(1), findsNothing);
      expect(_retryPrompt(tester, 'That run passed.'), _report);
    });

    testWidgets('the sheet shows the stored report exactly, whitespace and '
        'all', (tester) async {
      const raw =
          '  [IMPORTANT: Background process proc_9 completed]\n\n'
          'Output:\n    indented line\n\n';
      await pumpThreadChat(
        tester,
        messages: [
          _processRow(content: raw),
          {'id': 4, 'role': 'assistant', 'content': _followUp},
        ],
      );

      await tester.tap(_processRowFinder());
      await threadFrames(tester);

      final block = tester.widget<MarkdownCodeBlock>(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.byType(MarkdownCodeBlock),
        ),
      );
      expect(block.code, raw);
    });

    testWidgets('an empty report after a real prompt: one row, the reply '
        'keeps no retry of the earlier prompt, and the sheet says nothing '
        'was reported', (tester) async {
      _useTallView(tester);
      await pumpThreadChat(
        tester,
        messages: [
          {'id': 1, 'role': 'user', 'content': 'Run the desktop tests'},
          {'id': 2, 'role': 'assistant', 'content': 'Started them.'},
          _processRow(content: ''),
          {'id': 4, 'role': 'assistant', 'content': _followUp},
        ],
      );

      expect(_bubbles(tester), [
        'user:Run the desktop tests',
        'bot:Started them.',
        'bot:$_followUp',
      ]);
      expect(_processRowFinder(), findsOneWidget);
      expect(_retryPrompt(tester, _followUp), isNull);
      expect(_retryPrompt(tester, 'Started them.'), 'Run the desktop tests');
      expect(await _offersRegenerate(tester, _followUp), isFalse);
      expect(await _offersRegenerate(tester, 'Started them.'), isTrue);

      await tester.tap(_processRowFinder());
      await threadFrames(tester);
      final sheet = find.byType(BottomSheet);
      expect(sheet, findsOneWidget);
      expect(
        find.descendant(
          of: sheet,
          matching: find.text('No report text was stored'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: sheet, matching: find.byType(MarkdownCodeBlock)),
        findsNothing,
      );
    });

    testWidgets('the reply to a completion offers no Regenerate; a reply to '
        "the user's quote of a report keeps it", (tester) async {
      _useTallView(tester);
      await pumpThreadChat(
        tester,
        messages: [
          _processRow(),
          {'id': 4, 'role': 'assistant', 'content': _followUp},
          {'id': 5, 'role': 'user', 'content': _report},
          {'id': 6, 'role': 'assistant', 'content': 'That run passed.'},
        ],
      );

      expect(await _offersRegenerate(tester, _followUp), isFalse);
      expect(await _offersRegenerate(tester, 'That run passed.'), isTrue);
    });

    testWidgets('a live completion in a chat with no threads shows once '
        'without reopening', (tester) async {
      final chat = await pumpThreadChat(
        tester,
        messages: [
          {'id': 1, 'role': 'user', 'content': 'Run the desktop tests'},
          {'id': 2, 'role': 'assistant', 'content': 'Started them.'},
        ],
      );
      final before = _parentReads(chat);

      // A terminal event with no process report before it (another
      // client's turn, say) is not a reason to read the history.
      chat.emit('turn.end', {});
      await tester.pump(const Duration(seconds: 3));
      await threadFrames(tester);
      expect(_parentReads(chat), before);

      chat.http.messages = [
        {'id': 1, 'role': 'user', 'content': 'Run the desktop tests'},
        {'id': 2, 'role': 'assistant', 'content': 'Started them.'},
        _processRow(),
        {'id': 4, 'role': 'assistant', 'content': _followUp},
      ];
      // What the gateway sends: the transient status line, then the turn it
      // starts to wake the agent.
      chat.emit('status.update', {'kind': 'process', 'text': _title});
      chat.emit('message.start', {});
      chat.emit('message.complete', {'text': _followUp});
      chat.emit('turn.end', {});
      await tester.pump(const Duration(seconds: 3));
      await threadFrames(tester);

      expect(_parentReads(chat), before + 1);
      expect(_bubbles(tester), [
        'user:Run the desktop tests',
        'bot:Started them.',
        'bot:$_followUp',
      ]);
      expect(_processRowFinder(), findsOneWidget);
      expect(find.textContaining('[IMPORTANT:'), findsNothing);

      // The next unrelated terminal event reads nothing more.
      chat.emit('turn.end', {});
      await tester.pump(const Duration(seconds: 3));
      await threadFrames(tester);
      expect(_parentReads(chat), before + 1);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    for (final terminal in ['message.complete', 'turn.error']) {
      testWidgets('a typed process completion still appears after $terminal '
          'when its diagnostic status is suppressed', (tester) async {
        final chat = await pumpThreadChat(
          tester,
          messages: [
            {'id': 1, 'role': 'user', 'content': 'Run the desktop tests'},
            {'id': 2, 'role': 'assistant', 'content': 'Started them.'},
          ],
        );
        final before = _parentReads(chat);
        const followUp = 'The desktop test runner exited with an error.';
        chat.http.messages = [
          {'id': 1, 'role': 'user', 'content': 'Run the desktop tests'},
          {'id': 2, 'role': 'assistant', 'content': 'Started them.'},
          _processRow(metadata: {'display_text': 'Background process failed'}),
          {'id': 4, 'role': 'assistant', 'content': followUp},
        ];
        // TUI gateway completion batches still persist and run when the
        // standalone diagnostics sink suppresses status.update. The ordinary
        // message.start frame has a turn id, but no process discriminator.
        chat.emit('message.start', {'turn_id': 'wake-1'});
        chat.emit(terminal, {'text': followUp});
        await tester.pump(const Duration(seconds: 3));
        await threadFrames(tester);

        expect(_parentReads(chat), before + 1);
        expect(_processRowFinder(), findsOneWidget);
        expect(_bubbles(tester), [
          'user:Run the desktop tests',
          'bot:Started them.',
          'bot:$followUp',
        ]);
        expect(_retryPrompt(tester, followUp), isNull);
        chat.emit('turn.end', {});
        await tester.pump(const Duration(seconds: 3));
        await threadFrames(tester);
        expect(_parentReads(chat), before + 1);
        await tester.pumpWidget(const SizedBox.shrink());
      });
    }

    testWidgets("a process ending during the user's own turn does not "
        "disturb that turn; its wake turn is read once afterwards", (
      tester,
    ) async {
      _useTallView(tester);
      final chat = await pumpThreadChat(
        tester,
        messages: [
          {'id': 1, 'role': 'user', 'content': 'Run the desktop tests'},
          {'id': 2, 'role': 'assistant', 'content': 'Started them.'},
        ],
      );

      await tester.enterText(find.byType(TextField), 'Any news?');
      await tester.tap(find.byTooltip('Send'));
      await threadFrames(tester);
      expect(chat.remote.prompts, ['Any news?']);
      final duringTurn = _parentReads(chat);

      // The status line, and the async copy of the own turn's terminal
      // frame, arrive while the own turn runs.
      chat.emit('status.update', {'kind': 'process', 'text': _title});
      chat.emit('message.start', {});
      chat.emit('message.complete', {'text': 'Still running.'});
      await tester.pump(const Duration(seconds: 3));
      await threadFrames(tester);
      expect(_parentReads(chat), duringTurn);

      chat.http.messages = [
        {'id': 1, 'role': 'user', 'content': 'Run the desktop tests'},
        {'id': 2, 'role': 'assistant', 'content': 'Started them.'},
        {'id': 3, 'role': 'user', 'content': 'Any news?'},
        {'id': 4, 'role': 'assistant', 'content': 'Still running.'},
      ];
      chat.remote.finish('Still running.');
      await tester.pump(const Duration(seconds: 3));
      await threadFrames(tester);
      expect(_bubbles(tester), [
        'user:Run the desktop tests',
        'bot:Started them.',
        'user:Any news?',
        'bot:Still running.',
      ]);
      final afterTurn = _parentReads(chat);

      // A late async copy of the own turn's terminal frame is not the wake.
      chat.emit('turn.end', {});
      await tester.pump(const Duration(seconds: 3));
      await threadFrames(tester);
      expect(_parentReads(chat), afterTurn);

      // The gateway's wake turn runs once the chat is idle.
      chat.http.messages = [
        ...chat.http.messages,
        _processRow(id: 5),
        {'id': 6, 'role': 'assistant', 'content': _followUp},
      ];
      chat.emit('message.start', {});
      chat.emit('message.complete', {'text': _followUp});
      chat.emit('turn.end', {});
      await tester.pump(const Duration(seconds: 3));
      await threadFrames(tester);

      expect(_parentReads(chat), afterTurn + 1);
      expect(_processRowFinder(5), findsOneWidget);
      expect(_bubbles(tester), [
        'user:Run the desktop tests',
        'bot:Started them.',
        'user:Any news?',
        'bot:Still running.',
        'bot:$_followUp',
      ]);
      expect(_retryPrompt(tester, _followUp), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    group('a wake that starts while the own turn is still settling', () {
      // The gateway sends its own turn's terminal frame, clears `running`
      // and at once starts the turn that reports the finished process. The
      // chat may still be settling its own turn then (a journal write, the
      // submit returning), so the wake's frames arrive while the chat still
      // counts its own turn as running.
      Future<(ThreadChat, int)> ownTurnEnded(
        WidgetTester tester, {
        required String? ownTurnId,
      }) async {
        final chat = await pumpThreadChat(
          tester,
          messages: [
            {'id': 1, 'role': 'user', 'content': 'Run the desktop tests'},
            {'id': 2, 'role': 'assistant', 'content': 'Started them.'},
          ],
        );
        await tester.enterText(find.byType(TextField), 'Any news?');
        await tester.tap(find.byTooltip('Send'));
        await threadFrames(tester);
        expect(chat.remote.prompts, ['Any news?']);
        final start = {'turn_id': ?ownTurnId};
        // Every frame of a turn reaches the async listener first, then the
        // submit's own listener (DesktopGatewayClient / WsClient order).
        chat.emit('message.start', start);
        chat.remote.emit('message.start', start);
        chat.emit('status.update', {'kind': 'process', 'text': _title});
        chat.http.messages = [
          {'id': 1, 'role': 'user', 'content': 'Run the desktop tests'},
          {'id': 2, 'role': 'assistant', 'content': 'Started them.'},
          {'id': 3, 'role': 'user', 'content': 'Any news?'},
          {'id': 4, 'role': 'assistant', 'content': 'Still running.'},
          _processRow(id: 5),
          {'id': 6, 'role': 'assistant', 'content': _followUp},
        ];
        // The own turn's terminal frame, async copy: the submit has not
        // returned yet.
        chat.emit('message.complete', {'text': 'Still running.'});
        return (chat, _parentReads(chat));
      }

      void emitWake(ThreadChat chat, {required String? turnId}) {
        chat.emit('message.start', {'turn_id': ?turnId});
        chat.emit('message.complete', {'text': _followUp});
        chat.emit('turn.end', {});
      }

      Future<void> expectWakeShown(WidgetTester tester) async {
        expect(_processRowFinder(5), findsOneWidget);
        expect(_bubbles(tester), [
          'user:Run the desktop tests',
          'bot:Started them.',
          'user:Any news?',
          'bot:Still running.',
          'bot:$_followUp',
        ]);
        expect(_retryPrompt(tester, _followUp), isNull);
      }

      testWidgets('the wake is read once, named by its turn id', (
        tester,
      ) async {
        _useTallView(tester);
        final (chat, before) = await ownTurnEnded(tester, ownTurnId: 'own-1');
        emitWake(chat, turnId: 'wake-1');
        chat.remote.finish('Still running.');
        await tester.pump(const Duration(seconds: 3));
        await threadFrames(tester);

        expect(_parentReads(chat), before + 1);
        await expectWakeShown(tester);

        // Late copies of terminal frames read nothing more.
        chat.emit('message.complete', {'text': 'Still running.'});
        chat.emit('turn.end', {});
        await tester.pump(const Duration(seconds: 3));
        await threadFrames(tester);
        expect(_parentReads(chat), before + 1);
        await tester.pumpWidget(const SizedBox.shrink());
      });

      testWidgets('an older gateway without turn ids: the start after the '
          "own turn's terminal frame is the wake", (tester) async {
        _useTallView(tester);
        final (chat, before) = await ownTurnEnded(tester, ownTurnId: null);
        emitWake(chat, turnId: null);
        chat.remote.finish('Still running.');
        await tester.pump(const Duration(seconds: 3));
        await threadFrames(tester);

        expect(_parentReads(chat), before + 1);
        await expectWakeShown(tester);
        await tester.pumpWidget(const SizedBox.shrink());
      });

      testWidgets('a wake that ends before the own turn settles is read '
          'once it has', (tester) async {
        _useTallView(tester);
        final (chat, before) = await ownTurnEnded(tester, ownTurnId: 'own-1');
        emitWake(chat, turnId: 'wake-1');
        // Longer than the refresh debounce: the chat is still busy when it
        // fires.
        await tester.pump(const Duration(seconds: 3));
        await threadFrames(tester);
        expect(_parentReads(chat), before);

        chat.remote.finish('Still running.');
        await tester.pump(const Duration(seconds: 3));
        await threadFrames(tester);
        expect(_parentReads(chat), before + 1);
        await expectWakeShown(tester);
        await tester.pumpWidget(const SizedBox.shrink());
      });

      testWidgets("a replayed start of the own turn is not the wake", (
        tester,
      ) async {
        _useTallView(tester);
        final (chat, before) = await ownTurnEnded(tester, ownTurnId: 'own-1');
        // A copy of the own turn's start and terminal frames, after its
        // terminal frame.
        chat.emit('message.start', {'turn_id': 'own-1'});
        chat.emit('message.complete', {'text': 'Still running.'});
        chat.emit('turn.end', {});
        chat.remote.finish('Still running.');
        await tester.pump(const Duration(seconds: 3));
        await threadFrames(tester);
        expect(_parentReads(chat), before);

        // The real wake still counts.
        emitWake(chat, turnId: 'wake-1');
        await tester.pump(const Duration(seconds: 3));
        await threadFrames(tester);
        expect(_parentReads(chat), before + 1);
        await expectWakeShown(tester);
        await tester.pumpWidget(const SizedBox.shrink());
      });

      testWidgets("the next own turn's start is not taken for a wake", (
        tester,
      ) async {
        final (chat, before) = await ownTurnEnded(tester, ownTurnId: 'own-1');
        chat.remote.finish('Still running.');
        await tester.pump(const Duration(seconds: 3));
        await threadFrames(tester);
        expect(_parentReads(chat), before);

        // The user sends again before the wake runs: the report is still
        // pending, and the new own turn's frames are not the wake.
        await tester.enterText(find.byType(TextField), 'And now?');
        await tester.tap(find.byTooltip('Send'));
        await threadFrames(tester);
        chat.emit('message.start', {'turn_id': 'own-2'});
        chat.remote.emit('message.start', {'turn_id': 'own-2'});
        chat.emit('message.complete', {'text': 'Nearly.'});
        chat.remote.finish('Nearly.');
        await tester.pump(const Duration(seconds: 3));
        await threadFrames(tester);
        expect(_parentReads(chat), before);
        await tester.pumpWidget(const SizedBox.shrink());
      });
    });

    testWidgets('a completion stored after a gateway turn ends shows once, as '
        'a row, after the live refresh', (tester) async {
      final chat = await pumpThreadChat(
        tester,
        gateway: FakeThreadsGateway(support: ThreadSupport.full),
        messages: [
          {'id': 1, 'role': 'user', 'content': 'Run the desktop tests'},
          {'id': 2, 'role': 'assistant', 'content': 'Started them.'},
        ],
      );
      // A thread is running, so a turn the gateway starts is re-read when it
      // ends (the screenshot's chat had one thread).
      chat.emit(ThreadEventType.start, {
        'subagent_id': 'sa-0',
        'goal': 'Fix the failed-turn UX',
        'task_index': 0,
        'task_count': 1,
      });
      await threadFrames(tester);

      chat.http.messages = [
        {'id': 1, 'role': 'user', 'content': 'Run the desktop tests'},
        {'id': 2, 'role': 'assistant', 'content': 'Started them.'},
        _processRow(),
        {'id': 4, 'role': 'assistant', 'content': _followUp},
      ];
      chat.emit('message.complete', {'text': _followUp});
      await tester.pump(const Duration(seconds: 3));
      await threadFrames(tester);

      expect(_bubbles(tester), [
        'user:Run the desktop tests',
        'bot:Started them.',
        'bot:$_followUp',
      ]);
      expect(_processRowFinder(), findsOneWidget);
      expect(find.textContaining('[IMPORTANT:'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });
}

/// A view tall enough for every row of these short chats: each finished
/// reply carries its footer, and the transcript only builds visible rows.
void _useTallView(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}
