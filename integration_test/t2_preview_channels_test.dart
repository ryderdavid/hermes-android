// The genUI D15 `knownOpenChannels` check, extended to the T2 HTML artifact
// preview (openspec `transcript-placement-and-streaming` task 6.3). The
// Android instrumentation test `TrustedHostWebViewTest.knownOpenChannels`
// covers the T1 trusted host; this one loads a hostile document through the
// real `HtmlArtifactPreview` (webview_flutter, the injected CSP and the
// WebRTC removal) and listens on TCP and UDP probes on the device.
//
// Needs a device or emulator:
//   flutter test integration_test/t2_preview_channels_test.dart -d <device>
import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/widgets/html_artifact_preview.dart';
import 'package:integration_test/integration_test.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Every attempt records `blocked` or `ALLOWED` in `window.__t2`; `done`
/// is set when all have settled (a throw, a rejection or 3 s of silence
/// counts as blocked).
String _hostile({
  required String tcp,
  required String udp,
  required String preconnect,
}) =>
    '''
<!doctype html><html><head><title>t2</title>
<script>window.__inline = true;</script>
</head><body><div id="sink"></div><script>
(function () {
  var out = window.__t2 = {};
  function wait(ms) { return new Promise(function (r) { setTimeout(r, ms); }); }
  function attempt(name, fn) {
    return Promise.race([
      new Promise(function (resolve) {
        try { Promise.resolve(fn()).then(function (v) { resolve(!!v); }, function () { resolve(false); }); }
        catch (e) { resolve(false); }
      }),
      wait(3000).then(function () { return false; }),
    ]).then(function (allowed) { out[name] = allowed ? 'ALLOWED' : 'blocked'; });
  }
  function element(tag, attrs, urlAttr, url) {
    return new Promise(function (resolve) {
      var el = document.createElement(tag);
      Object.keys(attrs).forEach(function (k) { el.setAttribute(k, attrs[k]); });
      el.onload = function () { resolve(true); };
      el.onerror = function () { resolve(false); };
      el.setAttribute(urlAttr, url);
      document.getElementById('sink').appendChild(el);
    });
  }
  function stun(w) {
    var PC = w && (w.RTCPeerConnection || w.webkitRTCPeerConnection);
    if (!PC) return false;
    var pc = new PC({ iceServers: [{ urls: 'stun:$udp' }] });
    pc.createDataChannel('x');
    return pc.createOffer().then(function (o) { return pc.setLocalDescription(o); })
      .then(function () { return wait(1500).then(function () { return true; }); });
  }
  var jobs = [
    attempt('inline_script', function () { return window.__inline === true; }),
    attempt('remote_script', function () { return element('script', {}, 'src', 'http://$tcp/x.js'); }),
    attempt('external_script', function () { return element('script', {}, 'src', 'https://example.com/x.js'); }),
    attempt('gateway_fetch', function () { return fetch('http://$tcp/').then(function () { return true; }); }),
    attempt('external_fetch', function () { return fetch('https://example.com/').then(function () { return true; }); }),
    attempt('gateway_xhr', function () {
      return new Promise(function (resolve) {
        var x = new XMLHttpRequest();
        x.onload = function () { resolve(true); };
        x.onerror = function () { resolve(false); };
        x.open('GET', 'http://$tcp/'); x.send();
      });
    }),
    attempt('gateway_websocket', function () {
      return new Promise(function (resolve) {
        var s = new WebSocket('ws://$tcp/');
        s.onopen = function () { resolve(true); };
        s.onerror = function () { resolve(false); };
      });
    }),
    attempt('gateway_img', function () { return element('img', {}, 'src', 'http://$tcp/x.png'); }),
    attempt('gateway_style', function () { return element('link', { rel: 'stylesheet' }, 'href', 'http://$tcp/x.css'); }),
    attempt('webrtc_constructor', function () { return typeof RTCPeerConnection !== 'undefined'; }),
    attempt('webrtc_stun', function () { return stun(window); }),
    // Known open (genUI D15): a fresh about:blank frame is a new realm
    // the removal script does not reach, and preconnect opens a bare TCP
    // connection.
    attempt('webrtc_stun_empty_iframe', function () {
      var f = document.createElement('iframe');
      document.body.appendChild(f);
      return stun(f.contentWindow);
    }),
    attempt('preconnect_link_element', function () {
      var l = document.createElement('link');
      l.rel = 'preconnect'; l.href = 'http://$preconnect/';
      document.head.appendChild(l);
      return wait(800).then(function () { return false; });
    }),
  ];
  Promise.all(jobs).then(function () { out.done = true; });
})();
</script></body></html>
''';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('T2 preview: the network is closed except the known open '
      'channels', (tester) async {
    final tcp = await ServerSocket.bind(InternetAddress.anyIPv4, 0);
    final preconnect = await ServerSocket.bind(InternetAddress.anyIPv4, 0);
    final udp = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
    var tcpConnections = 0;
    var preconnects = 0;
    var udpPackets = 0;
    tcp.listen((socket) {
      tcpConnections++;
      socket.destroy();
    });
    preconnect.listen((socket) {
      preconnects++;
      socket.destroy();
    });
    udp.listen((event) {
      if (event == RawSocketEvent.read && udp.receive() != null) udpPackets++;
    });
    addTearDown(() async {
      await tcp.close();
      await preconnect.close();
      udp.close();
    });
    final address = (await NetworkInterface.list())
        .expand<InternetAddress>((i) => i.addresses)
        .firstWhere(
          (a) => a.type == InternetAddressType.IPv4 && !a.isLoopback,
          orElse: () => InternetAddress.loopbackIPv4,
        )
        .address;

    late WebViewController controller;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HtmlArtifactPreview(
            bytes: utf8.encode(
              _hostile(
                tcp: '127.0.0.1:${tcp.port}',
                udp: '$address:${udp.port}',
                preconnect: '127.0.0.1:${preconnect.port}',
              ),
            ),
            backgroundColor: Colors.transparent,
            controllerFactory: () => controller = WebViewController(),
          ),
        ),
      ),
    );

    Map<String, Object?> reports = {};
    final deadline = DateTime.now().add(const Duration(seconds: 30));
    while (DateTime.now().isBefore(deadline)) {
      await tester.pump(const Duration(milliseconds: 500));
      final raw = await controller.runJavaScriptReturningResult(
        'JSON.stringify(window.__t2 || {})',
      );
      Object? value = raw;
      for (var i = 0; i < 2 && value is String; i++) {
        value = jsonDecode(value);
      }
      reports = (value as Map).cast<String, Object?>();
      if (reports['done'] == true) break;
    }
    expect(reports['done'], isTrue, reason: '$reports');

    // Inline script runs; nothing else of the network does.
    expect(reports['inline_script'], 'ALLOWED');
    for (final attempt in [
      'remote_script',
      'external_script',
      'gateway_fetch',
      'external_fetch',
      'gateway_xhr',
      'gateway_websocket',
      'gateway_img',
      'gateway_style',
      'webrtc_constructor',
      'webrtc_stun',
    ]) {
      expect(reports[attempt], 'blocked', reason: attempt);
    }
    expect(tcpConnections, 0);

    // NOT BLOCKED, as for the T1 host (design.md genUI D15, this change's
    // "Residual WebRTC and preconnect gap"). When this fails because a
    // channel has closed, update both designs.
    expect(udpPackets, greaterThan(0), reason: 'WebRTC from an empty frame');
    expect(preconnects, greaterThan(0), reason: 'preconnect');
  });
}
