import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:hermes_android/core/l10n/l10n.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../services/remote_files_client.dart';
import '../theme/hermes_theme.dart';
import '../utils/html_artifact_preview.dart';
import '../utils/media_tags.dart';
import 'html_artifact_preview.dart';
import 'user_image_thumbnail.dart';

/// Download a gateway path and hand it to the system share sheet. Shared by
/// [MediaArtifactCard] and inline `media-artifact://` markdown links.
Future<void> downloadAndShareMediaFile({
  required RemoteFilesDataSource Function() filesClient,
  required MediaTagRef ref,
}) async {
  final client = filesClient();
  final Uint8List bytes;
  try {
    bytes = (await client.download(ref.path)).bytes;
  } finally {
    if (client is RemoteFilesClient) client.close();
  }
  final dir = await getTemporaryDirectory();
  final stamp = DateTime.now().microsecondsSinceEpoch;
  final safe = ref.filename.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
  final file = File('${dir.path}/hermes-media-$stamp-$safe');
  await file.writeAsBytes(bytes, flush: true);
  await SharePlus.instance.share(
    ShareParams(subject: ref.filename, files: <XFile>[XFile(file.path)]),
  );
}

/// Hands a downloaded artifact to the share flow: [bytes] under [filename]
/// with [mimeType]. The default writes a temp file and opens the system
/// share sheet; tests inject a recorder.
typedef MediaShareHandler =
    Future<void> Function(Uint8List bytes, String filename, String? mimeType);

/// Renders one `MEDIA:` reference as a file card. The path is a
/// **gateway-host** path: bytes always come from the session's gateway
/// `fs/download` (never the local filesystem — a same-path local file on
/// the phone would be worse than a broken link).
class MediaArtifactCard extends StatefulWidget {
  final MediaTagRef ref;
  final RemoteFilesDataSource Function() filesClient;

  /// True when the containing message is final. HTML refs mount their
  /// sandboxed inline preview only then — a streaming `MEDIA:` path can
  /// still grow, and mounting early would render a partial document.
  final bool allowPreview;

  /// Injectable preview pane so widget tests can pump the card without a
  /// platform WebView. Defaults to [HtmlArtifactPreview].
  final Widget Function(Uint8List bytes)? previewBuilder;

  /// Test seam for the share flow; null uses the system share sheet.
  @visibleForTesting
  final MediaShareHandler? shareHandler;

  /// Draws a downloaded image as the rounded-square thumbnail of a photo the user
  /// attached ([UserImageThumbnail]) instead of the full-width surface. Tap
  /// still opens the uncropped viewer; long press keeps the file sheet.
  final bool userThumbnail;

  const MediaArtifactCard({
    super.key,
    required this.ref,
    required this.filesClient,
    this.allowPreview = false,
    this.previewBuilder,
    this.shareHandler,
    this.userThumbnail = false,
  });

  @override
  State<MediaArtifactCard> createState() => _MediaArtifactCardState();
}

class _MediaArtifactCardState extends State<MediaArtifactCard> {
  Uint8List? _bytes;
  Future<Uint8List?>? _inFlight;
  String? _error;
  int _downloadGeneration = 0;

  @override
  void initState() {
    super.initState();
    _maybeStartPreviewDownload();
  }

  @override
  void didUpdateWidget(MediaArtifactCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Unkeyed list recycling and streaming ref growth can re-point this
    // State at a different ref; stale bytes would land under the wrong
    // filename (wrong file shared, wrong image previewed).
    if (oldWidget.ref.path != widget.ref.path) {
      _downloadGeneration += 1;
      _bytes = null;
      _inFlight = null;
      _error = null;
      _maybeStartPreviewDownload();
    }
    // A streaming message completing flips allowPreview without a path
    // change — kick the preview download then too.
    if (!oldWidget.allowPreview && widget.allowPreview) {
      _maybeStartPreviewDownload();
    }
  }

  /// HTML refs download themselves once the message is final, so the
  /// preview can mount without a tap (bounded by [kMaxPreviewBytes]).
  /// Image refs auto-download on final messages too, so the inline
  /// [Image.memory] renders immediately — a download-then-wait card is
  /// worse than no card when the user is watching agent screenshots.
  void _maybeStartPreviewDownload() {
    if (widget.allowPreview && (isPreviewableHtmlRef(widget.ref) || _isImage)) {
      unawaited(_ensureBytes());
    }
  }

