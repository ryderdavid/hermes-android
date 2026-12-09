import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../../theme/hermes_theme.dart';
import '../../trusted_host/t1_host_pool.dart';
import '../../trusted_host/trusted_host_controller.dart';
import '../../trusted_host/webview_reclaim.dart';
import '../../trusted_host/webview_start_up.dart';
import '../../widgets/measure_size.dart';
import '../surface_renderer.dart';
import '../surface_wire.dart';
import '../workspace/workspace_chat_drawer.dart';
import 'canvas_binding.dart';
import 'canvas_document.dart';
import 'canvas_preview.dart';
import 'canvas_wire.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

/// The bundled page the workspace hosts.
const canvasPageAsset = 'assets/canvas/index.html';

String _hex(Color color) =>
    '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

/// The `theme` of the canvas contract (section 4), built from the app's
/// colour scheme and tokens so the page hardcodes no colour.
Map<String, dynamic> canvasThemeOf(BuildContext context) {
  final scheme = Theme.of(context).colorScheme;
  final tokens = HermesTokens.of(context);
  return {
    'dark': scheme.brightness == Brightness.dark,
    'text_scale': MediaQuery.textScalerOf(context).scale(1).clamp(0.5, 3.0),
    'reduce_motion': MediaQuery.disableAnimationsOf(context),
    'colors': {
      'surface': _hex(scheme.surface),
      'surface_container': _hex(scheme.surfaceContainer),
      'on_surface': _hex(scheme.onSurface),
      'on_surface_variant': _hex(scheme.onSurfaceVariant),
      'outline': _hex(scheme.outline),
      'primary': _hex(scheme.primary),
      'on_primary': _hex(scheme.onPrimary),
      'surface_container_high': _hex(scheme.surfaceContainerHigh),
      'primary_container': _hex(scheme.primaryContainer),
      'on_primary_container': _hex(scheme.onPrimaryContainer),
      'secondary_container': _hex(scheme.secondaryContainer),
      'on_secondary_container': _hex(scheme.onSecondaryContainer),
      'ok': _hex(tokens.success),
      'warn': _hex(tokens.warning),
      'bad': _hex(tokens.danger),
      'info': _hex(tokens.running),
    },
  };
}

/// When [envelope] last changed, in local time, if it says.
DateTime? canvasEditedAt(SurfaceEnvelope envelope) {
  final raw = envelope.updatedAt ?? envelope.createdAt;
  return raw == null ? null : DateTime.tryParse(raw)?.toLocal();
}

/// Draws renderer `canvas` surfaces.
///
/// In the transcript: a static native preview ([CanvasPreview]), with no
/// WebView. In the workspace: the bundled canvas page in a
/// `TrustedHostView`, relayed to the gateway by the chat's
/// [ChatCanvasBinding] (found through [CanvasScope]). Without a binding the
/// workspace shows the preview, read-only.
class CanvasSurfaceRenderer
    implements SurfaceRenderer, SurfaceWorkspaceRenderer {
  CanvasSurfaceRenderer();

  // Parsing copies the document; one copy per payload held is enough.
  static final Expando<CanvasDocument> _documents = Expando('canvas-document');

  /// The document of [envelope], or `null` when its payload is not one.
  static CanvasDocument? documentOf(SurfaceEnvelope envelope) {
    final raw = envelope.payload?['document'];
    if (raw is! Map) return null;
    return _documents[raw] ??= canvasDocumentProblem(raw) != null
        ? _invalid
        : CanvasDocument.parse(raw) ?? _invalid;
  }

  static final CanvasDocument _invalid = CanvasDocument.empty();

  @override
  String get id => CanvasRenderer.id;

  @override
  bool supportsVersion(String version) =>
      CanvasRenderer.versions.contains(version);

  @override
  Widget build(BuildContext context, SurfaceRenderRequest request) {
    final envelope = request.envelope;
    final document = documentOf(envelope);
    if (document == null || identical(document, _invalid)) {
      request.onFailure('canvas_document');
      return const SizedBox.shrink();
    }
    final binding = CanvasScope.maybeOf(context);
    final open = binding?.openWorkspace;
    final preview = CanvasPreview(
      key: ValueKey<String>('canvas:${envelope.surfaceId}'),
      document: document,
      facts: canvasFactsOfPayload(envelope.payload),
      editedAt: canvasEditedAt(envelope),
      summary: canvasSummary(envelope.title, document),
      onOpen: open == null ? null : () => open(envelope.surfaceId),
    );
    // A workspace that can open here is a WebView: warm its provider now,
    // before the owner taps (placement rule W2).
    return open == null ? preview : WebViewWarmUp(child: preview);
  }

  @override
  Widget buildWorkspace(BuildContext context, SurfaceRenderRequest request) {
    final envelope = request.envelope;
    final document = documentOf(envelope);
    final binding = CanvasScope.maybeOf(context);
    if (document == null || identical(document, _invalid)) {
      request.onFailure('canvas_document');
      return const SizedBox.shrink();
    }
    if (binding == null) {
      return SingleChildScrollView(
        padding: const EdgeInsets.all(HermesSpacing.lg),
        child: CanvasPreview(
          document: document,
          facts: canvasFactsOfPayload(envelope.payload),
          editedAt: canvasEditedAt(envelope),
          summary: canvasSummary(envelope.title, document),
          maxHeight: 480,
        ),
      );
    }
    return CanvasWorkspaceView(
      key: ValueKey<String>('canvas-workspace:${envelope.surfaceId}'),
      binding: binding,
      surfaceId: envelope.surfaceId,
    );
  }
}

