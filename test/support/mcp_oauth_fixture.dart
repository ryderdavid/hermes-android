import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/connection.dart';
import 'package:hermes_android/core/services/desktop_gateway_client.dart';
import 'package:hermes_android/core/services/mcp_phone_oauth.dart';

/// Synthetic peer only. Exercises production ticket minting, socket framing,
/// profile selection and real HTTP callback. No requests leave loopback.
class OAuthFixture {
  late final HttpServer server;
  late final DesktopGatewayClient gateway;
  WebSocket? socket;
  final frames = <Map>[];
  final browser = Completer<Uri>(), cancel = Completer<void>();
  final client = HttpClient()..findProxy = (_) => 'DIRECT';
  String status = 'approved';
  bool unsupported = false, mismatch = false, launch = true, reject = false;
  Completer<void>? holdStart, holdCallback;
  final callbackSeen = Completer<void>(), startSeen = Completer<void>();
  Uri? redirect;
  Future<void> init() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    gateway = DesktopGatewayClient.fromConnection(
      SavedConnection(
        id: 'fixture',
        label: 'Test',
        host: '127.0.0.1',
        port: server.port,
        apiKey: '',
        dashboardPortOverride: server.port,
        dashboardUsername: 'dummy',
        dashboardPassword: 'dummy',
        gatewayProfile: 'fixture-profile',
      ),
    );
    server.listen((r) async {
      switch (r.uri.path) {
        case '/auth/password-login':
          r.response.headers.set('set-cookie', 'hermes_session_at=dummy');
          await r.response.close();
        case '/api/auth/ws-ticket':
          expect(r.headers.value('cookie'), 'hermes_session_at=dummy');
          r.response.write(jsonEncode({'ticket': 'dummy-ticket'}));
          await r.response.close();
        case '/api/ws':
          expect(r.uri.queryParameters, {'ticket': 'dummy-ticket'});
          final ws = await WebSocketTransformer.upgrade(r);
          socket = ws;
          ws.listen((data) async {
            final msg = jsonDecode(data as String) as Map;
            frames.add(msg);
            final params = msg['params'] as Map;
            expect(params['profile'], 'fixture-profile');
            expect(params['name'], 'test-server');
            Map result = {'ok': true};
            switch (msg['method']) {
              case 'mcp.servers.oauth.start':
                redirect = Uri.parse(params['client_redirect_uri']);
                startSeen.complete();
                await holdStart?.future;
                if (unsupported) {
                  ws.add(
                    jsonEncode({
                      'jsonrpc': '2.0',
                      'id': msg['id'],
                      'error': {'code': -32601, 'message': 'unsupported'},
                    }),
                  );
                  return;
                }
                final auth = Uri.https('example.invalid', '/authorize', {
                  'redirect_uri': mismatch
                      ? 'http://127.0.0.1:1/callback'
                      : redirect.toString(),
                  'state': 'dummy-state',
                  'response_type': 'code',
                  'code_challenge_method': 'S256',
                  'code_challenge': 'dummy-challenge',
                });
                result = {
                  'ok': true,
                  'session_id': 'dummy-id',
                  'auth_url': auth.toString(),
                  'flow': 'pkce',
                };
              case 'mcp.servers.oauth.callback':
                callbackSeen.complete();
                await holdCallback?.future;
                result = {'ok': !reject};
              case 'mcp.servers.oauth.poll':
                result = {'ok': true, 'status': status};
              case 'mcp.servers.oauth.cancel':
                cancel.complete();
              default:
                fail('unexpected method');
            }
            if (ws.readyState == WebSocket.open) {
              ws.add(
                jsonEncode({
                  'jsonrpc': '2.0',
                  'id': msg['id'],
                  'result': result,
                }),
              );
            }
          });
        default:
          fail('unexpected HTTP route');
      }
    });
  }

  McpPhoneOAuth attempt() => gateway.newMcpSignIn((u) async {
    browser.complete(u);
    return launch;
  });
  Future<int> hit(
    String query, {
    String path = '/callback',
    String method = 'GET',
    String? host,
  }) async {
    final req = await client.openUrl(
      method,
      redirect!.replace(path: path, query: query),
    );
    if (host != null) req.headers.set('Host', host);
    final res = await req.close();
    final body = await res.transform(utf8.decoder).join();
    expect(body, isNot(contains('dummy')));
    expect(res.headers.value('cache-control'), 'no-store');
    return res.statusCode;
  }

  Future<void> close() async {
    gateway.close();
    client.close(force: true);
    await socket?.close();
    await server.close(force: true);
  }
}

Future<void> happySocketFlow() async {
  final f = OAuthFixture();
  await f.init();
  try {
    final done = f.attempt().run('test-server');
    final u = await f.browser.future;
    expect(u.host, 'example.invalid');
    expect(f.redirect!.host, '127.0.0.1');
    expect(f.redirect!.path, '/callback');
    expect(f.redirect!.port, greaterThan(0));
    expect(
      await f.hit(
        'state=dummy-state&code=dummy-code&iss=dummy-issuer&name=other&session_id=other&access_token=ignored',
      ),
      200,
    );
    expect(await done, McpSignInResult.approved);
    expect(f.frames.map((m) => m['method']), [
      'mcp.servers.oauth.start',
      'mcp.servers.oauth.callback',
      'mcp.servers.oauth.poll',
    ]);
    expect(f.frames[1]['params'], {
      'profile': 'fixture-profile',
      'name': 'test-server',
      'session_id': 'dummy-id',
      'state': 'dummy-state',
      'code': 'dummy-code',
      'iss': 'dummy-issuer',
    });
    await expectLater(
      f.hit('state=dummy-state&code=dummy-code'),
      throwsA(isA<SocketException>()),
    );
  } finally {
    await f.close();
  }
}
