import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:hermes_android/core/screens/chat_screen.dart';
import 'package:hermes_android/core/services/approval_notice.dart';
import 'package:hermes_android/core/services/connection_manager.dart';
import 'package:hermes_android/core/widgets/approval_notice.dart';
import 'package:hermes_android/core/widgets/gateway_clarify_card.dart';
import 'package:hermes_android/core/widgets/gateway_secret_card.dart';
import 'package:hermes_android/core/services/desktop_gateway_client.dart';
import 'package:hermes_android/core/services/gateway_turn_application_controller.dart';
import 'package:hermes_android/core/services/gateway_turn_coordinator.dart';
import 'package:hermes_android/core/services/gateway_turn_recovery.dart';
import 'package:hermes_android/core/services/ws_client.dart';
import 'package:hermes_android/l10n/app_localizations.dart';

import 'support/fake_voice_composer_adapter.dart';

/// Mimics the production transport's batch-clarify behaviour: locking one
/// answer emits `clarify.remaining` before the response future completes
/// (see `DesktopGatewayClient.respondToClarify`).
class _BatchClarifySession implements GatewayTurnApplicationSession {
  @override
  bool get hasActiveTurn => false;

  @override
  Object addTurnActivityListener(void Function() listener) => Object();

  @override
  void removeTurnActivityListener(Object token) {}

  _BatchClarifySession(this.emit);

  final void Function(StreamEvent event) emit;
  final Map<String, Set<String>> _open = {};
  final List<({String requestId, String? questionId, String answer})> answers =
      [];
  final List<String> approvalAnswers = [];
  final Set<String> _expiredRequests = {};
  Completer<void>? _heldLock;

  void openBatch(String requestId, List<String> qids) {
    _open[requestId] = qids.toSet();
  }

  /// Leaves the next answer's `clarify.lock` in flight so a test can interleave
  /// a cancellation (and the gateway's late `status: expired` response) with it.
  void holdNextLock() => _heldLock = Completer<void>();

  void releaseHeldLock() => _heldLock?.complete();

  /// Resolves a held lock the way `DesktopGatewayClient.respondToClarify` does
  /// when the lock comes back `status: expired`: the answered question is gone,
  /// so the request reports an empty remaining set before the send returns.
  void expireHeldLock(String requestId) {
    _expiredRequests.add(requestId);
    _heldLock?.complete();
  }

  @override
  Future<bool> tryRespondToClarify({
    required String requestId,
    required String answer,
    String? questionId,
  }) async {
    answers.add((requestId: requestId, questionId: questionId, answer: answer));
    final held = _heldLock;
    if (held != null) {
      await held.future;
      _heldLock = null;
    }
    final remaining = _open[requestId];
    if (_expiredRequests.remove(requestId)) {
      remaining?.clear();
      emit(
        StreamEvent(
          type: 'clarify.remaining',
          data: {'id': requestId, 'remaining': <String>[]},
        ),
      );
      return true;
    }
    if (remaining != null && questionId != null) {
      remaining.remove(questionId);
      emit(
        StreamEvent(
          type: 'clarify.remaining',
          data: {'id': requestId, 'remaining': remaining.toList()},
        ),
      );
    }
    return true;
  }

  @override
  Object setAsyncEventListener(
    String localSessionId,
    DesktopAsyncEventCallback listener,
  ) => Object();

  @override
  void removeAsyncEventListener(String localSessionId, Object registration) {}

  @override
  Object setTurnSettledListener(
    String localSessionId,
    GatewayTurnSettledCallback listener,
  ) => Object();

  @override
  void removeTurnSettledListener(String localSessionId, Object registration) {}

  @override
  Object setSessionBoundListener(
    String localSessionId,
    GatewayTurnSessionBoundCallback listener,
  ) => Object();

  @override
  void removeSessionBoundListener(String localSessionId, Object registration) {}

  @override
  bool ownsApprovalRequest({
    required String sessionId,
    required String requestId,
  }) => sessionId == _sessionId && requestId == 'approval-1';