  /// Coalesces concurrent callers onto one download: a second tap while a
  /// fetch is in flight awaits the same future instead of getting null.
  Future<Uint8List?> _ensureBytes() {
    final cached = _bytes;
    if (cached != null) return Future.value(cached);
    final inFlight = _inFlight;
    if (inFlight != null) return inFlight;
    final generation = _downloadGeneration;
    final path = widget.ref.path;
    final future = _download(path, generation);
    _inFlight = future;
    future.whenComplete(() {
      if (!mounted ||
          generation != _downloadGeneration ||
          !identical(_inFlight, future)) {
        return;
      }
      setState(() => _inFlight = null);
    }).ignore();
    return future;
  }

  Future<Uint8List?> _download(String path, int generation) async {
    setState(() => _error = null);
    try {
      final client = widget.filesClient();
      final Uint8List bytes;
      try {
        bytes = (await client.download(path)).bytes;
      } finally {
        if (client is RemoteFilesClient) client.close();
      }
      if (!mounted ||
          generation != _downloadGeneration ||
          widget.ref.path != path) {
        return null;
      }
      setState(() => _bytes = bytes);
      return bytes;
    } catch (e) {
      if (mounted && generation == _downloadGeneration) {
        setState(() => _error = e.toString());
      }
      return null;
    }
  }

