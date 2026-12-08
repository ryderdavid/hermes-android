// Reconnect-storm regression tests (hmy-7n9f).
//
// 2026-12-08: after a gateway restart the app opened 3130 sockets to
// /api/ws in 12 minutes, each one dying before gateway.ready, until the
// gateway ran out of file descriptors. These tests stand up a local fake
// gateway that accepts the WebSocket upgrade and then drops it at once (a
// gateway that is up but broken) and count how many sockets the app opens.
//
// Real local WS traffic: kept out of TestWidgetsFlutterBinding suites (see
// ws_keepalive_test.dart).
import 'dart:convert';
import 'dart:math';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/connection.dart';
import 'package:hermes_android/core/services/desktop_gateway_client.dart';
import 'package:hermes_android/core/services/gateway_reconnect_gate.dart';

const _fixtureKey = 'fixture-key';

void main() {
  // Gates are per endpoint and static; a later fake can get an earlier
  // one's port.
  setUp(GatewayReconnectGate.resetForTesting);

  test('UI calls against a broken gateway do not each open a socket', () async {
    final gateway = await _StormFakeGateway.start();
    addTearDown(gateway.stop);
    final client = DesktopGatewayClient.fromConnection(_connection(gateway));
    addTearDown(client.close);

    // A UI that keeps asking (pollers, resyncs, taps) while the gateway is
    // broken: every call fails, and the next one comes straight after.
    final stopAt = DateTime.now().add(const Duration(milliseconds: 1500));
    var calls = 0;
    while (DateTime.now().isBefore(stopAt)) {
      calls++;
      try {
        await client.ensureSession('mob-storm');
      } catch (_) {}
    }

    expect(calls, greaterThan(1));
    // Backoff starts at about a second: the first attempt, then at most a
    // couple more inside 1.5 s, however many calls the UI makes.
    expect(gateway.upgradeCount, lessThanOrEqualTo(3));
  });

  test('several owners of one gateway share its backoff', () async {
    final gateway = await _StormFakeGateway.start();
    addTearDown(gateway.stop);
    final clients = [
      for (var i = 0; i < 5; i++)
        DesktopGatewayClient.fromConnection(_connection(gateway, id: 'c$i')),
    ];
    for (final client in clients) {
      addTearDown(client.close);
    }

    final stopAt = DateTime.now().add(const Duration(milliseconds: 1500));
    for (final client in clients) {
      // Not awaited: a call still queued behind the backoff when the window
      // ends just fails once its client is closed below.
      () async {
        while (DateTime.now().isBefore(stopAt)) {
          try {
            await client.ensureSession('mob-storm');
          } catch (_) {}
        }
      }();
    }
    await Future<void>.delayed(stopAt.difference(DateTime.now()));
    final opened = gateway.upgradeTimes.where((t) => t.isBefore(stopAt));
    for (final client in clients) {
      client.close();
    }

    // One shared backoff: each owner makes at most one attempt per backoff
    // round (the first round, and at most part of the second, fit in
    // 1.5 s), however often its UI calls.
    expect(opened.length, lessThanOrEqualTo(2 * clients.length));
  });

  test('background reconnects after open-then-drop back off', () async {
    final gateway = await _StormFakeGateway.start();
    addTearDown(gateway.stop);
    final client = DesktopGatewayClient.fromConnection(_connection(gateway));
    addTearDown(client.close);

    try {
      await client.ensureSession('mob-storm');
    } catch (_) {}
    // Nobody calls again: only the client's own reconnect loop runs.
    await _waitFor(
      () => gateway.upgradeTimes.length >= 4,
      timeout: const Duration(seconds: 20),
    );

    final times = gateway.upgradeTimes;
    final firstGap = times[1].difference(times[0]);
    final thirdGap = times[3].difference(times[2]);
    // A socket that dies straight after opening is a failure: the delay
    // must grow, not restart from the minimum on every brief open.
    expect(
      thirdGap.inMilliseconds,
      greaterThan(firstGap.inMilliseconds * 3 ~/ 2),
      reason:
          'gaps: ${[for (var i = 1; i < times.length; i++) times[i].difference(times[i - 1]).inMilliseconds]}',
    );
  });

  test('a refused upgrade (HTTP 403) backs off like any failure', () async {
    final gateway = await _StormFakeGateway.start()
      ..refuse = true;
    addTearDown(gateway.stop);
    final client = DesktopGatewayClient.fromConnection(_connection(gateway));
    addTearDown(client.close);

    final stopAt = DateTime.now().add(const Duration(milliseconds: 1500));
    while (DateTime.now().isBefore(stopAt)) {
      try {
        await client.ensureSession('mob-storm');
      } catch (_) {}
    }
    expect(gateway.upgradeCount, lessThanOrEqualTo(3));
  });

  test('a stalled gateway ends with one live socket per owner', () async {
    // Healthy once it accepts, but each upgrade waits up to 3 s first.
    final random = Random(7);
    final gateway = await _StormFakeGateway.start()
      ..broken = false
      ..stall = () => Duration(milliseconds: random.nextInt(3000));
    addTearDown(gateway.stop);
    final clients = [
      for (var i = 0; i < 3; i++)
        DesktopGatewayClient.fromConnection(_connection(gateway, id: 'c$i')),
    ];
    for (final client in clients) {
      addTearDown(client.close);
    }

    final stopAt = DateTime.now().add(const Duration(seconds: 6));
    final loops = [
      for (final client in clients)
        () async {
          while (DateTime.now().isBefore(stopAt)) {
            try {
              await client.ensureSession('mob-stall');
            } catch (_) {}
            await Future<void>.delayed(const Duration(milliseconds: 50));
          }
        }(),
    ];
    await Future.wait(loops);
    // Let held upgrades land.
    await Future<void>.delayed(const Duration(seconds: 4));

    // Every socket the app opened and no longer owns must be closed: at
    // most one live socket per owner, however many attempts were made.
    expect(gateway.live.length, lessThanOrEqualTo(clients.length));
  });

  group('with a fast policy', () {
    setUp(() {
      GatewayReconnectGate.policy = GatewayReconnectPolicy(
        baseDelay: const Duration(milliseconds: 100),
        maxDelay: const Duration(milliseconds: 800),
        stableAfter: const Duration(milliseconds: 300),
      );
    });

    test('a healthy socket dropped by a restart comes back promptly', () async {
      final gateway = await _StormFakeGateway.start()
        ..broken = false;
      addTearDown(gateway.stop);
      final client = DesktopGatewayClient.fromConnection(_connection(gateway));
      addTearDown(client.close);

      await client.ensureSession('mob-ok');
      expect(gateway.live, hasLength(1));
      // Long enough to count as healthy.
      await Future<void>.delayed(const Duration(milliseconds: 500));

      await gateway.restart();
      final droppedAt = DateTime.now();
      await _waitFor(() => gateway.upgradeCount >= 2);
      // Jitter only (at most one base delay, 100 ms here), no backoff: it
      // was healthy. Loose bound for a loaded machine; the old loop waited
      // a fixed 2 s.
      expect(
        gateway.upgradeTimes[1].difference(droppedAt).inMilliseconds,
        lessThan(1000),
      );
      await _waitFor(() => gateway.live.length == 1);
      expect(gateway.upgradeCount, 2);
    });

    test('after a storm the gateway recovers onto a single socket', () async {
      final gateway = await _StormFakeGateway.start();
      addTearDown(gateway.stop);
      final client = DesktopGatewayClient.fromConnection(_connection(gateway));
      addTearDown(client.close);

      try {
        await client.ensureSession('mob-ok');
      } catch (_) {}
      await _waitFor(() => gateway.upgradeCount >= 3);
      gateway.broken = false;

      // The client's own loop gets back on; nothing else calls.
      await _waitFor(
        () => gateway.live.length == 1,
        timeout: const Duration(seconds: 5),
      );
      final settled = gateway.upgradeCount;
      await Future<void>.delayed(const Duration(milliseconds: 800));
      expect(gateway.live, hasLength(1));
      expect(gateway.upgradeCount, settled);
      // And it serves calls on that one socket.
      await client.ensureSession('mob-ok');
      expect(gateway.live, hasLength(1));
    });

    test('an owner closing a fresh socket is not a gateway failure', () async {
      final gateway = await _StormFakeGateway.start()
        ..broken = false;
      addTearDown(gateway.stop);
      final first = DesktopGatewayClient.fromConnection(_connection(gateway));
      await first.ensureSession('mob-ok');
      // A screen disposed right after it opened its socket.
      first.close();

      final gate = GatewayReconnectGate.forEndpoint(
        'http://127.0.0.1:${gateway.port}',
      );
      expect(gate.failures, 0);
      final second = DesktopGatewayClient.fromConnection(
        _connection(gateway, id: 'c1'),
      );
      addTearDown(second.close);
      final before = DateTime.now();
      await second.ensureSession('mob-ok');
      expect(DateTime.now().difference(before).inMilliseconds, lessThan(500));
    });
  });
}

