// Route failures and route notes in a live chat (openspec gemini-chat-routes
// task 6.4): message.complete's error_surface becomes an error row with
// Retry and Change model; Antigravity's fresh-session line and the Gemini
// API budget notices stay in the chat as one-line notes.
import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/screens/chat_screen.dart';
import 'package:hermes_android/core/services/connection_manager.dart';
import 'package:hermes_android/core/services/ws_client.dart';
import 'package:hermes_android/core/widgets/activity_row.dart';
import 'package:hermes_android/core/widgets/route_error_row.dart';
import 'package:hermes_android/l10n/app_localizations.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

const _notSignedIn =
    'Antigravity is not signed in. Run `agy` once on the Mac to sign in.';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'verbose_mode': false});
  });

  testWidgets('a route failure draws the error row; Retry resends', (
    tester,
  ) async {
    final remote = await _startRemoteTurn(tester, 'route-error');
    remote.emit('message.complete', {
      'text': '$_notSignedIn\nDetails: ACP -32000',
      'status': 'error',
      'error_surface': {
        'layer': 'provider',
        'code': 'antigravity_not_signed_in',
        'retryable': true,
        'message': _notSignedIn,
        'actions': ['retry', 'change_model'],
      },
    });
    remote.finish();
    await tester.pumpAndSettle();

    expect(find.byType(RouteErrorRow), findsOneWidget);
    expect(find.text(_notSignedIn), findsOneWidget);
    // The row replaces the plain bubble of the same failure text.
    expect(
      find.byWidgetPredicate((w) => w is MessageBubble && !w.isUser),
      findsNothing,
    );
    expect(find.text('Change model'), findsOneWidget);

    await tester.tap(find.byKey(RouteErrorRow.retryKey));
    await tester.pump();
    expect(remote.submits, ['go', 'go']);
    remote.finish();
    await tester.pumpAndSettle();
  });

  testWidgets('a plain failure keeps its bubble and has no route row', (
    tester,
  ) async {
    final remote = await _startRemoteTurn(tester, 'plain-error');
    remote.emit('message.complete', {
      'text': 'The provider did not answer',
      'status': 'error',
      'error_surface': {
        'layer': 'provider',
        'code': 'timeout',
        'retryable': true,
      },
    });
    remote.finish();
    await tester.pumpAndSettle();
    expect(find.byType(RouteErrorRow), findsNothing);
    expect(find.text('The provider did not answer'), findsOneWidget);
  });

  testWidgets('the fresh-session line stays as a one-line note', (
    tester,
  ) async {
    const line =
        "Antigravity started a fresh session and was given this chat's recent messages.";
    final remote = await _startRemoteTurn(tester, 'fresh-session');
    remote.emit('status.update', {'kind': 'status', 'text': line});
    remote.emit('message.delta', {'text': 'Hello again'});
    remote.emit('message.complete', {'text': 'Hello again'});
    remote.finish();
    await tester.pumpAndSettle();
    final rows = tester.widgetList<ActivityRow>(find.byType(ActivityRow));
    expect(rows.map((row) => row.label), contains(line));
  });
}

Future<_RemotePrompt> _startRemoteTurn(WidgetTester tester, String id) async {
  final remote = _RemotePrompt();
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: ChatScreen(
        connection: SavedConnection(
          id: id,
          label: 'Fixture',
          host: 'fixture.example',
          port: 8642,
          apiKey: 'synthetic-test-key',
        ),
        session: Session(
          id: id,
          title: 'Fixture chat',
          model: 'gemini-4-neon',
          source: 'test',
          messageCount: 0,
          isActive: true,
          preview: '',
          startedAt: 1,
        ),
        testApiClient: ApiClient(
          baseUrl: 'http://fixture.example',
          apiKey: 'synthetic-test-key',
          httpClient: _EmptyHistory(),
        ),
        testRemotePromptSubmit: remote.submit,
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField), 'go');
  await tester.tap(find.byTooltip('Send'));
  await tester.pump();
  await remote.started.future;
  return remote;
}

class _RemotePrompt {
  final Completer<void> started = Completer<void>();
  final submits = <String>[];
  Completer<void>? _completion;
  StreamCallback? _onEvent;

  Future<void> submit({
    required String sessionId,
    required String text,
    required StreamCallback onEvent,
    required void Function() onSent,
  }) async {
    submits.add(text);
    onSent();
    _onEvent = onEvent;
    _completion = Completer<void>();
    if (!started.isCompleted) started.complete();
    await _completion!.future;
  }

  void emit(String type, Map<String, dynamic> data) {
    _onEvent!(StreamEvent(type: type, data: data));
  }

  void finish() {
    if (!_completion!.isCompleted) _completion!.complete();
  }
}

class _EmptyHistory extends http.BaseClient {
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final body =
        request.method == 'GET' && request.url.path.endsWith('/messages')
        ? {'data': <Object>[]}
        : {'error': 'unexpected request'};
    return http.StreamedResponse(
      Stream.value(utf8.encode(jsonEncode(body))),
      body.containsKey('data') ? 200 : 404,
      headers: {'content-type': 'application/json'},
    );
  }
}