/// The workspace body of one canvas: the page at full size, with the one
/// mode chip and any note floating over its top start (openspec
/// `android-canvas-chat-drawer`, D11). Add image, Share and Ask about
/// selection are in the workspace's title bar ([CanvasTitleActions]).
///
/// It holds the chat's T1 host page ([T1HostPool], placement rule W3) for
/// exactly as long as the workspace is open. The page is the kept one when
/// a T1 workspace closed less than a minute ago (no page load), else a new
/// one. On close the page is handed back and kept for the grace; leaving
/// the chat destroys it. The workspace host keeps this state across fold,
/// unfold and rotation, so the page is not reloaded.
///
/// The page is destroyed when the app goes to the background or the system
/// reports memory pressure ([WebViewReclaim], placement rule W5), and loaded
/// again on return: the document read from the gateway, the selection and
/// viewport from the session.
///
/// What the chrome and the chat drawer cover is sent to the page as
/// `insets`, so its toolbars and Fit stay clear of it.
class CanvasWorkspaceView extends StatefulWidget {
  const CanvasWorkspaceView({
    required this.binding,
    required this.surfaceId,
    super.key,
  });

  final ChatCanvasBinding binding;
  final String surfaceId;

  @override
  State<CanvasWorkspaceView> createState() => _CanvasWorkspaceViewState();
}

class _CanvasWorkspaceViewState extends State<CanvasWorkspaceView> {
  late T1HostPool _pool;

  /// Without the chat's pool (tests, tools) the page is this workspace's
  /// alone and goes with it.
  T1HostPool? _ownPool;
  late T1HostLease _lease;
  TrustedHostController get _controller => _lease.controller;
  late final CanvasSession _session;
  ValueListenable<EdgeInsets>? _covered;
  double _chromeHeight = 0;
  late final StreamSubscription<WebViewReclaimReason> _reclaimSub;
  late final StreamSubscription<void> _resumeSub;

  /// The page was destroyed to free memory and is loaded again on return.
  bool _released = false;

  @override
  void initState() {
    super.initState();
    _session = widget.binding.sessionFor(widget.surfaceId);
    _pool =
        widget.binding.hostPool ??
        (_ownPool = T1HostPool(
          create: widget.binding.newController,
          grace: Duration.zero,
        ));
    final reclaim = WebViewReclaim.instance;
    _reclaimSub = reclaim.reclaims.listen(_release);
    _resumeSub = reclaim.resumes.listen((_) {
      if (_released) _restart();
    });
    _start();
  }

  void _start() {
    _lease = _pool.acquire(canvasPageAsset);
    _session.attach(_controller, context: () => mounted ? context : null);
  }

  /// The page's process ended: the dead view is torn down and a new page is
  /// loaded. It is initialised from the app's copy of the document, with
  /// the selection and the viewport the session kept; unsaved batches are
  /// still in the session's queue.
  void _reload() {
    _session.detach();
    _lease.discard();
    setState(_start);
    _session.setTheme(canvasThemeOf(context));
    _sendInsets();
  }

  /// Destroys the page now, without waiting for a frame (none is drawn in
  /// the background). What it showed is the gateway's and the session's.
  void _release(WebViewReclaimReason reason) {
    if (_released || !mounted) return;
    _released = true;
    _session.detach();
    _lease.discard();
    widget.binding.store.log(
      'canvas_page_released',
      surfaceId: widget.surfaceId,
      reason: reason.name,
    );
    setState(() {});
  }

  /// Loads the page again after [_release]: the document is read from the
  /// gateway (after a reconnect the store reads it anyway), and `init` is
  /// followed by the kept selection and viewport.
  void _restart() {
    if (!_released || !mounted) return;
    _released = false;
    if (widget.binding.connected) {
      unawaited(widget.binding.store.repair(widget.surfaceId));
    }
    setState(_start);
    _session.setTheme(canvasThemeOf(context));
    _sendInsets();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Sent with `init`, and again whenever the app theme, the text size or
    // the motion setting changes.
    _session.setTheme(canvasThemeOf(context));
    final covered = WorkspaceCoveredScope.maybeOf(context);
    if (!identical(covered, _covered)) {
      _covered?.removeListener(_sendInsets);
      _covered = covered?..addListener(_sendInsets);
      _sendInsets();
    }
  }

