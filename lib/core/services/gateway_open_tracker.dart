import 'dart:collection';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// Counts gateway socket open requests by the code that asked for them.
///
/// hmy-o2dr / hmy-ke0f: the app sometimes asks for hundreds of gateway
/// sockets a second and nobody knows which code asks. Every open request
/// goes through `GatewayReconnectGate.run`, which hands its stack here. The
/// stack is reduced to a call-site fingerprint (the app frames above the
/// gate) and counted. When requests pass [burstThreshold] within [window],
/// or the gate's live-socket cap is hit, a report of the busiest call sites
/// goes to the log and, on Android, to `gateway-open-report.log` in the
/// app's external files folder, which outlives logcat's short buffer:
///
///     adb shell cat /sdcard/Android/data/com.ryderdavid.hermes_you/files/gateway-open-report.log
class GatewayOpenTracker {
  GatewayOpenTracker({
    this.burstThreshold = 20,
    this.window = const Duration(seconds: 1),
    this.reportInterval = const Duration(seconds: 30),
    void Function(String report)? sink,
    Stopwatch? clock,
  }) : _sink = sink ?? _defaultSink,
       _clock = clock ?? (Stopwatch()..start());

  /// The app-wide tracker the gates report to.
  static GatewayOpenTracker instance = GatewayOpenTracker();

  @visibleForTesting
  static void resetForTesting({void Function(String report)? sink}) {
    instance = GatewayOpenTracker(sink: sink ?? (_) {});
  }

  /// Requests within [window] that count as a burst.
  final int burstThreshold;
  final Duration window;

  /// Shortest time between two reports.
  final Duration reportInterval;

  final void Function(String report) _sink;
  final Stopwatch _clock;

  final Map<String, GatewayOpenSite> _sites = {};
  final Queue<Duration> _recent = Queue();
  Duration? _lastReport;
  int _total = 0;
  int _reports = 0;

  /// Open requests seen since start.
  int get total => _total;

  /// Reports written since start.
  int get reports => _reports;

  /// Call sites, busiest first.
  List<GatewayOpenSite> get sites =>
      _sites.values.toList()..sort((a, b) => b.count.compareTo(a.count));

  /// Records one open request for [endpoint], asked for from [trace].
  void recordOpen(String endpoint, StackTrace trace) {
    _total++;
    final now = _clock.elapsed;
    final fingerprint = fingerprintOf(trace);
    final site = _sites.putIfAbsent(
      fingerprint,
      () => GatewayOpenSite._(fingerprint, trace.toString()),
    );
    site.count++;
    site._recent.add(now);
    _recent.add(now);
    _trim(now);
    if (_recent.length >= burstThreshold) {
      report('${_recent.length} socket open requests in ${_ms(window)}');
    }
  }

  /// Writes a report of the busiest call sites now, unless one was written
  /// within [reportInterval]. Returns whether it wrote.
  bool report(String reason, {int? liveSockets}) {
    final now = _clock.elapsed;
    final last = _lastReport;
    if (last != null && now - last < reportInterval) return false;
    _lastReport = now;
    _reports++;
    _trim(now);
    _sink(describe(reason, liveSockets: liveSockets));
    return true;
  }

  /// The report text: totals, then each busy call site with its count, its
  /// count in the last [window], and one full stack for the top three.
  String describe(String reason, {int? liveSockets}) {
    final buffer = StringBuffer()
      ..writeln(
        'GatewayOpenTracker ${DateTime.now().toIso8601String()}: $reason. '
        'Total requests $_total'
        '${liveSockets == null ? '' : ', live sockets $liveSockets'}.',
      );
    final ranked = sites;
    for (var i = 0; i < ranked.length && i < 8; i++) {
      final site = ranked[i];
      buffer.writeln(
        '  ${site.count} total, ${site._recent.length} in last '
        '${_ms(window)}: ${site.fingerprint}',
      );
    }
    for (var i = 0; i < ranked.length && i < 3; i++) {
      buffer
        ..writeln('  --- stack of call site ${i + 1}:')
        ..writeln(_firstLines(ranked[i].exampleStack, 40));
    }
    return buffer.toString();
  }

  void _trim(Duration now) {
    final from = now - window;
    while (_recent.isNotEmpty && _recent.first < from) {
      _recent.removeFirst();
    }
    for (final site in _sites.values) {
      while (site._recent.isNotEmpty && site._recent.first < from) {
        site._recent.removeFirst();
      }
    }
  }

  /// The app frames of [trace] above the gate, joined: the code that asked.
  /// Frames inside the gate and this tracker are dropped; column numbers
  /// are dropped so one call site is one fingerprint.
  @visibleForTesting
  static String fingerprintOf(StackTrace trace, {int frames = 8}) {
    final kept = <String>[];
    for (final line in trace.toString().split('\n')) {
      if (!line.contains('package:hermes_android/')) continue;
      if (line.contains('gateway_reconnect_gate.dart') ||
          line.contains('gateway_open_tracker.dart')) {
        continue;
      }
      final frame = _frame.firstMatch(line);
      kept.add(
        frame == null
            ? line.trim()
            : '${frame.group(1)} (${frame.group(2)}'
                  '${frame.group(3) == null ? '' : ':${frame.group(3)}'})',
      );
      if (kept.length >= frames) break;
    }
    return kept.isEmpty ? '(no app frames)' : kept.join(' < ');
  }

  static final RegExp _frame = RegExp(
    r'#\d+\s+(.+?)\s+\(package:hermes_android/([^:)]+)(?::(\d+))?(?::\d+)?\)',
  );

  static String _ms(Duration d) => '${d.inMilliseconds} ms';

  static String _firstLines(String text, int count) =>
      text.split('\n').take(count).join('\n');

  static const int _maxFileBytes = 512 * 1024;

  static void _defaultSink(String report) {
    debugPrint(report);
    if (kIsWeb || !Platform.isAndroid) return;
    () async {
      try {
        final dir = await getExternalStorageDirectory();
        if (dir == null) return;
        final file = File('${dir.path}/gateway-open-report.log');
        final mode = await file.exists() && await file.length() > _maxFileBytes
            ? FileMode.write
            : FileMode.append;
        await file.writeAsString('$report\n', mode: mode, flush: true);
      } catch (_) {
        // Diagnostics must never break the connection path.
      }
    }();
  }
}

/// One call site that asked for gateway sockets.
class GatewayOpenSite {
  GatewayOpenSite._(this.fingerprint, this.exampleStack);

  final String fingerprint;

  /// The full stack of the first request from this site.
  final String exampleStack;

  int count = 0;
  final Queue<Duration> _recent = Queue();
}
