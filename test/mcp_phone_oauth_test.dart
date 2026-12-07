import 'dart:async';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/services/mcp_phone_oauth.dart';
import 'package:hermes_android/core/services/ws_client.dart';
import 'support/mcp_oauth_fixture.dart';
import 'package:hermes_android/core/models/connection.dart';
import 'package:hermes_android/core/services/desktop_gateway_client.dart';

void main() {
  test(
    'ticketed profiled socket + real listener approve once',
    happySocketFlow,
  );
  test('open-dashboard fallback cannot start a callback', () async {
    final gw = DesktopGatewayClient.fromConnection(
      SavedConnection(
        id: 'open',
        label: 'Open',
        host: '127.0.0.1',
        port: 1,
        apiKey: '',
      ),
    );
    addTearDown(gw.close);
    final attempt = gw.newMcpSignIn(
      (_) => throw StateError('browser should not open'),
    );
    expect(await attempt.run('test-server'), McpSignInResult.unsupported);
  });
  group('callback boundaries', () {
    late OAuthFixture f;
    setUp(() async {
      f = OAuthFixture();
      await f.init();
    });
    tearDown(() => f.close());
    test(
      'invalid requests do not relay or consume; simultaneous replay rejected',
      () async {
        f.holdCallback = Completer();
        final done = f.attempt().run('test-server');
        await f.browser.future;
        const valid = 'state=dummy-state&code=dummy-code';
        expect(await f.hit(valid, method: 'POST'), 405);
        expect(await f.hit(valid, path: '/other'), 404);
        expect(await f.hit(valid, host: 'localhost'), 400);
        for (final bad in [
          'code=x',
          'state=wrong&code=x',
          'state=dummy-state&error=e&code=x',
          '$valid&state=other',
          '$valid&code=dup',
          'state=dummy-state&code=',
          '$valid&iss=a&iss=b',
        ]) {
          expect(await f.hit(bad), 400);
        }
        expect(f.frames.length, 1);
        final first = f.hit(valid);
        await f.callbackSeen.future;
        expect(await f.hit(valid), 410);
        f.holdCallback!.complete();
        expect(await first, 200);
        expect(await done, McpSignInResult.approved);
      },
    );
    test(
      'provider denial relays only OAuth error; never claims approval',
      () async {
        f.status = 'error';
        final done = f.attempt().run('test-server');
        await f.browser.future;
        expect(
          await f.hit(
            'state=dummy-state&error=access_denied&error_description=ignored',
          ),
          200,
        );
        expect(await done, McpSignInResult.failed);
        expect(f.frames[1]['params'], {
          'name': 'test-server',
          'profile': 'fixture-profile',
          'session_id': 'dummy-id',
          'state': 'dummy-state',
          'error': 'access_denied',
        });
        await f.cancel.future;
      },
    );
    test('gateway rejection never polls or reports success', () async {
      f.reject = true;
      final done = f.attempt().run('test-server');
      await f.browser.future;
      expect(await f.hit('state=dummy-state&code=dummy'), 502);
      expect(await done, McpSignInResult.failed);
      await f.cancel.future;
      expect(
        f.frames.any((m) => m['method'] == 'mcp.servers.oauth.poll'),
        false,
      );
    });
    test('missing gateway method fails before browser', () async {
      f.unsupported = true;
      expect(await f.attempt().run('test-server'), McpSignInResult.unsupported);
      expect(f.browser.isCompleted, false);
    });
    test('ignored phone redirect fails closed and cancels', () async {
      f.mismatch = true;
      expect(await f.attempt().run('test-server'), McpSignInResult.unsupported);
      expect(f.browser.isCompleted, false);
      await f.cancel.future;
    });
    test(
      'cancel during start cleans up late session without launching',
      () async {
        f.holdStart = Completer();
        final flow = f.attempt();
        final done = flow.run('test-server');
        await f.startSeen.future;
        flow.cancel();
        expect(await done, McpSignInResult.cancelled);
        f.holdStart!.complete();
        await f.cancel.future;
        expect(f.browser.isCompleted, false);
        await expectLater(f.hit(''), throwsA(isA<SocketException>()));
      },
    );
    test('browser launch failure cleans up', () async {
      f.launch = false;
      expect(
        await f.attempt().run('test-server'),
        McpSignInResult.browserFailed,
      );
      await f.cancel.future;
      await expectLater(f.hit(''), throwsA(isA<SocketException>()));
    });
    test(
      'socket loss closes listener instead of reconnecting the flow',
      () async {
        final done = f.attempt().run('test-server');
        await f.browser.future;
        await f.socket!.close();
        expect(await done, McpSignInResult.disconnected);
        await expectLater(f.hit(''), throwsA(isA<SocketException>()));
      },
    );
  });
  test(
    'timeout while waiting for callback releases port and cancels',
    () async {
      final ws = _TimeoutSocket();
      late Uri redirect;
      final opened = Completer<void>();
      final flow = McpPhoneOAuth(() async => ws, (uri) async {
        redirect = Uri.parse(uri.queryParameters['redirect_uri']!);
        opened.complete();
        return true;
      }, timeout: const Duration(milliseconds: 300));
      final done = flow.run('test-server');
      await opened.future;
      expect(await done, McpSignInResult.expired);
      expect(ws.cancelled, true);
      await expectLater(
        Socket.connect(redirect.host, redirect.port),
        throwsA(isA<SocketException>()),
      );
    },
  );
}

class _TimeoutSocket extends Fake implements WsClient {
  bool cancelled = false;
  @override
  bool get isConnected => true;
  @override
  void Function() watchDisconnect(void Function() fn) => () {};
  @override
  Future<Map<String, dynamic>> send(
    String method,
    Map<String, dynamic> p, {
    Duration? timeout,
    void Function()? onSent,
    bool includeProfile = true,
  }) async {
    if (method.endsWith('.cancel')) {
      cancelled = true;
      return {};
    }
    final u = Uri.https('example.invalid', '/authorize', {
      'state': 's',
      'redirect_uri': p['client_redirect_uri'],
      'response_type': 'code',
      'code_challenge': 'dummy',
      'code_challenge_method': 'S256',
    });
    return {
      'result': {
        'ok': true,
        'flow': 'pkce',
        'session_id': 'dummy',
        'auth_url': u.toString(),
      },
    };
  }
}
