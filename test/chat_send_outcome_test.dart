// hmy-mf90: the legacy (stock gateway) send path tells three outcomes apart.
// Only an explicit refusal may say "Send failed". A written send whose
// acknowledgement or final event went missing keeps its bubble, says so
// calmly, and reconciles from server history — never by sending again.
import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/screens/chat_screen.dart';
import 'package:hermes_android/core/services/connection_manager.dart';
import 'package:hermes_android/core/services/desktop_gateway_client.dart';
import 'package:hermes_android/core/services/ws_client.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_voice_composer_adapter.dart';

import 'package:hermes_android/l10n/app_localizations.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

const _waiting = 'Sent — waiting for Hermes to confirm.';
const _stillWorking =
    'Sent — Hermes is still working. The reply will appear here when it '
    'finishes.';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'verbose_mode': false});
  });

  testWidgets('delayed acknowledgement keeps the bubble and adopts the '
      'accepted turn from history without resending', (tester) async {
    final hook = TestDesktopConnectionHook();
    final history = _HistoryClient();
    var submitCount = 0;
    await _pumpChat(
      tester,
      hook: hook,
      history: history,
      remoteSubmit:
          ({
            required sessionId,
            required text,
            required onEvent,
            required onSent,
          }) async {
            submitCount += 1;
            onSent();
            throw PromptSubmitOutcomeUnknown(
              'prompt.submit',
              'Timeout',
              phase: PromptSubmitOutcomePhase.acknowledgment,
            );
          },
    );
    hook.handler?.call(DesktopConnectionState.connected);
    await tester.pump();

    await tester.enterText(find.byType(TextField), 'Long running task');
    await tester.tap(find.byTooltip('Send'));
    await tester.pump();
    await tester.pump();

    expect(find.textContaining('Send failed'), findsNothing);
    expect(find.text(_waiting), findsOneWidget);
    expect(find.text('Long running task'), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      isEmpty,
    );

    // The gateway has no record of the send yet: the bubble stays.
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    expect(history.messageRequestCount, greaterThan(1));
    expect(find.text('Long running task'), findsOneWidget);

    // The late acceptance shows up in history, then the reply.
    history.userRow = true;
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Long running task'), findsOneWidget);
    history.replyRow = true;
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();

    expect(find.text('Long running task'), findsOneWidget);
    expect(find.text('Server-side final response'), findsOneWidget);
    expect(submitCount, 1, reason: 'an unknown outcome is never resent');
    final settledRequests = history.messageRequestCount;
    await tester.pump(const Duration(seconds: 40));
    expect(history.messageRequestCount, settledRequests);
  });

  testWidgets('missing completion after acceptance reconciles the reply '
      'with no duplicate bubble', (tester) async {
    final hook = TestDesktopConnectionHook();
    final history = _HistoryClient();
    var submitCount = 0;
    await _pumpChat(
      tester,
      hook: hook,
      history: history,
      remoteSubmit:
          ({
            required sessionId,
            required text,
            required onEvent,
            required onSent,
          }) async {
            submitCount += 1;
            onSent();
            throw PromptSubmitOutcomeUnknown(
              'prompt.submit',
              'Timeout',
              phase: PromptSubmitOutcomePhase.completion,
            );
          },
    );
    hook.handler?.call(DesktopConnectionState.connected);
    await tester.pump();
    history.userRow = true;

    await tester.enterText(find.byType(TextField), 'Long running task');
    await tester.tap(find.byTooltip('Send'));
    await tester.pump();
    await tester.pump();

    expect(find.textContaining('Send failed'), findsNothing);
    expect(find.text(_stillWorking), findsOneWidget);
    expect(find.text('Long running task'), findsOneWidget);
    expect(
      tester
          .widget<IconButton>(
            find.widgetWithIcon(IconButton, HermesIcons.sendFill),
          )
          .onPressed,
      isNull,
      reason: 'the unresolved turn blocks a second send until it settles',
    );

    history.replyRow = true;
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();
    expect(find.text('Long running task'), findsOneWidget);
    expect(find.text('Server-side final response'), findsOneWidget);
    expect(submitCount, 1);
    await tester.enterText(find.byType(TextField), 'Next');
    await tester.pump();
    expect(
      tester
          .widget<IconButton>(
            find.widgetWithIcon(IconButton, HermesIcons.sendFill),
          )
          .onPressed,
      isNotNull,
    );
  });

  testWidgets('explicit refusal says the send failed and restores the draft', (
    tester,
  ) async {
    final hook = TestDesktopConnectionHook();
    final history = _HistoryClient();
    await _pumpChat(
      tester,
      hook: hook,
      history: history,
      remoteSubmit:
          ({
            required sessionId,
            required text,
            required onEvent,
            required onSent,
          }) async {
            onSent();
            throw JsonRpcError(
              'prompt.submit',
              'The gateway is running a turn in this chat. Nothing was sent.',
              code: 4090,
              reason: 'SESSION_OWNER_BUSY',
            );
          },
    );
    hook.handler?.call(DesktopConnectionState.connected);
    await tester.pump();

    await tester.enterText(find.byType(TextField), 'Refused prompt');
    await tester.tap(find.byTooltip('Send'));
    await tester.pump();
    await tester.pump();

    expect(find.textContaining('Send failed:'), findsOneWidget);
    expect(find.text(_waiting), findsNothing);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'Refused prompt',
    );
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<IconButton>(
            find.widgetWithIcon(IconButton, HermesIcons.sendFill),
          )
          .onPressed,
      isNotNull,
    );
  });

  testWidgets('a long-running accepted turn streams past ten minutes '
      'without any failure', (tester) async {
    final hook = TestDesktopConnectionHook();
    final history = _HistoryClient();
    final finished = Completer<void>();
    late StreamCallback emit;
    await _pumpChat(
      tester,
      hook: hook,
      history: history,
      remoteSubmit:
          ({
            required sessionId,
            required text,
            required onEvent,
            required onSent,
          }) {
            emit = onEvent;
            onSent();
            return finished.future;
          },
    );
    hook.handler?.call(DesktopConnectionState.connected);
    await tester.pump();

    await tester.enterText(find.byType(TextField), 'Long running task');
    await tester.tap(find.byTooltip('Send'));
    await tester.pump();

    for (var minute = 0; minute < 24; minute += 1) {
      await tester.pump(const Duration(minutes: 1));
    }
    emit(
      StreamEvent(
        type: 'message.delta',
        data: const {'text': 'Still going after 24 minutes'},
        sessionId: 'outcome-session',
      ),
    );
    await tester.pump();
    expect(find.textContaining('Send failed'), findsNothing);
    expect(find.text(_waiting), findsNothing);
    expect(find.text('Long running task'), findsOneWidget);

    finished.complete();
    await tester.pumpAndSettle();
    expect(find.textContaining('Send failed'), findsNothing);
    expect(find.text('Long running task'), findsOneWidget);
  });
}

