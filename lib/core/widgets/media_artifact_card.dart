import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:hermes_android/core/l10n/l10n.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../artifacts/chat_visual_scope.dart';
import '../artifacts/design_artifact.dart';
import '../artifacts/html_poster.dart';
import '../services/remote_files_client.dart';
import '../theme/hermes_theme.dart';
import '../utils/html_artifact_preview.dart';
import '../utils/media_tags.dart';
import 'html_artifact_preview.dart';
import 'user_image_thumbnail.dart';
import '../expressive/loading.dart';
import '../expressive/spring_widgets.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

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

  /// True when the containing message is final. HTML refs show their
  /// poster only then — a streaming `MEDIA:` path can still grow, and
  /// capturing early would draw a partial document.
  final bool allowPreview;

  /// Injectable live view so widget tests can open the fullscreen dialog
  /// without a platform WebView. Defaults to [HtmlArtifactPreview]. The
  /// transcript itself never shows a live view, only a poster.
  final Widget Function(Uint8List bytes)? previewBuilder;

  /// Test seam for posters; null uses [HtmlPosterService.instance].
  @visibleForTesting
  final HtmlPosterService? posterService;

  /// Test seam for the share flow; null uses the system share sheet.
  @visibleForTesting
  final MediaShareHandler? shareHandler;

  /// Draws a downloaded image as the rounded-square thumbnail of a photo the user
  /// attached ([UserImageThumbnail]) instead of the full-width surface. Tap
  /// still opens the uncropped viewer; long press keeps the file sheet.
  final bool userThumbnail;

  /// Whether a [userThumbnail] tile keeps its own vertical padding; false
  /// inside a sent-image run, which spaces its tiles itself.
  final bool userThumbnailPadded;

  const MediaArtifactCard({
    super.key,
    required this.ref,
    required this.filesClient,
    this.allowPreview = false,
    this.previewBuilder,
    this.posterService,
    this.shareHandler,
    this.userThumbnail = false,
    this.userThumbnailPadded = true,
  });

  @override
  State<MediaArtifactCard> createState() => _MediaArtifactCardState();
}

class _MediaArtifactCardState extends State<MediaArtifactCard> {
  Uint8List? _bytes;
  Future<Uint8List?>? _inFlight;
  String? _error;
  int _downloadGeneration = 0;

  /// The poster of the downloaded HTML: which one is shown or asked for,
  /// its PNG once found, and whether its capture failed (the card then
  /// shows the plain file card, which still expands to the live view).
  String? _contentHash;
  HtmlPosterKey? _posterKey;
  Uint8List? _poster;
  bool _posterFailed = false;

  HtmlPosterService get _posters =>
      widget.posterService ?? HtmlPosterService.instance;

  /// Identity from the `MEDIA:` path (design D4), parsed once per path.
  DesignArtifactRef? _pathDesignRef;
  String? _pathDesignRefFor;

  /// What the downloaded document's head says, once its bytes are here.
  DesignArtifactMetaResult? _meta;

  DesignArtifactRef? get _pathDesign {
    if (_pathDesignRefFor != widget.ref.path) {
      _pathDesignRefFor = widget.ref.path;
      _pathDesignRef = isPreviewableHtmlRef(widget.ref)
          ? DesignArtifactRef.fromPath(widget.ref.path)
          : null;
    }
    return _pathDesignRef;
  }

  /// The revision this card shows, or `null` for an ordinary card: the path
  /// must follow D4, and a loaded head meta that is malformed or names a
  /// different revision demotes the card to an ordinary HTML card.
  DesignArtifactRef? get _design {
    final ref = _pathDesign;
    if (ref == null) return null;
    return switch (_meta) {
      DesignArtifactMetaInvalid() => null,
      DesignArtifactMetaFound(:final meta) when !meta.agreesWith(ref) => null,
      _ => ref,
    };
  }

  DesignArtifactMeta? get _loadedMeta => switch (_meta) {
    DesignArtifactMetaFound(:final meta) => meta,
    _ => null,
  };

