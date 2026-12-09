// Inline approval cards in the real ChatScreen (hmy-ksqj.1, tasks 1.3–1.6):
// placement, explicit-tap-only decisions, Back and leaving send nothing,
// cancel, replay, notification answers and the reopened read-only card.
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/gateway_approval.dart';
import 'package:hermes_android/core/services/turn_notification_service.dart';
import 'package:hermes_android/core/widgets/approval_code_view.dart';
import 'package:hermes_android/core/widgets/terminal_approval_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/approval_code_corpus.dart';
import 'support/approval_turn_session.dart';
import 'support/thread_chat_harness.dart';

const _chatId = 'chat-1';
const _requestId = '1.1:srq-a';
const _command = "  Rscript -e 'print(1)'\n";

final _history = <Map<String, dynamic>>[
  {'id': 'row-1', 'role': 'user', 'content': 'Compare fuel economy'},
  {'id': 'row-2', 'role': 'assistant', 'content': 'Running a short R script.'},
];

Map<String, dynamic> _approval({
  String id = _requestId,
  List<String> choices = const ['once', 'session', 'deny'],
  Map<String, dynamic> extra = const {},
}) => {
  'server_request_id': id,
  'request_id': 'g-$id',
  'command': _command,
  'description': 'Summarizes mtcars by cylinder count.',
  'choices': choices,
  ...extra,
};

Finder get _card => find.byType(TerminalApprovalCard);
Finder _choice(GatewayApprovalChoice choice) =>
    find.byKey(TerminalApprovalCard.choiceKey(choice));

Set<String> _liveLabels(WidgetTester tester, Finder finder) {
  final labels = <String>{};
  void visit(SemanticsNode node) {
    if (node.label.isNotEmpty) labels.add(node.label);
    node.visitChildren((child) {
      visit(child);
      return true;
    });
  }

  visit(tester.getSemantics(finder));
  return labels;
}