  void _sendInsets() {
    final covered = _covered?.value ?? EdgeInsets.zero;
    _session.setInsets(covered.copyWith(top: _chromeHeight));
  }

  void _onChromeSize(Size size) {
    if (!mounted || (size.height - _chromeHeight).abs() < 0.5) return;
    _chromeHeight = size.height;
    _sendInsets();
  }

  @override
  void dispose() {
    unawaited(_reclaimSub.cancel());
    unawaited(_resumeSub.cancel());
    _covered?.removeListener(_sendInsets);
    _session.detach();
    // Kept for the grace by the chat's pool; destroyed now without one.
    _lease.release();
    _ownPool?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          child: _released
              // Seen only if memory ran short while the app was visible;
              // otherwise the page is back before the next frame.
              ? _Unavailable(
                  binding: widget.binding,
                  surfaceId: widget.surfaceId,
                  onReload: _restart,
                )
              : ListenableBuilder(
                  listenable: _controller.changes,
                  // A new page after a reload is a new view.
                  builder: (context, _) => _lease.buildView(
                    unavailable: _Unavailable(
                      binding: widget.binding,
                      surfaceId: widget.surfaceId,
                      // Only a page that had loaded can be loaded again: a
                      // device that cannot host it would fail the same way.
                      onReload: _controller.gone ? _reload : null,
                    ),
                  ),
                ),
        ),
        PositionedDirectional(
          start: 0,
          end: 0,
          top: 0,
          child: MeasureSize(
            onChange: _onChromeSize,
            child: ListenableBuilder(
              listenable: Listenable.merge([_session, widget.binding]),
              builder: (context, _) => _CanvasChrome(session: _session),
            ),
          ),
        ),
      ],
    );
  }
}

/// The native actions of an open canvas for the workspace's title bar:
/// Ask about selection (while something is selected), Add image (when the
/// app can pick one) and Share as image, with their existing conditions.
class CanvasTitleActions extends StatelessWidget {
  const CanvasTitleActions({
    required this.binding,
    required this.surfaceId,
    super.key,
  });

  final ChatCanvasBinding binding;
  final String surfaceId;

  @override
  Widget build(BuildContext context) {
    final session = binding.sessionFor(surfaceId);
    return ListenableBuilder(
      listenable: Listenable.merge([session, binding, binding.selection]),
      builder: (context, _) {
        final l10n = context.l10n;
        final readOnly = session.readOnlyReason != null;
        final hasSelection = session.selectionIds.isNotEmpty;
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // The composer may be folded or behind the canvas: this takes
            // the owner to it with the selection kept.
            if (hasSelection)
              IconButton(
                key: const Key('canvas-ask-selection'),
                icon: const Icon(HermesIcons.chatBubble),
                tooltip: l10n.canvas_ask_selection,
                onPressed: () => binding.askAboutSelection(surfaceId),
              ),
            if (binding.pickImage != null)
              IconButton(
                key: const Key('canvas-add-image'),
                icon: const Icon(HermesIcons.addPhotoAlternate),
                tooltip: l10n.canvas_add_image,
                onPressed: readOnly || !session.pageReady
                    ? null
                    : session.addImage,
              ),
            IconButton(
              key: const Key('canvas-share'),
              icon: const Icon(HermesIcons.iosShare),
              tooltip: l10n.canvas_share,
              onPressed: session.pageReady ? session.exportAndShare : null,
            ),
          ],
        );
      },
    );
  }
}

/// Shown when the page could not be loaded, or stopped: a note, the static
/// preview of the app's copy of the document and, for a page that stopped,
/// a way to load it again.
class _Unavailable extends StatelessWidget {
  const _Unavailable({
    required this.binding,
    required this.surfaceId,
    this.onReload,
  });

  final ChatCanvasBinding binding;
  final String surfaceId;
  final VoidCallback? onReload;

