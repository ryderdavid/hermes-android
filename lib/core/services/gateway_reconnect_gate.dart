import 'dart:async';
import 'dart:collection';
import 'dart:math';

import 'package:flutter/foundation.dart';

import 'gateway_open_tracker.dart';

/// Timing for [GatewayReconnectGate].
class GatewayReconnectPolicy {
  /// Delay after the first failure; doubles per failure up to [maxDelay].
  final Duration baseDelay;
  final Duration maxDelay;

  /// A socket that stays open this long proves the gateway healthy and
  /// clears the failure count. One that drops sooner counts as a failure.
  final Duration stableAfter;

  /// Socket opens allowed in flight at once per gateway, across owners.
  final int maxConcurrentOpens;

  /// Shortest time between two socket opens starting on one gateway.
  final Duration minOpenSpacing;

  /// Live sockets allowed per gateway. Past it the oldest is closed.
  final int maxLiveSockets;

  final Random random;

  GatewayReconnectPolicy({
    this.baseDelay = const Duration(seconds: 1),
    this.maxDelay = const Duration(seconds: 30),
    this.stableAfter = const Duration(seconds: 10),
    this.maxConcurrentOpens = 2,
    this.minOpenSpacing = const Duration(milliseconds: 250),
    this.maxLiveSockets = 24,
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
/// Backoff only follows failures, so the gate also bounds opens that
/// succeed (hmy-o2dr: on 2026-12-09 the Fold8 minted WebSocket tickets at
/// hundreds per second, each socket opening fine, until the app held one
/// core and 2.3 GB answering heartbeats and the dashboard ran out of
/// descriptors). Every gateway allows [GatewayReconnectPolicy.maxConcurrentOpens]
/// opens in flight, starts them at least [GatewayReconnectPolicy.minOpenSpacing]
/// apart, and keeps at most [GatewayReconnectPolicy.maxLiveSockets] live
/// sockets: past that the oldest is closed and [GatewayOpenTracker] reports
/// which code asked for them.
///
/// Within those bounds attempts are not serialized across owners: one
/// owner's slow attempt must not hold up the others for long. Each owner
/// has its own single-flight.
class GatewayReconnectGate {
  GatewayReconnectGate._(this.endpoint);

  /// The gateway this gate paces.
  final String endpoint;

  static final Map<String, GatewayReconnectGate> _gates = {};
  static final Stopwatch _clock = Stopwatch()..start();

  @visibleForTesting
  static GatewayReconnectPolicy policy = GatewayReconnectPolicy();

  static GatewayReconnectGate forEndpoint(String endpoint) =>
      _gates.putIfAbsent(endpoint, () => GatewayReconnectGate._(endpoint));

  @visibleForTesting
  static void resetForTesting() {
    _gates.clear();
    policy = GatewayReconnectPolicy();
  }

  int _failures = 0;

  int _inFlight = 0;
  Duration? _lastStart;
  final Queue<Completer<void>> _slotWaiters = Queue();
  Timer? _slotTimer;

  /// Live sockets in the order they opened, each with its close.
  final LinkedHashMap<Object, void Function()> _live = LinkedHashMap.identity();

  /// Live sockets currently counted for this gateway.
  int get liveSockets => _live.length;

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
    // Who asked, counted before any wait (hmy-ke0f diagnostics).
    GatewayOpenTracker.instance.recordOpen(endpoint, StackTrace.current);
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
    await _acquireSlot(onWait);
    try {
      return await open(_failures);
    } finally {
      _releaseSlot();
    }
  }

  bool get _slotFree {
    final p = policy;
    if (_inFlight >= max(1, p.maxConcurrentOpens)) return false;
    final last = _lastStart;
    return last == null || _clock.elapsed - last >= p.minOpenSpacing;
  }

  void _takeSlot() {
    _inFlight++;
    _lastStart = _clock.elapsed;
  }

  Future<void> _acquireSlot(
    void Function(void Function() release)? onWait,
  ) async {
    if (_slotWaiters.isEmpty && _slotFree) {
      _takeSlot();
      return;
    }
    final waiter = Completer<void>();
    _slotWaiters.add(waiter);
    // An owner closing ends its wait at once; its open then fails fast.
    onWait?.call(() {
      if (_slotWaiters.remove(waiter)) {
        _inFlight++;
        waiter.complete();
        // No pacing timer outlives the last waiter.
        _pumpSlots();
      }
    });
    _pumpSlots();
    await waiter.future;
  }

  void _releaseSlot() {
    _inFlight--;
    _pumpSlots();
  }

  void _pumpSlots() {
    _slotTimer?.cancel();
    _slotTimer = null;
    while (_slotWaiters.isNotEmpty && _slotFree) {
      _takeSlot();
      _slotWaiters.removeFirst().complete();
    }
    final last = _lastStart;
    if (_slotWaiters.isEmpty || last == null) return;
    if (_inFlight >= max(1, policy.maxConcurrentOpens)) return;
    _slotTimer = Timer(policy.minOpenSpacing - (_clock.elapsed - last), () {
      _slotTimer = null;
      _pumpSlots();
    });
  }

  /// Counts [socket] as live on this gateway until [untrackLive]. Past the
  /// policy's cap the oldest live socket is closed with [close] of its own:
  /// an app that holds more than that is leaking them (hmy-ke0f).
  void trackLive(Object socket, void Function() close) {
    _live[socket] = close;
    final cap = max(1, policy.maxLiveSockets);
    if (_live.length <= cap) return;
    GatewayOpenTracker.instance.report(
      'more than $cap live sockets on $endpoint; closing the oldest',
      liveSockets: _live.length,
    );
    while (_live.length > cap) {
      final oldest = _live.keys.first;
      final closeOldest = _live.remove(oldest)!;
      try {
        closeOldest();
      } catch (_) {
        // A socket that fails to close is no longer counted either way.
      }
    }
  }

  /// Stops counting [socket]: it closed or dropped.
  void untrackLive(Object socket) {
    _live.remove(socket);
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

  /// The gateway refused the socket: its per-client admission (HTTP 403
  /// before the upgrade, or close code 1013 "try again later"). Waits the
  /// longest backoff at once rather than climbing to it: retrying sooner
  /// only adds to the refusals.
  void recordRefusal(int round) {
    if (round != _failures) return;
    final p = policy;
    final ceiling = p.maxDelay.inMilliseconds;
    var exponent = 0;
    while (exponent < 20 &&
        p.baseDelay.inMilliseconds * (1 << exponent) < ceiling) {
      exponent++;
    }
    _failures = max(_failures + 1, exponent + 1);
    final jittered = ceiling ~/ 2 + p.random.nextInt(ceiling ~/ 2 + 1);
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
