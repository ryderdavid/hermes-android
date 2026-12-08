import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

/// Timing for [GatewayReconnectGate].
class GatewayReconnectPolicy {
  /// Delay after the first failure; doubles per failure up to [maxDelay].
  final Duration baseDelay;
  final Duration maxDelay;

  /// A socket that stays open this long proves the gateway healthy and
  /// clears the failure count. One that drops sooner counts as a failure.
  final Duration stableAfter;

  final Random random;

  GatewayReconnectPolicy({
    this.baseDelay = const Duration(seconds: 1),
    this.maxDelay = const Duration(seconds: 30),
    this.stableAfter = const Duration(seconds: 10),
    Random? random,
  }) : random = random ?? Random();
}

/// One backoff per gateway endpoint, shared by every socket owner in the
/// app (each chat screen, the workspace, the session list and the turn
/// coordinator open their own socket to the same gateway).
///
/// Every socket open goes through [run], which first waits out the backoff
/// earned by earlier failures on that gateway, whoever made them. Without
/// it, every UI call against a gateway that accepts sockets and then drops
/// them opened a new socket at once (hmy-7n9f: 3130 sockets in 12 minutes
/// after a gateway restart, until the gateway ran out of descriptors).
///
/// Attempts are not serialized across owners: one owner's slow attempt
/// must not hold up the others. Each owner has its own single-flight.
class GatewayReconnectGate {
  GatewayReconnectGate._();

  static final Map<String, GatewayReconnectGate> _gates = {};
  static final Stopwatch _clock = Stopwatch()..start();

  @visibleForTesting
  static GatewayReconnectPolicy policy = GatewayReconnectPolicy();

  static GatewayReconnectGate forEndpoint(String endpoint) =>
      _gates.putIfAbsent(endpoint, GatewayReconnectGate._);

  @visibleForTesting
  static void resetForTesting() {
    _gates.clear();
    policy = GatewayReconnectPolicy();
  }

  int _failures = 0;

  /// [_clock] reading before which no attempt may start.
  Duration _notBefore = Duration.zero;

  int get failures => _failures;

  /// How long a socket must stay up to count as healthy.
  static Duration get stableAfter => policy.stableAfter;

  /// Runs [open] once this gateway's backoff has passed, plus this
  /// caller's own jitter so owners do not wake in lockstep. [open] gets a
  /// round token to hand back to [recordFailure]. A timer exists only
  /// while a caller waits; [onWait] receives a callback that ends the wait
  /// early (its owner closing), after which [open] runs and should fail.
  Future<T> run<T>(
    Future<T> Function(int round) open, {
    void Function(void Function() release)? onWait,
  }) async {
    final remaining = _notBefore - _clock.elapsed;
    if (remaining > Duration.zero) {
      final p = policy;
      final jitter = Duration(
        milliseconds: p.random.nextInt(p.baseDelay.inMilliseconds + 1),
      );
      final done = Completer<void>();
      final timer = Timer(remaining + jitter, () {
        if (!done.isCompleted) done.complete();
      });
      onWait?.call(() {
        timer.cancel();
        if (!done.isCompleted) done.complete();
      });
      await done.future;
    }
    return open(_failures);
  }

  /// A connect failed, or a socket dropped before [stableAfter]. [round]
  /// is the token [run] gave the attempt: owners that failed together in
  /// one round count once. The next attempt waits
  /// `base * 2^(failures-1)`, capped, with jitter in [half, full].
  void recordFailure(int round) {
    if (round != _failures) return;
    _failures++;
    final p = policy;
    final exponent = min(_failures - 1, 20);
    final capped = min(
      p.baseDelay.inMilliseconds * (1 << exponent),
      p.maxDelay.inMilliseconds,
    );
    final jittered = capped ~/ 2 + p.random.nextInt(capped ~/ 2 + 1);
    _notBefore = _clock.elapsed + Duration(milliseconds: jittered);
  }

  /// A socket stayed up for [GatewayReconnectPolicy.stableAfter].
  void recordSuccess() {
    _failures = 0;
    _notBefore = Duration.zero;
  }

  /// Delay before an owner's own reconnect after a drop: up to one base
  /// delay, so owners spread out after a restart. Backoff on top of this
  /// comes from [run].
  static Duration reconnectJitter() {
    final p = policy;
    return Duration(
      milliseconds: p.random.nextInt(p.baseDelay.inMilliseconds + 1),
    );
  }
}