  Future<void> _saveAndShare() async {
    final bytes = await _ensureBytes();
    if (bytes == null || !mounted) return;
    final handler = widget.shareHandler;
    if (handler != null) {
      await handler(bytes, widget.ref.filename, _mime);
      return;
    }
    try {
      final dir = await getTemporaryDirectory();
      // Stale media shares from earlier taps are pruned here — the share
      // sheet gives no completion signal we can trust for deletion, so
      // the next share is the safe cleanup point (same pattern as
      // config_backup_io.dart). The unique stamp keeps two gateway paths
      // with the same basename from overwriting each other mid-share.
      try {
        for (final stale in dir.listSync().whereType<File>()) {
          if (stale.uri.pathSegments.last.startsWith('hermes-media-')) {
            try {
              stale.deleteSync();
            } catch (_) {
              // A file still held by an open share sheet stays; next round gets it.
            }
          }
        }
      } catch (_) {
        // Cleanup is best-effort; the share itself must not fail on it.
      }
      final stamp = DateTime.now().microsecondsSinceEpoch;
      final safe = widget.ref.filename.replaceAll(
        RegExp(r'[^A-Za-z0-9._-]'),
        '_',
      );
      final file = File('${dir.path}/hermes-media-$stamp-$safe');
      await file.writeAsBytes(bytes, flush: true);
      if (!mounted) return;
      await SharePlus.instance.share(
        ShareParams(
          subject: widget.ref.filename,
          files: <XFile>[XFile(file.path, mimeType: _mime)],
        ),
      );
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  Future<void> _showImagePreview() async {
    final bytes = await _ensureBytes();
    if (bytes == null || !mounted) return;
    await showRasterImageViewer(
      context,
      bytes: bytes,
      filename: widget.ref.filename,
      onDownload: () => unawaited(_saveAndShare()),
      onShare: () => unawaited(_saveAndShare()),
    );
  }

  static const _imageExts = [
    'png',
    'jpg',
    'jpeg',
    'gif',
    'webp',
    'bmp',
    'tiff',
  ];

  bool get _isImage => _imageExts.contains(widget.ref.extension);

  bool get _showPreview =>
      isPreviewableHtmlRef(widget.ref) &&
      shouldMountPreview(
        isFinal: widget.allowPreview,
        byteLength: _bytes?.length,
      );

  Widget _buildPreview(
    BuildContext context,
    Uint8List bytes, {
    bool fullscreen = false,
  }) {
    final builder = widget.previewBuilder;
    if (builder != null) return builder(bytes);
    return HtmlArtifactPreview(
      // The download generation bumps when the ref path changes, so a
      // re-pointed card never shows stale bytes under a new filename.
      key: ValueKey(
        'html-preview-${widget.ref.path}-$_downloadGeneration-${bytes.length}',
      ),
      bytes: bytes,
      backgroundColor: Theme.of(context).colorScheme.surface,
      // Fullscreen is the canvas viewport: pinch-zoom/pan enabled there.
      enableZoom: fullscreen,
    );
  }

  /// Fullscreen sandboxed preview — the "infinite canvas" viewport for
  /// canvas-style artifacts. Same sandbox as the in-bubble pane; only the
  /// zoom setting differs. Dismissed by the close button or system back.
  Future<void> _showFullscreenPreview() async {
    final bytes = await _ensureBytes();
    if (bytes == null || !mounted) return;
    final l10n = context.l10n;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        final scheme = Theme.of(dialogContext).colorScheme;
        return Dialog.fullscreen(
          backgroundColor: scheme.surface,
          // The toolbar has its own slot above the document: it never
          // covers the page or takes its taps.
          child: Column(
            children: [
              _HtmlFullscreenToolbar(
                filename: widget.ref.filename,
                closeTooltip: l10n.media_card_close_preview,
                onClose: () => Navigator.of(dialogContext).pop(),
                onDownload: () => unawaited(_saveAndShare()),
                onShare: () => unawaited(_saveAndShare()),
              ),
              Expanded(
                child: SafeArea(
                  top: false,
                  child: KeyedSubtree(
                    key: const Key('media-card-fullscreen-document'),
                    child: _buildPreview(
                      dialogContext,
                      bytes,
                      fullscreen: true,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  static double _safeWindowHeight(BuildContext context) {
    final media = MediaQuery.of(context);
    return media.size.height - media.padding.top - media.padding.bottom;
  }

  /// Filename, Download and Share for a chromeless surface (design D7).
  Future<void> _showActionsSheet() async {
    final l10n = context.l10n;
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(
                widget.ref.filename,
                key: const Key('media-card-menu-title'),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(sheetContext).textTheme.titleMedium,
              ),
            ),
            ListTile(
              key: const Key('media-card-menu-download'),
              leading: const Icon(Icons.download_outlined),
              title: Text(l10n.media_card_download),
              onTap: () => Navigator.of(sheetContext).pop('download'),
            ),
            ListTile(
              key: const Key('media-card-menu-share'),
              leading: const Icon(Icons.share_outlined),
              title: Text(l10n.media_card_share),
              onTap: () => Navigator.of(sheetContext).pop('share'),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (action != null && mounted) await _saveAndShare();
  }

  String? get _mime {
    switch (widget.ref.extension) {
      case 'png':
        return 'image/png';
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'gif':
        return 'image/gif';
      case 'webp':
        return 'image/webp';
      case 'svg':
        return 'image/svg+xml';
      case 'mp4':
        return 'video/mp4';
      case 'mov':
        return 'video/quicktime';
      case 'webm':
        return 'video/webm';
      case 'mp3':
        return 'audio/mpeg';
      case 'wav':
        return 'audio/wav';
      case 'ogg':
        return 'audio/ogg';
      case 'm4a':
        return 'audio/mp4';
      case 'pdf':
        return 'application/pdf';
      case 'apk':
        return 'application/vnd.android.package-archive';
      case 'json':
        return 'application/json';
      case 'csv':
        return 'text/csv';
      case 'txt':
      case 'md':
        return 'text/plain';
      case 'html':
      case 'htm':
        return 'text/html';
      default:
        return null;
    }
  }

  IconData get _icon {
    switch (widget.ref.extension) {
      case 'png':
      case 'jpg':
      case 'jpeg':
      case 'gif':
      case 'webp':
      case 'bmp':
      case 'tiff':
      case 'svg':
        return Icons.image_outlined;
      case 'mp4':
      case 'mov':
      case 'avi':
      case 'mkv':
      case 'webm':
      case '3gp':
        return Icons.movie_outlined;
      case 'mp3':
      case 'm2a':
      case 'wav':
      case 'ogg':
      case 'opus':
      case 'm4a':
      case 'flac':
        return Icons.audio_file_outlined;
      case 'pdf':
        return Icons.picture_as_pdf_outlined;
      case 'apk':
      case 'ipa':
        return Icons.android;
      default:
        return Icons.insert_drive_file_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bytes = _bytes;
    if (bytes != null && _showPreview) {
      return _buildChromeless(
        context,
        surface: KeyedSubtree(
          key: Key('media-card-preview-${widget.ref.path}'),
          child: LayoutBuilder(
            builder: (context, constraints) => SizedBox(
              height: htmlPreviewHeight(
                width: constraints.maxWidth,
                safeWindowHeight: _safeWindowHeight(context),
              ),
              child: _buildPreview(context, bytes),
            ),
          ),
        ),
        onExpand: () => unawaited(_showFullscreenPreview()),
      );
    }
    if (bytes != null && _isImage && widget.userThumbnail) {
      final l10n = context.l10n;
      return Semantics(
        key: Key('media-card-${widget.ref.path}'),
        container: true,
        customSemanticsActions: {
          CustomSemanticsAction(label: l10n.media_card_download): () =>
              unawaited(_saveAndShare()),
          CustomSemanticsAction(label: l10n.media_card_share): () =>
              unawaited(_saveAndShare()),
        },
        child: UserImageThumbnail(
          key: Key('media-card-image-${widget.ref.path}'),
          image: ResizeImage(MemoryImage(bytes), width: 1080),
          semanticLabel: l10n.user_image_open,
          onTap: () => unawaited(_showImagePreview()),
          onLongPress: () => unawaited(_showActionsSheet()),
        ),
      );
    }
    if (bytes != null && _isImage) {
      return _buildChromeless(
        context,
        surface: GestureDetector(
          key: Key('media-card-image-${widget.ref.path}'),
          onTap: _showImagePreview,
          // Decode near-thumbnail resolution: a full-res photo decoded for
          // a ~208dp slot is tens of MB of RGBA per card.
          child: Image.memory(bytes, fit: BoxFit.cover, cacheWidth: 1080),
        ),
        onExpand: () => unawaited(_showImagePreview()),
      );
    }
    return _buildFileCard(context);
  }

  /// A mounted HTML preview or a downloaded image sits in the transcript as
  /// a rounded surface with one floating expand button and no frame;
  /// filename, download and share live in the long-press sheet and the
  /// fullscreen top bar (design D7).
  Widget _buildChromeless(
    BuildContext context, {
    required Widget surface,
    required VoidCallback onExpand,
  }) {
    final l10n = context.l10n;
    return Material(
      type: MaterialType.transparency,
      child: Padding(
        key: Key('media-card-${widget.ref.path}'),
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Semantics(
          container: true,
          label: widget.ref.filename,
          customSemanticsActions: {
            CustomSemanticsAction(label: l10n.media_card_download): () =>
                unawaited(_saveAndShare()),
            CustomSemanticsAction(label: l10n.media_card_share): () =>
                unawaited(_saveAndShare()),
          },
          child: GestureDetector(
            onLongPress: () => unawaited(_showActionsSheet()),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(HermesRadius.xl),
              child: Stack(
                children: [
                  // Fills the bubble width; images keep their own aspect.
                  SizedBox(width: double.infinity, child: surface),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: IconButton.filledTonal(
                      key: const Key('media-card-maximize'),
                      tooltip: l10n.media_card_maximize,
                      icon: const Icon(Icons.fullscreen),
                      onPressed: onExpand,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The bordered file card: every artifact that is neither a mounted HTML
  /// preview nor a downloaded image, including both while their bytes are
  /// not shown yet (streaming, downloading, failed, oversize).
  Widget _buildFileCard(BuildContext context) {
    final theme = Theme.of(context);
    final isImage = _isImage;
    final l10n = context.l10n;
    final loading = _inFlight != null;

    return Material(
      // The chat bubble paints its background on a plain Container; without
      // its own Material the card's ListTile ink would paint underneath it.
      type: MaterialType.transparency,
      child: Container(
        key: Key('media-card-${widget.ref.path}'),
        margin: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: theme.colorScheme.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          dense: true,
          leading: loading
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Icon(_icon, color: theme.colorScheme.primary),
          title: Text(
            widget.ref.filename,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: _error != null
              ? Text(_error!, maxLines: 2, overflow: TextOverflow.ellipsis)
              : Text(
                  _bytes == null ? l10n.media_card_tap_to_download : '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
          trailing: IconButton(
            key: Key('media-card-download-${widget.ref.path}'),
            tooltip: l10n.media_card_download,
            icon: const Icon(Icons.download_outlined),
            onPressed: loading ? null : () => unawaited(_saveAndShare()),
          ),
          onTap: loading
              ? null
              : (isImage
                    ? _showImagePreview
                    : () => unawaited(_saveAndShare())),
        ),
      ),
    );
  }
}

/// The height of an inline HTML preview [width] wide: a 9:8 ratio with a
/// 240dp floor, capped at 40% of the safe window height. The cap wins over
/// the floor on short or landscape windows.
double htmlPreviewHeight({
  required double width,
  required double safeWindowHeight,
}) {
  final natural = width * 8 / 9;
  final floored = natural < 240 ? 240.0 : natural;
  final cap = safeWindowHeight * 0.4;
  return floored < cap ? floored : cap;
}

/// The fullscreen HTML viewer's own compact toolbar: a tonal Material bar
/// in the safe area above the document, holding Close, the filename,
/// Download and Share. Raster images keep [_FullscreenTopBar].
class _HtmlFullscreenToolbar extends StatelessWidget {
  const _HtmlFullscreenToolbar({
    required this.filename,
    required this.closeTooltip,
    required this.onClose,
    required this.onDownload,
    required this.onShare,
  });

  final String filename;
  final String closeTooltip;
  final VoidCallback onClose;
  final VoidCallback onDownload;
  final VoidCallback onShare;

  static const toolbarKey = Key('media-card-html-toolbar');

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Material(
      key: toolbarKey,
      color: scheme.surfaceContainer,
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 56,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              children: [
                IconButton(
                  key: const Key('media-card-close-preview'),
                  tooltip: closeTooltip,
                  icon: const Icon(Icons.close),
                  onPressed: onClose,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    filename,
                    key: const Key('media-card-fullscreen-title'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: scheme.onSurface,
                    ),
                  ),
                ),
                IconButton(
                  key: const Key('media-card-fullscreen-download'),
                  tooltip: l10n.media_card_download,
                  icon: const Icon(Icons.download_outlined),
                  onPressed: onDownload,
                ),
                IconButton(
                  key: const Key('media-card-open-external'),
                  tooltip: l10n.media_card_share,
                  icon: const Icon(Icons.share_outlined),
                  onPressed: onShare,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The shared top bar over a black fullscreen viewer: close, the filename,
/// download and share (design D7). Flutter chrome above the canvas, never
/// page content.
class _FullscreenTopBar extends StatelessWidget {
  const _FullscreenTopBar({
    required this.filename,
    required this.closeTooltip,
    required this.onClose,
    this.onDownload,
    this.onShare,
  });

  final String filename;
  final String closeTooltip;
  final VoidCallback onClose;
  final VoidCallback? onDownload;
  final VoidCallback? onShare;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // White on the black viewer in every theme, like Photos.
    const ink = Colors.white; // allow-hardcoded-color
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.45), // allow-hardcoded-color
        ),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            child: Row(
              children: [
                IconButton(
                  key: const Key('media-card-close-preview'),
                  tooltip: closeTooltip,
                  icon: const Icon(Icons.close, color: ink),
                  onPressed: onClose,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    filename,
                    key: const Key('media-card-fullscreen-title'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(
                      context,
                    ).textTheme.titleMedium?.copyWith(color: ink),
                  ),
                ),
                if (onDownload != null)
                  IconButton(
                    key: const Key('media-card-fullscreen-download'),
                    tooltip: l10n.media_card_download,
                    icon: const Icon(Icons.download_outlined, color: ink),
                    onPressed: onDownload,
                  ),
                if (onShare != null)
                  IconButton(
                    key: const Key('media-card-open-external'),
                    tooltip: l10n.media_card_share,
                    icon: const Icon(Icons.share_outlined, color: ink),
                    onPressed: onShare,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The black fullscreen raster viewer: the whole, uncropped image with
/// pinch zoom, under the shared top bar. [onDownload] and [onShare] add
/// those actions when the image is a file the user can save.
Future<void> showRasterImageViewer(
  BuildContext context, {
  required Uint8List bytes,
  String filename = '',
  VoidCallback? onDownload,
  VoidCallback? onShare,
}) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => Dialog.fullscreen(
      // A media viewer stays black in every theme, like Photos.
      backgroundColor: Colors.black, // allow-hardcoded-color
      child: Stack(
        children: [
          Positioned.fill(
            child: InteractiveViewer(
              maxScale: 8,
              child: Center(
                child: Image.memory(
                  bytes,
                  key: const Key('media-image-viewer-image'),
                ),
              ),
            ),
          ),
          _FullscreenTopBar(
            filename: filename,
            closeTooltip: dialogContext.l10n.media_card_close_preview,
            onClose: () => Navigator.of(dialogContext).pop(),
            onDownload: onDownload,
            onShare: onShare,
          ),
        ],
      ),
    ),
  );
}
