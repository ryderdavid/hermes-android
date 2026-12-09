import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/screens/chat_screen.dart';
import 'package:hermes_android/core/services/connection_manager.dart';
import 'package:hermes_android/core/services/ws_client.dart';
import 'package:hermes_android/core/utils/session_title_sync.dart';
import 'package:hermes_android/core/widgets/chat_title_block.dart';
import 'package:hermes_android/l10n/app_localizations.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_voice_composer_adapter.dart';

const _session = Session(
  id: 'mobile-1',
  title: 'New chat',
  model: 'test-model',
  source: 'api_server',
  messageCount: 2,
  isActive: false,
  preview: '',
  startedAt: 10,
);

class _Harness {
  final hook = TestDesktopAsyncEventHook();
  final reads = <String>[];
  Map<String, dynamic> Function(String id) stored = (id) => {
    'id': id,
    'title': '',
  };
  Completer<void>? holdRead;

  Future<Map<String, dynamic>> read(String id) async {
    reads.add(id);
    final hold = holdRead;
    if (hold != null) await hold.future;
    return stored(id);
  }

  void emit(String type, Map<String, dynamic> data) =>
      hook.handler?.call(StreamEvent(type: type, data: data));
}

Future<_Harness> _mount(WidgetTester tester, {_Harness? harness}) async {
  SharedPreferences.setMockInitialValues({'verbose_mode': false});
  final h = harness ?? _Harness();
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: ChatScreen(
        connection: SavedConnection(
          id: 'title-sync',
          label: 'Test',
          host: 'fixture',
          port: 8642,
          apiKey: 'test-key',
        ),
        session: _session,
        testApiClient: ApiClient(
          baseUrl: 'https://fixture:8642',
          apiKey: 'test-key',
          httpClient: MockClient(
            (_) async => http.Response(jsonEncode({'data': []}), 200),
          ),
        ),
        testStoredSessionKey: (_) => 'stored-1',
        testSessionTitleReader: h.read,
        testDesktopAsyncEventHook: h.hook,
        testVoiceComposerAdapter: FakeVoiceComposerAdapter(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return h;
}

String _header(WidgetTester tester) =>
    tester.widget<ChatTitleBlock>(find.byType(ChatTitleBlock)).chatName;

void main() {
  group('SessionTitleSync', () {
    test('applies only nonempty, changed titles for its own session', () {
      final sync = SessionTitleSync('New chat');
      const own = ['stored-1', 'mobile-1'];
      expect(
        sync.applyEvent(eventSessionKey: 'other', ownKeys: own, title: 'X'),
        isNull,
      );
      expect(
        sync.applyEvent(eventSessionKey: 'stored-1', ownKeys: own, title: ' '),
        isNull,
      );
      expect(
        sync.applyEvent(eventSessionKey: 'stored-1', ownKeys: own, title: 3),
        isNull,
      );
      expect(
        sync.applyEvent(
          eventSessionKey: 'stored-1',
          ownKeys: own,
          title: 'Trip plan',
        ),
        'Trip plan',
      );
      // An echo of the same title is deduplicated.
      expect(
        sync.applyEvent(
          eventSessionKey: 'stored-1',
          ownKeys: own,
          title: 'Trip plan ',
        ),
        isNull,
      );
      // An event without a stored key is routed by its runtime session.
      expect(
        sync.applyEvent(eventSessionKey: null, ownKeys: own, title: 'Y'),
        'Y',
      );
    });

    test('a read that began before a newer title is stale', () {
      final sync = SessionTitleSync('New chat');
      const own = ['stored-1'];
      final token = sync.beginRead();
      expect(sync.applyLocalRename('Renamed in app'), 'Renamed in app');
      expect(
        sync.applyRead(
          token,
          responseSessionId: 'stored-1',
          ownKeys: own,
          title: 'Old',
        ),
        isNull,
      );
      expect(sync.current, 'Renamed in app');
      final fresh = sync.beginRead();
      expect(
        sync.applyRead(
          fresh,
          responseSessionId: 'another',
          ownKeys: own,
          title: 'Wrong',
        ),
        isNull,
      );
      expect(
        sync.applyRead(
          fresh,
          responseSessionId: 'stored-1',
          ownKeys: own,
          title: 'External',
        ),
        'External',
      );
    });
  });

  group('the open chat header', () {
    testWidgets('adopts the stored title when the chat opens', (tester) async {
      final h = _Harness()
        ..stored = (id) => {'id': id, 'title': 'Saved trip plan'};
      await _mount(tester, harness: h);
      expect(h.reads, contains('stored-1'));
      expect(_header(tester), 'Saved trip plan');
    });

    testWidgets('an automatic title for this session shows live; another '
        'session and empty titles do not', (tester) async {
      final h = await _mount(tester);
      expect(_header(tester), 'New chat');

      h.emit('session.title', {
        'session_id': 'runtime-1',
        'payload_session_id': 'someone-else',
        'title': 'Not mine',
      });
      h.emit('session.title', {
        'session_id': 'runtime-1',
        'payload_session_id': 'stored-1',
        'title': '   ',
      });
      await tester.pump();
      expect(_header(tester), 'New chat');

      h.emit('session.title', {
        'session_id': 'runtime-1',
        'payload_session_id': 'stored-1',
        'title': 'Lisbon weekend',
      });
      await tester.pump();
      expect(_header(tester), 'Lisbon weekend');
    });

    testWidgets('an external rename reaches the header through '
        'sessions.changed, read once per burst', (tester) async {
      final h = await _mount(tester);
      h.reads.clear();
      h.stored = (id) => {'id': id, 'title': 'Renamed from the CLI'};
      h.emit('sessions.changed', {});
      h.emit('sessions.changed', {});
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump();
      expect(h.reads, ['stored-1']);
      expect(_header(tester), 'Renamed from the CLI');
    });

    testWidgets('a slow read cannot undo a newer live title, and an older '
        'gateway without titles keeps the current one', (tester) async {
      final h = await _mount(tester);
      h.holdRead = Completer<void>();
      h.stored = (id) => {'id': id, 'title': 'Stale title'};
      h.emit('sessions.changed', {});
      await tester.pump(const Duration(milliseconds: 400));
      h.emit('session.title', {
        'session_id': 'runtime-1',
        'payload_session_id': 'stored-1',
        'title': 'Fresh title',
      });
      await tester.pump();
      h.holdRead!.complete();
      await tester.pumpAndSettle();
      expect(_header(tester), 'Fresh title');

      // A gateway that returns no title (or fails) changes nothing.
      h.holdRead = null;
      h.stored = (id) => {'id': id};
      h.emit('sessions.changed', {});
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(_header(tester), 'Fresh title');
      h.stored = (id) => throw StateError('offline');
      h.emit('sessions.changed', {});
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(_header(tester), 'Fresh title');
      expect(tester.takeException(), isNull);
    });
  });

  test('a gateway event keeps the stored key its payload names', () {
    final event = WsClient.parseGatewayEvent({
      'type': 'session.title',
      'session_id': 'runtime-1',
      'payload': {'session_id': 'stored-1', 'title': 'Trip'},
    })!;
    expect(event.data['session_id'], 'runtime-1');
    expect(event.data['payload_session_id'], 'stored-1');
    expect(event.data['title'], 'Trip');
  });
}
