import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/scheduler.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

import '../l10n/l10n.dart';
import '../trusted_host/trust_tier.dart';
import '../trusted_host/webview_profile.dart';
import '../trusted_host/webview_reclaim.dart';
import '../utils/html_artifact_preview.dart';
import 'targeting_mode.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

/// Sandboxed live view of one HTML artifact: the expanded view and the
/// fullscreen dialog. The transcript shows a static poster instead
/// (`transcript-placement-and-streaming` P1, P2; placement rule W1).
///
/// Security posture mirrors the desktop's opaque-origin `sandbox` iframe:
/// JavaScript runs, but file access is off, there is NO `addJavascriptInterface`
/// bridge, every top-level navigation is prevented, and the served document
/// carries [kArtifactPreviewCsp] (no network at all) and, before any script
/// of its own, [kArtifactRemoveWebRtcScript]. Content is loaded with
/// `loadHtmlString` (opaque base URL) — never `file://`, which fails anyway
/// with file access disabled. Single-file HTML artifacts render fully;
/// relative sibling assets do not resolve under an opaque base URL (same
/// limitation as the desktop srcdoc preview).
///
/// Lifecycle (P2): at most one live view exists in the app; showing a
/// second releases the first. A live view releases its WebView on the
/// canvas's signal ([WebViewReclaim], placement rule W5): when the app goes
/// to the background, or memory pressure arrives while it is there, it
/// loads afresh on return; memory pressure in the foreground leaves a
/// Refresh button. A released view unloads its page at once; the platform
/// view is disposed with it.
///
/// Storage (W4): the WebView is moved to the T2 profile before it loads
/// anything, where the device's WebView supports profiles.
///
/// Appearance: a document that opts in with
/// `<meta name="hermes-color-scheme" content="adaptive">` in its `<head>`
/// gets the active theme's `light`/`dark` on its root
/// `data-hermes-color-scheme` attribute — in the markup at load when a safe
/// root position exists (otherwise when the page finishes loading), again
/// when the page finishes loading, and in place (no reload) when the app
/// theme changes. This is one-way host-to-page state; no bridge is added.
///
/// [controllerFactory] / [webViewBuilder] are injectable so widget tests can
/// pump the surrounding view without a platform WebView.
class HtmlArtifactPreview extends StatefulWidget {
  final Uint8List bytes;

  /// Background painted behind the page while it loads; comes from the
  /// theme at the call site (no hardcoded colors).
  final Color backgroundColor;

  /// Fullscreen canvas mode: enables pinch-zoom/pan in the WebView (no
  /// on-screen zoom buttons) so canvas-style artifacts can be explored.
  final bool enableZoom;

  /// Target mode (placement rule G5): while it is on, a tap on the page
  /// picks the element under it for [onTarget] instead of reaching the
  /// page. With [targetByLongPress], a long press picks while it is off.
  /// Only the expanded view passes them.
  final ValueListenable<bool>? targeting;
  final bool targetByLongPress;
  final ValueChanged<HtmlArtifactTarget>? onTarget;

  final WebViewController Function()? controllerFactory;
  final Widget Function(WebViewController controller)? webViewBuilder;

  const HtmlArtifactPreview({
    super.key,
    required this.bytes,
    required this.backgroundColor,
    this.enableZoom = false,
    this.targeting,
    this.targetByLongPress = false,
    this.onTarget,
    this.controllerFactory,
    this.webViewBuilder,
  });

  /// How many live views hold a WebView right now (at most one).
  @visibleForTesting
  static int get debugLiveCount =>
      _HtmlArtifactPreviewState._live == null ? 0 : 1;

  @override
  State<HtmlArtifactPreview> createState() => _HtmlArtifactPreviewState();
}

/// Why a view holds no WebView.
enum _Released {
  /// The app is in the background; it loads again on return.
  background,

  /// Memory pressure, or another live view took over; Refresh loads it.
  waiting,
}

class _HtmlArtifactPreviewState extends State<HtmlArtifactPreview> {
  /// The one view that holds a WebView, if any.
  static _HtmlArtifactPreviewState? _live;

  WebViewController? _controller;
  _Released? _released;
  late final String _html;

  /// Where the host scheme is stamped; null unless the document opted in
  /// with `<meta name="hermes-color-scheme" content="adaptive">` in its
  /// head. Pages without it never receive appearance state.
  late final ArtifactColorSchemeTarget? _target;

  bool get _adaptive => _target != null;

  /// The app appearance the document should show; null until the first
  /// [didChangeDependencies] reads the theme.
  ArtifactColorScheme? _colorScheme;
  bool _loadFailed = false;
  late final StreamSubscription<WebViewReclaimReason> _reclaimSub;
  late final StreamSubscription<void> _resumeSub;

  @override
  void initState() {
    super.initState();
    _html = decodeArtifactHtml(widget.bytes);
    _target = findArtifactColorSchemeTarget(_html);
    final reclaim = WebViewReclaim.instance;
    _reclaimSub = reclaim.reclaims.listen(_reclaimed);
    _resumeSub = reclaim.resumes.listen((_) {
      if (_released == _Released.background) _goLive();
    });
  }

  @override
  void dispose() {
    unawaited(_reclaimSub.cancel());
    unawaited(_resumeSub.cancel());
    _release(null);
    super.dispose();
  }

  /// Destroys the WebView now (W5). Away from the app it loads again on
  /// return; under memory pressure in the foreground it waits for Refresh.
  void _reclaimed(WebViewReclaimReason reason) {
    if (_controller == null) return;
    final away =
        reason == WebViewReclaimReason.background ||
        !WebViewReclaim.instance.foreground;
    _release(away ? _Released.background : _Released.waiting);
  }

