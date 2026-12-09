import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/artifacts/html_poster.dart';
import 'package:hermes_android/core/services/gateway_open_tracker.dart';
import 'package:hermes_android/core/services/gateway_reconnect_gate.dart';
import 'package:hermes_android/core/services/gateway_turn_coordinator.dart';

import 'support/fake_html_posters.dart';

/// Every test gets an in-memory HTML poster service: the app's own one
/// captures through a platform channel and caches in files, neither of
/// which completes under a widget test's fake clock. Tests that look at
/// posters install their own. (`test/goldens` has its own config.)
///
/// Gateway reconnect gates are static per endpoint and pace opens on a real
/// stopwatch, which a fake clock never advances: each test starts with fresh
/// gates and no open spacing. The storm tests reset to the real policy.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  setUp(() {
    GatewayReconnectGate.resetForTesting();
    GatewayOpenTracker.resetForTesting();
    GatewayTurnCoordinator.resetStockGatewayMemoryForTesting();
    GatewayReconnectGate.policy = GatewayReconnectPolicy(
      minOpenSpacing: Duration.zero,
    );
  });
  setUp(() => HtmlPosterService.debugInstance = fakePosterService());
  tearDown(() => HtmlPosterService.debugInstance = null);
  await testMain();
}
