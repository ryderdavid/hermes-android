import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';

import '../services/remote_files_client.dart';
import '../utils/chat_inline_images.dart';
import '../utils/media_tags.dart';
import 'media_artifact_card.dart';
import 'user_image_thumbnail.dart';

/// Pixels for one structured image part. Data URLs use [Image.memory].
/// Gateway paths reuse [MediaArtifactCard]. Anything else is the short
/// text fallback — never a new network image loader.
///
/// [onLongPress] applies to the drawn raster (or its text fallback) only. A
/// gateway path renders a [MediaArtifactCard], which keeps its own long-press
/// Download/Share sheet.
///
/// With [userAuthored] (an image the user attached to their own message)
/// the raster is a rounded-square thumbnail ([UserImageThumbnail]) whose tap opens
/// the uncropped original. Assistant images keep the full-width rendering.
/// [inRun] marks a tile inside a [SentImageWrap] run.
class ChatInlineImageView extends StatefulWidget {
  const ChatInlineImageView({
    super.key,
    required this.image,
    this.filesClient,
    this.allowPreview = true,
    this.onLongPress,
    this.userAuthored = false,
    this.inRun = false,
  });

  final ChatInlineImage image;
  final RemoteFilesDataSource Function()? filesClient;
  final bool allowPreview;
  final VoidCallback? onLongPress;
  final bool userAuthored;

  /// Drawn as one tile of a [SentImageWrap] run: the run owns the spacing,
  /// so a user thumbnail drops its own vertical padding.
  final bool inRun;

  @override
  State<ChatInlineImageView> createState() => _ChatInlineImageViewState();
}

class _ChatInlineImageViewState extends State<ChatInlineImageView> {
  MemoryImage? _memory;

  @override
  void initState() {
    super.initState();
    _read();
  }

  @override
  void didUpdateWidget(ChatInlineImageView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.image.url != widget.image.url ||
        oldWidget.image.kind != widget.image.kind) {
      _read();
    }
  }

  void _read() {
    _memory = null;
    if (widget.image.kind != ChatInlineImageKind.dataRaster) return;
    final bytes = decodeRasterDataUrl(widget.image.url);
    if (bytes == null) return;
    _memory = MemoryImage(bytes);
  }

  @override
  Widget build(BuildContext context) {
    final image = widget.image;
    if (image.kind == ChatInlineImageKind.gatewayPath &&
        image.gatewayPath != null &&
        widget.filesClient != null) {
      return MediaArtifactCard(
        ref: MediaTagRef(path: image.gatewayPath!),
        filesClient: widget.filesClient!,
        allowPreview: widget.allowPreview,
        userThumbnail: widget.userAuthored,
        userThumbnailPadded: !widget.inRun,
      );
    }
    final memory = _memory;
    if (memory == null) return _pressable(const ChatInlineImageFallback());
    if (widget.userAuthored) {
      return UserImageThumbnail(
        image: ResizeImage(memory, width: 1080),
        imageKey: const Key('chat-inline-image'),
        pressKey: const Key('chat-inline-image-press'),
        semanticLabel: context.l10n.user_image_open,
        padded: !widget.inRun,
        onTap: () =>
            unawaited(showRasterImageViewer(context, bytes: memory.bytes)),
        onLongPress: widget.onLongPress,
      );
    }
    return _pressable(
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 320),
          child: Image(
            key: const Key('chat-inline-image'),
            image: ResizeImage(memory, width: 1080),
            fit: BoxFit.contain,
            gaplessPlayback: true,
            semanticLabel: 'Image',
            errorBuilder: (_, _, _) => const ChatInlineImageFallback(),
          ),
        ),
      ),
    );
  }

  Widget _pressable(Widget child) {
    final onLongPress = widget.onLongPress;
    if (onLongPress == null) return child;
    return GestureDetector(
      key: const Key('chat-inline-image-press'),
      onLongPress: onLongPress,
      child: child,
    );
  }
}

class ChatInlineImageFallback extends StatelessWidget {
  const ChatInlineImageFallback({super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      chatInlineImageFallback,
      key: const Key('chat-inline-image-fallback'),
    );
  }
}
