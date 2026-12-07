// Timing and WebView counting for the Step 0 workspace measurement (openspec
// surface-guardrails-and-baseline, GB-D7, task 0.3). Shared by the on-device
// integration test and its widget test, so the steps are checked off device.
//
// Nothing here is in the app: the marks are taken from the widget tree and
// the canvas session's public state, so release builds are unchanged.
import 'dart:convert';
import 'dart:developer' show Timeline;
import 'dart:ui' show FramePhase, FrameTiming;

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/canvas/canvas_binding.dart';
import 'package:hermes_android/core/surfaces/canvas/canvas_surface_renderer.dart';
import 'package:hermes_android/core/trusted_host/t1_host_pool.dart';
import 'package:hermes_android/core/widgets/trusted_host_view.dart';
import 'package:webview_flutter/webview_flutter.dart' show WebViewWidget;

/// Every line the host script reads starts with this, then one JSON object.
const s0bLogPrefix = 'S0B ';

/// Writes one event for the host script (`scripts/s0b_workspace_bench.py`),
/// which reads the device log.
void s0bLog(String event, [Map<String, Object?> fields = const {}]) {
  // ignore: avoid_print
  print('$s0bLogPrefix${jsonEncode({'event': event, ...fields})}');
}

/// One open of the canvas workspace, in milliseconds from the tap.
class WorkspaceOpenSample {
  const WorkspaceOpenSample({
    required this.kind,
    required this.frameMs,
    required this.rasterMs,
    required this.readyMs,
    this.reused = false,
  });

  /// `cold` (first open in the process), `warm` (a new page, the WebView
  /// provider already started) or `reopen` (within the 60 s grace).
  final String kind;

  /// The open showed the page kept from the last workspace (placement rule
  /// W3): no page load.
  final bool reused;

  /// The UI thread finished the first frame that holds the workspace.
  final double frameMs;

  /// That frame left the raster thread, when the engine reported it.
  final double? rasterMs;

  /// The bundled page said `ready` and was sent the document (`init`).
  final double readyMs;

  /// Tap to first workspace frame: the rasterised frame when known.
  double get firstFrameMs => rasterMs ?? frameMs;

  Map<String, Object?> toJson() => {
    'kind': kind,
    'frame_ms': _round(frameMs),
    'raster_ms': rasterMs == null ? null : _round(rasterMs!),
    'ready_ms': _round(readyMs),
    'first_frame_ms': _round(firstFrameMs),
    'reused': reused,
  };

  static double _round(double ms) => (ms * 10).roundToDouble() / 10;
}

/// The WebViews mounted now.
class WebViewCount {
  const WebViewCount({required this.live, required this.platformViews});

  /// Trusted host views with a live controller (the canvas page, also
  /// while it is kept offstage for its grace) plus
  /// `webview_flutter` views (HTML artifact previews).
  final int live;

  /// Android platform views of either kind, as the engine sees them.
  final int platformViews;

  Map<String, Object?> toJson() => {
    'webviews': live,
    'platform_views': platformViews,
  };
}

const _webViewTypes = {
  'hermes/trusted_host_view',
  'plugins.flutter.io/webview',
};

/// Counts the WebViews in the widget tree.
WebViewCount countWebViews() {
  var live = 0;
  var platform = 0;
  void visit(Element element) {
    final widget = element.widget;
    if (widget is TrustedHostView) {
      final controller = widget.controller;
      if (!controller.isDisposed && !controller.failed) live++;
    } else if (widget is WebViewWidget) {
      live++;
    } else if (widget is AndroidView &&
        _webViewTypes.contains(widget.viewType)) {
      platform++;
    } else if (widget is PlatformViewLink &&
        _webViewTypes.contains(widget.viewType)) {
      platform++;
    }
    element.visitChildren(visit);
  }

  WidgetsBinding.instance.rootElement?.visitChildren(visit);
  return WebViewCount(live: live, platformViews: platform);
}

final _workspace = find.byType(CanvasWorkspaceView);
final _expand = find.byKey(const Key('surface-card-expand'));
final _close = find.byKey(const Key('workspace-close'));
final _unavailable = find.byKey(const Key('canvas-unavailable'));

/// Waits, a frame at a time, until [done] or [timeout]. Counts frames rather
/// than reading a clock, so it also ends under a widget test's fake time.
Future<bool> s0bWaitUntil(
  WidgetTester tester,
  bool Function() done, {
  Duration timeout = const Duration(seconds: 20),
  Duration step = const Duration(milliseconds: 16),
}) async {
  final steps = timeout.inMicroseconds ~/ step.inMicroseconds;
  for (var i = 0; i < steps; i++) {
    if (done()) return true;
    await tester.pump(step);
  }
  return done();
}

