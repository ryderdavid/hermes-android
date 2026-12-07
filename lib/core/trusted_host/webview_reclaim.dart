import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Why live WebViews are being let go.
enum WebViewReclaimReason {
  /// The app moved to the background (`AppLifecycleState.paused`).
  background,

  /// The system reported memory pressure (`onTrimMemory`, forwarded by
  /// `MainActivity`) at [WebViewReclaim.trimLevel] or above.
  trimMemory,
}

/// Tells the workspace and the live HTML view when to destroy their
/// WebViews, and when the app is back (placement rule W5,
/// transcript-placement-and-streaming P7).
///
/// A WebView owns no state that cannot be rebuilt (the gateway owns the
/// document, the Dart controller the view state), so destroying it costs
/// only the time to load it again.
class WebViewReclaim with WidgetsBindingObserver {
  WebViewReclaim({MethodChannel? channel, this.trimLevel = defaultTrimLevel})
    : _channel = channel ?? defaultChannel;

  /// `MainActivity` sends `trimMemory` with the `onTrimMemory` level here.
  static const MethodChannel defaultChannel = MethodChannel(
    'com.hermesagent.hermes_android/memory',
  );

  /// `ComponentCallbacks2.TRIM_MEMORY_UI_HIDDEN`: the design's level (P7).
  /// Provisional: task 2.1 sets it from the Step 0 S0b memory baseline,
  /// which is not recorded yet.
  static const int defaultTrimLevel = 20;

  /// The app's one instance. Tests replace it.
  static WebViewReclaim instance = WebViewReclaim();

  final MethodChannel _channel;

  /// The lowest `onTrimMemory` level that destroys WebViews.
  final int trimLevel;

  final StreamController<WebViewReclaimReason> _reclaims =
      StreamController<WebViewReclaimReason>.broadcast(sync: true);
  final StreamController<void> _resumes = StreamController<void>.broadcast(
    sync: true,
  );
  bool _installed = false;

  /// Fired, synchronously, when live WebViews should be destroyed. A
  /// listener disposes its WebView at once: no frame is drawn while the app
  /// is in the background, so the native view must not wait for one.
  Stream<WebViewReclaimReason> get reclaims {
    _install();
    return _reclaims.stream;
  }

  /// Fired when the app is in the foreground again.
  Stream<void> get resumes {
    _install();
    return _resumes.stream;
  }

  /// Whether the app is in the foreground now.
  bool get foreground {
    final state = WidgetsBinding.instance.lifecycleState;
    return state == null || state == AppLifecycleState.resumed;
  }

  /// Listens from the first subscriber on, so an app that never opens a
  /// WebView never installs anything.
  void _install() {
    if (_installed) return;
    _installed = true;
    WidgetsBinding.instance.addObserver(this);
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'trimMemory' && call.arguments is int) {
        onTrimMemory(call.arguments as int);
      }
      return null;
    });
  }

  /// The system reported memory pressure at [level].
  @visibleForTesting
  void onTrimMemory(int level) {
    if (level >= trimLevel) _reclaims.add(WebViewReclaimReason.trimMemory);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.paused:
        _reclaims.add(WebViewReclaimReason.background);
      case AppLifecycleState.resumed:
        _resumes.add(null);
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        // Inactive is still visible (split screen, a dialog over the app);
        // hidden is always followed by paused.
        break;
    }
  }

  /// Stops listening (tests).
  @visibleForTesting
  void dispose() {
    if (_installed) {
      WidgetsBinding.instance.removeObserver(this);
      _channel.setMethodCallHandler(null);
    }
    _reclaims.close();
    _resumes.close();
  }
}
