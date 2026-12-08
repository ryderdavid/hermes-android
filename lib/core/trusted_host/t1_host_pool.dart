import 'dart:async';

import 'package:flutter/widgets.dart';

import '../widgets/trusted_host_view.dart';
import 'trusted_host_controller.dart';
import 'webview_reclaim.dart';

/// The one T1 host page of a chat (placement rule W3, transcript-placement
/// P9): T1 workspaces share it, and a closed one's page is kept for a
/// [grace] so reopening within it shows the page at once, with no page
/// load. There is no warm instance before the first open.
///
/// After the grace the page is destroyed. Backgrounding the app or trim
/// memory ([WebViewReclaim]) destroys a kept page at once. T2 and T3 views
/// never come from here.
///
/// Kept alive how: the page's native view lives exactly as long as its
/// platform view widget, and Flutter cannot hand a native view to a new
/// platform view. So each page's view carries a `GlobalKey`. While no
/// workspace is open the workspace host builds [buildParked] offstage
/// beside the chat; in the frame the workspace closes it takes the view
/// over, and in the frame a T1 workspace opens again that workspace takes
/// it back. When nothing builds the view (another kind of workspace opened,
/// or the chat was left) it leaves the tree and the page is destroyed.
class T1HostPool extends ChangeNotifier {
  T1HostPool({required this.create, this.grace = defaultGrace});

  /// How long a closed workspace's page is kept (owner decision 2026-12-07).
  static const Duration defaultGrace = Duration(seconds: 60);

  /// Makes a new host page's controller. It must be a T1 view.
  final TrustedHostController Function() create;

  /// How long a released page is kept. Zero destroys it at once.
  final Duration grace;

  _T1Host? _host;
  T1HostLease? _lease;
  Timer? _graceTimer;
  StreamSubscription<WebViewReclaimReason>? _reclaimSub;
  bool _disposed = false;

  /// Whether a host page is alive now (held by a workspace, or kept).
  bool get hasLivePage => _live(_host);

  /// Whether a closed workspace's page is being kept for its grace.
  bool get keeping => _live(_host) && _lease == null;

  static bool _live(_T1Host? host) =>
      host != null && !host.controller.isDisposed && !host.controller.failed;

  /// The host page for a workspace showing [pageAsset]: the kept one when
  /// it shows that page (no page load), else a new one, loaded now.
  /// Whoever held the page before loses it. [create] makes a new page's
  /// controller for a page whose messages differ from the canvas's (the
  /// MockStudio page); without it the pool's own [create] is used.
  T1HostLease acquire(
    String pageAsset, {
    TrustedHostController Function()? create,
  }) {
    assert(!_disposed);
    _reclaimSub ??= WebViewReclaim.instance.reclaims.listen(_onReclaim);
    _graceTimer?.cancel();
    _graceTimer = null;
    final kept = _host;
    final reused = _live(kept) && kept!.pageAsset == pageAsset;
    final _T1Host host;
    if (reused) {
      host = kept;
    } else {
      if (kept != null) _retire(kept);
      final controller = (create ?? this.create)();
      host = _T1Host(controller, pageAsset);
      _host = host;
      controller.load(pageAsset, channelId: controller.channelId);
    }
    final lease = T1HostLease._(this, host, reused: reused);
    _lease = lease;
    return lease;
  }

  /// Built offstage by the workspace host while no workspace is open: the
  /// kept page, if any. See the class comment.
  Widget buildParked(BuildContext context) => ListenableBuilder(
    listenable: this,
    builder: (context, _) {
      final host = _host;
      if (!_live(host)) return const SizedBox.shrink();
      return Offstage(
        child: _T1HostView(pool: this, host: host!),
      );
    },
  );

