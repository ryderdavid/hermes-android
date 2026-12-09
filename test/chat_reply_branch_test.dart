// Branch in new chat from a specific reply (assistant-reply-actions: Branch
// from a specific reply). The boundary sent is the tapped reply's stored row
// id, never its position or text; an unmapped reply or a gateway without the
// capability creates nothing; a retry after an unknown outcome reuses its key;
// a new chat owned by recovery v2 never reaches the legacy gateway; and the
// created child opens as a real chat screen.
import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hermes_android/core/l10n/l10n.dart';
import 'package:hermes_android/core/screens/chat_screen.dart';
import 'package:hermes_android/core/services/chat_history_window.dart';
import 'package:hermes_android/core/services/connection_manager.dart';
import 'package:hermes_android/core/services/gateway_turn_application_controller.dart';
import 'package:hermes_android/core/services/reply_branch.dart';
import 'package:hermes_android/core/services/ws_client.dart';
import 'package:hermes_android/core/widgets/message_selection_area.dart';
import 'package:hermes_android/core/widgets/reply_footer.dart';

import 'support/fake_voice_composer_adapter.dart';
import 'support/inert_turn_application_session.dart';
import 'support/thread_chat_harness.dart';

import 'package:hermes_android/core/theme/hermes_icons.dart';

const _fixtureKey = 'fixture-key';

/// Mid-history rows: a tool call, its result and a hidden notice before the
/// first reply, and a later reply with the same text.
List<Map<String, dynamic>> _midHistory() => [
  {'id': 11, 'role': 'user', 'content': 'first question', 'timestamp': 1.0},
  {
    'id': 12,
    'role': 'assistant',
    'content': '',
    'tool_calls': [
      {
        'id': 'c1',
        'type': 'function',
        'function': {'name': 'read_file', 'arguments': '{}'},
      },
    ],
    'timestamp': 2.0,
  },
  {
    'id': 13,
    'role': 'tool',
    'content': 'tool output',
    'tool_call_id': 'c1',
    'timestamp': 3.0,
  },
  {
    'id': 14,
    'role': 'user',
    'content': 'scaffold notice',
    'display_kind': 'hidden',
    'timestamp': 4.0,
  },
  {'id': 15, 'role': 'assistant', 'content': 'same words', 'timestamp': 5.0},
  {'id': 16, 'role': 'user', 'content': 'later question', 'timestamp': 6.0},
  {'id': 17, 'role': 'assistant', 'content': 'same words', 'timestamp': 7.0},
  {'id': 18, 'role': 'user', 'content': 'last question', 'timestamp': 8.0},
  {'id': 19, 'role': 'assistant', 'content': 'last answer', 'timestamp': 9.0},
];

