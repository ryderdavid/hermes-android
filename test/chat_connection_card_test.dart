// The manage_connections card in ChatScreen (hmy-bvh): a connection.request
// event shows an explicit Approve / Decline card above the composer; taps
// send connection.respond with the operation's own id and session; nothing
// answers on its own; updates move the card; timeouts and stale operations
// close it.
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:hermes_android/core/models/gateway_connection_request.dart';
import 'package:hermes_android/core/screens/chat_screen.dart';
import 'package:hermes_android/core/services/connection_manager.dart';
import 'package:hermes_android/core/services/desktop_gateway_client.dart';
import 'package:hermes_android/core/services/ws_client.dart';
import 'package:hermes_android/core/widgets/gateway_connection_card.dart';
import 'package:hermes_android/l10n/app_localizations.dart';

import 'support/fake_voice_composer_adapter.dart';
import 'support/inert_turn_application_session.dart';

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
  List<Map<String, dynamic>>? targets,
}) => StreamEvent(
  type: 'connection.request',
  sessionId: 'runtime-1',
  data: {
    'session_id': 'runtime-1',
    'op_id': opId,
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
_pumpChat(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({'verbose_mode': false});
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
        connection: SavedConnection(
          id: 'connection-card-fixture',
          label: 'Connection card fixture',
          host: 'fixture.invalid',
          port: 8000,
          apiKey: 'fixture',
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
          apiKey: 'fixture',
          httpClient: MockClient(
            (_) async => http.Response(jsonEncode({'data': []}), 200),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 120));
  return (session, hook, clock);
}

void main() {
  testWidgets('approve sends the exact op, session and row, once', (
    tester,
  ) async {
    final (session, hook, _) = await _pumpChat(tester);
    expect(find.byType(GatewayConnectionCard), findsNothing);

    hook.handler!(_requestEvent());
    await tester.pump();
    expect(find.byType(GatewayConnectionCard), findsOneWidget);
    expect(find.text('Install open-design?'), findsOneWidget);
    expect(find.text('Runs: /opt/homebrew/bin/docker'), findsOneWidget);
    // Nothing is answered without a tap.
    expect(session.answers, isEmpty);

    session.hold = Completer<void>();
    await tester.tap(
      find.byKey(const ValueKey('connection-approve-open-design')),
    );
    await tester.pump();
    // While the answer is in flight the buttons are gone: no double send.
    expect(
      find.byKey(const ValueKey('connection-approve-open-design')),
      findsNothing,
    );
    expect(session.answers, hasLength(1));
    final answer = session.answers.single;
    expect(answer.sessionId, _sessionId);
    expect(answer.opId, 'op-1');
    expect(answer.gsid, 'runtime-1');
    expect(
      answer.result,
      GatewayConnectionRequest.answerFor('open-design', approve: true),
    );

    // The gateway's transition lands, then the reply.
    hook.handler!(_updateEvent(seq: 1, state: 'initiated'));
    session.hold!.complete();
    await tester.pump();
    expect(find.text('MCP server · Working…'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('connection-approve-open-design')),
      findsNothing,
    );

    hook.handler!(_updateEvent(seq: 3, state: 'connected', settled: true));
    await tester.pump();
    expect(find.text('Request finished'), findsOneWidget);
    expect(find.text('MCP server · Done'), findsOneWidget);
    // A stale lower-seq frame cannot reopen the row.
    hook.handler!(_updateEvent(seq: 2, state: 'pending'));
    await tester.pump();
    expect(find.text('MCP server · Done'), findsOneWidget);

    await tester.tap(find.byKey(const Key('connection-dismiss')));
    await tester.pump();
    expect(find.byType(GatewayConnectionCard), findsNothing);
    expect(session.answers, hasLength(1));
  });

  testWidgets('decline sends skipped for that row', (tester) async {
    final (session, hook, _) = await _pumpChat(tester);
    hook.handler!(_requestEvent());
    await tester.pump();
    await tester.tap(
      find.byKey(const ValueKey('connection-decline-open-design')),
    );
    await tester.pump();
    expect(
      session.answers.single.result,
      GatewayConnectionRequest.answerFor('open-design', approve: false),
    );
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

  testWidgets('a stale operation (4004) closes the card without retrying', (
    tester,
  ) async {
    final (session, hook, _) = await _pumpChat(tester);
    hook.handler!(_requestEvent());
    await tester.pump();
    session.refuseWith = const GatewayConnectionRespondError(
      code: 4004,
      reason: 'UNKNOWN_OPERATION',
      message: 'No open operation with that op_id.',
    );
    await tester.tap(
      find.byKey(const ValueKey('connection-approve-open-design')),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text('This request is no longer open.'), findsOneWidget);
    expect(find.byKey(const Key('connection-error')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('connection-approve-open-design')),
      findsNothing,
    );
    expect(session.answers, hasLength(1));
    await tester.tap(find.byKey(const Key('connection-dismiss')));
    await tester.pump();
    expect(find.byType(GatewayConnectionCard), findsNothing);
  });

  testWidgets('a transient failure keeps the card answerable', (tester) async {
    final (session, hook, _) = await _pumpChat(tester);
    hook.handler!(_requestEvent());
    await tester.pump();
    session.refuseWith = const GatewayConnectionRespondError(
      message: 'The Desktop gateway is not connected.',
    );
    await tester.tap(
      find.byKey(const ValueKey('connection-approve-open-design')),
    );
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const Key('connection-error')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('connection-approve-open-design')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('connection-dismiss')), findsNothing);
  });

  testWidgets('past the deadline the buttons go away; nothing is sent', (
    tester,
  ) async {
    final (session, hook, clock) = await _pumpChat(tester);
    hook.handler!(_requestEvent());
    await tester.pump();
    expect(find.text('Answer within 5 min'), findsOneWidget);
    clock.value = DateTime.fromMillisecondsSinceEpoch(
      (_deadline * 1000).round() + 1,
    );
    // Any rebuild re-reads the clock (the real timer fires at the deadline).
    hook.handler!(_updateEvent(seq: 0, state: 'pending'));
    await tester.pump(const Duration(minutes: 6));
    expect(
      find.text('This request timed out. Ask Hermes again to retry.'),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('connection-approve-open-design')),
      findsNothing,
    );
    expect(session.answers, isEmpty);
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
    expect(find.byType(GatewayConnectionCard), findsNothing);
  });

  testWidgets('the card meets tap-target and label guidelines and names '
      'the row in each button label', (tester) async {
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
          body: GatewayConnectionCard(
            request: request,
            now: DateTime.fromMillisecondsSinceEpoch(0),
            onApprove: (_) {},
            onDecline: (_) {},
            onContinue: () {},
            onDismiss: () {},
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
}
