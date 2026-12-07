import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

import '../utils/html_artifact_preview.dart';
import 'targeting_mode.dart';

/// Sandboxed live preview of one HTML artifact.
///
/// Security posture mirrors the desktop's opaque-origin `sandbox` iframe:
/// JavaScript runs, but file access is off, there is NO `addJavascriptInterface`
/// bridge, every top-level navigation is prevented, and the served document
/// carries [kArtifactPreviewCsp]. Content is loaded with `loadHtmlString`
/// (opaque base URL) — never `file://`, which fails anyway with file access
/// disabled. Single-file HTML artifacts render fully; relative sibling assets
/// do not resolve under an opaque base URL (same limitation as the desktop
/// srcdoc preview).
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
/// pump the surrounding card without a platform WebView.
class HtmlArtifactPreview extends StatefulWidget {
  final Uint8List bytes;

  /// Background painted behind the page while it loads; comes from the
  /// theme at the call site (no hardcoded colors).
  final Color backgroundColor;

  /// Fullscreen canvas mode: enables pinch-zoom/pan in the WebView (no
  /// on-screen zoom buttons) so canvas-style artifacts can be explored.
  /// Off in the fixed in-bubble pane.
  final bool enableZoom;

  /// Inline content-flow reports can report a measured height-to-width ratio.
  /// Null results let the host retain its bounded preview. No page-to-host
  /// channel is exposed: only the result of the host's fixed script is read.
  final ValueChanged<double?>? onContentAspectRatio;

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
    this.onContentAspectRatio,
    this.targeting,
    this.targetByLongPress = false,
    this.onTarget,
    this.controllerFactory,
    this.webViewBuilder,
  });

  @override
  State<HtmlArtifactPreview> createState() => _HtmlArtifactPreviewState();
}

class _HtmlArtifactPreviewState extends State<HtmlArtifactPreview> {
  late final WebViewController _controller;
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
  Timer? _measurementTimer;
  bool _measuring = false;
  bool _measurementEnabled = true;

  void _startMeasuring() {
    if (widget.onContentAspectRatio == null) return;
    _measurementTimer?.cancel();
    unawaited(_measureContent());
    // Recheck for font loads, width changes, and in-page interactions. Only
    // one platform evaluation is in flight, and only for mounted reports.
    _measurementTimer = Timer.periodic(
      const Duration(milliseconds: 350),
      (_) => unawaited(_measureContent()),
    );
  }

  Future<void> _measureContent() async {
    if (_measuring || _loadFailed || !_measurementEnabled) return;
    _measuring = true;
    double? ratio;
    try {
      final result = await _controller.runJavaScriptReturningResult(
        artifactContentHeightScript,
      );

      ratio = switch (result) {
        num value => value.toDouble(),
        String value => double.tryParse(value),
        _ => null,
      };
    } catch (_) {
      // The bounded preview remains available if measurement is unsupported.
    } finally {
      _measuring = false;
    }
    if (!mounted) return;
    widget.onContentAspectRatio?.call(
      ratio != null && ratio.isFinite && ratio > 0 ? ratio : null,
    );
  }

  @override
  void dispose() {
    _measurementTimer?.cancel();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _controller = (widget.controllerFactory ?? WebViewController.new)();
    _html = decodeArtifactHtml(widget.bytes);
    _target = findArtifactColorSchemeTarget(_html);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.onContentAspectRatio != null) {
      _measurementEnabled = TickerMode.valuesOf(context).enabled;
    }
    // The active theme, not the OS: the app's Appearance setting can force
    // light or dark, while the WebView's prefers-color-scheme follows the OS.
    final scheme = ArtifactColorScheme.fromBrightness(
      Theme.of(context).brightness,
    );
    final previous = _colorScheme;
    _colorScheme = scheme;
    if (previous == null) {
      unawaited(_configureAndLoad());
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
    if (!_adaptive || scheme == null || _loadFailed) return;
    unawaited(
      _controller
          .runJavaScript(artifactColorSchemeScript(scheme))
          .catchError((Object _) {}),
    );
  }

  Future<void> _configureAndLoad() async {
    try {
      // Sandbox: scripts on, everything else locked down.
      await _controller.setJavaScriptMode(JavaScriptMode.unrestricted);
      await _controller.setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (request) => NavigationDecision.prevent,
          onPageFinished: (_) {
            if (!mounted) return;
            _syncColorScheme();
            _startMeasuring();
          },
        ),
      );
      await _controller.setBackgroundColor(widget.backgroundColor);
      // No addJavascriptInterface anywhere: the page gets no host bridge.
      final platform = _controller.platform;
      if (platform is AndroidWebViewController) {
        await platform.setAllowFileAccess(false);
        await platform.setAllowContentAccess(false);
        // Display zoom controls are already off in the plugin's defaults
        // (setDisplayZoomControls(false)); pinch-zoom needs only supportZoom.
      }
      if (widget.enableZoom) {
        await _controller.enableZoom(true);
      }
      // An adaptive document gets the scheme in its markup so the first
      // paint already matches the app.
      final scheme = _colorScheme;
      final target = _target;
      final html = target != null && scheme != null
          ? applyArtifactColorScheme(_html, target, scheme)
          : _html;
      await _controller.loadHtmlString(injectArtifactCsp(html));
    } catch (e) {
      if (mounted) setState(() => _loadFailed = true);
    }
  }

  /// Asks the page, through the host's fixed script, which element is
  /// under [position] and hands it to [HtmlArtifactPreview.onTarget].
  Future<void> _pick(Offset position) async {
    final size = context.size;
    final onTarget = widget.onTarget;
    if (size == null || size.isEmpty || onTarget == null || _loadFailed) {
      return;
    }
    HtmlArtifactTarget? target;
    try {
      target = HtmlArtifactTarget.parse(
        await _controller.runJavaScriptReturningResult(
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
    final builder = widget.webViewBuilder;
    final view = builder != null
        ? builder(_controller)
        : WebViewWidget(controller: _controller);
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
