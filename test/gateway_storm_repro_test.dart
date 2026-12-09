// hmy-o2dr storm repro: which code asks for hundreds of gateway sockets?
//
// Drives the app's real gateway owners (DesktopGatewayClients as the
// screens create them, the app-wide GatewayTurnApplicationController and its
// coordinators) against a local fake gateway (test/support/
// storm_repro_gateway.dart, 127.0.0.1, ephemeral port) and measures ticket
// mints per second, tickets with no upgrade after them, and the
// GatewayOpenTracker call sites.
//
// "raw policy" lifts the 7fa2f813 pacing (2 in flight, 250 ms apart, 24
// live) to show the pre-fix behaviour; "default policy" is 7fa2f813.
//
// Findings (2026-12-09), see the hmy-o2dr report for the full write-up:
// - None of the logged triggers (cold start, restart, dashboard session
//   expiry + re-login, slow / rate-limited / failing login, refused,
//   dropped, stalled or never-ready upgrades, a gateway without recovery
//   v2) makes the service-level owners storm: the shared backoff holds and
//   every minted ticket is followed by an upgrade.
// - The one unbounded fan-out found: recovery-v2 coordinators. Every
//   registry call for a session without a live coordinator mints a ticket
//   and opens a fresh socket; on a gateway without turn_recovery (the real
//   tui_gateway) every call does so, and the failure comes after the open,
//   so the gate never backs off. Healthy coordinators each keep a socket
//   for the life of the app.
//
// Real local sockets: plain test(), kept out of TestWidgetsFlutterBinding.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/connection.dart';
import 'package:hermes_android/core/services/desktop_gateway_client.dart';
import 'package:hermes_android/core/services/gateway_open_tracker.dart';
import 'package:hermes_android/core/services/gateway_reconnect_gate.dart';
import 'package:hermes_android/core/services/gateway_turn_application_controller.dart';
import 'package:hermes_android/core/services/gateway_turn_journal.dart';

import 'support/memory_turn_journal_store.dart';
import 'support/storm_repro_gateway.dart';

GatewayReconnectPolicy _rawPolicy() => GatewayReconnectPolicy(
  maxConcurrentOpens: 1000,
  minOpenSpacing: Duration.zero,
  maxLiveSockets: 100000,
);

SavedConnection _connection(StormReproGateway gateway, {String id = 'c0'}) =>
    SavedConnection(
      id: 'conn-storm-$id',
      label: 'Local fake',
      host: 'localhost',
      port: gateway.port,
      apiKey: 'fixture-key',
      useHttps: false,
      desktopGatewayUrl: 'http://127.0.0.1:${gateway.port}',
      dashboardUsername: 'u',
      dashboardPassword: 'p',
    );

/// The app's gateway owners as the real screens create them.
class _AppAtRest {
  _AppAtRest(this.gateway);
  final StormReproGateway gateway;
  final List<DesktopGatewayClient> chats = [];
  DesktopGatewayClient? workspace;
  DesktopGatewayClient? sessionList;
  GatewayTurnApplicationController? controller;
  GatewayTurnApplicationSession? turnSession;
  final List<String> errors = [];

  Future<void> coldStart({int chatCount = 3, int recoverySessions = 2}) async {
    final connection = _connection(gateway);
    for (var i = 0; i < chatCount; i++) {
      final chat = DesktopGatewayClient.fromConnection(connection);
      chats.add(chat);
    }
    workspace = DesktopGatewayClient.fromConnection(connection);
    sessionList = DesktopGatewayClient.fromConnection(connection);
    controller = GatewayTurnApplicationController(
      journalFactory: () => GatewayTurnJournal(store: MemoryTurnJournalStore()),
    );
    turnSession = controller!.sessionFor(connection);
    await Future.wait([
      for (var i = 0; i < chats.length; i++)
        _guard(chats[i].ensureSession('chat-$i')),
      _guard(workspace!.projects.list()),
      for (var i = 0; i < recoverySessions; i++)
        _guard(turnSession!.recoverPending('local-$i')),
    ]);
  }

  /// What the screens do on app resume / reconnect.
  Future<void> resume({int recoverySessions = 2}) => Future.wait([
    for (var i = 0; i < chats.length; i++)
      _guard(chats[i].ensureSession('chat-$i')),
    _guard(workspace!.projects.list()),
    for (var i = 0; i < recoverySessions; i++)
      _guard(turnSession!.recoverPending('local-$i')),
  ]);