/// Serves [rows] like `/api/sessions/{id}/messages?order=latest`: each page
/// is chronological, paged back from the newest row.
http.Client _historyClient(List<Map<String, dynamic>> rows) {
  return MockClient((request) async {
    if (request.url.path.endsWith('/messages')) {
      final query = request.url.queryParameters;
      final limit = int.tryParse(query['limit'] ?? '') ?? rows.length;
      final offset = int.tryParse(query['offset'] ?? '') ?? 0;
      final end = (rows.length - offset).clamp(0, rows.length);
      final start = (end - limit).clamp(0, end);
      return http.Response(
        jsonEncode({'data': rows.sublist(start, end)}),
        200,
        headers: {'content-type': 'application/json'},
      );
    }
    final child = RegExp(r'/api/sessions/(child-of-\d+)$')
        .firstMatch(request.url.path)
        ?.group(1);
    if (child != null) {
      return http.Response(
        jsonEncode({
          'session': {
            'id': child,
            'title': 'Stored $child',
            'model': 'fixture-model',
            'source': 'api_server',
            'message_count': 3,
          },
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    }
    return http.Response(
      '{}',
      200,
      headers: {'content-type': 'application/json'},
    );
  });
}

const _parent = Session(
  id: 'parent-session',
  title: 'Parent chat',
  model: 'fixture-model',
  source: 'api_server',
  messageCount: 9,
  isActive: false,
  preview: '',
  startedAt: 1,
);

Future<void> _pumpChat(
  WidgetTester tester, {
  required List<Map<String, dynamic>> rows,
  ReplyBranchRequest? request,
  List<ReplyBranchResult>? opened,
  Session session = _parent,
  GatewayTurnApplicationSession? turnSession,
}) async {
  SharedPreferences.setMockInitialValues({'verbose_mode': false});
  const picker = MethodChannel('plugins.flutter.io/image_picker');
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(picker, (_) async => null);
  addTearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(picker, null),
  );
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: preferredSupportedLocales(),
      localeListResolutionCallback: resolvePreferredLocale,
      home: ChatScreen(
        connection: SavedConnection(
          id: 'branch-fixture',
          label: 'Branch fixture',
          host: 'branch-fixture.invalid',
          port: 8642,
          apiKey: _fixtureKey,
        ),
        session: session,
        testApiClient: ApiClient(
          baseUrl: 'https://branch-fixture.invalid',
          apiKey: _fixtureKey,
          httpClient: _historyClient(rows),
        ),
        testVoiceComposerAdapter: FakeVoiceComposerAdapter(),
        testReplyBranchRequest: request,
        testTurnApplicationSession: turnSession,
        testOpenBranchedChat: opened == null
            ? null
            : (_, branch) => opened.add(branch),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Finder get _transcript => find
    .descendant(
      of: find.byKey(const ValueKey<String>('chat-transcript')),
      matching: find.byType(Scrollable),
    )
    .first;

/// The bubble drawing the stored row [rowId], which must show [text].
Finder _bubbleOf(int? rowId, String text) => find.byWidgetPredicate(
  (widget) =>
      widget is MessageBubble &&
      widget.metadata['id'] == rowId &&
      widget.content == text,
);

/// Scrolls the bubble of row [rowId] into view and taps its Branch action.
Future<void> _tapBranch(WidgetTester tester, int? rowId, String text) async {
  final bubble = _bubbleOf(rowId, text);
  await tester.scrollUntilVisible(bubble, -200, scrollable: _transcript);
  await tester.pumpAndSettle();
  final target = find.descendant(
    of: bubble,
    matching: find.byKey(ReplyFooter.branchKey),
  );
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

class _Calls {
  final ids = <int>[];
  final keys = <String>[];
  Future<Map<String, dynamic>> Function(int id) answer = (id) async => {
    'stored_session_id': 'child-of-$id',
    'title': 'Branch',
    'through_message_id': id,
  };

  Future<Map<String, dynamic>> call({
    required int throughMessageId,
    required String idempotencyKey,
  }) {
    ids.add(throughMessageId);
    keys.add(idempotencyKey);
    return answer(throughMessageId);
  }
}

void main() {
  group('storedReplyRowId', () {
    test('is only a positive stored id of a completed assistant row', () {
      expect(storedReplyRowId({'role': 'assistant', 'id': 7}), 7);
      expect(storedReplyRowId({'role': 'assistant', 'id': 7.0}), 7);
      for (final row in <Map<String, dynamic>>[
        {'role': 'assistant'},
        {'role': 'assistant', 'id': '7'},
        {'role': 'assistant', 'id': 0},
        {'role': 'assistant', 'id': -2},
        {'role': 'assistant', 'id': 7.5},
        {'role': 'assistant', 'id': true},
        {'role': 'user', 'id': 7},
        {'role': 'assistant', 'id': 7, '_gateway_pending_response': true},
        // A live reply carries the gateway's message id, not a stored row id.
        {'role': 'assistant', '_gateway_message_id': 'm-1'},
      ]) {
        expect(storedReplyRowId(row), isNull, reason: '$row');
      }
    });
  });

  group('ReplyBranchController', () {
    test('keeps the key only while an outcome is unknown', () async {
      var n = 0;
      final controller = ReplyBranchController(
        newIdempotencyKey: () => 'k${n++}',
      );
      final calls = _Calls();
      final reply = {'role': 'assistant', 'id': 5};

      calls.answer = (_) async => throw TimeoutException('lost');
      await expectLater(
        controller.branch(reply, calls.call),
        throwsA(isA<ReplyBranchException>()),
      );
      calls.answer = (_) async =>
          throw JsonRpcError('session.branch', 'refused', code: 4008);
      await expectLater(
        controller.branch(reply, calls.call),
        throwsA(
          isA<ReplyBranchException>().having(
            (e) => e.failure,
            'failure',
            ReplyBranchFailure.refused,
          ),
        ),
      );
      calls.answer = (id) async => {
        'stored_session_id': 'child',
        'through_message_id': id,
      };
      final result = await controller.branch(reply, calls.call);
      await controller.branch(reply, calls.call);

      // Retry after the timeout reused k0; the refusal settled it, so the
      // next attempt minted k1, and a success settles that one too.
      expect(calls.keys, ['k0', 'k0', 'k1', 'k2']);
      expect(result?.storedSessionId, 'child');
    });

    test('an unknown method or missing gateway is unsupported', () async {
      final controller = ReplyBranchController();
      final reply = {'role': 'assistant', 'id': 5};
      await expectLater(
        controller.branch(reply, null),
        throwsA(
          isA<ReplyBranchException>().having(
            (e) => e.failure,
            'failure',
            ReplyBranchFailure.unsupported,
          ),
        ),
      );
      final calls = _Calls()
        ..answer = (_) async =>
            throw JsonRpcError('session.branch', 'unknown', code: -32601);
      await expectLater(
        controller.branch(reply, calls.call),
        throwsA(
          isA<ReplyBranchException>().having(
            (e) => e.failure,
            'failure',
            ReplyBranchFailure.unsupported,
          ),
        ),
      );
    });

    test('a result without a stored child id is uncertain and keeps the '
        'key', () async {
      final calls = _Calls()..answer = (id) async => {'through_message_id': id};
      final controller = ReplyBranchController(newIdempotencyKey: () => 'k');
      await expectLater(
        controller.branch({'role': 'assistant', 'id': 5}, calls.call),
        throwsA(
          isA<ReplyBranchException>().having(
            (e) => e.failure,
            'failure',
            ReplyBranchFailure.uncertain,
          ),
        ),
      );
      expect(controller.unsettledKey(5), 'k');
    });
  });

  group('in the chat', () {
    testWidgets('branches at the tapped mid-history reply by its row id, '
        'not its text or position, and opens the stored child', (tester) async {
      final calls = _Calls();
      final opened = <ReplyBranchResult>[];
      await _pumpChat(
        tester,
        rows: _midHistory(),
        request: calls.call,
        opened: opened,
      );
      await _tapBranch(tester, 15, 'same words');
      await _tapBranch(tester, 17, 'same words');
      await _tapBranch(tester, 19, 'last answer');

      expect(calls.ids, [15, 17, 19]);
      expect(opened.map((b) => b.storedSessionId), [
        'child-of-15',
        'child-of-17',
        'child-of-19',
      ]);
    });

    testWidgets('every finished turn of a reopened transcript shows its '
        'reply footer', (tester) async {
      await _pumpChat(tester, rows: _midHistory(), request: _Calls().call);

      // The transcript draws copies of the stored rows; the footer must
      // still find its reply (not only the bare MessageBubble widget).
      for (final (id, text) in [
        (15, 'same words'),
        (17, 'same words'),
        (19, 'last answer'),
      ]) {
        final bubble = _bubbleOf(id, text);
        await tester.scrollUntilVisible(bubble, -200, scrollable: _transcript);
        expect(
          tester.widget<MessageBubble>(bubble).showReplyFooter,
          isTrue,
          reason: 'row $id',
        );
      }
      final user = _bubbleOf(16, 'later question');
      await tester.scrollUntilVisible(user, -200, scrollable: _transcript);
      expect(tester.widget<MessageBubble>(user).showReplyFooter, isFalse);
    });

    testWidgets('a reply footer sits nearer its own reply than the next '
        'question', (tester) async {
      await _pumpChat(tester, rows: _midHistory(), request: _Calls().call);
      final reply = _bubbleOf(17, 'same words');
      final next = _bubbleOf(18, 'last question');
      await tester.scrollUntilVisible(reply, -200, scrollable: _transcript);
      await tester.pumpAndSettle();
      expect(next, findsOneWidget);

      final prose = tester.getRect(
        find.descendant(of: reply, matching: find.byType(MessageSelectionArea)),
      );
      final copy = tester.getRect(
        find.descendant(
          of: reply,
          matching: find.byIcon(HermesIcons.contentCopy),
        ),
      );
      final target = tester.getRect(
        find.descendant(of: reply, matching: find.byKey(ReplyFooter.copyKey)),
      );
      final nextBubble = tester.getRect(
        find.descendant(of: next, matching: find.byType(DecoratedBox)).first,
      );
      expect(target.top, greaterThanOrEqualTo(prose.bottom - 0.01));
      final above = copy.top - prose.bottom;
      final below = nextBubble.top - copy.bottom;
      expect(above, closeTo(ReplyFooter.glyphTop, 0.01));
      expect(below, greaterThan(above * 1.5));
    });

    testWidgets('a second tap while the request runs makes no second branch', (
      tester,
    ) async {
      final pending = Completer<Map<String, dynamic>>();
      final calls = _Calls()..answer = (_) => pending.future;
      final opened = <ReplyBranchResult>[];
      await _pumpChat(
        tester,
        rows: _midHistory(),
        request: calls.call,
        opened: opened,
      );

      await _tapBranch(tester, 15, 'same words');
      await _tapBranch(tester, 15, 'same words');
      pending.complete({
        'stored_session_id': 'child',
        'through_message_id': 15,
      });
      await tester.pumpAndSettle();

      expect(calls.ids, [15]);
      expect(opened, hasLength(1));
    });

    testWidgets('a retry after a lost response reuses the attempt key', (
      tester,
    ) async {
      final calls = _Calls();
      final opened = <ReplyBranchResult>[];
      calls.answer = (_) async => throw TimeoutException('lost');
      await _pumpChat(
        tester,
        rows: _midHistory(),
        request: calls.call,
        opened: opened,
      );

      await _tapBranch(tester, 15, 'same words');
      expect(
        find.text(
          "Couldn't confirm the branch. Tap Branch in new chat again to "
          'open it.',
        ),
        findsOneWidget,
      );
      expect(opened, isEmpty);
      calls.answer = (id) async => {
        'stored_session_id': 'the-one-child',
        'through_message_id': id,
      };
      await _tapBranch(tester, 15, 'same words');

      expect(calls.keys, hasLength(2));
      expect(calls.keys.toSet(), hasLength(1));
      expect(opened.single.storedSessionId, 'the-one-child');
    });

    testWidgets('without an exact-branch gateway nothing is created', (
      tester,
    ) async {
      final opened = <ReplyBranchResult>[];
      // A REST-only connection binds no gateway, so there is no request.
      await _pumpChat(tester, rows: _midHistory(), opened: opened);

      await _tapBranch(tester, 19, 'last answer');

      expect(
        find.text('This gateway cannot branch from a specific reply yet'),
        findsOneWidget,
      );
      expect(opened, isEmpty);
    });

    testWidgets('a refused boundary explains itself and opens nothing', (
      tester,
    ) async {
      final calls = _Calls()
        ..answer = (_) async => throw JsonRpcError(
          'session.branch',
          'branch boundary is not a stored message of this session',
          code: 4008,
        );
      final opened = <ReplyBranchResult>[];
      await _pumpChat(
        tester,
        rows: _midHistory(),
        request: calls.call,
        opened: opened,
      );

      await _tapBranch(tester, 19, 'last answer');

      expect(find.text("This reply can't start a branch"), findsOneWidget);
      expect(opened, isEmpty);
    });

    testWidgets('a reply without a stored id is not guessed at', (
      tester,
    ) async {
      final calls = _Calls();
      final opened = <ReplyBranchResult>[];
      await _pumpChat(
        tester,
        rows: [
          {'role': 'user', 'content': 'question'},
          {'role': 'assistant', 'content': 'unsaved answer'},
        ],
        request: calls.call,
        opened: opened,
      );

      await _tapBranch(tester, null, 'unsaved answer');

      expect(
        find.text('This reply is still being saved. Try again in a moment.'),
        findsOneWidget,
      );
      expect(calls.ids, isEmpty);
      expect(opened, isEmpty);
    });

    testWidgets('a reply from an older history page keeps its row id', (
      tester,
    ) async {
      final rows = <Map<String, dynamic>>[
        {'id': 1, 'role': 'user', 'content': 'old question'},
        {'id': 2, 'role': 'assistant', 'content': 'old answer'},
        for (var i = 0; i < 25; i++) ...[
          {'id': 3 + 2 * i, 'role': 'user', 'content': 'question $i'},
          {'id': 4 + 2 * i, 'role': 'assistant', 'content': 'answer $i'},
        ],
      ];
      expect(rows, hasLength(ChatHistoryWindow.pageSize + 2));
      final calls = _Calls();
      final opened = <ReplyBranchResult>[];
      await _pumpChat(tester, rows: rows, request: calls.call, opened: opened);
      expect(find.text('old answer', findRichText: true), findsNothing);

      final older = find.byKey(const Key('chat-load-older'));
      await tester.scrollUntilVisible(older, -400, scrollable: _transcript);
      await tester.pumpAndSettle();
      await tester.tap(older);
      await tester.pumpAndSettle();
      await _tapBranch(tester, 2, 'old answer');

      expect(calls.ids, [2]);
      expect(opened.single.storedSessionId, 'child-of-2');
    });

    testWidgets('a new chat owned by recovery v2 never asks the legacy '
        'gateway', (tester) async {
      final calls = _Calls();
      final opened = <ReplyBranchResult>[];
      await _pumpChat(
        tester,
        rows: _midHistory(),
        request: calls.call,
        opened: opened,
        // No legacy session exists for this chat: the legacy client would
        // have to create one (an empty parent) to branch from it.
        turnSession: InertTurnApplicationSession(),
        session: const Session(
          id: 'local-draft',
          title: 'New chat',
          model: 'fixture-model',
          source: 'api_server',
          messageCount: 9,
          isActive: false,
          preview: '',
          startedAt: 1,
          isLocalDraft: true,
        ),
      );

      await _tapBranch(tester, 19, 'last answer');

      expect(
        find.text('This gateway cannot branch from a specific reply yet'),
        findsOneWidget,
      );
      expect(calls.ids, isEmpty);
      expect(opened, isEmpty);
    });

    testWidgets('a new chat with no recovery transport (a Project draft) '
        'branches through the legacy gateway', (tester) async {
      final calls = _Calls();
      final opened = <ReplyBranchResult>[];
      await _pumpChat(
        tester,
        rows: _midHistory(),
        request: calls.call,
        opened: opened,
        session: const Session(
          id: 'project-draft',
          title: 'New chat',
          model: 'fixture-model',
          source: 'api_server',
          messageCount: 9,
          isActive: false,
          preview: '',
          startedAt: 1,
          isLocalDraft: true,
        ),
      );

      await _tapBranch(tester, 19, 'last answer');

      expect(
        find.text('This gateway cannot branch from a specific reply yet'),
        findsNothing,
      );
      expect(calls.ids, [19]);
      expect(opened.single.storedSessionId, 'child-of-19');
    });

    testWidgets('the created child opens as a chat screen above this one', (
      tester,
    ) async {
      final calls = _Calls();
      await _pumpChat(tester, rows: _midHistory(), request: calls.call);

      await _tapBranch(tester, 19, 'last answer');

      final screens = tester
          .widgetList<ChatScreen>(find.byType(ChatScreen, skipOffstage: false))
          .toList();
      expect(screens, hasLength(2));
      expect(screens.first.session.id, 'parent-session');
      expect(screens.last.session.id, 'child-of-19');
      expect(screens.last.session.title, 'Stored child-of-19');
      // Back returns to the source chat, which is unchanged.
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(ChatScreen), findsOneWidget);
      expect(
        tester.widget<ChatScreen>(find.byType(ChatScreen)).session.id,
        'parent-session',
      );
    });

    testWidgets('a live reply has no row id until history is read; the '
        'refused tap reads it, and the next tap branches by it', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({'verbose_mode': false});
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final calls = _Calls();
      final opened = <ReplyBranchResult>[];
      final chat = await pumpThreadChat(
        tester,
        messages: [
          {'id': 1, 'role': 'user', 'content': 'first question'},
          {'id': 2, 'role': 'assistant', 'content': 'first answer'},
        ],
        replyBranchRequest: calls.call,
        openBranchedChat: (_, branch) => opened.add(branch),
      );

      await tester.enterText(find.byType(TextField), 'live question');
      await tester.tap(find.byTooltip('Send'));
      await threadFrames(tester);
      expect(chat.remote.prompts, ['live question']);
      chat.http.messages = [
        ...chat.http.messages,
        {'id': 3, 'role': 'user', 'content': 'live question'},
        {'id': 4, 'role': 'assistant', 'content': 'live answer'},
      ];
      chat.remote.finish('live answer');
      await threadFrames(tester);

      Finder branchOf(int? id) => find.descendant(
        of: _bubbleOf(id, 'live answer'),
        matching: find.byKey(ReplyFooter.branchKey),
      );
      // The streamed reply is drawn without a stored row id.
      expect(branchOf(null), findsOneWidget);
      final readsBefore = chat.http.reads.length;
      await tester.tap(branchOf(null));
      await threadFrames(tester);
      expect(
        find.text('This reply is still being saved. Try again in a moment.'),
        findsOneWidget,
      );
      expect(calls.ids, isEmpty);
      expect(chat.http.reads.length, greaterThan(readsBefore));

      await tester.tap(branchOf(4));
      await threadFrames(tester);

      expect(calls.ids, [4]);
      expect(opened.single.storedSessionId, 'child-of-4');
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });
}