Future<void> _pumpChat(
  WidgetTester tester, {
  required TestDesktopConnectionHook hook,
  required _HistoryClient history,
  required TestRemotePromptSubmit remoteSubmit,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: ChatScreen(
        connection: SavedConnection(
          id: 'outcome-fixture',
          label: 'Outcome fixture',
          host: 'outcome.fixture',
          port: 8642,
          apiKey: 'outcome-key',
        ),
        session: const Session(
          id: 'outcome-session',
          title: 'Outcome chat',
          model: 'fixture-model',
          source: 'test',
          messageCount: 0,
          isActive: true,
          preview: '',
          startedAt: 1,
        ),
        testApiClient: ApiClient(
          baseUrl: 'http://outcome.fixture',
          apiKey: 'outcome-key',
          httpClient: history,
        ),
        testRemotePromptSubmit: remoteSubmit,
        testDesktopConnectionHook: hook,
        testDesktopSessionEnsured: () {},
        testStoredSessionKey: (_) => 'stored_outcome',
        testVoiceComposerAdapter: FakeVoiceComposerAdapter(),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pumpAndSettle();
}

/// Durable history: one earlier exchange, then (once the gateway has it)
/// the sent user row and later the reply, with row ids like the stock
/// endpoint.
class _HistoryClient extends http.BaseClient {
  int messageRequestCount = 0;
  bool userRow = false;
  bool replyRow = false;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (request.method == 'GET' && request.url.path.endsWith('/messages')) {
      messageRequestCount += 1;
      final messages = [
        {'id': 1, 'role': 'user', 'content': 'Earlier question'},
        {'id': 2, 'role': 'assistant', 'content': 'Earlier answer'},
        if (userRow) {'id': 3, 'role': 'user', 'content': 'Long running task'},
        if (userRow && replyRow)
          {
            'id': 4,
            'role': 'assistant',
            'content': 'Server-side final response',
          },
      ];
      return http.StreamedResponse(
        Stream.value(utf8.encode(jsonEncode({'data': messages}))),
        200,
        headers: {'content-type': 'application/json'},
      );
    }
    return http.StreamedResponse(
      Stream.value(utf8.encode(jsonEncode({'error': 'unexpected request'}))),
      404,
      headers: {'content-type': 'application/json'},
    );
  }
}