  /// Takes the one live slot and loads the document afresh.
  void _goLive() {
    final previous = _live;
    if (previous != null && previous != this) {
      previous._release(_Released.waiting);
    }
    _live = this;
    final controller = (widget.controllerFactory ?? WebViewController.new)();
    _controller = controller;
    _loadFailed = false;
    if (_released != null && mounted) setState(() => _released = null);
    unawaited(_configureAndLoad(controller));
  }

  /// Drops the WebView: the page is unloaded at once and the platform view
  /// goes with the widget. [reason] null means the view is going away.
  void _release(_Released? reason) {
    final controller = _controller;
    _controller = null;
    if (_live == this) _live = null;
    if (controller != null) {
      unawaited(
        controller.loadHtmlString('<!doctype html>').catchError((Object _) {}),
      );
    }
    if (reason == null || !mounted) return;
    setState(() => _released = reason);
    // Frames are off in the background; force one so the platform view is
    // disposed now, not when the app returns.
    if (reason == _Released.background) {
      SchedulerBinding.instance.scheduleForcedFrame();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The active theme, not the OS: the app's Appearance setting can force
    // light or dark, while the WebView's prefers-color-scheme follows the OS.
    final scheme = ArtifactColorScheme.fromBrightness(
      Theme.of(context).brightness,
    );
    final previous = _colorScheme;
    _colorScheme = scheme;
    if (previous == null) {
      _goLive();
    } else if (previous != scheme) {
      // Update in place: no reload, so in-page state survives.
      _syncColorScheme();
    }
  }

  /// Re-applies the current scheme to the live document. Runs on every
  /// change and again when a page finishes loading, so a change that lands
  /// while the document is still loading is not lost.
  void _syncColorScheme() {
    final scheme = _colorScheme;
    final controller = _controller;
    if (!_adaptive || scheme == null || _loadFailed || controller == null) {
      return;
    }
    unawaited(
      controller
          .runJavaScript(artifactColorSchemeScript(scheme))
          .catchError((Object _) {}),
    );
  }

  Future<void> _configureAndLoad(WebViewController controller) async {
    try {
      // Its own storage (W4), before the view is used for anything.
      await WebViewProfiles.instance.use(controller, TrustTier.t2);
      // Sandbox: scripts on, everything else locked down.
      await controller.setJavaScriptMode(JavaScriptMode.unrestricted);
      await controller.setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (request) => NavigationDecision.prevent,
          onPageFinished: (_) {
            if (!mounted || _controller != controller) return;
            _syncColorScheme();
          },
        ),
      );
      await controller.setBackgroundColor(widget.backgroundColor);
      // No addJavascriptInterface anywhere: the page gets no host bridge.
      final platform = controller.platform;
      if (platform is AndroidWebViewController) {
        await platform.setAllowFileAccess(false);
        await platform.setAllowContentAccess(false);
        // Display zoom controls are already off in the plugin's defaults
        // (setDisplayZoomControls(false)); pinch-zoom needs only supportZoom.
      }
      if (widget.enableZoom) {
        await controller.enableZoom(true);
      }
      // A view released while it was being set up loads nothing.
      if (_controller != controller) return;
      // An adaptive document gets the scheme in its markup so the first
      // paint already matches the app.
      final scheme = _colorScheme;
      final target = _target;
      final html = target != null && scheme != null
          ? applyArtifactColorScheme(_html, target, scheme)
          : _html;
      await controller.loadHtmlString(injectArtifactCsp(html));
    } catch (e) {
      if (mounted && _controller == controller) {
        setState(() => _loadFailed = true);
      }
    }
  }

  /// Asks the page, through the host's fixed script, which element is
  /// under [position] and hands it to [HtmlArtifactPreview.onTarget].
  Future<void> _pick(Offset position) async {
    final size = context.size;
    final onTarget = widget.onTarget;
    final controller = _controller;
    if (size == null ||
        size.isEmpty ||
        onTarget == null ||
        _loadFailed ||
        controller == null) {
      return;
    }
    HtmlArtifactTarget? target;
    try {
      target = HtmlArtifactTarget.parse(
        await controller.runJavaScriptReturningResult(
          artifactElementAtScript(
            position.dx / size.width,
            position.dy / size.height,
          ),
        ),
      );
    } catch (_) {
      // No element is picked when the page cannot be asked.
    }
    if (mounted && target != null) onTarget(target);
  }

  @override
  Widget build(BuildContext context) {
    if (_loadFailed) {
      return const SizedBox.shrink();
    }
    final controller = _controller;
    if (controller == null) {
      return ColoredBox(
        key: const Key('html-artifact-released'),
        color: widget.backgroundColor,
        child: _released == _Released.waiting
            ? Center(
                child: IconButton.filledTonal(
                  key: const Key('html-artifact-reload'),
                  tooltip: context.l10n.refresh,
                  icon: const Icon(HermesIcons.refresh),
                  onPressed: _goLive,
                ),
              )
            : const SizedBox.expand(),
      );
    }
    final builder = widget.webViewBuilder;
    final view = builder != null
        ? builder(controller)
        : WebViewWidget(controller: controller);
    final targeting = widget.targeting;
    if (targeting == null || widget.onTarget == null) return view;
    return TargetingRegion(
      mode: targeting,
      longPress: widget.targetByLongPress,
      onTarget: (position) => unawaited(_pick(position)),
      child: view,
    );
  }
}