  void _release(T1HostLease lease) {
    if (!identical(lease, _lease)) return;
    _lease = null;
    final host = _host!;
    if (!_live(host) || grace == Duration.zero) {
      _retire(host);
      return;
    }
    // Called while the tree is being torn down: nothing is rebuilt here.
    _graceTimer = Timer(grace, () {
      _graceTimer = null;
      if (identical(_host, host) && _lease == null) _drop();
    });
  }

  void _discard(T1HostLease lease) {
    if (!identical(lease, _lease)) return;
    _lease = null;
    final host = _host!;
    _host = null;
    host.controller.dispose();
  }

  void _onReclaim(WebViewReclaimReason _) {
    // A held page is the workspace's to destroy.
    if (_lease == null && _host != null) _drop();
  }

  /// Destroys the kept page now and rebuilds the parked slot.
  void _drop() {
    _graceTimer?.cancel();
    _graceTimer = null;
    final host = _host;
    if (host == null) return;
    _host = null;
    host.controller.dispose();
    if (!_disposed) notifyListeners();
  }

  /// [host]'s view left the tree for good: its page cannot be shown again.
  void _viewGone(_T1Host host) {
    if (identical(_host, host)) {
      _host = null;
      _lease = null;
      _graceTimer?.cancel();
      _graceTimer = null;
    }
    _retire(host);
  }

  /// Disposes [host]'s controller after the current frame's teardown: a
  /// view of it may still be listening, and nothing may rebuild then.
  void _retire(_T1Host host) {
    if (identical(_host, host)) _host = null;
    scheduleMicrotask(host.controller.dispose);
  }

  @override
  void dispose() {
    _disposed = true;
    _graceTimer?.cancel();
    unawaited(_reclaimSub?.cancel());
    final host = _host;
    _host = null;
    _lease = null;
    if (host != null) _retire(host);
    super.dispose();
  }
}

/// Gives a T1 workspace its chat's [T1HostPool]. A workspace without one
/// (tests, tools) makes its own page and destroys it on close.
class T1HostPoolScope extends InheritedWidget {
  const T1HostPoolScope({required this.pool, required super.child, super.key});

  final T1HostPool pool;

  static T1HostPool? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<T1HostPoolScope>()?.pool;

  @override
  bool updateShouldNotify(T1HostPoolScope oldWidget) =>
      !identical(pool, oldWidget.pool);
}

/// One workspace's hold on the T1 host page.
class T1HostLease {
  T1HostLease._(this._pool, this._host, {required this.reused});

  final T1HostPool _pool;
  final _T1Host _host;

  /// The page was kept from an earlier workspace: it is not loaded again
  /// and will not say `ready` again.
  final bool reused;

  TrustedHostController get controller => _host.controller;

  /// The page's view. Build it once, where the workspace shows the page.
  Widget buildView({Widget unavailable = const SizedBox.shrink()}) =>
      _T1HostView(pool: _pool, host: _host, unavailable: unavailable);

  /// The workspace closed: the page is kept for the grace.
  void release() => _pool._release(this);

  /// The page is destroyed now (background, trim memory, a dead renderer).
  void discard() => _pool._discard(this);
}

class _T1Host {
  _T1Host(this.controller, this.pageAsset);

  final TrustedHostController controller;
  final String pageAsset;

  /// Moves the view, and its native page, between the workspace and the
  /// parked slot.
  final GlobalKey viewKey = GlobalKey(debugLabel: 't1-host');
}

class _T1HostView extends StatefulWidget {
  _T1HostView({
    required this.pool,
    required this.host,
    this.unavailable = const SizedBox.shrink(),
  }) : super(key: host.viewKey);

  final T1HostPool pool;
  final _T1Host host;
  final Widget unavailable;

  @override
  State<_T1HostView> createState() => _T1HostViewState();
}

class _T1HostViewState extends State<_T1HostView> {
  @override
  void dispose() {
    // Not called when the view only moved.
    widget.pool._viewGone(widget.host);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TrustedHostView(
    controller: widget.host.controller,
    unavailable: widget.unavailable,
  );
}
