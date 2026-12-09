// The manage_connections card in ChatScreen (hmy-bvh, hmy-7ps): a
// connection.request shows an explicit Approve / Decline card inline in the
// transcript, after its tool call; taps send connection.respond with the
// operation's own id and session; nothing answers on its own. Once the
// gateway acknowledges an answer the same card keeps its place and bounds
// and its action row becomes a read-only outcome; there is no Dismiss. A
// reopened chat shows the outcome without reviving controls.
import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:hermes_android/core/models/connection_card_record.dart';
import 'package:hermes_android/core/models/gateway_connection_request.dart';
import 'package:hermes_android/core/screens/chat_screen.dart';
import 'package:hermes_android/core/services/connection_manager.dart';
import 'package:hermes_android/core/services/desktop_gateway_client.dart';
import 'package:hermes_android/core/services/ws_client.dart';
import 'package:hermes_android/core/widgets/gateway_connection_card.dart';
import 'package:hermes_android/l10n/app_localizations.dart';

import 'support/fake_voice_composer_adapter.dart';
import 'support/inert_turn_application_session.dart';

import 'package:hermes_android/core/theme/hermes_icons.dart';

const _sessionId = 'connection-card-session';
const _deadline = 2000000000.0; // 2033-05-18

class _ConnectionSession extends InertTurnApplicationSession {
  final answers =
      <
        ({
          String sessionId,
          String opId,
          Map<String, dynamic> result,
          String? gsid,
        })
      >[];
  Object? refuseWith;
  Completer<void>? hold;

  @override
  Future<bool?> tryRespondToConnection({
    required String sessionId,
    required String opId,
    required Map<String, dynamic> result,
    String? gatewaySessionId,
  }) async {
    answers.add((
      sessionId: sessionId,
      opId: opId,
      result: result,
      gsid: gatewaySessionId,
    ));
    final held = hold;
    if (held != null) await held.future;
    final refusal = refuseWith;
    if (refusal != null) throw refusal;
    return false;
  }
}

StreamEvent _requestEvent({
  String opId = 'op-1',
  int seq = 0,
  String? toolCallId,
  List<Map<String, dynamic>>? targets,
}) => StreamEvent(
  type: 'connection.request',
  sessionId: 'runtime-1',
  data: {
    'session_id': 'runtime-1',
    'op_id': opId,
    'tool_call_id': ?toolCallId,
    'seq': seq,
    'deadline_at': _deadline,
    'timeout_seconds': 600.0,
    'targets':
        targets ??
        [
          {
            'name': 'open-design',
            'kind': 'mcp',
            'action': 'install',
            'state': 'pending',
            'resolved': false,
            'launch': {'kind': 'stdio', 'target': '/opt/homebrew/bin/docker'},
          },
        ],
  },
);

StreamEvent _updateEvent({
  String opId = 'op-1',
  required int seq,
  required String state,
  bool settled = false,
  Map<String, dynamic> change = const {},
}) => StreamEvent(
  type: 'connection.update',
  sessionId: 'runtime-1',
  data: {
    'session_id': 'runtime-1',
    'op_id': opId,
    'seq': seq,
    'deadline_at': _deadline,
    'settled': settled,
    if (settled) 'settled_at': _deadline - 10,
    if (settled) 'settled_by': 'all_resolved',
    'owner': {'type': 'session', 'session_id': 'runtime-1'},
    ...change,
    'targets': [
      {
        'name': 'open-design',
        'kind': 'mcp',
        'action': 'install',
        'state': state,
        'resolved': state == 'connected' || state == 'skipped',
      },
    ],
  },
);