  @override
  Future<bool> tryRespondToApproval({
    required String sessionId,
    required String choice,
    String? requestId,
  }) async {
    approvalAnswers.add(choice);
    return true;
  }

  /// Sudo and secret responses the chat sent (request id, value length).
  /// Values are kept only to prove what was sent; tests use synthetic ones.
  final List<({String requestId, String value})> sensitiveAnswers = [];

  @override
  Future<bool> tryRespondToSudo({
    required String requestId,
    required String password,
  }) async {
    sensitiveAnswers.add((requestId: requestId, value: password));
    return true;
  }

  @override
  Future<bool> tryRespondToAgentCredential({
    required String requestId,
    required String? value,
  }) async => false;

  @override
  Future<bool> tryRespondToSecret({
    required String requestId,
    required String value,
  }) async {
    sensitiveAnswers.add((requestId: requestId, value: value));
    return true;
  }

  @override
  Future<bool?> tryRespondToConnection({
    required String sessionId,
    required String opId,
    required Map<String, dynamic> result,
    String? gatewaySessionId,
  }) async => null;

  @override
  Future<GatewayTurnAttachmentReceipt> stageAttachment({
    required String localSessionId,
    required String clientAttachmentId,
    required String name,
    required String dataUrl,
    required int byteLength,
    required String mediaType,
    required GatewayTurnAttachmentKind kind,
  }) => throw UnimplementedError();

  @override
  Future<void> detachAttachments({
    required String localSessionId,
    required Iterable<GatewayTurnAttachmentReceipt> attachments,
  }) => throw UnimplementedError();

  @override
  Future<GatewayTurnRecoveryState> submit({
    required String localSessionId,
    required String text,
    List<GatewayTurnAttachmentReceipt> attachments = const [],
    GatewayTurnStateCallback? onState,
  }) => throw UnimplementedError();

  @override
  Future<List<GatewayTurnRecoveryState>> recoverPending(
    String localSessionId, {
    GatewayTurnStateCallback? onState,
  }) async => const [];

  @override
  Future<GatewayTurnRecoveryState> interrupt({
    required String localSessionId,
    required String clientTurnId,
  }) => throw UnimplementedError();

  @override
  Future<void> close() async {}
}

const _sessionId = 'batch-clarify-session';

