// Inline approval cards in the real ChatScreen (hmy-ksqj.1, tasks 1.3–1.6):
// placement, explicit-tap-only decisions, Back and leaving send nothing,
// cancel, replay, notification answers and the reopened read-only card.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/gateway_approval.dart';
import 'package:hermes_android/core/services/turn_notification_service.dart';
import 'package:hermes_android/core/widgets/terminal_approval_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
    // The command is shown exactly as received.
    expect(
      find.byWidgetPredicate((w) => w is Text && w.data == _command),
      findsOneWidget,
    );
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
    expect(tester.getRect(_card), before);
    await tester.tap(_choice(GatewayApprovalChoice.deny), warnIfMissed: false);
    await threadFrames(tester);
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
    expect(find.text('Command · 1 line'), findsOneWidget);
    expect(
      find.byWidgetPredicate((w) => w is Text && w.data == _command),
      findsNothing,
    );
    expect(_liveLabels(tester, _card), isNot(contains('Allow once')));
    await tester.tap(_choice(GatewayApprovalChoice.once), warnIfMissed: false);
    await threadFrames(tester);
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
    await tester.tap(_choice(GatewayApprovalChoice.once), warnIfMissed: false);
    await threadFrames(tester);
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
