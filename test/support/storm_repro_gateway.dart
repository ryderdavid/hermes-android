// A local fake Hermes gateway + dashboard for the hmy-o2dr storm repro.
//
// Bound to 127.0.0.1 on an ephemeral port. Logs every HTTP request (path,
// time, status) and every ticket it mints, and can switch behaviour
// mid-test: healthy, restart (drop every socket), dashboard auth expiry,
// slow or failing login, refused / stalled upgrades, a gateway that never
// sends gateway.ready, and a gateway with or without turn recovery v2.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// What the gateway does with an `/api/ws` upgrade.
enum StormWsMode {
  /// Accepts, sends gateway.ready, answers every RPC.
  healthy,

  /// Answers HTTP 403 before the upgrade (per-IP cap, bad ticket).
  refuse,

  /// Accepts, then drops at once without gateway.ready.
  drop,

  /// Accepts and never sends gateway.ready (answers nothing).
  noReady,
}

class StormRequest {
  StormRequest(this.method, this.path, this.at, this.status);
  final String method;
  final String path;
  final Duration at;
  int status;

  @override
  String toString() => '${at.inMilliseconds}ms $method $path -> $status';
}

class StormReproGateway {
  StormReproGateway._(this._server);

  final HttpServer _server;
  final Stopwatch clock = Stopwatch()..start();

  int get port => _server.port;
  String get baseUrl => 'http://127.0.0.1:$port';

  // ---- behaviour switches -------------------------------------------------

  StormWsMode wsMode = StormWsMode.healthy;

  /// Delay before an upgrade is handled (a gateway out of descriptors).
  Duration Function()? upgradeStall;

  /// Advertise recovery v2 (`turn_recovery`) in gateway.ready.
  bool recoveryV2 = true;

  /// Per-peer admission like hermes-agent's tui_gateway/ws_admission.py:
  /// past [peerMaxSockets] open, or [peerMaxAccepts] accepted in
  /// [peerWindow], an upgrade is refused before accept (uvicorn answers a
  /// close-before-accept with HTTP 403). Null turns admission off.
  int? peerMaxSockets;
  int peerMaxAccepts = 20;
  Duration peerWindow = const Duration(seconds: 10);
  final List<Duration> _peerAccepts = [];
  int refusedCount = 0;

  /// Delay and status of `/auth/password-login`.
  Duration loginDelay = Duration.zero;
  int loginStatus = 200;

  /// Status for `/api/auth/ws-ticket` even with a valid cookie (e.g. 429).
  int? ticketStatusOverride;

  // ---- logs ---------------------------------------------------------------

  final List<StormRequest> requests = [];
  final List<Duration> mintTimes = [];
  final List<Duration> loginTimes = [];
  final List<Duration> upgradeTimes = [];
  final List<Duration> unauthorizedTimes = [];
  final Set<String> mintedTickets = {};
  final Set<String> usedTickets = {};
  final List<WebSocket> live = [];
  int _ticketSeq = 0;
  int _runtimeSeq = 0;

  /// Live dashboard sessions (cookie values). Each login adds one, as the
  /// real dashboard does; [expireAuth] forgets them all.
  final Set<String> _sessions = {};
  int _sessionSeq = 0;

  /// The real dashboard allows 10 password logins per IP per 60 s, then
  /// answers 429 (hermes_cli/dashboard_auth/routes.py).
  int loginRateMax = 10;
  Duration loginRateWindow = const Duration(seconds: 60);
  final List<Duration> _loginAttempts = [];
  final List<Duration> rateLimitedLoginTimes = [];

  int get mintCount => mintTimes.length;
  int get loginCount => loginTimes.length;
  int get upgradeCount => upgradeTimes.length;

  /// Tickets minted that never reached `/api/ws`.
  int get ticketsWithoutUpgrade => mintedTickets.difference(usedTickets).length;

