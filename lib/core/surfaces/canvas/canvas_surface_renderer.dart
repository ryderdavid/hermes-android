import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';
import '../../theme/hermes_theme.dart';
import '../../trusted_host/trusted_host_controller.dart';
import '../../widgets/trusted_host_view.dart';
import '../surface_renderer.dart';
import '../surface_wire.dart';
import 'canvas_binding.dart';
import 'canvas_document.dart';
import 'canvas_preview.dart';
import 'canvas_wire.dart';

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
    return CanvasPreview(
      key: ValueKey<String>('canvas:${envelope.surfaceId}'),
      document: document,
      facts: canvasFactsOfPayload(envelope.payload),
      editedAt: canvasEditedAt(envelope),
      summary: canvasSummary(envelope.title, document),
      onOpen: open == null ? null : () => open(envelope.surfaceId),
    );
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

/// The workspace body of one canvas: a slim status bar and the page.
///
/// It owns the document's [TrustedHostController] for exactly as long as
/// the workspace is open: created here, disposed when this state goes (the
/// workspace closed, or the chat was left). The workspace host keeps this
/// state across fold, unfold and rotation, so the page is not reloaded.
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
  late TrustedHostController _controller;
  late final CanvasSession _session;

  @override
  void initState() {
    super.initState();
    _session = widget.binding.sessionFor(widget.surfaceId);
    _start();
  }

  void _start() {
    _controller = widget.binding.newController();
    _session.attach(_controller, context: () => mounted ? context : null);
    _controller.load(canvasPageAsset, channelId: _controller.channelId);
  }

  /// The page's process ended: the dead view is torn down and a new page is
  /// loaded. It is initialised from the app's copy of the document, with
  /// the selection and the viewport the session kept; unsaved batches are
  /// still in the session's queue.
  void _reload() {
    final old = _controller;
    _session.detach();
    old.dispose();
    setState(_start);
    _session.setTheme(canvasThemeOf(context));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Sent with `init`, and again whenever the app theme, the text size or
    // the motion setting changes.
    _session.setTheme(canvasThemeOf(context));
  }

  @override
  void dispose() {
    _session.detach();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ListenableBuilder(
          listenable: Listenable.merge([
            _session,
            widget.binding,
            widget.binding.selection,
          ]),
          builder: (context, _) => _CanvasBar(session: _session),
        ),
        Expanded(
          child: ListenableBuilder(
            listenable: _controller.changes,
            builder: (context, _) => TrustedHostView(
              // A new page after a reload is a new view.
              key: ObjectKey(_controller),
              controller: _controller,
              unavailable: _Unavailable(
                binding: widget.binding,
                surfaceId: widget.surfaceId,
                // Only a page that had loaded can be loaded again: a device
                // that cannot host it would fail the same way.
                onReload: _controller.gone ? _reload : null,
              ),
            ),
          ),
        ),
      ],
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
              icon: const Icon(Icons.refresh),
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

/// The line above the page: whether the canvas is in edit or read-only mode
/// and why, a brief note when something could not be saved, and the native
/// actions (add an image, share as an image).
class _CanvasBar extends StatelessWidget {
  const _CanvasBar({required this.session});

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
    final hasSelection = session.selectionIds.isNotEmpty;

    return Material(
      color: scheme.surfaceContainer,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: HermesSpacing.md,
              vertical: 2,
            ),
            child: Row(
              children: [
                Semantics(
                  liveRegion: true,
                  child: Container(
                    key: const Key('canvas-mode'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: readOnly
                          ? scheme.surfaceContainerHighest
                          : scheme.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          readOnly ? Icons.lock_outline : Icons.edit_outlined,
                          size: 14,
                          color: readOnly
                              ? tokens.muted
                              : scheme.onPrimaryContainer,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          readOnly
                              ? l10n.canvas_mode_read
                              : l10n.canvas_mode_edit,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: readOnly
                                ? tokens.muted
                                : scheme.onPrimaryContainer,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: HermesSpacing.sm),
                Expanded(
                  child: detail == null
                      ? const SizedBox.shrink()
                      : Text(
                          detail,
                          key: const Key('canvas-mode-detail'),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: tokens.muted,
                          ),
                        ),
                ),
                // The composer is behind a full-screen workspace: this
                // takes the owner back to it with the selection kept.
                if (hasSelection)
                  IconButton(
                    key: const Key('canvas-ask-selection'),
                    icon: const Icon(Icons.chat_bubble_outline),
                    tooltip: l10n.canvas_ask_selection,
                    onPressed: () =>
                        session.binding.askAboutSelection(session.surfaceId),
                  ),
                if (session.binding.pickImage != null)
                  IconButton(
                    key: const Key('canvas-add-image'),
                    icon: const Icon(Icons.add_photo_alternate_outlined),
                    tooltip: l10n.canvas_add_image,
                    onPressed: readOnly || !session.pageReady
                        ? null
                        : session.addImage,
                  ),
                IconButton(
                  key: const Key('canvas-share'),
                  icon: const Icon(Icons.ios_share),
                  tooltip: l10n.canvas_share,
                  onPressed: session.pageReady ? session.exportAndShare : null,
                ),
              ],
            ),
          ),
          if (noteText != null)
            Semantics(
              liveRegion: true,
              child: Container(
                key: const Key('canvas-note'),
                color: noteIsError
                    ? scheme.errorContainer
                    : scheme.secondaryContainer,
                padding: const EdgeInsets.only(left: HermesSpacing.md),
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
                      icon: const Icon(Icons.close, size: 18),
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
        ],
      ),
    );
  }
}
