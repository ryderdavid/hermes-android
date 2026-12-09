// hmy-ke0f diagnostics: the tracker names the code that asks for gateway
// sockets, so the next storm on the phone reports its own cause.
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/services/gateway_open_tracker.dart';

StackTrace _trace(List<String> frames) => StackTrace.fromString(
  [for (var i = 0; i < frames.length; i++) '#$i      ${frames[i]}'].join('\n'),
);

final _fromHome = _trace([
  'GatewayReconnectGate.run (package:hermes_android/core/services/gateway_reconnect_gate.dart:120:5)',
  'DesktopGatewayClient._openGatedSocket (package:hermes_android/core/services/desktop_gateway_client.dart:623:12)',
  '<asynchronous suspension>',
  'HomePane._load (package:hermes_android/core/widgets/home_pane.dart:177:20)',
  '_RootZone.runUnary (dart:async/zone.dart:1538:54)',
]);

final _fromChat = _trace([
  'GatewayReconnectGate.run (package:hermes_android/core/services/gateway_reconnect_gate.dart:120:5)',
  'DesktopGatewayClient._openGatedSocket (package:hermes_android/core/services/desktop_gateway_client.dart:623:12)',
  'ChatScreenState._resync (package:hermes_android/core/screens/chat_screen.dart:2000:7)',
]);

void main() {
  test('a call site is the app frames above the gate, without columns', () {
    expect(
      GatewayOpenTracker.fingerprintOf(_fromHome),
      'DesktopGatewayClient._openGatedSocket '
      '(core/services/desktop_gateway_client.dart:623) < '
      'HomePane._load (core/widgets/home_pane.dart:177)',
    );
  });

  test('a burst writes one report naming the busiest call site first', () {
    final reports = <String>[];
    final tracker = GatewayOpenTracker(burstThreshold: 10, sink: reports.add);
    for (var i = 0; i < 3; i++) {
      tracker.recordOpen('gw', _fromChat);
    }
    expect(reports, isEmpty);
    for (var i = 0; i < 20; i++) {
      tracker.recordOpen('gw', _fromHome);
    }
    // Rate-limited: one report for the whole burst.
    expect(reports, hasLength(1));
    final report = reports.single;
    expect(report, contains('Total requests 10'));
    final home = report.indexOf('home_pane.dart:177');
    final chat = report.indexOf('chat_screen.dart:2000');
    expect(home, greaterThan(0));
    expect(chat, greaterThan(home));
    expect(tracker.sites.first.count, 20);
    expect(tracker.total, 23);
  });

  test('a report can be asked for, with the live socket count', () {
    final reports = <String>[];
    final tracker = GatewayOpenTracker(sink: reports.add);
    tracker.recordOpen('gw', _fromChat);
    expect(tracker.report('cap hit', liveSockets: 25), isTrue);
    expect(reports.single, contains('live sockets 25'));
    expect(reports.single, contains('stack of call site 1'));
    expect(tracker.report('again'), isFalse);
  });
}