  static Future<StormReproGateway> start() async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final gw = StormReproGateway._(server);
    server.listen(gw._handle, onError: (_) {});
    return gw;
  }

  /// Every dashboard session (cookie) stops working until the next login.
  void expireAuth() => _sessions.clear();

  /// A gateway restart: every live socket closed (1001), and dashboard
  /// sessions forgotten when [expireSessions].
  Future<void> restart({bool expireSessions = true}) async {
    if (expireSessions) expireAuth();
    final sockets = List<WebSocket>.from(live);
    live.clear();
    for (final socket in sockets) {
      unawaited(socket.close(WebSocketStatus.goingAway, 'restart'));
    }
  }

  bool _cookieOk(HttpRequest req) {
    final cookie = req.headers.value('cookie') ?? '';
    final match = RegExp(r'hermes_session_at=([^;,\s]+)').firstMatch(cookie);
    return match != null && _sessions.contains(match.group(1));
  }

  Future<void> _handle(HttpRequest req) async {
    final entry = StormRequest(req.method, req.uri.path, clock.elapsed, 0);
    requests.add(entry);
    try {
      await _route(req, entry);
    } catch (_) {
      // A client that hung up mid-response.
    }
  }

  Future<void> _route(HttpRequest req, StormRequest entry) async {
    final path = req.uri.path;
    if (req.method == 'POST' && path == '/auth/password-login') {
      final now = clock.elapsed;
      _loginAttempts.removeWhere((t) => now - t >= loginRateWindow);
      if (_loginAttempts.length >= loginRateMax) {
        rateLimitedLoginTimes.add(now);
        entry.status = 429;
        req.response.statusCode = 429;
        await req.response.close();
        return;
      }
      _loginAttempts.add(now);
      if (loginDelay > Duration.zero) await Future<void>.delayed(loginDelay);
      entry.status = loginStatus;
      if (loginStatus != 200) {
        req.response.statusCode = loginStatus;
        await req.response.close();
        return;
      }
      loginTimes.add(clock.elapsed);
      final session = 'S${++_sessionSeq}';
      _sessions.add(session);
      req.response
        ..statusCode = 200
        ..headers.set('set-cookie', 'hermes_session_at=$session; Path=/')
        ..write('{"ok":true}');
      await req.response.close();
      return;
    }
    if (path.startsWith('/api/') && path != '/api/ws') {
      if (!_cookieOk(req)) {
        unauthorizedTimes.add(clock.elapsed);
        entry.status = 401;
        req.response.statusCode = 401;
        await req.response.close();
        return;
      }
      if (req.method == 'POST' && path == '/api/auth/ws-ticket') {
        final override = ticketStatusOverride;
        if (override != null) {
          entry.status = override;
          req.response.statusCode = override;
          await req.response.close();
          return;
        }
        final ticket = 'T${++_ticketSeq}';
        mintedTickets.add(ticket);
        mintTimes.add(clock.elapsed);
        entry.status = 200;
        req.response
          ..statusCode = 200
          ..headers.contentType = ContentType.json
          ..write(jsonEncode({'ticket': ticket}));
        await req.response.close();
        return;
      }
      // Any other dashboard read: an empty answer.
      entry.status = 200;
      req.response
        ..statusCode = 200
        ..headers.contentType = ContentType.json
        ..write('{}');
      await req.response.close();
      return;
    }
    if (path == '/api/ws') {
      upgradeTimes.add(clock.elapsed);
      final ticket = req.uri.queryParameters['ticket'];
      if (ticket != null) usedTickets.add(ticket);
      final stall = upgradeStall;
      if (stall != null) await Future<void>.delayed(stall());
      final maxSockets = peerMaxSockets;
      if (maxSockets != null) {
        final now = clock.elapsed;
        _peerAccepts.removeWhere((t) => now - t > peerWindow);
        if (live.length >= maxSockets ||
            _peerAccepts.length >= peerMaxAccepts) {
          refusedCount++;
          entry.status = 403;
          req.response.statusCode = HttpStatus.forbidden;
          await req.response.close();
          return;
        }
        _peerAccepts.add(now);
      }
      if (wsMode == StormWsMode.refuse) {
        entry.status = 403;
        req.response.statusCode = HttpStatus.forbidden;
        await req.response.close();
        return;
      }
      entry.status = 101;
      final socket = await WebSocketTransformer.upgrade(req);
      switch (wsMode) {
        case StormWsMode.drop:
          await Future<void>.delayed(const Duration(milliseconds: 30));
          await socket.close(WebSocketStatus.internalServerError, 'broken');
          return;
        case StormWsMode.noReady:
          live.add(socket);
          socket.done.whenComplete(() => live.remove(socket));
          socket.listen((_) {}, onError: (_) {});
          return;
        case StormWsMode.healthy:
        case StormWsMode.refuse:
          _serveHealthy(socket);
          return;
      }
    }
    entry.status = 404;
    req.response.statusCode = 404;
    await req.response.close();
  }

  void _serveHealthy(WebSocket socket) {
    live.add(socket);
    socket.done.whenComplete(() => live.remove(socket));
    socket.add(
      jsonEncode({
        'jsonrpc': '2.0',
        'method': 'event',
        'params': {
          'type': 'gateway.ready',
          'payload': {
            'protocol': {'name': 'hermes-jsonrpc', 'major': 2},
            'capabilities': {
              if (recoveryV2) 'turn_recovery': recoveryCapability(),
            },
          },
        },
      }),
    );
    socket.listen((raw) {
      final request = jsonDecode(raw as String) as Map<String, dynamic>;
      final id = request['id'];
      if (id == null) return;
      final method = request['method'] as String?;
      final params =
          (request['params'] as Map?)?.cast<String, dynamic>() ?? const {};
      Map<String, dynamic>? result;
      Map<String, dynamic>? error;
      switch (method) {
        case 'session.resume':
        case 'session.create':
          final n = ++_runtimeSeq;
          result = {
            'session_id': 'rt-$n',
            'stored_session_id':
                params['session_id'] ?? params['stored_session_id'] ?? 's-$n',
          };
        case 'session.open':
          final n = ++_runtimeSeq;
          result = openResult(
            mobileSessionId: params['mobile_session_id'] as String,
            n: n,
          );
        default:
          if (method != null &&
              (method.startsWith('projects.') ||
                  method.startsWith('keys.') ||
                  method.startsWith('project_board.'))) {
            error = {'code': -32601, 'message': 'Method not found: $method'};
          } else {
            result = <String, dynamic>{};
          }
      }
      if (!live.contains(socket)) return;
      try {
        socket.add(
          jsonEncode({
            'jsonrpc': '2.0',
            'id': id,
            if (error != null) 'error': error else 'result': result,
          }),
        );
      } on StateError {
        // Closed under us.
      }
    }, onError: (_) {});
  }

  /// Requests per 1 s window for [times], busiest first.
  static int peakPerSecond(List<Duration> times) {
    var peak = 0;
    var from = 0;
    for (var i = 0; i < times.length; i++) {
      while (times[i] - times[from] >= const Duration(seconds: 1)) {
        from++;
      }
      final n = i - from + 1;
      if (n > peak) peak = n;
    }
    return peak;
  }

  Future<void> stop() async {
    for (final socket in List<WebSocket>.from(live)) {
      unawaited(socket.close());
    }
    await _server.close(force: true);
  }
}

