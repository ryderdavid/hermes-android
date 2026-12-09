import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../theme/hermes_theme.dart';
import '../../trusted_host/t1_host_pool.dart';
import '../../trusted_host/trusted_host_controller.dart';
import '../../trusted_host/trusted_host_messages.dart';
import '../../trusted_host/webview_reclaim.dart';
import '../../widgets/surface_card.dart' show surfaceCardMaxWidth;
import '../a2ui/hermes_provenance.dart';
import '../surface_wire.dart';
import 'vega_lite_poster_card.dart' show vegaLiteSourceNote, vegaLiteThemeSettle;
import 'vega_lite_protocol.dart';
import 'vega_lite_theme.dart';
import 'vega_lite_wire.dart';

/// The live Vega-Lite view of one surface in the workspace (C3-D9a, C2):
/// the bundled page in the chat's T1 host view, with hover, brushing and
/// cross-filter, in the Hermes theme, the source chip under it.
///
/// It holds the chat's T1 page ([T1HostPool], placement rule W3) while it
/// is open and hands it back on close. A new theme (light, dark, pure
/// black, another seed) draws the view again in place. When the page
/// refuses the spec, the view shows the fallback text instead.
class VegaLiteWorkspaceView extends StatefulWidget {
  const VegaLiteWorkspaceView({
    required this.envelope,
    required this.payload,
    this.newController,
    super.key,
  });

  final SurfaceEnvelope envelope;
  final VegaLitePayload payload;

  /// Makes the page's controller; tests pass one with a fake backend.
  final TrustedHostController Function()? newController;

  static const failedKey = Key('vega-lite-workspace-fallback');

  @override
  State<VegaLiteWorkspaceView> createState() => _VegaLiteWorkspaceViewState();
}

class _VegaLiteWorkspaceViewState extends State<VegaLiteWorkspaceView> {
  late T1HostPool _pool;
  T1HostPool? _ownPool;
  T1HostLease? _lease;
  StreamSubscription<TrustedHostMessage>? _messages;
  late final StreamSubscription<WebViewReclaimReason> _reclaimSub;
  late final StreamSubscription<void> _resumeSub;
  Map<String, dynamic>? _theme;
  bool _failed = false;

  /// A theme change animates (MaterialApp's theme transition): the view is
  /// drawn again once, after it settles.
  Timer? _themeSettle;

  TrustedHostController _newController() =>
      widget.newController?.call() ??
      TrustedHostController(protocol: const VegaLitePageProtocol());

  @override
  void initState() {
    super.initState();
    final reclaim = WebViewReclaim.instance;
    _reclaimSub = reclaim.reclaims.listen((_) => _release());
    _resumeSub = reclaim.resumes.listen((_) {
      if (_lease == null && mounted) setState(_start);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final theme = vegaLiteTheme(Theme.of(context));
    final changed = _theme == null || !_sameTheme(theme, _theme!);
    _theme = theme;
    if (_lease == null && _ownPool == null) {
      final shared = T1HostPoolScope.maybeOf(context);
      _pool =
          shared ??
          (_ownPool = T1HostPool(create: _newController, grace: Duration.zero));
      _start();
    } else if (changed) {
      _themeSettle?.cancel();
      _themeSettle = Timer(vegaLiteThemeSettle, _render);
    }
  }

  static bool _sameTheme(Map<String, dynamic> a, Map<String, dynamic> b) =>
      a.toString() == b.toString();

  void _start() {
    final lease = _pool.acquire(vegaLitePageAsset, create: _newController);
    _lease = lease;
    final controller = lease.controller;
    _messages = controller.messages.listen(_onMessage);
    controller.backend.gone.listen((_) {
      if (mounted && identical(_lease, lease)) _reload();
    });
    // A kept page said `ready` before and will not again.
    if (controller.ready) _render();
  }

  void _onMessage(TrustedHostMessage message) {
    switch (message.type) {
      case 'ready':
        _render();
      case 'rendered':
        if (_failed && mounted) setState(() => _failed = false);
      case 'error':
        final surface = message.fields['surface_id'];
        if (surface == null || surface == widget.envelope.surfaceId) {
          if (mounted) setState(() => _failed = true);
        }
    }
  }

  void _render() {
    if (!mounted) return;
    final lease = _lease;
    final theme = _theme;
    if (lease == null || theme == null) return;
    unawaited(
      lease.controller.send(
        vegaLiteRenderMessage(
          surfaceId: widget.envelope.surfaceId,
          revision: widget.envelope.revision,
          payload: widget.payload.raw,
          theme: theme,
          poster: false,
        ),
      ),
    );
  }

  /// Destroys the page now (background, trim memory).
  void _release() {
    final lease = _lease;
    if (lease == null || !mounted) return;
    unawaited(_messages?.cancel());
    _lease = null;
    lease.discard();
    setState(() {});
  }

  /// The page's process ended: a new page is loaded.
  void _reload() {
    _release();
    setState(_start);
  }

  @override
  void didUpdateWidget(VegaLiteWorkspaceView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.payload.raw, widget.payload.raw) ||
        oldWidget.envelope.revision != widget.envelope.revision) {
      _failed = false;
      _render();
    }
  }

  @override
  void dispose() {
    _themeSettle?.cancel();
    unawaited(_reclaimSub.cancel());
    unawaited(_resumeSub.cancel());
    unawaited(_messages?.cancel());
    // Kept for the grace by the chat's pool; destroyed now without one.
    _lease?.release();
    _ownPool?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final card = theme.cardTheme.color ?? theme.colorScheme.surface;
    final lease = _lease;
    final fallback = Padding(
      key: VegaLiteWorkspaceView.failedKey,
      padding: const EdgeInsets.all(HermesSpacing.lg),
      child: Align(
        alignment: AlignmentDirectional.topStart,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: surfaceCardMaxWidth),
          child: Text(
            widget.envelope.fallbackText,
            style: theme.textTheme.bodyLarge,
          ),
        ),
      ),
    );
    return ColoredBox(
      // The page draws on the card's surface (the Hermes theme's background).
      color: card,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: lease == null
                ? const SizedBox.shrink()
                : Stack(
                    fit: StackFit.expand,
                    children: [
                      // Kept in the tree while the fallback shows, so the
                      // page is not reloaded for the next revision.
                      Offstage(
                        offstage: _failed,
                        child: lease.buildView(unavailable: fallback),
                      ),
                      if (_failed) fallback,
                    ],
                  ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              HermesSpacing.lg,
              HermesSpacing.sm,
              HermesSpacing.lg,
              HermesSpacing.lg,
            ),
            child: Semantics(
              label: vegaLiteSourceNote(widget.payload).spokenLabel(context),
              child: HermesSourceChip(vegaLiteSourceNote(widget.payload)),
            ),
          ),
        ],
      ),
    );
  }
}