/// The channel of the page the last open showed, to tell a kept page.
String? _lastChannel;

/// Holds the current screen for [duration] while frames keep coming.
Future<void> s0bHold(WidgetTester tester, Duration duration) =>
    s0bWaitUntil(tester, () => false, timeout: duration);

/// Taps the canvas card's Expand and times the workspace until the page has
/// its document. Throws a [TestFailure] that says which step did not
/// happen.
Future<WorkspaceOpenSample> openCanvasWorkspace(
  WidgetTester tester, {
  required String kind,
  Duration timeout = const Duration(seconds: 20),
}) async {
  if (!await s0bWaitUntil(tester, () => _expand.evaluate().isNotEmpty)) {
    throw TestFailure('the canvas card has no Expand');
  }
  await tester.ensureVisible(_expand);
  await tester.pump();
  if (_workspace.evaluate().isNotEmpty) {
    throw TestFailure('a workspace is already open');
  }

  final timings = <FrameTiming>[];
  final binding = SchedulerBinding.instance;
  binding.addTimingsCallback(timings.addAll);
  int? frameMark;
  int? readyMark;
  CanvasSession? session;
  String? channel;
  void onSession() {
    if (readyMark == null && (session?.pageReady ?? false)) {
      readyMark = Timeline.now;
    }
  }

  // Checked at the end of every frame from the tap on: the first frame
  // that built the workspace is the one that shows it.
  void onFrame(Duration _) {
    if (frameMark != null) return;
    if (_workspace.evaluate().isEmpty) {
      binding.addPostFrameCallback(onFrame);
      return;
    }
    frameMark = Timeline.now;
    final view = _workspace.evaluate().first.widget as CanvasWorkspaceView;
    session = view.binding.sessionFor(view.surfaceId)..addListener(onSession);
    onSession();
    final page = find.descendant(
      of: _workspace,
      matching: find.byType(TrustedHostView),
    );
    if (page.evaluate().isNotEmpty) {
      channel = (page.evaluate().first.widget as TrustedHostView)
          .controller
          .channelId;
    }
  }

  binding.addPostFrameCallback(onFrame);
  final tap = Timeline.now;
  try {
    await tester.tap(_expand);
    binding.scheduleFrame();
    if (!await s0bWaitUntil(
      tester,
      () => frameMark != null,
      timeout: timeout,
    )) {
      throw TestFailure('the workspace never opened');
    }
    final opened = await s0bWaitUntil(
      tester,
      () => readyMark != null || _unavailable.evaluate().isNotEmpty,
      timeout: timeout,
    );
    if (_unavailable.evaluate().isNotEmpty) {
      throw TestFailure('the canvas page could not be loaded');
    }
    if (!opened) throw TestFailure('the canvas page never said ready');
    // FrameTimings arrive in batches (about every 100 ms in profile).
    await s0bWaitUntil(
      tester,
      () => _rasterFinish(timings, frameMark!) != null,
      timeout: const Duration(seconds: 2),
    );
  } finally {
    session?.removeListener(onSession);
    binding.removeTimingsCallback(timings.addAll);
  }
  final raster = _rasterFinish(timings, frameMark!);
  double ms(int micros) => (micros - tap) / 1000;
  final reused = channel != null && channel == _lastChannel;
  _lastChannel = channel;
  return WorkspaceOpenSample(
    kind: kind,
    frameMs: ms(frameMark!),
    rasterMs: raster == null ? null : ms(raster),
    readyMs: ms(readyMark!),
    reused: reused,
  );
}

/// When the frame whose build was running at [mark] finished rasterising.
///
/// The engine stamps frames on the same monotonic clock as [Timeline.now];
/// a frame whose build interval does not contain [mark] is not this one,
/// so a clock that disagreed would give `null` rather than a wrong number.
int? _rasterFinish(List<FrameTiming> timings, int mark) {
  for (final timing in timings) {
    final start = timing.timestampInMicroseconds(FramePhase.buildStart);
    final end = timing.timestampInMicroseconds(FramePhase.buildFinish);
    if (start <= mark && mark <= end) {
      return timing.timestampInMicroseconds(FramePhase.rasterFinish);
    }
  }
  return null;
}

/// Closes the workspace with its close button and waits until the canvas
/// view is gone. Its page is kept offstage for the 60 s grace (W3); hold
/// past [t1HostGrace] for it to be destroyed.
Future<void> closeCanvasWorkspace(WidgetTester tester) async {
  await tester.tap(_close);
  if (!await s0bWaitUntil(tester, () => _workspace.evaluate().isEmpty)) {
    throw TestFailure('the workspace did not close');
  }
}

/// How long a closed workspace's page is kept (placement rule W3).
const Duration t1HostGrace = T1HostPool.defaultGrace;
