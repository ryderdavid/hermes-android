// A chat opened while its session is mid-turn (the app was restarted while a
// `ui_ask` form waited): the form is shown again, Stop is offered, and once
// the form is answered the continued turn's reply streams into the chat.
import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/l10n/l10n.dart';
import 'package:hermes_android/core/screens/chat_screen.dart';
import 'package:hermes_android/core/services/connection_manager.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';
import 'package:hermes_android/core/surfaces/surfaces_preference.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/a2ui_payloads.dart';
import 'support/fake_thread_gateway.dart';
import 'support/fake_voice_composer_adapter.dart';

import 'package:hermes_android/core/theme/hermes_icons.dart';

const _sessionId = 'stored-ask';
const _cardKey = Key('surface-card-$a2uiSurfaceId');

Map<String, dynamic> _envelope({required bool answered, bool payload = true}) =>
    {
      'schema': 1,
      'surface_id': a2uiSurfaceId,
      'name': 'backup_form',
      'renderer': 'a2ui',
      'renderer_version': '1.0',
      'catalog_id': hermesCatalogV1Id,
      'revision': answered ? 2 : 1,
      'title': 'Backup job',
      'fallback_text': 'A form about the backup job.',
      'status': answered ? 'answered' : 'waiting',
      'actions': ['not_now', 'submit_backup'],
      'created_at': '2026-11-28T09:00:00Z',
      if (payload) 'payload': {'messages': a2uiForm(name: 'nightly')},
    };

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'verbose_mode': false});
    surfacesEnabled.value = true;
  });
  tearDown(() => surfacesEnabled.value = false);

  testWidgets('a form answered after a restart streams the continued turn', (
    tester,
  ) async {
    final previousOverrides = HttpOverrides.current;
    HttpOverrides.global = null;
    addTearDown(() => HttpOverrides.global = previousOverrides);
    const picker = MethodChannel('plugins.flutter.io/image_picker');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(picker, (_) async => null);
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(picker, null),
    );

    var answered = false;
    var completed = false;
    final history = MockClient((request) async {
      final rows = <Map<String, dynamic>>[
        {'id': 1, 'role': 'user', 'content': 'Set up the backup'},
        if (completed)
          {'id': 5, 'role': 'assistant', 'content': 'Thanks, noted.'},
      ];
      return http.Response(
        request.url.path.endsWith('/messages')
            ? jsonEncode({'data': rows})
            : '{}',
        200,
        headers: {'content-type': 'application/json'},
      );
    });

    late FakeThreadGateway gateway;
    await tester.runAsync(() async {
      gateway = await FakeThreadGateway.start();
      gateway.sessionInfo = {
        'capabilities': [
          SurfaceCapabilityKey.surfaces,
          SurfaceCapabilityKey.a2ui,
          SurfaceCapabilityKey.ask,
        ],
      };
      // The turn that issued ui_ask is still running on the gateway.
      gateway.resumeExtras = {
        'running': true,
        'status': 'streaming',
        'inflight': {'assistant': '', 'streaming': true, 'user': 'Set up'},
      };
      gateway.handlers[SurfaceRpc.list] = (_) => rpcResult({
        'surfaces': [_envelope(answered: answered, payload: false)],
        'open_asks': [if (!answered) a2uiSurfaceId],
      });
      gateway.handlers[SurfaceRpc.get] = (_) =>
          rpcResult({'surface': _envelope(answered: answered)});
      gateway.handlers[SurfaceRpc.action] = (_) {
        answered = true;
        return rpcResult({'kind': 'answer', 'revision': 2});
      };
    });
    addTearDown(() => tester.runAsync(gateway.stop));

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: preferredSupportedLocales(),
        localeListResolutionCallback: resolvePreferredLocale,
        home: ChatScreen(
          connection: gateway.connection(),
          session: const Session(
            id: _sessionId,
            title: 'Backup chat',
            model: 'fixture-model',
            source: 'api_server',
            messageCount: 1,
            isActive: true,
            preview: '',
            startedAt: 1,
          ),
          testApiClient: ApiClient(
            baseUrl: 'https://surface-fixture.invalid',
            apiKey: 'fixture-key',
            httpClient: history,
          ),
          testVoiceComposerAdapter: FakeVoiceComposerAdapter(),
        ),
      ),
    );

    Future<void> settle(bool Function() done) async {
      for (var i = 0; i < 150 && !done(); i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump(const Duration(milliseconds: 20));
      }
    }

    bool shown(Finder finder) => finder.evaluate().isNotEmpty;
    final stop = find.byIcon(HermesIcons.stopFill);

    // The form is back, and the turn found running offers Stop.
    await settle(() => shown(find.text('Not now')) && shown(stop));
    expect(tester.takeException(), isNull);
    expect(find.byKey(_cardKey), findsOneWidget);
    expect(find.text('Not now'), findsOneWidget);
    expect(stop, findsOneWidget, reason: 'the session is mid-turn');

    await tester.ensureVisible(find.text('Not now'));
    // The floating composer re-pads the transcript end after it measures;
    // render that frame before tapping so the button is where it is drawn.
    await tester.pump();
    await tester.tap(find.text('Not now'));
    await settle(() => gateway.requestsFor(SurfaceRpc.action).isNotEmpty);
    expect(gateway.requestsFor(SurfaceRpc.action), hasLength(1));

    // The turn that asked goes on, with its original turn id.
    await tester.runAsync(() async {
      gateway.sendEvent('message.delta', {'turn_id': 't-ask', 'text': 'Tha'});
      gateway.sendEvent('message.delta', {'turn_id': 't-ask', 'text': 'nks'});
    });
    await settle(() => shown(find.textContaining('Thanks')));
    expect(find.textContaining('Thanks'), findsOneWidget);
    expect(stop, findsOneWidget, reason: 'still streaming');

    completed = true;
    await tester.runAsync(
      () async => gateway.sendEvent('message.complete', {
        'text': 'Thanks, noted.',
        'persisted_turn': {
          'user_row_ids': [1],
          'row_ids': [1, 5],
        },
      }),
    );
    await settle(() => shown(find.textContaining('Thanks, noted.')));
    // The reply is below the form it answers, and in view.
    expect(
      tester.getTopLeft(find.textContaining('Thanks, noted.')).dy,
      greaterThan(tester.getBottomLeft(find.byKey(_cardKey)).dy - 1),
    );
    expect(find.textContaining('Thanks, noted.'), findsOneWidget);
    await settle(() => !shown(stop));
    expect(stop, findsNothing, reason: 'the turn ended');
    expect(find.byIcon(HermesIcons.sendFill), findsWidgets);

    // The history read that follows keeps the reply.
    await tester.pump(const Duration(seconds: 3));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pump();
    expect(find.textContaining('Thanks, noted.'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(minutes: 11));
  });
}