Future<(_ConnectionSession, TestDesktopAsyncEventHook, ValueNotifier<DateTime>)>
_pumpChat(
  WidgetTester tester, {
  List<Map<String, dynamic>> history = const [],
  bool resetPreferences = true,
}) async {
  if (resetPreferences) {
    SharedPreferences.setMockInitialValues({'verbose_mode': false});
  }
  final hook = TestDesktopAsyncEventHook();
  final session = _ConnectionSession();
  final clock = ValueNotifier(
    DateTime.fromMillisecondsSinceEpoch(((_deadline - 300) * 1000).round()),
  );
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: ChatScreen(
        key: UniqueKey(),
        connection: SavedConnection(
          id: 'connection-card-fixture',
          label: 'Connection card fixture',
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
        testConnectionClock: () => clock.value,
        testApiClient: ApiClient(
          baseUrl: 'https://fixture.invalid',
          apiKey: 'fixture-key',
          httpClient: MockClient(
            (request) async => http.Response(
              jsonEncode({
                'data': request.url.path.endsWith('/messages')
                    ? history
                    : <Object>[],
              }),
              200,
              headers: {'content-type': 'application/json'},
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 120));
  return (session, hook, clock);
}

const _approveKey = ValueKey('connection-approve-open-design');
const _declineKey = ValueKey('connection-decline-open-design');
const _outcomeKey = ValueKey('connection-outcome-open-design');
final _card = find.byType(GatewayConnectionCard);

Set<String> _semanticsLabels(SemanticsNode root) {
  final labels = <String>{};
  void visit(SemanticsNode node) {
    if (node.label.isNotEmpty) labels.add(node.label);
    node.visitChildren((child) {
      visit(child);
      return true;
    });
  }

  visit(root);
  return labels;
}

Rect _cardRect(WidgetTester tester) => tester.getRect(_card);

Rect _slotRect(WidgetTester tester) => tester.getRect(
  find.byKey(const ValueKey('connection-actions-open-design')),
);

void main() {
  testWidgets('the card is inline in the transcript, never in the composer '
      'overlay', (tester) async {
    final (_, hook, _) = await _pumpChat(tester);
    expect(_card, findsNothing);
    hook.handler!(_requestEvent());
    await tester.pump();
    expect(_card, findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('chat-composer-overlay')),
        matching: _card,
      ),
      findsNothing,
    );
    expect(
      find.ancestor(of: _card, matching: find.byType(ListView)),
      findsOneWidget,
    );
  });

  testWidgets('chronology: the card appears between its prompt and the '
      'reply that followed, from its first frame', (tester) async {
    final (_, hook, _) = await _pumpChat(
      tester,
      history: [
        {'id': 1, 'role': 'user', 'content': 'Earlier question'},
        {'id': 2, 'role': 'assistant', 'content': 'Earlier answer'},
        {'id': 3, 'role': 'user', 'content': 'Install Open Design'},
        {
          'id': 4,
          'role': 'assistant',
          'content': '',
          'tool_calls': [
            {
              'id': 'call_mc',
              'type': 'function',
              'function': {'name': 'manage_connections', 'arguments': '{}'},
            },
          ],
        },
        {
          'id': 5,
          'role': 'tool',
          'tool_call_id': 'call_mc',
          'tool_name': 'manage_connections',
          'content': '{}',
        },
        {'id': 6, 'role': 'assistant', 'content': 'Waiting on your answer.'},
      ],
    );
    await tester.pump(const Duration(milliseconds: 300));
    hook.handler!(_requestEvent(toolCallId: 'call_mc'));
    await tester.pump();
    final prompt = tester.getRect(find.text('Install Open Design'));
    final earlier = tester.getRect(find.text('Earlier answer'));
    final card = _cardRect(tester);
    final reply = tester.getRect(find.text('Waiting on your answer.'));
    expect(card.top, greaterThan(prompt.bottom));
    expect(card.top, greaterThan(earlier.bottom));
    expect(card.bottom, lessThan(reply.top));
  });

  testWidgets('approve: one exact answer; after the ack the same card keeps '
      'its bounds and shows a read-only Approved in place; install progress '
      'stays separate', (tester) async {
    final (session, hook, _) = await _pumpChat(tester);
    hook.handler!(_requestEvent());
    await tester.pump();
    expect(find.text('Install open-design?'), findsOneWidget);
    expect(find.text('Runs: /opt/homebrew/bin/docker'), findsOneWidget);
    expect(session.answers, isEmpty);
    expect(find.byKey(const Key('connection-dismiss')), findsNothing);
    final before = _cardRect(tester);
    final slotBefore = _slotRect(tester);

    session.hold = Completer<void>();
    await tester.tap(find.byKey(_approveKey));
    await tester.pump();
    // In flight: the controls stay put but are disabled; no double send.
    expect(
      tester.widget<FilledButton>(find.byKey(_approveKey)).onPressed,
      isNull,
    );
    await tester.tap(find.byKey(_approveKey), warnIfMissed: false);
    expect(session.answers, hasLength(1));
    expect(find.byKey(_outcomeKey), findsNothing);
    final answer = session.answers.single;
    expect(answer.sessionId, _sessionId);
    expect(answer.opId, 'op-1');
    expect(answer.gsid, 'runtime-1');
    expect(
      answer.result,
      GatewayConnectionRequest.answerFor('open-design', approve: true),
    );

    // The gateway's transition lands, then the acknowledgement.
    hook.handler!(_updateEvent(seq: 1, state: 'initiated'));
    session.hold!.complete();
    await tester.pump();
    expect(find.byKey(_outcomeKey), findsOneWidget);
    expect(find.text('Approved'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(_outcomeKey),
        matching: find.byIcon(HermesIcons.check),
      ),
      findsOneWidget,
    );
    expect(find.byKey(_approveKey).hitTestable(), findsNothing);
    expect(find.byKey(_declineKey).hitTestable(), findsNothing);
    // Approved is not installed: the backend is still working.
    expect(find.text('MCP server · Working…'), findsOneWidget);
    expect(find.text('Answered'), findsOneWidget);
    expect(_cardRect(tester), before);
    expect(_slotRect(tester), slotBefore);

    hook.handler!(_updateEvent(seq: 3, state: 'connected', settled: true));
    await tester.pump();
    expect(find.text('Request finished'), findsOneWidget);
    expect(find.text('MCP server · Done'), findsOneWidget);
    expect(find.text('Approved'), findsOneWidget);
    expect(_cardRect(tester), before);

    // A stale lower-seq frame moves nothing and revives nothing.
    hook.handler!(_updateEvent(seq: 2, state: 'pending'));
    await tester.pump();
    expect(find.text('MCP server · Done'), findsOneWidget);
    expect(find.byKey(_approveKey).hitTestable(), findsNothing);
    expect(_card, findsOneWidget);
    expect(find.byKey(const Key('connection-dismiss')), findsNothing);
    expect(session.answers, hasLength(1));
  });

  testWidgets('decline: skipped for that row, then Declined in place at the '
      'same bounds', (tester) async {
    final (session, hook, _) = await _pumpChat(tester);
    hook.handler!(_requestEvent());
    await tester.pump();
    final before = _cardRect(tester);
    await tester.tap(find.byKey(_declineKey));
    await tester.pump();
    await tester.pump();
    expect(
      session.answers.single.result,
      GatewayConnectionRequest.answerFor('open-design', approve: false),
    );
    expect(find.text('Declined'), findsOneWidget);
    expect(find.byIcon(HermesIcons.check), findsNothing);
    expect(find.byKey(_declineKey).hitTestable(), findsNothing);
    expect(_cardRect(tester), before);
    hook.handler!(
      _updateEvent(
        seq: 1,
        state: 'skipped',
        settled: true,
        change: {
          'target': 'open-design',
          'from': 'pending',
          'to': 'skipped',
          'actor': 'user',
        },
      ),
    );
    await tester.pump();
    expect(find.text('Declined'), findsOneWidget);
    expect(find.text('MCP server · Declined'), findsOneWidget);
    expect(_cardRect(tester), before);
  });

  testWidgets('a decline given on another client is learned from the '
      'frame; an approval never is', (tester) async {
    final (session, hook, _) = await _pumpChat(tester);
    hook.handler!(_requestEvent());
    await tester.pump();
    final before = _cardRect(tester);
    hook.handler!(
      _updateEvent(
        seq: 1,
        state: 'skipped',
        change: {
          'target': 'open-design',
          'from': 'pending',
          'to': 'skipped',
          'actor': 'user',
        },
      ),
    );
    await tester.pump();
    expect(find.text('Declined'), findsOneWidget);
    expect(find.byKey(_approveKey).hitTestable(), findsNothing);
    expect(_cardRect(tester), before);
    expect(session.answers, isEmpty);

    // Approved rows move as the gateway's backend, never as the user: a
    // row that started without this phone's answer claims no approval.
    hook.handler!(_requestEvent(opId: 'op-2', toolCallId: 'call_2'));
    await tester.pump();
    hook.handler!(
      StreamEvent(
        type: 'connection.update',
        sessionId: 'runtime-1',
        data: {
          ..._updateEvent(opId: 'op-2', seq: 1, state: 'connected').data,
          'settled': true,
          'settled_at': _deadline - 10,
          'target': 'open-design',
          'from': 'pending',
          'to': 'initiated',
          'actor': 'backend_watcher',
        },
      ),
    );
    await tester.pump();
    expect(find.text('Not answered here'), findsOneWidget);
    expect(find.text('Approved'), findsNothing);
  });

  testWidgets('a credential row offers Decline only and explains why', (
    tester,
  ) async {
    final (session, hook, _) = await _pumpChat(tester);
    hook.handler!(
      _requestEvent(
        targets: [
          {
            'name': 'needs-token',
            'kind': 'mcp',
            'action': 'install',
            'state': 'pending',
            'required_env': [
              {
                'name': 'TOKEN',
                'required': true,
                'secret': true,
                'default': '',
              },
            ],
          },
        ],
      ),
    );
    await tester.pump();
    expect(
      find.byKey(const ValueKey('connection-approve-needs-token')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('connection-decline-needs-token')),
      findsOneWidget,
    );
    expect(find.textContaining('Android does not collect'), findsOneWidget);
    expect(session.answers, isEmpty);
  });

  testWidgets('a stale operation (4004) closes the card in place, without '
      'retrying or Dismiss', (tester) async {
    final (session, hook, _) = await _pumpChat(tester);
    hook.handler!(_requestEvent());
    await tester.pump();
    final before = _cardRect(tester);
    session.refuseWith = const GatewayConnectionRespondError(
      code: 4004,
      reason: 'UNKNOWN_OPERATION',
      message: 'No open operation with that op_id.',
    );
    await tester.tap(find.byKey(_approveKey));
    await tester.pump();
    await tester.pump();
    expect(find.text('This request is no longer open.'), findsOneWidget);
    expect(find.text('No longer open'), findsOneWidget);
    expect(find.text('Approved'), findsNothing);
    expect(find.byKey(_approveKey).hitTestable(), findsNothing);
    expect(find.byKey(const Key('connection-dismiss')), findsNothing);
    expect(session.answers, hasLength(1));
    expect(_cardRect(tester), before);
  });

  testWidgets('a transient failure keeps the card answerable and says so', (
    tester,
  ) async {
    final (session, hook, _) = await _pumpChat(tester);
    hook.handler!(_requestEvent());
    await tester.pump();
    session.refuseWith = const GatewayConnectionRespondError(
      message: 'The Desktop gateway is not connected.',
    );
    await tester.tap(find.byKey(_approveKey));
    await tester.pump();
    await tester.pump();
    expect(
      find.text(
        'Your answer was not delivered: The Desktop gateway is not connected.',
      ),
      findsOneWidget,
    );
    expect(find.byKey(_approveKey).hitTestable(), findsOneWidget);
    expect(find.text('Approved'), findsNothing);
    expect(find.byKey(const Key('connection-dismiss')), findsNothing);
  });

  testWidgets('past the deadline the controls give way to Timed out; nothing '
      'is sent', (tester) async {
    final (session, hook, clock) = await _pumpChat(tester);
    hook.handler!(_requestEvent());
    await tester.pump();
    expect(find.text('Answer within 5 min'), findsOneWidget);
    final before = _cardRect(tester);
    clock.value = DateTime.fromMillisecondsSinceEpoch(
      (_deadline * 1000).round() + 1,
    );
    await tester.pump(const Duration(minutes: 6));
    expect(find.text('Timed out. Ask Hermes again to retry.'), findsOneWidget);
    expect(find.text('Timed out'), findsOneWidget);
    expect(find.byKey(_approveKey).hitTestable(), findsNothing);
    expect(session.answers, isEmpty);
    expect(_cardRect(tester).height, before.height);
  });

  testWidgets('another session\'s operation and account updates never show', (
    tester,
  ) async {
    final (_, hook, _) = await _pumpChat(tester);
    hook.handler!(
      StreamEvent(
        type: 'connection.update',
        sessionId: 'runtime-1',
        data: {
          ..._updateEvent(seq: 1, state: 'pending').data,
          'owner': {'type': 'account'},
        },
      ),
    );
    await tester.pump();
    expect(_card, findsNothing);
  });

  testWidgets('reopening the chat shows the same decided card without its '
      'controls, even when a stale frame is replayed', (tester) async {
    final (session, hook, _) = await _pumpChat(tester);
    hook.handler!(_requestEvent());
    await tester.pump();
    await tester.tap(find.byKey(_approveKey));
    await tester.pump();
    await tester.pump();
    expect(find.text('Approved'), findsOneWidget);
    final decidedHeight = _cardRect(tester).height;

    // Leave the chat and open it again on the same device.
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    final (reopened, hook2, _) = await _pumpChat(
      tester,
      resetPreferences: false,
    );
    await tester.pump(const Duration(milliseconds: 50));
    expect(_card, findsOneWidget);
    expect(find.text('Approved'), findsOneWidget);
    expect(find.byKey(_approveKey).hitTestable(), findsNothing);
    expect(find.byKey(_declineKey).hitTestable(), findsNothing);
    expect(_cardRect(tester).height, decidedHeight);

    // The client's cached first frame comes back: nothing revives.
    hook2.handler!(_requestEvent());
    await tester.pump();
    expect(_card, findsOneWidget);
    expect(find.text('Approved'), findsOneWidget);
    expect(find.byKey(_approveKey).hitTestable(), findsNothing);
    expect(session.answers, hasLength(1));
    expect(reopened.answers, isEmpty);

    // What the chat persisted holds no credentials or secret payloads.
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs
        .getKeys()
        .where((key) => key.startsWith('connection_cards.v1.'))
        .map(prefs.getString)
        .join();
    expect(stored, contains('"decision":"approved"'));
    expect(stored, isNot(contains('required_env')));
    expect(stored, isNot(contains('fixture-key')));
  });

  testWidgets('a restored card that was never answered stays inert until '
      'the gateway resends it', (tester) async {
    final (_, hook, _) = await _pumpChat(tester);
    hook.handler!(_requestEvent());
    await tester.pump();
    final openHeight = _cardRect(tester).height;
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    final (reopened, hook2, _) = await _pumpChat(
      tester,
      resetPreferences: false,
    );
    await tester.pump(const Duration(milliseconds: 50));
    expect(_card, findsOneWidget);
    expect(find.byKey(_approveKey).hitTestable(), findsNothing);
    expect(find.text('Not answered'), findsOneWidget);
    expect(_cardRect(tester).height, openHeight);
    // A live frame for the still-open operation brings the controls back.
    hook2.handler!(_requestEvent(seq: 1));
    await tester.pump();
    expect(find.byKey(_approveKey).hitTestable(), findsOneWidget);
    expect(reopened.answers, isEmpty);
  });

  testWidgets('the open card meets tap-target, label and contrast guidelines '
      'and names the row in each button label', (tester) async {
    final handle = tester.ensureSemantics();
    final request = GatewayConnectionRequest.fromPayload(
      _requestEvent().data,
      gatewaySessionId: 'runtime-1',
    )!;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SizedBox(
            width: 360,
            child: GatewayConnectionCard(
              record: ConnectionCardRecord.open(
                request,
                createdAt: DateTime.fromMillisecondsSinceEpoch(0),
              ),
              now: DateTime.fromMillisecondsSinceEpoch(0),
              onApprove: (_) {},
              onDecline: (_) {},
              onContinue: () {},
            ),
          ),
        ),
      ),
    );
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    expect(find.bySemanticsLabel('Approve open-design'), findsOneWidget);
    expect(find.bySemanticsLabel('Decline open-design'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('the decided outcome is read-only to accessibility services: '
      'labelled, not a button, no tap, and the hidden controls are gone', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final request = GatewayConnectionRequest.fromPayload(
      _requestEvent().data,
      gatewaySessionId: 'runtime-1',
    )!;
    Widget card(ConnectionCardRecord record) => MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: SizedBox(
          width: 360,
          child: GatewayConnectionCard(
            record: record,
            now: DateTime.fromMillisecondsSinceEpoch(0),
            onApprove: (_) {},
            onDecline: (_) {},
            onContinue: () {},
          ),
        ),
      ),
    );
    final open = ConnectionCardRecord.open(
      request,
      createdAt: DateTime.fromMillisecondsSinceEpoch(0),
    );
    await tester.pumpWidget(card(open));
    final before = _cardRect(tester);
    await tester.pumpWidget(
      card(open.withDecision('open-design', ConnectionDecision.approved)),
    );
    expect(_cardRect(tester), before);
    final data = tester
        .getSemantics(find.byKey(_outcomeKey))
        .getSemanticsData();
    expect(data.label, 'Approved: Install open-design?');
    expect(data.hasAction(SemanticsAction.tap), isFalse);
    expect(data.flagsCollection.isButton, isFalse);
    // The live semantics tree (what TalkBack reads) has no hidden control.
    final labels = _semanticsLabels(tester.getSemantics(find.byType(Scaffold)));
    expect(labels, contains('Approved: Install open-design?'));
    expect(labels, isNot(contains('Approve open-design')));
    expect(labels, isNot(contains('Decline open-design')));
    await expectLater(tester, meetsGuideline(textContrastGuideline));

    await tester.pumpWidget(
      card(open.withDecision('open-design', ConnectionDecision.declined)),
    );
    expect(
      tester.getSemantics(find.byKey(_outcomeKey)).getSemanticsData().label,
      'Declined: Install open-design?',
    );
    expect(_cardRect(tester), before);
    handle.dispose();
  });

  testWidgets('bounds hold at large text and narrow width too', (tester) async {
    final request = GatewayConnectionRequest.fromPayload(
      _requestEvent().data,
      gatewaySessionId: 'runtime-1',
    )!;
    final open = ConnectionCardRecord.open(
      request,
      createdAt: DateTime.fromMillisecondsSinceEpoch(0),
    );
    Widget card(ConnectionCardRecord record) => MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(2)),
        child: Scaffold(
          body: SingleChildScrollView(
            child: SizedBox(
              width: 300,
              child: GatewayConnectionCard(
                record: record,
                now: DateTime.fromMillisecondsSinceEpoch(0),
                onApprove: (_) {},
                onDecline: (_) {},
                onContinue: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpWidget(card(open));
    final before = _cardRect(tester);
    await tester.pumpWidget(
      card(open.withDecision('open-design', ConnectionDecision.approved)),
    );
    expect(_cardRect(tester), before);
    expect(tester.takeException(), isNull);
  });
}