  @override
  Widget build(BuildContext context) {
    final envelope = binding.store.envelope(surfaceId);
    final document = envelope == null
        ? null
        : CanvasSurfaceRenderer.documentOf(envelope);
    final l10n = context.l10n;
    return SingleChildScrollView(
      key: const Key('canvas-unavailable'),
      padding: const EdgeInsets.all(HermesSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            liveRegion: true,
            child: Text(
              onReload == null ? l10n.canvas_unavailable : l10n.canvas_stopped,
            ),
          ),
          if (onReload != null) ...[
            const SizedBox(height: HermesSpacing.sm),
            FilledButton.icon(
              key: const Key('canvas-reload'),
              onPressed: onReload,
              icon: const Icon(HermesIcons.refresh),
              label: Text(l10n.canvas_reload),
            ),
          ],
          const SizedBox(height: HermesSpacing.md),
          if (envelope != null && document != null)
            CanvasPreview(
              document: document,
              facts: canvasFactsOfPayload(envelope.payload),
              editedAt: canvasEditedAt(envelope),
              summary: canvasSummary(envelope.title, document),
              maxHeight: 480,
            ),
        ],
      ),
    );
  }
}

/// Over the page's top start: the one chip saying whether the canvas is in
/// edit or read-only mode and why, and a brief note when something could
/// not be saved or was sent.
class _CanvasChrome extends StatelessWidget {
  const _CanvasChrome({required this.session});

  final CanvasSession session;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = HermesTokens.of(context);
    final l10n = context.l10n;
    final reason = session.readOnlyReason;
    final readOnly = reason != null;
    final note = session.note;

    final String? detail = switch (reason) {
      CanvasReadOnlyReason.unsupported => l10n.canvas_read_unsupported,
      CanvasReadOnlyReason.closed => l10n.canvas_read_closed,
      CanvasReadOnlyReason.offlineQueueFull => l10n.canvas_read_offline,
      null => session.offline ? l10n.canvas_offline_queued : null,
    };
    final String? noteText = switch (note?.kind) {
      null => null,
      CanvasNoteKind.editsNotSaved => l10n.canvas_note_edits_lost,
      CanvasNoteKind.editRefused => l10n.canvas_note_refused,
      CanvasNoteKind.limitExceeded => l10n.canvas_note_limit(
        note?.detail ?? '',
      ),
      CanvasNoteKind.actionUnavailable => l10n.canvas_note_action_unavailable,
      CanvasNoteKind.refUnavailable => l10n.canvas_note_ref_unavailable,
      CanvasNoteKind.refStale => l10n.canvas_note_ref_stale,
      CanvasNoteKind.exportFailed => l10n.canvas_note_export_failed,
      CanvasNoteKind.imageFailed => l10n.canvas_note_image_failed,
      CanvasNoteKind.actionSent => l10n.canvas_note_action_sent,
      CanvasNoteKind.actionFailed => l10n.canvas_note_action_failed,
      CanvasNoteKind.pageStopped => l10n.canvas_stopped,
    };
    // A confirmation is not an error.
    final noteIsError = note?.kind != CanvasNoteKind.actionSent;
    final chipColor = readOnly
        ? scheme.surfaceContainerHighest
        : scheme.primaryContainer;
    final chipText = readOnly ? tokens.muted : scheme.onPrimaryContainer;

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        HermesSpacing.md,
        HermesSpacing.md,
        // Fit sits at the top end, on the page.
        64,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Wrap(
            spacing: HermesSpacing.sm,
            runSpacing: HermesSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Semantics(
                liveRegion: true,
                child: Container(
                  key: const Key('canvas-mode'),
                  constraints: const BoxConstraints(minHeight: 32),
                  padding: const EdgeInsetsDirectional.fromSTEB(8, 4, 12, 4),
                  decoration: BoxDecoration(
                    color: chipColor,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        readOnly ? HermesIcons.lock : HermesIcons.edit,
                        size: 18,
                        color: chipText,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        readOnly
                            ? l10n.canvas_mode_read
                            : l10n.canvas_mode_edit,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: chipText,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (detail != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: HermesSpacing.sm,
                    vertical: HermesSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainer,
                    borderRadius: BorderRadius.circular(HermesRadius.sm),
                  ),
                  child: Text(
                    detail,
                    key: const Key('canvas-mode-detail'),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: tokens.muted,
                    ),
                  ),
                ),
            ],
          ),
          if (noteText != null)
            Padding(
              padding: const EdgeInsets.only(top: HermesSpacing.sm),
              child: Semantics(
                liveRegion: true,
                child: Material(
                  key: const Key('canvas-note'),
                  color: noteIsError
                      ? scheme.errorContainer
                      : scheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(HermesRadius.md),
                  clipBehavior: Clip.antiAlias,
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(
                      start: HermesSpacing.md,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            noteText,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: noteIsError
                                  ? scheme.onErrorContainer
                                  : scheme.onSecondaryContainer,
                            ),
                          ),
                        ),
                        IconButton(
                          key: const Key('canvas-note-dismiss'),
                          icon: const Icon(HermesIcons.close, size: 18),
                          color: noteIsError
                              ? scheme.onErrorContainer
                              : scheme.onSecondaryContainer,
                          tooltip: l10n.canvas_note_dismiss,
                          onPressed: session.dismissNote,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
