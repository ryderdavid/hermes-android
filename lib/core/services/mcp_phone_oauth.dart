import 'dart:async';
import 'dart:io';

import 'ws_client.dart';

enum McpSignInResult {
  approved,
  cancelled,
  expired,
  disconnected,
  unsupported,
  browserFailed,
  failed,
}

/// One in-memory attempt, pinned to one already-authenticated socket/profile.
/// No callback parameter can select a server, session, method or destination.
class McpPhoneOAuth {
  McpPhoneOAuth(
    this._connect,
    this._openBrowser, {
    this.timeout = const Duration(minutes: 5),
    this.pollInterval = const Duration(seconds: 1),
  });
  final Future<WsClient> Function() _connect;
  final Future<bool> Function(Uri) _openBrowser;
  final Duration timeout, pollInterval;
  final _done = Completer<McpSignInResult>();
  final _age = Stopwatch();
  HttpServer? _server;
  WsClient? _socket;
  void Function()? _unwatch;
  Timer? _timer;
  String? _session, _state;
  late final String _name;
  bool _claimed = false;

  Future<McpSignInResult> run(String configuredName) {
    _name = configuredName.trim();
    _age.start();
    _timer = Timer(timeout, () => _finish(McpSignInResult.expired));
    unawaited(_start());
    return _done.future;
  }

  bool get _active {
    if (!_done.isCompleted && _age.elapsed >= timeout) {
      _finish(McpSignInResult.expired);
    }
    return !_done.isCompleted;
  }

  void cancel() => _finish(McpSignInResult.cancelled);

  void _finish(McpSignInResult result) {
    if (_done.isCompleted) return;
    _timer?.cancel();
    _unwatch?.call();
    _unwatch = null;
    _server?.close(force: true).ignore();
    _server = null;
    _state = null;
    _done.complete(result);
    if (result != McpSignInResult.approved) _cancelRemote();
  }

  void _cancelRemote() {
    final id = _session;
    _session = null;
    if (id != null && _socket?.isConnected == true) {
      _socket!.send('mcp.servers.oauth.cancel', {
        'name': _name,
        'session_id': id,
      }).ignore();
    }
  }

  Future<Map<String, dynamic>> _call(
    String verb,
    Map<String, dynamic> params,
  ) async {
    final envelope = await _socket!.send('mcp.servers.oauth.$verb', {
      'name': _name,
      ...params,
    }, timeout: const Duration(seconds: 45));
    final error = envelope['error'];
    if (error is Map && error['code'] == -32601) {
      throw McpSignInResult.unsupported;
    }
    final result = envelope['result'];
    if (error != null ||
        result is! Map<String, dynamic> ||
        result['ok'] != true) {
      throw McpSignInResult.failed;
    }
    return result;
  }

  Future<void> _start() async {
    try {
      if (_name.isEmpty) throw McpSignInResult.failed;
      final socket = await _connect();
      if (!_active) return;
      if (!socket.isConnected) throw McpSignInResult.disconnected;
      _socket = socket;
      _unwatch = socket.watchDisconnect(
        () => _finish(McpSignInResult.disconnected),
      );
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      if (!_active) {
        await server.close(force: true);
        return;
      }
      _server = server;
      server.idleTimeout = const Duration(seconds: 5);
      final origin = '127.0.0.1:${server.port}';
      final redirect = 'http://$origin/callback';
      server.listen(
        (request) => unawaited(_receive(request, origin)),
        onError: (Object _) => _finish(McpSignInResult.failed),
      );
      final start = await _call('start', {'client_redirect_uri': redirect});
      final id = start['session_id'];
      if (id is! String || id.trim().isEmpty) throw McpSignInResult.unsupported;
      _session = id;
      if (!_active) {
        _cancelRemote();
        return;
      }
      final url = Uri.tryParse(start['auth_url'] as String? ?? '');
      if (start['flow'] != 'pkce' ||
          url == null ||
          url.scheme != 'https' ||
          url.host.isEmpty ||
          url.authority.contains('@') ||
          url.hasFragment) {
        throw McpSignInResult.unsupported;
      }
      final q = url.queryParametersAll;
      final state = _one(q, 'state');
      if (state == null ||
          _one(q, 'redirect_uri') != redirect ||
          _one(q, 'response_type') != 'code' ||
          _one(q, 'code_challenge_method') != 'S256' ||
          _one(q, 'code_challenge') == null) {
        throw McpSignInResult.unsupported;
      }
      _state = state;
      try {
        if (!await _openBrowser(url)) throw McpSignInResult.browserFailed;
      } catch (_) {
        _finish(McpSignInResult.browserFailed);
      }
    } catch (e) {
      _finish(e is McpSignInResult ? e : McpSignInResult.failed);
    }
  }

  static String? _one(Map<String, List<String>> q, String key) {
    final values = q[key];
    return values != null &&
            values.length == 1 &&
            values.single.trim().isNotEmpty
        ? values.single
        : null;
  }

  Future<void> _receive(HttpRequest req, String authority) async {
    var status = 400;
    var accepted = false;
    McpSignInResult? failure;
    try {
      if (!_active || _claimed) {
        status = 410;
      } else if (req.method != 'GET') {
        status = 405;
      } else if (req.uri.hasAuthority ||
          req.uri.hasScheme ||
          req.uri.path != '/callback') {
        status = 404;
      } else if (req.headers.value(HttpHeaders.hostHeader) == authority &&
          req.uri.query.length <= 16384 &&
          !req.uri.hasFragment) {
        final q = req.uri.queryParametersAll;
        final state = _one(q, 'state');
        final code = _one(q, 'code'),
            error = _one(q, 'error'),
            iss = _one(q, 'iss');
        if (state != null &&
            state == _state &&
            (q.containsKey('code') != q.containsKey('error')) &&
            (code != null || error != null) &&
            (!q.containsKey('iss') || iss != null)) {
          _claimed =
              true; // Before any await: concurrent redirects cannot both win.
          try {
            await _call('callback', {
              'session_id': _session,
              'state': state,
              'code': ?code,
              'error': ?error,
              'iss': ?iss,
            });
            accepted = true;
            status = 200;
          } catch (e) {
            failure = e is McpSignInResult ? e : McpSignInResult.failed;
            status = 502;
          }
        }
      }
    } catch (_) {
      /* Malformed query or headers do not consume an attempt. */
    }
    try {
      req.response
        ..statusCode = status
        ..persistentConnection = false;
      req.response.headers
        ..contentType = ContentType.text
        ..set('Cache-Control', 'no-store')
        ..set('Referrer-Policy', 'no-referrer')
        ..set('X-Content-Type-Options', 'nosniff');
      req.response.write(
        accepted
            ? 'Callback received. Return to Hermes for the result.'
            : 'Callback not accepted.',
      );
      await req.response.close();
    } catch (_) {
      /* A closed browser tab does not undo a delivered callback. */
    }
    if (failure != null) _finish(failure);
    if (accepted && _active) {
      _server?.close(force: true).ignore();
      _server = null;
      try {
        while (_active) {
          final result = await _call('poll', {'session_id': _session});
          if (result['status'] == 'approved') {
            _finish(McpSignInResult.approved);
            return;
          }
          if (result['status'] != 'pending') throw McpSignInResult.failed;
          await Future<void>.delayed(pollInterval);
        }
      } catch (e) {
        _finish(e is McpSignInResult ? e : McpSignInResult.failed);
      }
    }
  }
}