Map<String, dynamic> recoveryCapability() => <String, dynamic>{
  'version': 2,
  'shadow_only': false,
  'methods': <String>['session.open', 'turn.reconcile', 'turn.interrupt'],
  'prompt_submit_version': 2,
  'applies_to': <String>[
    'session.open',
    'prompt.submit@2',
    'turn.reconcile',
    'turn.interrupt',
  ],
  'automatic_resubmit': false,
  'execution_route': 'single_process_in_process',
  'event_retention_seconds': 86400,
  'turn_retention_seconds': 604800,
  'max_event_bytes': 65536,
  'max_turn_bytes': 4194304,
  'terminal_event_reserve_bytes': 1024,
  'max_prompt_bytes': 65536,
  'mobile_session_id_format': 'canonical_lowercase_uuid',
  'client_turn_id_format': 'canonical_lowercase_uuid',
  'reconcile_max_events': 256,
  'reconcile_max_page_bytes': 524288,
};

Map<String, dynamic> openResult({
  required String mobileSessionId,
  required int n,
}) => <String, dynamic>{
  'runtime_session_id': 'runtime-$n',
  'stored_session_id': 'stored-$mobileSessionId',
  'mobile_session_id': mobileSessionId,
  'binding_version': n,
  'turn_recovery': true,
  'automatic_resubmit': false,
  'capabilities': <String, dynamic>{'turn_recovery': recoveryCapability()},
};