SavedConnection _connection(_StormFakeGateway gateway, {String id = 'c0'}) =>
    SavedConnection(
      id: 'conn-storm-$id',
      label: 'Local fake',
      // Distinct host alias: a same-host override falls back to the
      // dashboard port and bypasses the fake entirely.
      host: 'localhost',
      port: gateway.port,
      apiKey: _fixtureKey,
      useHttps: false,
      desktopGatewayUrl: 'http://127.0.0.1:${gateway.port}',
      dashboardUsername: 'u',
      dashboardPassword: 'p',
    );

Future<void> _waitFor(
  bool Function() condition, {
  Duration timeout = const Duration(seconds: 5),
}) async {
  final deadline = DateTime.now().add(timeout);
  while (!condition()) {
    if (DateTime.now().isAfter(deadline)) {
      throw StateError('condition not met within $timeout');
    }
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
}

/// A gateway that is up but broken: it serves login and tickets, accepts
/// every /api/ws upgrade, and then closes the socket before gateway.ready.
class _StormFakeGateway {
  _StormFakeGateway(this._server);

  final HttpServer _server;
  final List<DateTime> upgradeTimes = [];

  int get port => _server.port;
  int get upgradeCount => upgradeTimes.length;

  static Future<_StormFakeGateway> start() async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final gw = _StormFakeGateway(server);
    server.listen((httpReq) async {
      if (httpReq.method == 'POST' &&
          httpReq.uri.path == '/auth/password-login') {
        httpReq.response
          ..statusCode = 200
          ..headers.set('set-cookie', 'hermes_session_at=TOK123; Path=/')
          ..write('{"ok":true}');
        await httpReq.response.close();
        return;
      }
      if (httpReq.method == 'POST' &&
          httpReq.uri.path == '/api/auth/ws-ticket') {
        httpReq.response
          ..statusCode = 200
          ..headers.contentType = ContentType.json
          ..write(jsonEncode({'ticket': 'TICKET-${gw.upgradeCount}'}));
        await httpReq.response.close();
        return;
      }
      if (httpReq.uri.path == '/api/ws') {
        gw.upgradeTimes.add(DateTime.now());
        if (gw.refuse) {
          // The gateway's per-IP cap: a refused upgrade, before accept.
          httpReq.response.statusCode = HttpStatus.forbidden;
          await httpReq.response.close();
          return;
        }
        final stall = gw.stall;
        if (stall != null) {
          // A gateway out of descriptors: the upgrade waits in its backlog.
          await Future<void>.delayed(stall());
        }
        final socket = await WebSocketTransformer.upgrade(httpReq);
        if (!gw.broken) {
          gw._serveHealthy(socket);
          return;
        }
        // Hold the socket briefly, as the restarted gateway did, then drop
        // it without ever sending gateway.ready.
        await Future<void>.delayed(const Duration(milliseconds: 30));
        await socket.close(WebSocketStatus.internalServerError, 'broken');
        return;
      }
      httpReq.response.statusCode = 404;
      await httpReq.response.close();
    });
    return gw;
  }

  /// When false, sockets get gateway.ready and answers, like a healthy
  /// gateway.
  bool broken = true;
  final List<WebSocket> live = [];

  /// Refuse every upgrade with HTTP 403.
  bool refuse = false;

  /// How long each upgrade is held before the gateway accepts it.
  Duration Function()? stall;

  void _serveHealthy(WebSocket socket) {
    live.add(socket);
    socket.done.whenComplete(() => live.remove(socket));
    socket.add(
      jsonEncode({
        'jsonrpc': '2.0',
        'method': 'event',
        'params': {'type': 'gateway.ready', 'payload': {}},
      }),
    );
    socket.listen((raw) {
      final request = jsonDecode(raw as String) as Map<String, dynamic>;
      final id = request['id'];
      final result = request['method'] == 'session.resume'
          ? {'session_id': 'rt-1'}
          : <String, dynamic>{};
      // A frame can arrive while restart() is closing this socket.
      if (!live.contains(socket)) return;
      try {
        socket.add(jsonEncode({'jsonrpc': '2.0', 'id': id, 'result': result}));
      } on StateError {
        // Closed under us; the client sees the drop.
      }
    }, onError: (_) {});
  }

  /// A restart: every live socket closed (the gateway used 1012; Dart's
  /// server refuses that reserved code, so 1001 going away).
  Future<void> restart() async {
    final sockets = List<WebSocket>.from(live);
    live.clear();
    for (final socket in sockets) {
      await socket.close(WebSocketStatus.goingAway, 'restart');
    }
  }

  Future<void> stop() async {
    for (final socket in List<WebSocket>.from(live)) {
      await socket.close();
    }
    await _server.close(force: true);
  }
}
