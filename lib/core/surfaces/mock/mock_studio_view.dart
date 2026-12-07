import 'dart:async';

import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';
import '../../theme/hermes_theme.dart';
import '../../trusted_host/t1_host_pool.dart';
import '../../trusted_host/trusted_host_controller.dart';
import '../../trusted_host/webview_reclaim.dart';
import '../surface_wire.dart';
import 'mock_binding.dart';
import 'mock_studio_protocol.dart';
import 'mock_studio_session.dart';
import 'mock_wire.dart';

String _hex(Color color) =>
    '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

/// The live Studio of one mock in the workspace host (design MS8): full
/// screen below 840dp, beside the chat at 840dp and wider.
///
/// It holds the chat's T1 host page ([T1HostPool], placement rule W3) for
/// exactly as long as it is open: the kept page when a T1 workspace closed
/// less than a minute ago, else a new one. On close the page is handed back
/// and kept for the grace. The workspace host keeps this state across fold,
/// unfold and rotation, so the page is not reloaded. Backgrounding or
/// memory pressure destroys the page ([WebViewReclaim]); it is loaded
/// again on return.
class MockStudioView extends StatefulWidget {
  const MockStudioView({
    required this.envelope,
    required this.payload,
    this.binding,
    this.newController,
    super.key,
  });

  final SurfaceEnvelope envelope;
  final MockPayload payload;

  /// The chat's mock binding; without one the Studio only shows the mock.
  final ChatMockBinding? binding;
  final TrustedHostController Function()? newController;

  @override
  State<MockStudioView> createState() => MockStudioViewState();
}

class MockStudioViewState extends State<MockStudioView> {
  late final MockStudioSession session;
  late T1HostPool _pool;

  /// Without the chat's pool (tests, tools) the page is this Studio's alone
  /// and goes with it.
  T1HostPool? _ownPool;
  late T1HostLease _lease;
  late final StreamSubscription<WebViewReclaimReason> _reclaimSub;
  late final StreamSubscription<void> _resumeSub;
  bool _released = false;

  /// The width class the owner chose; `null` follows the Studio's width.
  MockWidthClass? _chosenWidth;

  TrustedHostController get controller => _lease.controller;

  TrustedHostController _newController() =>
      widget.newController?.call() ??
      widget.binding?.newController() ??
      TrustedHostController(protocol: const MockStudioPageProtocol());

  @override
  void initState() {
    super.initState();
    session = MockStudioSession(
      surfaceId: widget.envelope.surfaceId,
      payload: widget.payload,
      revision: widget.envelope.revision,
      view: MockView(pack: widget.payload.pack),
    );
    _pool =
        widget.binding?.hostPool ??
        (_ownPool = T1HostPool(create: _newController, grace: Duration.zero));
    final reclaim = WebViewReclaim.instance;
    _reclaimSub = reclaim.reclaims.listen(_release);
    _resumeSub = reclaim.resumes.listen((_) {
      if (_released) _restart();
    });
  }

  bool _started = false;

  void _start() {
    _lease = _pool.acquire(mockStudioPageAsset, create: _newController);
    session.attach(_lease.controller);
  }

  /// Destroys the page now (background, trim memory).
  void _release(WebViewReclaimReason _) {
    if (_released || !mounted) return;
    _released = true;
    session.detach();
    _lease.discard();
    setState(() {});
  }

  void _restart() {
    if (!_released || !mounted) return;
    _released = false;
    setState(_start);
  }

  /// The page's process ended: a new page is loaded.
  void _reload() {
    session.detach();
    _lease.discard();
    setState(_start);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scheme = Theme.of(context).colorScheme;
    session.setAppearance(
      accent: {
        'primary': _hex(scheme.primary),
        'on_primary': _hex(scheme.onPrimary),
      },
      reducedMotion: MediaQuery.disableAnimationsOf(context),
    );
    session.setView(
      session.view.copyWith(dark: scheme.brightness == Brightness.dark),
    );
    // Attached once the appearance is known, so a kept page gets one render.
    if (!_started) {
      _started = true;
      _start();
    }
  }

  @override
  void didUpdateWidget(MockStudioView oldWidget) {
    super.didUpdateWidget(oldWidget);
    session.update(widget.payload, widget.envelope.revision);
  }

  @override
  void dispose() {
    unawaited(_reclaimSub.cancel());
    unawaited(_resumeSub.cancel());
    session.dispose();
    // Kept for the grace by the chat's pool; destroyed now without one.
    if (_started && !_released) _lease.release();
    _ownPool?.dispose();
    super.dispose();
  }

  void setWidthClass(MockWidthClass? widthClass) {
    setState(() => _chosenWidth = widthClass);
  }

  Widget _page() {
    final unavailable = _Unavailable(
      fallback: widget.envelope.fallbackText,
      onReload: _released
          ? _restart
          : controller.gone
          ? _reload
          : null,
    );
    if (_released) return unavailable;
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth.isFinite) {
          session.setView(
            session.view.copyWith(
              widthClass:
                  _chosenWidth ?? MockWidthClass.forWidth(constraints.maxWidth),
            ),
          );
        }
        return ListenableBuilder(
          listenable: controller.changes,
          // A new page after a reload is a new view.
          builder: (context, _) => _lease.buildView(unavailable: unavailable),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) => _page();
}

class _Unavailable extends StatelessWidget {
  const _Unavailable({required this.fallback, this.onReload});

  final String fallback;
  final VoidCallback? onReload;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      key: const Key('mock-studio-unavailable'),
      padding: const EdgeInsets.all(HermesSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            liveRegion: true,
            child: Text(context.l10n.mock_studio_unavailable),
          ),
          const SizedBox(height: HermesSpacing.md),
          Text(fallback, style: Theme.of(context).textTheme.bodyMedium),
          if (onReload != null) ...[
            const SizedBox(height: HermesSpacing.md),
            FilledButton.tonal(
              onPressed: onReload,
              child: Text(context.l10n.mock_open_studio),
            ),
          ],
        ],
      ),
    );
  }
}