  /// The artifact's title: the meta title, otherwise the slug.
  String _designTitle(DesignArtifactRef ref) {
    final title = _loadedMeta?.title.trim() ?? '';
    return title.isNotEmpty ? title : ref.slug;
  }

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
      _meta = null;
      _contentHash = null;
      _posterKey = null;
      _poster = null;
      _posterFailed = false;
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
  /// poster can show without a tap (bounded by [kMaxPreviewBytes]).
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
      setState(() {
        _bytes = bytes;
        _meta = _pathDesign == null ? null : parseDesignArtifactMeta(bytes);
      });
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

  /// The live view of the dialog below: the only place outside a chat's
  /// full view where the document runs (P2).
  Widget _buildLiveView(BuildContext context, Uint8List bytes) {
    final builder =
        widget.previewBuilder ??
        ChatVisualScope.maybeOf(context)?.previewBuilder;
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
      enableZoom: true,
    );
  }

  /// Fullscreen sandboxed live view — the "infinite canvas" viewport for
  /// canvas-style artifacts, with the poster's sandbox and policy. Its
  /// WebView goes when the close button or system back dismisses it.
  Future<void> _showFullscreenPreview() async {
    // In a chat, full view is the chat's workspace with its composer
    // (design D11, R4); the card's own dialog remains for other hosts.
    final scope = ChatVisualScope.maybeOf(context);
    if (scope != null) {
      scope.openFullView(widget.ref, _design, context);
      return;
    }
    final bytes = await _ensureBytes();
    if (bytes == null || !mounted) return;
    final l10n = context.l10n;
    await showDialog<void>(
      context: context,
      animationStyle: reducedMotionRouteStyle(context),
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
                    child: _buildLiveView(dialogContext, bytes),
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

  /// Filename, Download and Share for a chromeless surface (design D7). A
  /// versioned artifact in a chat also offers Open in full view: a
  /// content-height revision that fits inline has no maximize button, and
  /// this is its explicit route to full view with the composer (D11).
  Future<void> _showActionsSheet() async {
    final l10n = context.l10n;
    final scope = ChatVisualScope.maybeOf(context);
    final design = _design;
    final revisions = design == null || scope == null
        ? const <DesignArtifactRef>[]
        : scope.history.revisionsOf(design);
    final head = design == null || scope == null
        ? null
        : scope.history.headOf(design);
    DesignArtifactRef? chosenRevision;
    final action = await showMediaActionsSheet(
      context,
      filename: widget.ref.filename,
      offerFullView: design != null,
      extraBuilder: design == null || revisions.length <= 1
          ? null
          : (sheetContext) => [
              const Divider(),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 4),
                child: Text(
                  l10n.design_artifact_revisions,
                  key: const Key('media-card-menu-revisions'),
                  style: Theme.of(sheetContext).textTheme.labelLarge,
                ),
              ),
              if (_loadedMeta?.parentN case final int parent)
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 4),
                  child: Text(
                    l10n.design_artifact_based_on(parent),
                    key: const Key('media-card-menu-based-on'),
                    style: Theme.of(sheetContext).textTheme.bodySmall,
                  ),
                ),
              for (final revision in revisions.reversed)
                ListTile(
                  key: Key('media-card-menu-revision-${revision.n}'),
                  leading: Icon(
                    revision.n == design.n
                        ? HermesIcons.radioButtonCheckedFill
                        : HermesIcons.history,
                  ),
                  title: Text(l10n.design_artifact_revision(revision.n)),
                  subtitle: Text(
                    revision.n == design.n
                        ? l10n.design_artifact_current
                        : (revision.n == head?.n
                              ? l10n.design_artifact_latest
                              : l10n.design_artifact_superseded),
                  ),
                  enabled: revision.n != design.n,
                  onTap: () {
                    chosenRevision = revision;
                    Navigator.of(sheetContext).pop(MediaSheetAction.revision);
                  },
                ),
            ],
    );
    if (!mounted || action == null) return;
    switch (action) {
      case MediaSheetAction.revision:
        final target = chosenRevision;
        if (target != null) scope?.openRevision(target);
      case MediaSheetAction.openFullView:
        await _showFullscreenPreview();
      case MediaSheetAction.download:
      case MediaSheetAction.share:
        await _saveAndShare();
    }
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
        return HermesIcons.image;
      case 'mp4':
      case 'mov':
      case 'avi':
      case 'mkv':
      case 'webm':
      case '3gp':
        return HermesIcons.movie;
      case 'mp3':
      case 'm2a':
      case 'wav':
      case 'ogg':
      case 'opus':
      case 'm4a':
      case 'flac':
        return HermesIcons.audioFile;
      case 'pdf':
        return HermesIcons.pictureAsPdf;
      case 'apk':
      case 'ipa':
        return HermesIcons.android;
      default:
        return HermesIcons.insertDriveFile;
    }
  }

  @override
  Widget build(BuildContext context) {
    final scope = ChatVisualScope.maybeOf(context);
    final design = _design;
    final card = _buildCard(context, scope, design);
    if (scope == null || design == null) return card;
    return VisibleSubjectRegistration(
      registry: scope.registry,
      path: widget.ref.path,
      referent: () {
        // Re-read at snapshot time: the head can change after build.
        final current = _design;
        if (current == null) return null;
        final latest =
            ChatVisualScope.maybeOf(context)?.history ?? scope.history;
        return ArtifactReferent(current, isHead: latest.isHead(current));
      },
      child: card,
    );
  }

  /// "Revision 2 · Superseded" for a durable artifact card (D6), from the
  /// path alone so it holds offline and before the file is loaded.
  Widget? _revisionCaption(
    BuildContext context,
    ChatVisualScope? scope,
    DesignArtifactRef? design,
  ) {
    if (design == null) return null;
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final superseded = scope != null && !scope.history.isHead(design);
    return Padding(
      key: Key('media-card-revision-${widget.ref.path}'),
      padding: const EdgeInsets.fromLTRB(4, 6, 4, 0),
      child: Wrap(
        spacing: 8,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            _designTitle(design),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelLarge,
          ),
          Text(
            l10n.design_artifact_revision(design.n),
            key: const Key('media-card-revision-label'),
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          if (superseded)
            DecoratedBox(
              key: const Key('media-card-superseded'),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(HermesRadius.sm),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                child: Text(
                  l10n.design_artifact_superseded,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  String? _designSemantics(
    BuildContext context,
    ChatVisualScope? scope,
    DesignArtifactRef? design,
  ) {
    if (design == null) return null;
    final l10n = context.l10n;
    final superseded = scope != null && !scope.history.isHead(design);
    return superseded
        ? l10n.design_artifact_card_semantics_superseded(
            _designTitle(design),
            design.n,
          )
        : l10n.design_artifact_card_semantics(_designTitle(design), design.n);
  }

  Widget _buildCard(
    BuildContext context,
    ChatVisualScope? scope,
    DesignArtifactRef? design,
  ) {
    final bytes = _bytes;
    if (bytes != null && _showPreview && !_posterFailed) {
      return LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final height = htmlPreviewHeight(
            width: width,
            safeWindowHeight: _safeWindowHeight(context),
          );
          final poster = _posterFor(context, bytes, width);
          return _buildChromeless(
            context,
            // The poster's full height is reserved before it is ready, so
            // the transcript does not move when it appears.
            surface: GestureDetector(
              key: Key('media-card-preview-${widget.ref.path}'),
              onTap: () => unawaited(_showFullscreenPreview()),
              child: SizedBox(
                height: height,
                child: poster != null
                    ? Image.memory(
                        poster,
                        key: Key('media-card-poster-${widget.ref.path}'),
                        fit: BoxFit.cover,
                        alignment: Alignment.topCenter,
                        gaplessPlayback: true,
                        width: double.infinity,
                        height: height,
                      )
                    : ColoredBox(
                        key: Key(
                          'media-card-poster-pending-${widget.ref.path}',
                        ),
                        color: Theme.of(
                          context,
                        ).colorScheme.surfaceContainerHigh,
                        child: const Center(
                          child: ExpressiveLoadingIndicator(),
                        ),
                      ),
              ),
            ),
            onExpand: () => unawaited(_showFullscreenPreview()),
            caption: _revisionCaption(context, scope, design),
            semanticsLabel: _designSemantics(context, scope, design),
          );
        },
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
          padded: widget.userThumbnailPadded,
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
    return _buildFileCard(
      context,
      caption: _revisionCaption(context, scope, design),
      semanticsLabel: _designSemantics(context, scope, design),
    );
  }

  /// The poster for this card at [width] in the current appearance, or
  /// null while it is found or captured. Asking happens after the frame:
  /// a poster already in memory shows at once, and a failed capture
  /// switches the card to the plain file card.
  Uint8List? _posterFor(BuildContext context, Uint8List bytes, double width) {
    final bucket = posterWidthBucket(width);
    final key = HtmlPosterKey(
      contentHash: _contentHash ??= posterContentHash(bytes),
      width: bucket.round(),
      pixelRatio: (MediaQuery.devicePixelRatioOf(context) * 100).round(),
      scheme: ArtifactColorScheme.fromBrightness(Theme.of(context).brightness),
    );
    if (key == _posterKey) return _poster;
    _posterKey = key;
    final posters = _posters;
    final cached = posters.peek(key);
    if (cached != null) return _poster = cached;
    // A theme switch shows nothing stale: the other poster or the wait.
    _poster = null;
    final generation = _downloadGeneration;
    bool current() =>
        mounted && _posterKey == key && _downloadGeneration == generation;
    final safeWindowHeight = _safeWindowHeight(context);
    final background = Theme.of(context).colorScheme.surface;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!current()) return;
      unawaited(
        posters
            .poster(
              key,
              wanted: current,
              request: () => HtmlPosterRequest(
                html: serveArtifactHtml(decodeArtifactHtml(bytes), key.scheme),
                width: bucket,
                height: htmlPreviewHeight(
                  width: bucket,
                  safeWindowHeight: safeWindowHeight,
                ),
                background: background,
              ),
            )
            .then((png) {
              if (!current()) return;
              setState(() {
                _poster = png;
                _posterFailed = png == null;
              });
            }),
      );
    });
    return null;
  }

  /// A poster of an HTML artifact or a downloaded image sits in the transcript as
  /// a rounded surface with an optional floating expand button and no frame;
  /// filename, download and share live in the long-press sheet and the
  /// fullscreen top bar (design D7).
  Widget _buildChromeless(
    BuildContext context, {
    required Widget surface,
    required VoidCallback? onExpand,
    Widget? caption,
    String? semanticsLabel,
  }) {
    final l10n = context.l10n;
    return Material(
      type: MaterialType.transparency,
      child: Padding(
        key: Key('media-card-${widget.ref.path}'),
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Semantics(
          container: true,
          label: semanticsLabel ?? widget.ref.filename,
          customSemanticsActions: {
            CustomSemanticsAction(label: l10n.media_card_download): () =>
                unawaited(_saveAndShare()),
            CustomSemanticsAction(label: l10n.media_card_share): () =>
                unawaited(_saveAndShare()),
            // A versioned artifact always has a route to full view, even
            // when it fits inline and shows no maximize button.
            if (_design != null)
              CustomSemanticsAction(
                label: l10n.design_artifact_open_full_view,
              ): () =>
                  unawaited(_showFullscreenPreview()),
          },
          child: GestureDetector(
            onLongPress: () => unawaited(_showActionsSheet()),
            child: _withCaption(
              caption,
              ClipRRect(
                borderRadius: BorderRadius.circular(HermesRadius.xl),
                child: Stack(
                  children: [
                    // Fills the bubble width; images keep their own aspect.
                    SizedBox(width: double.infinity, child: surface),
                    if (onExpand != null)
                      Positioned(
                        top: 8,
                        right: 8,
                        child: IconButton.filledTonal(
                          key: const Key('media-card-maximize'),
                          tooltip: l10n.media_card_maximize,
                          icon: const Icon(HermesIcons.fullscreen),
                          onPressed: onExpand,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _withCaption(Widget? caption, Widget child) {
    if (caption == null) return child;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [child, caption],
    );
  }

  /// The bordered file card: every artifact that is neither an HTML poster
  /// nor a downloaded image, including both while their bytes are not shown
  /// yet (streaming, downloading, failed, oversize, poster capture failed).
  Widget _buildFileCard(
    BuildContext context, {
    Widget? caption,
    String? semanticsLabel,
  }) {
    final theme = Theme.of(context);
    final isImage = _isImage;
    final l10n = context.l10n;
    final loading = _inFlight != null;
    // An HTML artifact whose poster could not be captured still opens live.
    final expandable = _showPreview && _posterFailed;
    final download = IconButton(
      key: Key('media-card-download-${widget.ref.path}'),
      tooltip: l10n.media_card_download,
      icon: const Icon(HermesIcons.download),
      onPressed: loading ? null : () => unawaited(_saveAndShare()),
    );

    final card = Material(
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
                  child: ExpressiveLoadingIndicator(contained: false),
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
          trailing: expandable
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    download,
                    IconButton(
                      key: const Key('media-card-maximize'),
                      tooltip: l10n.media_card_maximize,
                      icon: const Icon(HermesIcons.fullscreen),
                      onPressed: () => unawaited(_showFullscreenPreview()),
                    ),
                  ],
                )
              : download,
          onTap: loading
              ? null
              : (expandable
                    ? () => unawaited(_showFullscreenPreview())
                    : isImage
                    ? _showImagePreview
                    : () => unawaited(_saveAndShare())),
          // A revision card keeps its actions sheet (revisions, Download,
          // Share) while its file is not shown, offline included (D6).
          onLongPress: caption == null
              ? null
              : () => unawaited(_showActionsSheet()),
        ),
      ),
    );
    if (caption == null) return card;
    // A revision card whose file is not shown (offline, never downloaded,
    // unavailable) still says which revision it is (D6).
    return Semantics(
      container: true,
      label: semanticsLabel,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [card, caption],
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
                  icon: const Icon(HermesIcons.close),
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
                  icon: const Icon(HermesIcons.download),
                  onPressed: onDownload,
                ),
                IconButton(
                  key: const Key('media-card-open-external'),
                  tooltip: l10n.media_card_share,
                  icon: const Icon(HermesIcons.share),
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
                  icon: const Icon(HermesIcons.close, color: ink),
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
                    icon: const Icon(HermesIcons.download, color: ink),
                    onPressed: onDownload,
                  ),
                if (onShare != null)
                  IconButton(
                    key: const Key('media-card-open-external'),
                    tooltip: l10n.media_card_share,
                    icon: const Icon(HermesIcons.share, color: ink),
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
    animationStyle: reducedMotionRouteStyle(context),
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

/// What the artifact actions sheet was closed with.
enum MediaSheetAction { download, share, openFullView, revision }

/// The artifact actions sheet (design D7): the filename, Download and
/// Share, and, when [offerFullView], Open in full view. [extraBuilder] adds
/// rows below them (a card's revisions); they close the sheet with
/// [MediaSheetAction.revision]. The card's long-press and full view's title
/// both open it, so file actions sit in one place instead of in permanent
/// buttons.
Future<MediaSheetAction?> showMediaActionsSheet(
  BuildContext context, {
  required String filename,
  bool offerFullView = false,
  List<Widget> Function(BuildContext sheetContext)? extraBuilder,
}) {
  final l10n = context.l10n;
  return showModalBottomSheet<MediaSheetAction>(
    context: context,
    sheetAnimationStyle: reducedMotionRouteStyle(context),
    showDragHandle: true,
    builder: (sheetContext) => SafeArea(
      // A revision list can be taller than the sheet on short or large
      // text screens; it scrolls instead of overflowing.
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(
                filename,
                key: const Key('media-card-menu-title'),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(sheetContext).textTheme.titleMedium,
              ),
            ),
            if (offerFullView)
              ListTile(
                key: const Key('media-card-menu-open-full-view'),
                leading: const Icon(HermesIcons.fullscreen),
                title: Text(l10n.design_artifact_open_full_view),
                onTap: () => Navigator.of(
                  sheetContext,
                ).pop(MediaSheetAction.openFullView),
              ),
            ListTile(
              key: const Key('media-card-menu-download'),
              leading: const Icon(HermesIcons.download),
              title: Text(l10n.media_card_download),
              onTap: () =>
                  Navigator.of(sheetContext).pop(MediaSheetAction.download),
            ),
            ListTile(
              key: const Key('media-card-menu-share'),
              leading: const Icon(HermesIcons.share),
              title: Text(l10n.media_card_share),
              onTap: () =>
                  Navigator.of(sheetContext).pop(MediaSheetAction.share),
            ),
            ...?extraBuilder?.call(sheetContext),
            const SizedBox(height: 8),
          ],
        ),
      ),
    ),
  );
}