Future<(_BatchClarifySession, TestDesktopAsyncEventHook)> _pumpChat(
  WidgetTester tester, {
  TransitionBuilder? builder,
  GlobalKey<NavigatorState>? navigatorKey,
}) async {
  SharedPreferences.setMockInitialValues({'verbose_mode': false});
  final hook = TestDesktopAsyncEventHook();
  final session = _BatchClarifySession((event) => hook.handler?.call(event));

  await tester.pumpWidget(
    MaterialApp(
      navigatorKey: navigatorKey,
      builder: builder,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: ChatScreen(
        connection: SavedConnection(
          id: 'batch-clarify-fixture',
          label: 'Batch clarify fixture',
          host: 'fixture.invalid',
          port: 8000,
          apiKey: 'fixture-key',
          desktopGatewayUrl: 'http://127.0.0.1:9',
        ),
        session: const Session(
          id: _sessionId,
          title: 'Chat',
          model: 'fixture',
          source: 'test',
          messageCount: 0,
          isActive: true,
          preview: '',
          startedAt: 1,
        ),
        testVoiceComposerAdapter: FakeVoiceComposerAdapter(),
        testDesktopAsyncEventHook: hook,
        testTurnApplicationSession: session,
        testApiClient: ApiClient(
          baseUrl: 'https://fixture.invalid',
          apiKey: 'fixture-key',
          httpClient: MockClient(
            (_) async => http.Response(jsonEncode({'data': []}), 200),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 120));
  return (session, hook);
}

/// `tester.pump()` only builds a frame when one is already scheduled, so
/// post-frame work (the clarify queue opens its dialog from a post-frame
/// callback) needs an explicit frame request.
Future<void> _pumpFrames(WidgetTester tester, [Duration? step]) async {
  for (var i = 0; i < 3; i++) {
    tester.binding.scheduleFrame();
    await tester.pump(step);
  }
}

void _deliverBatchQuestion(TestDesktopAsyncEventHook hook) {
  hook.handler?.call(
    StreamEvent(
      type: 'clarify.request',
      data: {
        'request_id': 'r1',
        'questions': [
          {
            'qid': 'q1',
            'question': 'First question?',
            'choices': ['One A', 'One B'],
          },
          {
            'qid': 'q2',
            'question': 'Second question?',
            'choices': ['Two A', 'Two B'],
          },
        ],
      },
    ),
  );
}

/// The gateway cancelling a server request while its card is open or while an
/// answer is in flight (`DesktopGatewayClient` `request.cancel`).
void _deliverRequestCancel(TestDesktopAsyncEventHook hook, String requestId) {
  hook.handler?.call(
    StreamEvent(
      type: 'request.cancel',
      data: {'id': requestId, 'method': 'clarify'},
    ),
  );
}

/// A later, unrelated clarify request: the chat must still present it.
void _deliverSingleQuestion(
  TestDesktopAsyncEventHook hook, {
  required String requestId,
  required String qid,
  required String question,
}) {
  hook.handler?.call(
    StreamEvent(
      type: 'clarify.request',
      data: {
        'request_id': requestId,
        'questions': [
          {
            'qid': qid,
            'question': question,
            'choices': ['Later A', 'Later B'],
          },
        ],
      },
    ),
  );
}

void _deliverApproval(TestDesktopAsyncEventHook hook) {
  hook.handler?.call(
    StreamEvent(
      type: 'approval.request',
      data: {
        'server_request_id': 'approval-1',
        'command': 'echo safe',
        'description': 'Approve command?',
        'choices': ['once', 'deny'],
      },
    ),
  );
}

/// The inline card that holds [question].
Finder _card(String question) => find.ancestor(
  of: find.text(question),
  matching: find.byType(GatewayClarifyCard),
);

/// The outcome chip text of the card that holds [question], or `null`
/// while the card is still live.
String? _outcomeOf(WidgetTester tester, String question) {
  final chip = find.descendant(
    of: _card(question),
    matching: find.byKey(GatewayClarifyCard.outcomeKey),
  );
  if (chip.evaluate().isEmpty) return null;
  return tester
      .widgetList<Text>(find.descendant(of: chip, matching: find.byType(Text)))
      .map((text) => text.data)
      .join();
}

void main() {
  testWidgets('cancelled clarify below approval leaves approval open', (
    tester,
  ) async {
    final (session, hook) = await _pumpChat(tester);
    session.openBatch('r1', ['q1', 'q2']);
    _deliverBatchQuestion(hook);
    await _pumpFrames(tester, const Duration(milliseconds: 200));
    expect(find.text('First question?'), findsOneWidget);

    _deliverApproval(hook);
    await _pumpFrames(tester, const Duration(milliseconds: 200));
    expect(find.text('Approve command?'), findsOneWidget);

    _deliverRequestCancel(hook, 'r1');
    await _pumpFrames(tester, const Duration(milliseconds: 300));
    // The withdrawn question stays in place, closed, with nothing sent; the
    // rest of its batch is never shown.
    expect(_outcomeOf(tester, 'First question?'), 'No longer needed');
    expect(find.text('Second question?'), findsNothing);
    expect(find.text('Approve command?'), findsOneWidget);
    expect(session.answers, isEmpty);
    expect(session.approvalAnswers, isEmpty);

    await tester.tap(find.byKey(const Key('approval-once')));
    await _pumpFrames(tester, const Duration(milliseconds: 300));
    expect(session.approvalAnswers, ['once']);
    expect(find.byType(ChatScreen), findsOneWidget);
  });

  testWidgets(
    'clarify answer closes its own route beside a waiting approval card',
    (tester) async {
      final (session, hook) = await _pumpChat(tester);
      session.openBatch('r1', ['q1', 'q2']);
      _deliverBatchQuestion(hook);
      await _pumpFrames(tester, const Duration(milliseconds: 200));
      expect(find.text('First question?'), findsOneWidget);

      session.holdNextLock();
      await tester.tap(find.byKey(const Key('clarify-choice-1')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('clarify-continue')));
      await _pumpFrames(tester);
      expect(session.answers.single.questionId, 'q1');

      // The gateway can ask for an approval while clarify.lock is outstanding.
      _deliverApproval(hook);
      await _pumpFrames(tester, const Duration(milliseconds: 200));
      expect(find.text('Approve command?'), findsOneWidget);
      expect(find.text('First question?'), findsOneWidget);

      // The lock emits clarify.remaining before its response future returns.
      // Only the older clarify route may close; the approval card stays.
      session.releaseHeldLock();
      await _pumpFrames(tester, const Duration(milliseconds: 300));
      expect(find.text('Approve command?'), findsOneWidget);
      // The answered card may sit above the fold now; bring it into view.
      await tester.scrollUntilVisible(
        find.text('First question?'),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(_outcomeOf(tester, 'First question?'), 'One B');
      expect(find.byType(ChatScreen), findsOneWidget);
      expect(session.approvalAnswers, isEmpty);

      // A waiting approval card no longer holds the clarify queue: the
      // outstanding second question is presented right away.
      await tester.scrollUntilVisible(
        find.byKey(const Key('clarify-continue')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Second question?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('clarify-choice-0')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('clarify-continue')));
      await _pumpFrames(tester, const Duration(milliseconds: 200));
      expect(session.answers.last.questionId, 'q2');
      expect(find.byType(ChatScreen), findsOneWidget);
      expect(session.approvalAnswers, isEmpty);

      // The card is still waiting and answers only on an explicit tap.
      await tester.tap(find.byKey(const Key('approval-once')));
      await _pumpFrames(tester, const Duration(milliseconds: 300));
      expect(session.approvalAnswers, ['once']);
      expect(find.text('Approved once'), findsOneWidget);
      expect(find.byType(ChatScreen), findsOneWidget);
    },
  );

  testWidgets('answers every question of a batch clarify request', (
    tester,
  ) async {
    final (session, hook) = await _pumpChat(tester);
    session.openBatch('r1', ['q1', 'q2']);

    _deliverBatchQuestion(hook);
    await _pumpFrames(tester, const Duration(milliseconds: 200));

    // The first question is presented on its own card.
    expect(find.text('First question?'), findsOneWidget);

    await tester.tap(find.byKey(const Key('clarify-choice-1')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('clarify-continue')));
    await _pumpFrames(tester, const Duration(milliseconds: 200));

    expect(session.answers, hasLength(1));
    expect(session.answers.single.questionId, 'q1');
    expect(session.answers.single.answer, 'One B');

    // The chat must survive the answer: a second route pop here navigates the
    // user out of the conversation and strands the remaining question.
    expect(find.byType(ChatScreen), findsOneWidget);
    expect(find.text('Second question?'), findsOneWidget);

    await tester.tap(find.byKey(const Key('clarify-choice-0')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('clarify-continue')));
    await _pumpFrames(tester, const Duration(milliseconds: 200));

    expect(session.answers, hasLength(2));
    expect(session.answers.last.questionId, 'q2');
    expect(session.answers.last.answer, 'Two A');
    // Both cards stay in the transcript with the answers they sent.
    expect(_outcomeOf(tester, 'First question?'), 'One B');
    expect(_outcomeOf(tester, 'Second question?'), 'Two A');
    expect(find.byType(ChatScreen), findsOneWidget);
  });

  testWidgets('a cancellation mid-answer closes the card only once', (
    tester,
  ) async {
    final (session, hook) = await _pumpChat(tester);
    session.openBatch('r1', ['q1', 'q2']);

    _deliverBatchQuestion(hook);
    await _pumpFrames(tester, const Duration(milliseconds: 200));
    expect(find.text('First question?'), findsOneWidget);

    // The lock stays in flight while the gateway cancels the request, so the
    // cancellation closes the card the answer is being sent from.
    session.holdNextLock();
    await tester.tap(find.byKey(const Key('clarify-choice-1')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('clarify-continue')));
    await _pumpFrames(tester);

    _deliverRequestCancel(hook, 'r1');
    // Deliberately not settled: the card's route is still animating out, which
    // is the window a late answer used to pop in.
    await _pumpFrames(tester, const Duration(milliseconds: 20));

    // The lock resolves late, as `expired`. Its card is closed already, so the
    // answer may not close a route: the surplus pop takes the chat screen (or
    // the next question's card) with it.
    session.expireHeldLock('r1');
    await _pumpFrames(tester, const Duration(milliseconds: 300));

    // Closed by the cancellation; the late expired lock does not turn it
    // into an answer.
    expect(_outcomeOf(tester, 'First question?'), 'No longer needed');
    expect(find.byType(ChatScreen), findsOneWidget);

    // The conversation is still usable: a later request is presented and
    // answered.
    session.openBatch('r2', ['q3']);
    _deliverSingleQuestion(
      hook,
      requestId: 'r2',
      qid: 'q3',
      question: 'Third question?',
    );
    await _pumpFrames(tester, const Duration(milliseconds: 200));
    expect(find.text('Third question?'), findsOneWidget);

    await tester.tap(find.byKey(const Key('clarify-choice-0')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('clarify-continue')));
    await _pumpFrames(tester, const Duration(milliseconds: 200));

    expect(session.answers, hasLength(2));
    expect(session.answers.last.requestId, 'r2');
    expect(session.answers.last.questionId, 'q3');
    expect(session.answers.last.answer, 'Later A');
    expect(_outcomeOf(tester, 'Third question?'), 'Later A');
    expect(find.byType(ChatScreen), findsOneWidget);
  });

  testWidgets('a question is an inline card in the transcript, not a modal', (
    tester,
  ) async {
    final (session, hook) = await _pumpChat(tester);
    session.openBatch('r2', ['q3']);
    _deliverSingleQuestion(
      hook,
      requestId: 'r2',
      qid: 'q3',
      question: 'Which account?',
    );
    await _pumpFrames(tester, const Duration(milliseconds: 200));

    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(Dialog), findsNothing);
    expect(find.byType(GatewayClarifyCard), findsOneWidget);
    // In the chat's own scrolling transcript, on the chat's route.
    expect(
      find.ancestor(
        of: find.byType(GatewayClarifyCard),
        matching: find.byType(Scrollable),
      ),
      findsWidgets,
    );
    expect(find.text('Hermes is asking'), findsOneWidget);
    expect(session.answers, isEmpty);
  });

  testWidgets('Skip sends the empty answer once and the card says Skipped', (
    tester,
  ) async {
    final (session, hook) = await _pumpChat(tester);
    session.openBatch('r2', ['q3']);
    _deliverSingleQuestion(
      hook,
      requestId: 'r2',
      qid: 'q3',
      question: 'Which account?',
    );
    await _pumpFrames(tester, const Duration(milliseconds: 200));

    await tester.tap(find.byKey(const Key('clarify-skip')));
    await _pumpFrames(tester, const Duration(milliseconds: 200));
    expect(session.answers, hasLength(1));
    expect(session.answers.single.answer, '');
    expect(session.answers.single.questionId, 'q3');
    expect(_outcomeOf(tester, 'Which account?'), 'Skipped');
    expect(
      find.descendant(
        of: _card('Which account?'),
        matching: find.byKey(GatewayClarifyCard.decidedByKey),
      ),
      findsOneWidget,
    );
    // Settled: nothing more can be sent from it.
    expect(find.byKey(const Key('clarify-skip')), findsNothing);
    expect(find.byKey(const Key('clarify-continue')), findsNothing);
  });

  testWidgets('the notice is told about a waiting question and secret, and '
      'forgets them once answered', (tester) async {
    final (session, hook) = await _pumpChat(tester);
    session.openBatch('r2', ['q3']);
    _deliverSingleQuestion(
      hook,
      requestId: 'r2',
      qid: 'q3',
      question: 'Which account?',
    );
    await _pumpFrames(tester, const Duration(milliseconds: 200));
    final waiting = pendingInputRequests.value;
    expect(waiting, hasLength(1));
    expect(waiting.single.kind, PendingInputKind.question);
    expect(waiting.single.sessionId, _sessionId);
    expect(waiting.single.detail, 'Which account?');

    await tester.tap(find.byKey(const Key('clarify-choice-0')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('clarify-continue')));
    await _pumpFrames(tester, const Duration(milliseconds: 200));
    expect(pendingInputRequests.value, isEmpty);

    hook.handler?.call(
      StreamEvent(
        type: 'secret.request',
        data: {
          'request_id': 'secret-1',
          'env_var': 'FIXTURE_TOKEN',
          'prompt': 'Token for the fixture',
        },
      ),
    );
    await _pumpFrames(tester, const Duration(milliseconds: 200));
    expect(pendingInputRequests.value.single.kind, PendingInputKind.secret);
    expect(pendingInputRequests.value.single.detail, 'FIXTURE_TOKEN');

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    expect(pendingInputRequests.value, isEmpty);
    expect(session.sensitiveAnswers, isEmpty);
  });

  testWidgets('a secret is an inline card; after Save the value is nowhere '
      'in the widget tree or semantics', (tester) async {
    const secretValue = 'synthetic-secret-8f3c2a91';
    final semantics = tester.ensureSemantics();
    final (session, hook) = await _pumpChat(tester);
    hook.handler?.call(
      StreamEvent(
        type: 'secret.request',
        data: {
          'request_id': 'secret-1',
          'env_var': 'FIXTURE_TOKEN',
          'prompt': 'Token for the fixture',
        },
      ),
    );
    await _pumpFrames(tester, const Duration(milliseconds: 200));
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(GatewaySecretCard), findsOneWidget);
    expect(find.text('Hermes needs a secret'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('sensitive-prompt-field')),
      secretValue,
    );
    await tester.pump();
    // Shown on request while typing, then submitted.
    await tester.tap(find.byKey(GatewaySecretCard.visibilityKey));
    await tester.pump();
    await tester.tap(find.byKey(const Key('sensitive-prompt-send')));
    await _pumpFrames(tester, const Duration(milliseconds: 200));

    expect(session.sensitiveAnswers.single.requestId, 'secret-1');
    expect(session.sensitiveAnswers.single.value, secretValue);
    expect(find.text('Saved, hidden'), findsOneWidget);

    // Nowhere: no text, no field, no semantics label or value.
    expect(find.textContaining(secretValue), findsNothing);
    for (final editable in tester.widgetList<EditableText>(
      find.byType(EditableText),
    )) {
      expect(editable.controller.text, isNot(contains(secretValue)));
    }
    for (final rich in tester.widgetList<RichText>(find.byType(RichText))) {
      expect(rich.text.toPlainText(), isNot(contains(secretValue)));
    }
    final root = tester
        .binding
        .renderViews
        .first
        .owner!
        .semanticsOwner!
        .rootSemanticsNode!;
    void visit(SemanticsNode node) {
      final data = node.getSemanticsData();
      expect(data.label, isNot(contains(secretValue)));
      expect(data.value, isNot(contains(secretValue)));
      expect(data.hint, isNot(contains(secretValue)));
      node.visitChildren((child) {
        visit(child);
        return true;
      });
    }

    visit(root);
    expect(pendingInputRequests.value, isEmpty);
    semantics.dispose();
  });

  testWidgets('an expired secret prompt closes its card without sending', (
    tester,
  ) async {
    final (session, hook) = await _pumpChat(tester);
    hook.handler?.call(
      StreamEvent(type: 'sudo.request', data: {'request_id': 'sudo-1'}),
    );
    await _pumpFrames(tester, const Duration(milliseconds: 200));
    expect(find.byType(GatewaySecretCard), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('sensitive-prompt-field')),
      'typed-not-sent',
    );
    hook.handler?.call(
      StreamEvent(
        type: 'request.cancel',
        data: {'id': 'sudo-1', 'method': 'sudo'},
      ),
    );
    await _pumpFrames(tester, const Duration(milliseconds: 200));
    expect(find.text('No longer needed'), findsOneWidget);
    expect(find.byKey(const Key('sensitive-prompt-field')), findsNothing);
    expect(find.textContaining('typed-not-sent'), findsNothing);
    expect(session.sensitiveAnswers, isEmpty);
  });

  testWidgets('with the asking chat covered, the pill says "Hermes is '
      'asking"; Review returns to the chat; closing the chat with the card '
      'waiting withdraws it cleanly', (tester) async {
    final navigator = GlobalKey<NavigatorState>();
    final notice = ApprovalNoticeController();
    addTearDown(notice.dispose);
    final (session, hook) = await _pumpChat(
      tester,
      navigatorKey: navigator,
      builder: (context, child) => ApprovalNoticeHost(
        controller: notice,
        onReview: (state) => state.item.open?.call(),
        child: child!,
      ),
    );
    // Covered by another page when Hermes asks (a question seen in its chat
    // does not raise the notice later, as with approvals).
    navigator.currentState!.push(
      MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('Settings page')),
      ),
    );
    await tester.pumpAndSettle();
    session.openBatch('r2', ['q3']);
    _deliverSingleQuestion(
      hook,
      requestId: 'r2',
      qid: 'q3',
      question: 'Which account?',
    );
    await _pumpFrames(tester, const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
    expect(find.byKey(ApprovalNoticeHost.noticeKey), findsOneWidget);
    expect(find.text('Hermes is asking'), findsWidgets);

    await tester.tap(find.byKey(ApprovalNoticeHost.reviewKey));
    await tester.pumpAndSettle();
    expect(find.text('Settings page'), findsNothing);
    expect(find.byType(GatewayClarifyCard), findsOneWidget);
    expect(find.byKey(ApprovalNoticeHost.noticeKey), findsNothing);

    // Answered from the card (the secret queue waits behind the open
    // question, as it did behind the dialog).
    await tester.tap(find.byKey(const Key('clarify-choice-0')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('clarify-continue')));
    await _pumpFrames(tester, const Duration(milliseconds: 200));
    expect(session.answers.single.answer, 'Later A');

    // Covered again, a secret prompt raises its own pill; then the chat is
    // replaced while that card still waits and the pill is showing.
    navigator.currentState!.push(
      MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('Settings page')),
      ),
    );
    await tester.pumpAndSettle();
    hook.handler?.call(
      StreamEvent(
        type: 'secret.request',
        data: {'request_id': 'secret-2', 'env_var': 'FIXTURE_TOKEN'},
      ),
    );
    await _pumpFrames(tester, const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
    expect(find.text('Hermes needs a secret'), findsWidgets);
    expect(find.byKey(ApprovalNoticeHost.noticeKey), findsOneWidget);
    navigator.currentState!.pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('Home')),
      ),
      (_) => false,
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(ChatScreen), findsNothing);
    expect(pendingInputRequests.value, isEmpty);
    expect(find.byKey(ApprovalNoticeHost.noticeKey), findsNothing);
    // Closing the chat sent nothing for the waiting secret.
    expect(session.sensitiveAnswers, isEmpty);
  });
}
