// hmy-o2dr storm repro, widget level: real ChatScreens (stored chats and
// recovery-v2 drafts) with real gateway clients and the app-wide turn
// controller, against a local fake gateway (127.0.0.1, ephemeral port)
// that, like the real tui_gateway, advertises no turn_recovery. Each
// trigger is followed by an app pause and resume. None of them storms.
//
// Real sockets inside testWidgets: every await on I/O runs in
// tester.runAsync, and the binding's HTTP mock is lifted for the test.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/screens/chat_screen.dart';
import 'package:hermes_android/core/services/connection_manager.dart';
import 'package:hermes_android/core/services/gateway_open_tracker.dart';
import 'package:hermes_android/core/services/gateway_reconnect_gate.dart';
import 'package:hermes_android/core/services/gateway_turn_application_controller.dart';
import 'package:hermes_android/core/services/gateway_turn_journal.dart';
import 'package:hermes_android/l10n/app_localizations.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_voice_composer_adapter.dart';
import 'support/memory_turn_journal_store.dart';
import 'support/storm_repro_gateway.dart';

class _EmptyChatHttpClient extends http.BaseClient {
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final body = request.url.path.endsWith('/messages')
        ? {'data': <Object>[]}
        : <String, Object>{};
    return http.StreamedResponse(
      Stream.value(utf8.encode(jsonEncode(body))),
      200,
      headers: {'content-type': 'application/json'},
    );
  }
}

SavedConnection _connection(StormReproGateway gw) => SavedConnection(
  id: 'conn-storm-w',
  label: 'Local fake',
  host: 'localhost',
  port: gw.port,
  apiKey: 'fixture-key',
  useHttps: false,
  desktopGatewayUrl: 'http://127.0.0.1:${gw.port}',
  dashboardUsername: 'u',
  dashboardPassword: 'p',
);

Session _session(String id, {bool draft = false}) => Session(
  id: id,
  title: 'Chat $id',
  model: 'fixture-model',
  source: 'test',
  messageCount: draft ? 0 : 2,
  isActive: true,
  preview: '',
  startedAt: 1,
  isLocalDraft: draft,
);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'verbose_mode': false});
    const picker = MethodChannel('plugins.flutter.io/image_picker');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(picker, (_) async => null);
  });

  Future<void> run(
    WidgetTester tester, {
    required bool raw,
    required Future<void> Function(StormReproGateway gw) trigger,
    required String label,
    int chats = 3,
    bool drafts = true,
  }) async {
    tester.view
      ..physicalSize = Size(900, 900.0 * chats)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final savedOverrides = HttpOverrides.current;
    HttpOverrides.global = null;
    addTearDown(() => HttpOverrides.global = savedOverrides);
    GatewayReconnectGate.resetForTesting();
    if (raw) {
      GatewayReconnectGate.policy = GatewayReconnectPolicy(
        maxConcurrentOpens: 1000,
        minOpenSpacing: Duration.zero,
        maxLiveSockets: 100000,
      );
    }
    final reports = <String>[];
    GatewayOpenTracker.resetForTesting(sink: reports.add);
    final gw = (await tester.runAsync(StormReproGateway.start))!;
    // The real gateway (tui_gateway) advertises no turn_recovery.
    gw.recoveryV2 = false;
    final controller = GatewayTurnApplicationController(
      journalFactory: () => GatewayTurnJournal(store: MemoryTurnJournalStore()),
    );
    final connection = _connection(gw);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Column(
          children: [
            for (var i = 0; i < chats; i++)
              Expanded(
                child: ChatScreen(
                  key: ValueKey('chat-$i'),
                  connection: connection,
                  session: _session(
                    drafts && i.isEven ? 'draft-$i' : 'chat-$i',
                    draft: drafts && i.isEven,
                  ),
                  turnApplicationController: controller,
                  testApiClient: ApiClient(
                    baseUrl: 'http://api.fixture',
                    apiKey: 'k',
                    httpClient: _EmptyChatHttpClient(),
                  ),
                  testVoiceComposerAdapter: FakeVoiceComposerAdapter(),
                ),
              ),
          ],
        ),
      ),
    );
    Future<void> settle(Duration d) async {
      final end = DateTime.now().add(d);
      while (DateTime.now().isBefore(end)) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await settle(const Duration(seconds: 3));
    final t0 = gw.clock.elapsed;
    final before = gw.mintCount;
    await tester.runAsync(() => trigger(gw));
    // App goes to the background and comes back, as on the phone.
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await settle(const Duration(seconds: 2));
    for (final state in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await settle(const Duration(seconds: 6));
    final mints = gw.mintTimes.where((t) => t >= t0).toList();
    // ignore: avoid_print
    print(
      '[widget $label raw=$raw] before=$before after=${mints.length} '
      'peak/s=${StormReproGateway.peakPerSecond(mints)} logins=${gw.loginCount} '
      'upgrades=${gw.upgradeCount} noUpgrade=${gw.ticketsWithoutUpgrade} '
      'live=${gw.live.length}\n'
      '${[for (final s in GatewayOpenTracker.instance.sites.take(5)) '  ${s.count}: ${s.fingerprint}'].join('\n')}',
    );
    // The incident: 100-380 tickets a second for 30 s to 6 min.
    expect(StormReproGateway.peakPerSecond(mints), lessThan(20));
    expect(mints.length, lessThan(40));
    // A snapshot while sockets still reconnect: one ticket may be minted
    // with its upgrade a few ms behind. The incident had thousands.
    expect(gw.ticketsWithoutUpgrade, lessThanOrEqualTo(1));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(() async {
      await controller.close().timeout(
        const Duration(seconds: 5),
        onTimeout: () {},
      );
      await gw.stop();
    });
    // Fake-clock timers the screens left (10 s settle timers and the like).
    await tester.pump(const Duration(minutes: 2));
  }

  final triggers = <String, Future<void> Function(StormReproGateway)>{
    'restart': (gw) => gw.restart(),
    'auth': (gw) async => gw.expireAuth(),
    'drop': (gw) async {
      gw.wsMode = StormWsMode.drop;
      await gw.restart();
    },
    'refuse': (gw) async {
      gw.wsMode = StormWsMode.refuse;
      await gw.restart();
    },
    'noReady': (gw) async {
      gw.wsMode = StormWsMode.noReady;
      await gw.restart();
    },
  };
  for (final entry in triggers.entries) {
    testWidgets('stock gateway, 4 chats, ${entry.key}', (tester) async {
      await run(
        tester,
        raw: true,
        label: entry.key,
        trigger: entry.value,
        chats: 4,
      );
    });
  }
}
