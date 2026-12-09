// Task 8.3 (P8), hmy-b9hc.2.11: the chat route itself is restorable, so
// after the process ends the chat comes back from its ids, with its
// expanded surface and its reading position; a chat whose session or
// connection is gone lands quietly on the chat list.
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/l10n/l10n.dart';
import 'package:hermes_android/core/screens/chat_screen.dart';
import 'package:hermes_android/core/screens/restorable_routes.dart';
import 'package:hermes_android/core/services/connection_manager.dart';
import 'package:hermes_android/core/surfaces/chat_view_restoration.dart';
import 'package:hermes_android/core/surfaces/surfaces_preference.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/a2ui_payloads.dart';
import 'support/fake_surfaces.dart';
import 'support/fake_voice_composer_adapter.dart';

const _apiKey = 'fixture-secret-key';

final _connection = SavedConnection(
  id: 'restore-fixture',
  label: 'Restore fixture',
  host: 'restore-fixture.invalid',
  port: 8642,
  apiKey: _apiKey,
);

const _session = Session(
  id: 'restore-session',
  title: 'Restored chat',
  model: 'fixture-model',
  source: 'api_server',
  messageCount: 16,
  isActive: true,
  preview: '',
  startedAt: 1,
);

/// Several screens of messages, then a card.
final _rows = <Map<String, dynamic>>[
  for (var i = 0; i < 14; i++)
    {
      'id': i + 1,
      'role': i.isEven ? 'user' : 'assistant',
      'content': 'message $i\n${List.filled(6, 'filler').join('\n')}',
    },
  {
    'id': 21,
    'role': 'assistant',
    'content': '',
    'tool_calls': [
      {
        'id': 'call_21',
        'type': 'function',
        'function': {'name': 'ui_render', 'arguments': '{}'},
      },
    ],
  },
  {
    'id': 22,
    'role': 'tool',
    'tool_call_id': 'call_21',
    'tool_name': 'ui_render',
    'content': 'Surface calculator shown.',
    'display_kind': 'ui_surface',
    'display_metadata': {
      'surface_id': a2uiSurfaceId,
      'name': 'calculator',
      'renderer': 'a2ui',
      'revision': 3,
      'title': 'Calculator',
      'status': 'ready',
      'fallback_text': 'Calculator',
    },
  },
  {'id': 23, 'role': 'assistant', 'content': 'Here it is.'},
];

http.Client _history() => MockClient(
  (request) async => http.Response(
    jsonEncode(
      request.url.path.endsWith('/messages')
          ? {'data': _rows}
          : <String, dynamic>{},
    ),
    200,
    headers: {'content-type': 'application/json; charset=utf-8'},
  ),
);

class _Fixture {
  final gateway = FakeSurfacesGateway()
    ..surfaces[a2uiSurfaceId] = a2uiEnvelope(a2uiCalculator(), revision: 3);
  var connections = <SavedConnection>[_connection];
  var sessions = <String, Session>{_session.id: _session};
  final reads = <String>[];

  Widget chat(SavedConnection connection, Session session) => ChatScreen(
    connection: connection,
    session: session,
    testApiClient: ApiClient(
      baseUrl: 'https://restore-fixture.invalid',
      apiKey: _apiKey,
      httpClient: _history(),
    ),
    testVoiceComposerAdapter: FakeVoiceComposerAdapter(),
    testSurfacesGateway: gateway,
  );

  Widget app() => RootRestorationScope(
    restorationId: 'root',
    child: MaterialApp(
      restorationScopeId: 'app',
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: preferredSupportedLocales(),
      localeListResolutionCallback: resolvePreferredLocale,
      builder: (context, child) => RestorableRoutesScope(
        connections: () => connections,
        sessionReader: (connection, id) async {
          reads.add(id);
          return sessions[id];
        },
        chatBuilder: (target) => chat(target.connection, target.session),
        child: child!,
      ),
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () => pushRestorableChat(
                Navigator.of(context),
                connection: _connection,
                session: _session,
                builder: (_) => chat(_connection, _session),
              ),
              child: const Text('Chat list'),
            ),
          ),
        ),
      ),
    ),
  );
}

void _mockImagePicker() {
  const picker = MethodChannel('plugins.flutter.io/image_picker');
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(picker, (_) async => null);
  addTearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(picker, null),
  );
}

Future<void> _pumpAndOpenChat(WidgetTester tester, _Fixture fixture) async {
  // A tablet: the expanded surface sits beside the transcript.
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(1280, 800);
  addTearDown(tester.view.reset);
  _mockImagePicker();
  await tester.pumpWidget(fixture.app());
  await tester.tap(find.text('Chat list'));
  await tester.pumpAndSettle();
  expect(find.byType(ChatScreen), findsOneWidget);
}