void main() {
  late ApprovalTurnSession session;

  setUp(() {
    SharedPreferences.setMockInitialValues({'verbose_mode': false});
    session = ApprovalTurnSession();
  });

  tearDown(() {
    pendingNotificationApprovals.value = const [];
    answeredNotificationApprovals.value = const [];
  });

  Future<ThreadChat> open(WidgetTester tester) => pumpThreadChat(
    tester,
    messages: _history,
    turnApplicationSession: session,
  );

  void deliver(ThreadChat chat, Map<String, dynamic> data) {
    session.own(_chatId, data['server_request_id'] as String);
    chat.emit('approval.request', data);
  }

  Future<void> leave(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await threadFrames(tester);
  }

  testWidgets('a live request is an inline card after the newest message, '
      'with no sheet over the chat', (tester) async {
    final chat = await open(tester);
    deliver(chat, _approval());
    await threadFrames(tester);

    expect(_card, findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.byType(Dialog), findsNothing);
    expect(
      tester.getTopLeft(_card).dy,
      greaterThan(
        tester.getBottomLeft(find.text('Running a short R script.')).dy,
      ),
    );
    expect(find.text('Summarizes mtcars by cylinder count.'), findsOneWidget);
    // The card's code area is ApprovalCodeView with the command exactly as
    // received (untrimmed).
    expect(
      tester.widget<ApprovalCodeView>(find.byType(ApprovalCodeView)).source,
      _command,
    );
  });

  testWidgets('a request raised during a turn sits directly below the tool '
      'call that asked, not above the turn', (tester) async {
    // The turn runs over the remote prompt transport, so no turn session.
    final chat = await pumpThreadChat(tester, messages: _history);
    await chat.send(tester, 'Push the release branch');
    chat.remote.emit('message.delta', {'text': 'Pushing the branch now.'});
    chat.remote.emit('tool.start', {
      'tool_id': 'call-push',
      'name': 'terminal',
      'args': {'command': 'git push origin release'},
    });
    await threadFrames(tester);
    // A legacy approval on the turn's own stream (no peer-to-peer id).
    chat.remote.emit(
      'approval.request',
      _approval()..remove('server_request_id'),
    );
    await threadFrames(tester);

    expect(_card, findsOneWidget);
    final tool = find.byKey(const ValueKey<String>('activity-tool:call-push'));
    expect(tool, findsOneWidget);
    // Directly below the call's row: nothing sits between them.
    final cardTop = tester.getTopLeft(_card).dy;
    final toolBottom = tester.getBottomLeft(tool).dy;
    expect(cardTop, greaterThanOrEqualTo(toolBottom));
    expect(cardTop - toolBottom, lessThan(16));
  });

  testWidgets('an explicit tap answers that request and the outcome takes the '
      'buttons\' place', (tester) async {
    final chat = await open(tester);
    deliver(chat, _approval());
    await threadFrames(tester);
    final before = tester.getRect(_card);

    await tester.tap(_choice(GatewayApprovalChoice.once));
    await threadFrames(tester);

    expect(session.answers, [(_chatId, 'once', _requestId)]);
    expect(find.text('Approved once'), findsOneWidget);
    // The same card, in its place at the end of the chat: the outcome chip
    // stands where the buttons were and no choice is left to tap.
    expect(tester.getRect(_card).bottom, before.bottom);
    expect(
      find.descendant(
        of: _card,
        matching: find.byKey(TerminalApprovalCard.outcomeKey),
      ),
      findsOneWidget,
    );
    for (final choice in GatewayApprovalChoice.values) {
      expect(_choice(choice), findsNothing);
    }
    expect(session.answers, hasLength(1));
  });

  testWidgets('Back and leaving the chat send nothing; reopening shows the '
      'live card again', (tester) async {
    var chat = await open(tester);
    deliver(chat, _approval());
    await threadFrames(tester);

    await tester.binding.handlePopRoute();
    await threadFrames(tester);
    await leave(tester);
    expect(session.answers, isEmpty);

    // The gateway still holds the request and replays it on reopen.
    chat = await open(tester);
    chat.emit('approval.request', _approval());
    await threadFrames(tester);

    expect(_card, findsOneWidget);
    await tester.tap(_choice(GatewayApprovalChoice.session));
    await threadFrames(tester);
    expect(session.answers, [(_chatId, 'session', _requestId)]);
    expect(find.text('Approved for this session'), findsOneWidget);
  });

  testWidgets('a reopened chat shows the outcome read-only, without code, and '
      'sends nothing', (tester) async {
    final chat = await open(tester);
    deliver(chat, _approval());
    await threadFrames(tester);
    await tester.tap(_choice(GatewayApprovalChoice.deny));
    await threadFrames(tester);
    await leave(tester);

    final semantics = tester.ensureSemantics();
    await open(tester);
    await threadFrames(tester);

    expect(_card, findsOneWidget);
    expect(find.text('Denied'), findsOneWidget);
    expect(_liveLabels(tester, _card), isNot(contains('Approve once')));
    expect(_choice(GatewayApprovalChoice.once), findsNothing);
    // Compact; Show command brings back the kept summary, never the code.
    await tester.tap(find.byKey(TerminalApprovalCard.showCommandKey));
    await threadFrames(tester);
    expect(find.text('Command · 1 line'), findsOneWidget);
    expect(find.byType(ApprovalCodeView), findsNothing);
    expect(find.textContaining('print(1)'), findsNothing);
    expect(session.answers, hasLength(1));
    semantics.dispose();
  });

  testWidgets('request.cancel expires the card; nothing is ever sent for it', (
    tester,
  ) async {
    final chat = await open(tester);
    deliver(chat, _approval());
    await threadFrames(tester);

    session.settle(_chatId, _requestId);
    chat.emit('request.cancel', {
      'id': _requestId,
      'method': 'approval',
      'reason': 'timeout',
    });
    await threadFrames(tester);

    expect(find.text('Expired — not approved'), findsOneWidget);
    expect(_choice(GatewayApprovalChoice.once), findsNothing);
    expect(session.answers, isEmpty);
  });

  testWidgets('a withdrawn request reads as withdrawn', (tester) async {
    final chat = await open(tester);
    deliver(chat, _approval());
    await threadFrames(tester);

    chat.emit('request.cancel', {
      'id': _requestId,
      'method': 'approval',
      'reason': 'interrupted',
    });
    await threadFrames(tester);

    expect(find.text('Withdrawn — not approved'), findsOneWidget);
  });

  testWidgets('a send failure shows the error and offers the choices again', (
    tester,
  ) async {
    final chat = await open(tester);
    deliver(chat, _approval());
    await threadFrames(tester);

    session.failWith = StateError('socket closed');
    await tester.tap(_choice(GatewayApprovalChoice.once));
    await threadFrames(tester);

    expect(find.byKey(TerminalApprovalCard.errorKey), findsOneWidget);
    expect(find.textContaining('socket closed'), findsOneWidget);
    expect(find.text('Approved once'), findsNothing);

    session.failWith = null;
    await tester.tap(_choice(GatewayApprovalChoice.once));
    await threadFrames(tester);
    expect(find.text('Approved once'), findsOneWidget);
    expect(find.byKey(TerminalApprovalCard.errorKey), findsNothing);
  });

  testWidgets('choices wait while a send is in flight', (tester) async {
    final chat = await open(tester);
    deliver(chat, _approval());
    await threadFrames(tester);
    final release = session.hold = Completer<void>();

    await tester.tap(_choice(GatewayApprovalChoice.once));
    await threadFrames(tester);
    await tester.tap(_choice(GatewayApprovalChoice.deny));
    await threadFrames(tester);
    expect(session.answers, [(_chatId, 'once', _requestId)]);

    release.complete();
    await threadFrames(tester);
    expect(find.text('Approved once'), findsOneWidget);
  });

  testWidgets('a replay with the same id never adds a second card', (
    tester,
  ) async {
    final chat = await open(tester);
    deliver(chat, _approval());
    await threadFrames(tester);
    chat.emit('approval.request', _approval());
    chat.emit('approval.request', _approval());
    await threadFrames(tester);

    expect(_card, findsOneWidget);
  });

  testWidgets('a request this chat does not own opens no card', (tester) async {
    final chat = await open(tester);
    chat.emit('approval.request', _approval());
    await threadFrames(tester);

    expect(_card, findsNothing);
  });

  testWidgets('a thread-raised request names the thread in the parent chat '
      'and answers that request only', (tester) async {
    final chat = await open(tester);
    deliver(
      chat,
      _approval(extra: {'subagent_id': 'ci', 'goal': 'Check CI matrix'}),
    );
    await threadFrames(tester);

    expect(find.text('From thread: Check CI matrix'), findsOneWidget);
    await tester.tap(_choice(GatewayApprovalChoice.deny));
    await threadFrames(tester);
    expect(session.answers, [(_chatId, 'deny', _requestId)]);
  });

  group('code review on the real incoming wrapper (hmy-ksqj.2 in the card)', () {
    Future<List<String>> captureClipboard(WidgetTester tester) async {
      final copied = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied.add((call.arguments as Map)['text'] as String);
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      return copied;
    }

    String original(WidgetTester tester) => tester
        .widget<SelectableText>(find.byKey(const Key('approval-code-original')))
        .textSpan!
        .toPlainText();

    testWidgets('a quoted Python heredoc from approval.request offers the '
        'verified formatted view; Copy original is the received text byte '
        'for byte', (tester) async {
      final copied = await captureClipboard(tester);
      // A phone-wide chat, so the script needs reflowing to fit.
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 1600);
      addTearDown(tester.view.reset);
      // As the gateway sends it: leading blank line and indentation, a
      // trailing command and whitespace after the heredoc.
      const command =
          "\n  python3 - <<'PY'\n${pythonMockOriginal}PY\necho done  \n\n";
      final chat = await open(tester);
      deliver(chat, _approval(extra: {'command': command}));
      await threadFrames(tester);

      expect(_card, findsOneWidget);
      expect(find.text('Python formatted'), findsOneWidget);
      expect(find.byKey(const Key('approval-code-formatted')), findsOneWidget);
      final formatted = tester
          .widget<Text>(find.byKey(const Key('approval-code-formatted')))
          .textSpan!
          .toPlainText();
      expect(formatted, isNot(command));
      // The shell wrapper stays verbatim around the formatted script.
      expect(formatted, startsWith("\n  python3 - <<'PY'\n"));
      expect(formatted, endsWith('PY\necho done  \n\n'));

      final copy = find.byKey(const Key('approval-code-copy'));
      await tester.ensureVisible(copy);
      await tester.tap(copy);
      await tester.pump();
      expect(copied, [command]);

      final originalMode = find.byKey(const Key('approval-code-mode-original'));
      await tester.ensureVisible(originalMode);
      await tester.pump();
      await tester.tap(originalMode);
      await threadFrames(tester);
      expect(original(tester), command);
      // Choosing a view never answers the request.
      expect(session.answers, isEmpty);
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('conservative fallback: an unquoted heredoc, a mixed command '
        'and an unknown language show the original only', (tester) async {
      final copied = await captureClipboard(tester);
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(400, 3200);
      addTearDown(tester.view.reset);
      final chat = await open(tester);
      final commands = [
        // Unquoted heredoc: the shell would expand it.
        'python3 - <<PY\nprint(call(alpha, beta, gamma, delta, epsilon))\nPY\n',
        // Expansion inside a double-quoted -c.
        'python3 -c "print(call(\$alpha, beta, gamma, delta, epsilon, z))"',
        // Not Python or R.
        "node -e 'console.log(process.argv.slice(2).join(\" \"))' a b c",
      ];
      for (final (i, command) in commands.indexed) {
        deliver(
          chat,
          _approval(id: '1.1:srq-fallback-$i', extra: {'command': command}),
        );
        await threadFrames(tester);
      }
      expect(_card, findsNWidgets(commands.length));
      expect(find.byKey(const Key('approval-code-mode')), findsNothing);
      expect(find.byKey(const Key('approval-code-formatted')), findsNothing);
      final shown = [
        for (final element
            in find.byKey(const Key('approval-code-original')).evaluate())
          (element.widget as SelectableText).textSpan!.toPlainText(),
      ];
      expect(shown, commands);
      final copy = find.byKey(const Key('approval-code-copy')).last;
      await tester.ensureVisible(copy);
      await tester.tap(copy);
      await tester.pump();
      expect(copied, [commands.last]);
      expect(session.answers, isEmpty);
      await tester.pump(const Duration(seconds: 3));
    });
  });

  group('truthful outcomes across devices', () {
    testWidgets('resolved by another surface never claims approved or not '
        'approved', (tester) async {
      final chat = await open(tester);
      deliver(chat, _approval());
      await threadFrames(tester);

      session.settle(_chatId, _requestId);
      chat.emit('request.cancel', {
        'id': _requestId,
        'method': 'approval',
        'reason': 'resolved',
      });
      await threadFrames(tester);

      expect(
        find.text('Answered elsewhere — choice not known here'),
        findsOneWidget,
      );
      expect(find.textContaining('not approved'), findsNothing);
      expect(find.textContaining('Approved'), findsNothing);
      expect(_choice(GatewayApprovalChoice.once), findsNothing);
      expect(session.answers, isEmpty);

      // Reopened: the same truthful outcome, read-only.
      await leave(tester);
      await open(tester);
      await threadFrames(tester);
      expect(
        find.text('Answered elsewhere — choice not known here'),
        findsOneWidget,
      );
      expect(find.textContaining('not approved'), findsNothing);
    });

    testWidgets('an unknown cancel reason reads as unknown; session_closed '
        'is withdrawn, not approved', (tester) async {
      final chat = await open(tester);
      deliver(chat, _approval());
      deliver(chat, _approval(id: '1.1:srq-b'));
      await threadFrames(tester);

      chat.emit('request.cancel', {
        'id': _requestId,
        'method': 'approval',
        'reason': 'approval was handled by a plugin',
      });
      chat.emit('request.cancel', {
        'id': '1.1:srq-b',
        'method': 'approval',
        'reason': 'session_closed',
      });
      await threadFrames(tester);

      expect(find.text('Ended — outcome unknown here'), findsOneWidget);
      expect(find.text('Withdrawn — not approved'), findsOneWidget);
      expect(session.answers, isEmpty);
    });

    testWidgets('resolved while this card\'s answer is in flight: the '
        'acknowledgement decides', (tester) async {
      final chat = await open(tester);
      deliver(chat, _approval());
      await threadFrames(tester);

      final release = session.hold = Completer<void>();
      await tester.tap(_choice(GatewayApprovalChoice.once));
      await threadFrames(tester);
      // The gateway tells every viewer the request is resolved (ours won).
      chat.emit('request.cancel', {
        'id': _requestId,
        'method': 'approval',
        'reason': 'resolved',
      });
      await threadFrames(tester);
      expect(
        find.text('Answered elsewhere — choice not known here'),
        findsNothing,
      );
      release.complete();
      await threadFrames(tester);
      expect(find.text('Approved once'), findsOneWidget);
    });

    testWidgets('resolved while this card\'s answer is in flight and the send '
        'fails: outcome unknown, never "not approved"', (tester) async {
      final chat = await open(tester);
      deliver(chat, _approval());
      await threadFrames(tester);

      final release = session.hold = Completer<void>();
      session.failWith = StateError('already answered');
      await tester.tap(_choice(GatewayApprovalChoice.deny));
      await threadFrames(tester);
      chat.emit('request.cancel', {
        'id': _requestId,
        'method': 'approval',
        'reason': 'resolved',
      });
      release.complete();
      await threadFrames(tester);

      expect(find.text('Ended — outcome unknown here'), findsOneWidget);
      expect(find.text('Denied'), findsNothing);
      expect(find.textContaining('not approved'), findsNothing);
      expect(find.byKey(TerminalApprovalCard.errorKey), findsNothing);
    });
  });

  group('notification body tap reveals the card (task 1.5)', () {
    final longReply = List.filled(30, 'A later answer paragraph.').join('\n\n');

    /// Later rows reach the chat (a history read after a later turn); the
    /// card keeps its arrival slot above them.
    Future<void> laterTurn(WidgetTester tester, ThreadChat chat) async {
      chat.http.messages = [
        ..._history,
        {'id': 'row-3', 'role': 'user', 'content': 'And the next step?'},
        {'id': 'row-4', 'role': 'assistant', 'content': longReply},
      ];
      await tester.tap(find.byTooltip('Chat actions'));
      await threadFrames(tester);
      await tester.tap(find.text('Refresh'));
      await threadFrames(tester);
      await threadFrames(tester);
    }

    bool cardInView(WidgetTester tester) {
      final card = tester.getRect(_card);
      final list = tester.getRect(find.byType(ListView).first);
      return card.top >= list.top - 0.5 && card.top < list.bottom;
    }

    tearDown(() => approvalRevealRequests.value = null);

    testWidgets('after later messages, a body tap scrolls the open chat to '
        'that card and answers nothing', (tester) async {
      final chat = await open(tester);
      deliver(chat, _approval());
      await threadFrames(tester);
      await laterTurn(tester, chat);
      expect(
        _card.evaluate().isEmpty || !cardInView(tester),
        isTrue,
        reason: 'the later reply pushed the card out of view',
      );

      requestApprovalReveal(
        const ApprovalRevealRequest(
          connectionId: 'conn-1',
          sessionId: _chatId,
          requestId: _requestId,
        ),
      );
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 60));
      }

      expect(_card, findsOneWidget);
      expect(cardInView(tester), isTrue);
      // Revealing never answers: the card is still live with its choices.
      expect(session.answers, isEmpty);
      expect(_choice(GatewayApprovalChoice.once), findsOneWidget);
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.byType(Dialog), findsNothing);
      // The reveal finishes on its own (bounded settle checks).
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 150));
      }
      expect(approvalRevealRequests.value, isNull);
      expect(session.answers, isEmpty);
    });

    testWidgets('a reveal for another session or connection moves nothing', (
      tester,
    ) async {
      final chat = await open(tester);
      deliver(chat, _approval());
      await threadFrames(tester);
      await laterTurn(tester, chat);
      final controller = tester
          .widget<ListView>(find.byType(ListView).first)
          .controller!;
      final before = controller.position.pixels;

      for (final request in const [
        ApprovalRevealRequest(
          connectionId: 'conn-1',
          sessionId: 'other-chat',
          requestId: _requestId,
        ),
        ApprovalRevealRequest(
          connectionId: 'conn-2',
          sessionId: _chatId,
          requestId: _requestId,
        ),
      ]) {
        requestApprovalReveal(request);
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 60));
        }
      }
      expect(controller.position.pixels, before);
      expect(session.answers, isEmpty);
    });

    testWidgets('a cold open waits for the replayed request, then reveals it '
        'by the gateway id after a reconnect re-keyed it', (tester) async {
      var chat = await open(tester);
      deliver(chat, _approval());
      await threadFrames(tester);
      await laterTurn(tester, chat);
      final stored = chat.http.messages;
      await leave(tester);

      // The body tap lands before the chat is open.
      requestApprovalReveal(
        const ApprovalRevealRequest(
          connectionId: 'conn-1',
          sessionId: _chatId,
          requestId: _requestId,
          gatewayRequestId: 'g-$_requestId',
        ),
      );
      chat = await pumpThreadChat(
        tester,
        messages: stored,
        turnApplicationSession: session,
      );
      // The gateway replays the open request on a new transport id.
      deliver(
        chat,
        _approval(id: '1.1:srq-new', extra: {'request_id': 'g-$_requestId'}),
      );
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 60));
      }

      expect(_card, findsOneWidget);
      expect(cardInView(tester), isTrue);
      // Still above the later reply, in its original place.
      expect(
        tester.getTopLeft(_card).dy,
        lessThan(
          tester
              .getTopLeft(
                find
                    .textContaining('A later answer', skipOffstage: false)
                    .first,
              )
              .dy,
        ),
      );
      expect(session.answers, isEmpty);
      expect(_choice(GatewayApprovalChoice.once), findsOneWidget);
      await tester.pump(const Duration(seconds: 4));
    });
  });

  group('notifications', () {
    testWidgets('a notification answer the gateway acknowledged moves the '
        'card to its outcome', (tester) async {
      final chat = await open(tester);
      deliver(chat, _approval());
      await threadFrames(tester);

      session.settle(_chatId, _requestId);
      recordAnsweredNotificationApproval(
        const PendingNotificationApproval(
          connectionId: 'conn-1',
          sessionId: _chatId,
          requestId: _requestId,
          choice: 'deny',
        ),
      );
      await threadFrames(tester);

      expect(find.text('Denied'), findsOneWidget);
      expect(session.answers, isEmpty);
    });

    testWidgets('a waiting notification tap is answered through the card '
        'once it is live', (tester) async {
      addPendingNotificationApproval(
        const PendingNotificationApproval(
          connectionId: 'conn-1',
          sessionId: _chatId,
          requestId: _requestId,
          choice: 'deny',
        ),
      );
      final chat = await open(tester);
      // Not live yet: the tap waits instead of answering blind.
      expect(session.answers, isEmpty);
      expect(pendingNotificationApprovals.value, hasLength(1));

      deliver(chat, _approval());
      await threadFrames(tester);

      expect(session.answers, [(_chatId, 'deny', _requestId)]);
      expect(find.text('Denied'), findsOneWidget);
      expect(pendingNotificationApprovals.value, isEmpty);
    });

    testWidgets('a stale notification after an in-app answer sends nothing', (
      tester,
    ) async {
      final chat = await open(tester);
      deliver(chat, _approval());
      await threadFrames(tester);
      await tester.tap(_choice(GatewayApprovalChoice.once));
      await threadFrames(tester);

      addPendingNotificationApproval(
        const PendingNotificationApproval(
          connectionId: 'conn-1',
          sessionId: _chatId,
          requestId: _requestId,
          choice: 'deny',
        ),
      );
      await threadFrames(tester);

      expect(session.answers, [(_chatId, 'once', _requestId)]);
      expect(find.text('Approved once'), findsOneWidget);
      expect(pendingNotificationApprovals.value, isEmpty);
    });
  });
}