  Future<void> _guard(Future<Object?> f) async {
    try {
      await f;
    } catch (e) {
      errors.add('$e');
    }
  }

  Future<void> close() async {
    for (final c in chats) {
      c.close();
    }
    workspace?.close();
    sessionList?.close();
    await controller?.close();
  }
}

String _stats(StormReproGateway gw, {Duration? from}) {
  final since = from ?? Duration.zero;
  final mints = gw.mintTimes.where((t) => t >= since).toList();
  return 'mints=${mints.length} peak/s=${StormReproGateway.peakPerSecond(mints)} '
      'logins=${gw.loginCount} upgrades=${gw.upgradeCount} '
      'ticketsNoUpgrade=${gw.ticketsWithoutUpgrade} 401s=${gw.unauthorizedTimes.length} '
      'live=${gw.live.length} trackerTotal=${GatewayOpenTracker.instance.total}';
}

String _sites() => [
  for (final s in GatewayOpenTracker.instance.sites.take(6))
    '  ${s.count}: ${s.fingerprint}',
].join('\n');

void main() {
  setUp(() {
    GatewayReconnectGate.resetForTesting();
    GatewayOpenTracker.resetForTesting(sink: (_) {});
  });

  // Each logged trigger, applied to an app at rest (3 chats, a workspace,
  // a session list, the app-wide recovery session with 2 chats) whose UI
  // keeps calling every 2 s, for 10 s.
  final triggers = <String, void Function(StormReproGateway)>{
    'restart, healthy after': (_) {},
    'restart into refused upgrades': (g) => g.wsMode = StormWsMode.refuse,
    'restart into dropped sockets': (g) => g.wsMode = StormWsMode.drop,
    'restart into no gateway.ready': (g) => g.wsMode = StormWsMode.noReady,
    'restart into stalled upgrades': (g) =>
        g.upgradeStall = () => const Duration(seconds: 20),
    'restart, login rate-limited (429)': (g) => g.loginRateMax = 0,
    'restart, login slow (5 s)': (g) =>
        g.loginDelay = const Duration(seconds: 5),
    'restart, ticket endpoint 500': (g) => g.ticketStatusOverride = 500,
    'restart, gateway without recovery v2': (g) => g.recoveryV2 = false,
  };

  for (final raw in [true, false]) {
    final label = raw ? 'raw policy' : 'default policy';
    group('$label: logged triggers stay bounded', () {
      setUp(() {
        if (raw) GatewayReconnectGate.policy = _rawPolicy();
      });

      test('cold start', () async {
        final gw = await StormReproGateway.start();
        addTearDown(gw.stop);
        final app = _AppAtRest(gw);
        addTearDown(app.close);
        await app.coldStart();
        await Future<void>.delayed(const Duration(seconds: 2));
        // ignore: avoid_print
        print('[$label] cold start: ${_stats(gw)}\n${_sites()}');
        // One login and one socket per owner that asked.
        expect(gw.loginCount, lessThanOrEqualTo(5));
        expect(gw.mintCount, lessThanOrEqualTo(8));
        expect(gw.ticketsWithoutUpgrade, 0);
      });

      test('dashboard session expiry, then re-login', () async {
        final gw = await StormReproGateway.start();
        addTearDown(gw.stop);
        final app = _AppAtRest(gw);
        addTearDown(app.close);
        await app.coldStart();
        final t0 = gw.clock.elapsed;
        gw.expireAuth();
        await app.resume();
        await Future<void>.delayed(const Duration(seconds: 2));
        // ignore: avoid_print
        print('[$label] auth expiry: ${_stats(gw, from: t0)}\n${_sites()}');
        final mints = gw.mintTimes.where((t) => t >= t0).toList();
        expect(StormReproGateway.peakPerSecond(mints), lessThan(20));
        expect(gw.ticketsWithoutUpgrade, 0);
      });

      for (final entry in triggers.entries) {
        test(entry.key, () async {
          final gw = await StormReproGateway.start();
          addTearDown(gw.stop);
          final app = _AppAtRest(gw);
          addTearDown(app.close);
          await app.coldStart();
          await Future<void>.delayed(const Duration(milliseconds: 500));
          final t0 = gw.clock.elapsed;
          entry.value(gw);
          await gw.restart();
          final stopAt = DateTime.now().add(const Duration(seconds: 10));
          while (DateTime.now().isBefore(stopAt)) {
            unawaited(app.resume());
            await Future<void>.delayed(const Duration(seconds: 2));
          }
          final mints = gw.mintTimes.where((t) => t >= t0).toList();
          // ignore: avoid_print
          print(
            '[$label] ${entry.key}: ${_stats(gw, from: t0)} '
            'rateLimitedLogins=${gw.rateLimitedLoginTimes.length}\n${_sites()}',
          );
          // The incident: 100-380 tickets a second for 30 s to 6 min.
          expect(StormReproGateway.peakPerSecond(mints), lessThan(20));
          expect(mints.length, lessThan(40));
          // Every ticket the app minted reached /api/ws (stalled ones are
          // still waiting in the fake's upgrade handler, counted on arrival).
          expect(gw.ticketsWithoutUpgrade, 0);
        }, timeout: const Timeout(Duration(seconds: 60)));
      }
    });
  }

  // The unbounded path: one DesktopGatewayClient's recovery coordinators.
  group('recovery-v2 coordinators: one socket per call', () {
    Future<({StormReproGateway gw, GatewayTurnApplicationSession turn})>
    setUpTurn({required bool recoveryV2}) async {
      final gw = await StormReproGateway.start();
      addTearDown(gw.stop);
      gw.recoveryV2 = recoveryV2;
      final controller = GatewayTurnApplicationController(
        journalFactory: () =>
            GatewayTurnJournal(store: MemoryTurnJournalStore()),
      );
      addTearDown(controller.close);
      return (gw: gw, turn: controller.sessionFor(_connection(gw)));
    }

    Future<void> recoverAll(
      GatewayTurnApplicationSession turn,
      Iterable<String> ids,
    ) => Future.wait([
      for (final id in ids)
        turn.recoverPending(id).then<void>((_) {}, onError: (_) {}),
    ]);

    test('raw: a gateway without recovery v2 gets a fresh socket for '
        'every call of one chat, with no backoff', () async {
      GatewayReconnectGate.policy = _rawPolicy();
      final s = await setUpTurn(recoveryV2: false);
      await recoverAll(s.turn, List.filled(50, 'local-0'));
      // ignore: avoid_print
      print('[coordinator stock same raw] ${_stats(s.gw)}\n${_sites()}');
      // One login, then one ticket and one socket per call: the open
      // succeeded, the coordinator refused the gateway afterwards and
      // closed it itself, which the gate does not count as a failure.
      expect(s.gw.loginCount, 1);
      expect(s.gw.mintCount, 50);
      expect(s.gw.upgradeCount, 50);
      expect(GatewayReconnectGate.forEndpoint(s.gw.baseUrl).failures, 0);
      expect(
        GatewayOpenTracker.instance.sites.first.fingerprint,
        contains('GatewayTurnCoordinatorRegistry._leaseFreshSocket'),
      );
    });

    test('raw: healthy coordinators keep one live socket per chat', () async {
      GatewayReconnectGate.policy = _rawPolicy();
      final s = await setUpTurn(recoveryV2: true);
      await recoverAll(s.turn, [for (var i = 0; i < 50; i++) 'local-$i']);
      // ignore: avoid_print
      print('[coordinator v2 distinct raw] ${_stats(s.gw)}');
      expect(s.gw.loginCount, 1);
      expect(s.gw.mintCount, 50);
      expect(s.gw.live, hasLength(50));
    });

    test('default policy paces the same calls and caps live sockets', () async {
      final s = await setUpTurn(recoveryV2: true);
      final started = s.gw.clock.elapsed;
      await recoverAll(s.turn, [
        for (var i = 0; i < 30; i++) 'local-$i',
      ]).timeout(const Duration(seconds: 30));
      final elapsed = s.gw.clock.elapsed - started;
      await Future<void>.delayed(const Duration(milliseconds: 300));
      // ignore: avoid_print
      print(
        '[coordinator v2 distinct default] ${_stats(s.gw)} '
        'elapsed=${elapsed.inMilliseconds}ms',
      );
      expect(
        StormReproGateway.peakPerSecond(s.gw.mintTimes),
        lessThanOrEqualTo(6),
      );
      expect(s.gw.mintCount, 30);
      // The live cap closes the oldest coordinator sockets.
      expect(s.gw.live.length, lessThanOrEqualTo(24));
    }, timeout: const Timeout(Duration(seconds: 60)));
  });
}