/// The filler messages on screen, and where each is drawn.
String _inView(WidgetTester tester) => [
  for (var i = 0; i < 14; i++)
    for (final message
        in find
            .textContaining(RegExp('message $i\\b'), findRichText: true)
            .evaluate()
            .take(1))
      '$i@${tester.getRect(find.byWidget(message.widget)).top.round()}',
].join(' ');

/// The restoration data the app would hand the system, as text.
Future<String> _saved(WidgetTester tester) async {
  final data = await tester.getRestorationData();
  // ignore: invalid_use_of_protected_member
  final binary = data.binary!;
  return const StandardMessageCodec()
      .decodeMessage(ByteData.sublistView(binary))
      .toString();
}

ChatViewRestorationState _view(WidgetTester tester) =>
    tester.state<ChatViewRestorationState>(find.byType(ChatViewRestoration));

ScrollPosition _transcript(WidgetTester tester) => tester
    .widget<ChatViewRestoration>(find.byType(ChatViewRestoration))
    .scrollController
    .position;

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'verbose_mode': false});
    surfacesEnabled.value = true;
  });
  tearDown(() => surfacesEnabled.value = false);

  testWidgets('the chat comes back after a restart, rebuilt from its ids, '
      'with its expanded surface and reading position', (tester) async {
    final fixture = _Fixture();
    await _pumpAndOpenChat(tester, fixture);

    await tester.tap(find.text('Expand').first);
    await tester.pumpAndSettle();
    final position = _transcript(tester);
    expect(position.maxScrollExtent, greaterThan(800));
    position.jumpTo(position.maxScrollExtent - 600);
    await tester.pumpAndSettle();
    expect(_view(tester).expandedSurface, a2uiSurfaceId);
    expect(_view(tester).displayedRevision, 3);
    final before = _view(tester);
    final fromEnd = position.maxScrollExtent - position.pixels;
    expect(fromEnd, greaterThan(300));
    final inView = _inView(tester);

    // Ids only: no key, no document, no transcript in restoration data.
    final saved = await _saved(tester);
    expect(saved, contains(_session.id));
    expect(saved, contains(_connection.id));
    expect(saved, isNot(contains(_apiKey)));
    expect(saved, isNot(contains('message 3')));
    expect(saved, isNot(contains('Calculator')));

    final readsBefore = fixture.gateway.reads.length;
    await tester.restartAndRestore();
    await tester.pumpAndSettle();

    expect(fixture.reads, [_session.id]);
    expect(find.byType(ChatScreen), findsOneWidget);
    final after = _view(tester);
    expect(identical(before, after), isFalse);
    // The document was read from the gateway again, then reopened.
    expect(fixture.gateway.reads.length, greaterThan(readsBefore));
    expect(after.restoredSurface, isNull, reason: 'reopened');
    expect(after.expandedSurface, a2uiSurfaceId);
    expect(after.displayedRevision, 3);
    final restored = _transcript(tester);
    expect(restored.maxScrollExtent - restored.pixels, closeTo(fromEnd, 0.5));
    // The same messages, drawn in the same places.
    expect(_inView(tester), inView);
    expect(tester.takeException(), isNull);

    // Back still leads to the chat list.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Chat list'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('a session that no longer exists lands quietly on the chat '
      'list', (tester) async {
    final fixture = _Fixture();
    await _pumpAndOpenChat(tester, fixture);

    expect(await _saved(tester), contains(_session.id));
    fixture.sessions = {};
    await tester.restartAndRestore();
    await tester.pumpAndSettle();

    expect(fixture.reads, [_session.id]);
    expect(find.byType(ChatScreen), findsNothing);
    expect(find.text('Chat list'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Nothing is left to restore a second time.
    await tester.restartAndRestore();
    await tester.pumpAndSettle();
    expect(find.byType(ChatScreen), findsNothing);
    expect(fixture.reads, [_session.id]);
  });

  testWidgets('a connection that no longer exists lands quietly on the chat '
      'list without reading the session', (tester) async {
    final fixture = _Fixture();
    await _pumpAndOpenChat(tester, fixture);

    expect(await _saved(tester), contains(_session.id));
    fixture.connections = [];
    await tester.restartAndRestore();
    await tester.pumpAndSettle();

    expect(fixture.reads, isEmpty);
    expect(find.byType(ChatScreen), findsNothing);
    expect(find.text('Chat list'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
