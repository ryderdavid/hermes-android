import 'dart:convert';
import 'dart:typed_data';

import 'package:a2ui_core/a2ui_core.dart' show ComponentNode;
import 'package:a2ui_flutter/a2ui_flutter.dart';
import 'package:a2ui_flutter/basic_catalog.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../../theme/hermes_theme.dart';
import 'hermes_surface_scope.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

/// The largest inline (`data:`) image a surface draws, in decoded bytes.
const hermesInlineImageMaxBytes = 2 * 1024 * 1024;

final _dataImage = RegExp(
  r'^data:image/(png|jpeg|jpg|gif|webp);base64,',
  caseSensitive: false,
);

/// The most pixels along one side, and in all, of an inline image that is
/// decoded. A PNG of a few kilobytes can declare a picture of gigabytes.
const hermesInlineImageMaxSide = 8192;
const hermesInlineImageMaxPixels = 24 * 1000 * 1000;

/// The widest an inline image is ever decoded, in physical pixels.
const hermesInlineImageMaxDecodeWidth = 2048;

/// Paths on the gateway of this connection that serve an image for a
/// surface, as path prefixes. An image there is loaded when the card is
/// drawn. **The gateway contract documents no such route today**
/// (`docs/ui-surfaces.md` gives A2UI surfaces no image endpoint; canvas
/// images come over JSON-RPC), so the list is empty and every web image
/// waits for the owner's tap: a request to the gateway is still a request
/// a payload chose, to an origin that holds the owner's data.
const List<String> hermesSurfaceImageRoutes = [];

/// Where an `Image` url may be loaded from.
enum HermesImageSource {
  /// A `data:` URL of a raster image: drawn from its own bytes.
  inline,

  /// A documented image route on the gateway of this connection: loaded
  /// when drawn. See [hermesSurfaceImageRoutes].
  trusted,

  /// Any other web URL: loaded only after the owner taps "Load image".
  remote,

  /// Anything else: never loaded.
  refused,
}

/// `scheme://host:port` of [uri] for comparing origins, with a WebSocket
/// scheme read as its HTTP twin. `null` for a URI without a host or with
/// another scheme. Unlike [Uri.origin] it never throws.
String? hermesOriginOf(Uri uri) {
  final scheme = switch (uri.scheme.toLowerCase()) {
    'http' || 'ws' => 'http',
    'https' || 'wss' => 'https',
    _ => null,
  };
  if (scheme == null || uri.host.isEmpty) return null;
  final port = uri.hasPort ? uri.port : (scheme == 'https' ? 443 : 80);
  final standard = port == (scheme == 'https' ? 443 : 80);
  return '$scheme://${uri.host.toLowerCase()}${standard ? '' : ':$port'}';
}

HermesImageSource hermesImageSource(
  String url,
  Set<String> trustedOrigins, {
  List<String> routes = hermesSurfaceImageRoutes,
}) {
  if (_dataImage.hasMatch(url)) return HermesImageSource.inline;
  final uri = Uri.tryParse(url);
  if (uri == null ||
      uri.host.isEmpty ||
      (uri.scheme != 'http' && uri.scheme != 'https')) {
    return HermesImageSource.refused;
  }
  final onGateway = trustedOrigins.contains(hermesOriginOf(uri));
  // Only a documented image route, and never with a query the payload
  // wrote or a path that climbs out of the route.
  final documented =
      onGateway &&
      !uri.hasQuery &&
      !uri.path.contains('..') &&
      routes.any((route) => uri.path.startsWith(route));
  return documented ? HermesImageSource.trusted : HermesImageSource.remote;
}

/// Basic `Image`, except that drawing a card never fetches a URL the
/// payload chose: that would tell another party the card was opened. A
/// `data:` image is drawn from its bytes, and any web image is a
/// placeholder with its description until the owner taps to load it (but
/// see [hermesSurfaceImageRoutes]).
Widget buildHermesImage(
  BuildContext context,
  ComponentNode<ComponentImplementation> node,
  ComponentProps props,
  ChildWidgetBuilder buildChild,
) {
  final url = props.string('url') ?? '';
  if (url.isEmpty) return const SizedBox.shrink();
  final description = props.string('description') ?? '';
  final origins =
      HermesSurfaceScope.maybeOf(context)?.trustedImageOrigins ?? const {};
  Widget network() =>
      BasicComponents.image.builder(context, node, props, buildChild);
  switch (hermesImageSource(url, origins)) {
    case HermesImageSource.trusted:
      return network();
    case HermesImageSource.inline:
      return _InlineImage(
        key: ValueKey<int>(url.hashCode),
        url: url,
        description: description,
      );
    case HermesImageSource.remote:
      return _GatedImage(
        key: ValueKey<String>('image:$url'),
        description: description,
        build: network,
      );
    case HermesImageSource.refused:
      return _Placeholder(description: description);
  }
}

Uint8List? _decode(String url) {
  final comma = url.indexOf(',');
  final encoded = url.substring(comma + 1);
  // Four base64 characters carry three bytes.
  if (encoded.length > hermesInlineImageMaxBytes ~/ 3 * 4 + 4) return null;
  try {
    return base64.decode(base64.normalize(encoded.trim()));
  } catch (_) {
    return null;
  }
}

/// The pixel size an encoded PNG, JPEG, GIF or WebP declares in its header,
/// or `null` when [bytes] is none of them or the header is cut short.
/// Nothing is decoded.
({int width, int height})? hermesImagePixelSize(Uint8List bytes) {
  int be16(int at) => (bytes[at] << 8) | bytes[at + 1];
  int be32(int at) => (be16(at) << 16) | be16(at + 2);
  int le16(int at) => bytes[at] | (bytes[at + 1] << 8);
  int le24(int at) => le16(at) | (bytes[at + 2] << 16);
  final length = bytes.length;
  // PNG: signature, then IHDR with width and height.
  if (length >= 24 &&
      bytes[0] == 0x89 &&
      bytes[1] == 0x50 &&
      bytes[2] == 0x4E &&
      bytes[3] == 0x47) {
    return (width: be32(16), height: be32(20));
  }
  // GIF: "GIF8", logical screen size.
  if (length >= 10 &&
      bytes[0] == 0x47 &&
      bytes[1] == 0x49 &&
      bytes[2] == 0x46) {
    return (width: le16(6), height: le16(8));
  }
  // WebP: RIFF....WEBP, then VP8, VP8L or VP8X.
  if (length >= 30 &&
      bytes[0] == 0x52 &&
      bytes[1] == 0x49 &&
      bytes[2] == 0x46 &&
      bytes[3] == 0x46 &&
      bytes[8] == 0x57 &&
      bytes[9] == 0x45 &&
      bytes[10] == 0x42 &&
      bytes[11] == 0x50) {
    final kind = String.fromCharCodes(bytes.sublist(12, 16));
    switch (kind) {
      case 'VP8X':
        return (width: le24(24) + 1, height: le24(27) + 1);
      case 'VP8L':
        final bits =
            bytes[21] |
            (bytes[22] << 8) |
            (bytes[23] << 16) |
            (bytes[24] << 24);
        return (
          width: (bits & 0x3FFF) + 1,
          height: ((bits >> 14) & 0x3FFF) + 1,
        );
      case 'VP8 ':
        return (width: le16(26) & 0x3FFF, height: le16(28) & 0x3FFF);
    }
    return null;
  }
  // JPEG: walk the segments to the first start-of-frame.
  if (length >= 4 && bytes[0] == 0xFF && bytes[1] == 0xD8) {
    var at = 2;
    while (at + 9 < length) {
      if (bytes[at] != 0xFF) return null;
      final marker = bytes[at + 1];
      if (marker == 0xFF) {
        at++;
        continue;
      }
      final isFrame =
          marker >= 0xC0 &&
          marker <= 0xCF &&
          marker != 0xC4 &&
          marker != 0xC8 &&
          marker != 0xCC;
      if (isFrame) return (width: be16(at + 7), height: be16(at + 5));
      if (marker == 0xD8 || (marker >= 0xD0 && marker <= 0xD7)) {
        at += 2;
        continue;
      }
      at += 2 + be16(at + 2);
    }
    return null;
  }
  return null;
}

/// Whether an image of that pixel size is decoded at all.
bool hermesImageSizeAllowed(({int width, int height})? size) =>
    size != null &&
    size.width > 0 &&
    size.height > 0 &&
    size.width <= hermesInlineImageMaxSide &&
    size.height <= hermesInlineImageMaxSide &&
    size.width * size.height <= hermesInlineImageMaxPixels;

/// A `data:` image. Its bytes are decoded from base64 once, when the URL
/// arrives, not on every build; its header is read first and a picture of
/// absurd size is never handed to the decoder; and it is decoded no larger
/// than it is shown.
class _InlineImage extends StatefulWidget {
  const _InlineImage({required this.url, required this.description, super.key});

  final String url;
  final String description;

  @override
  State<_InlineImage> createState() => _InlineImageState();
}

class _InlineImageState extends State<_InlineImage> {
  MemoryImage? _image;
  ({int width, int height})? _size;

  @override
  void initState() {
    super.initState();
    _read();
  }

  @override
  void didUpdateWidget(_InlineImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) _read();
  }

  void _read() {
    _image = null;
    _size = null;
    final bytes = _decode(widget.url);
    if (bytes == null) return;
    final size = hermesImagePixelSize(bytes);
    if (!hermesImageSizeAllowed(size)) return;
    _size = size;
    _image = MemoryImage(bytes);
  }

  @override
  Widget build(BuildContext context) {
    final image = _image;
    final size = _size;
    final description = widget.description;
    if (image == null || size == null) {
      return _Placeholder(description: description);
    }
    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 400),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final ratio = MediaQuery.devicePixelRatioOf(context);
          final shown = constraints.hasBoundedWidth
              ? constraints.maxWidth
              : MediaQuery.sizeOf(context).width;
          // Whole steps of 256, so a resize of a pixel is not a new decode.
          final wanted = ((shown * ratio) / 256).ceil() * 256;
          final target = wanted.clamp(256, hermesInlineImageMaxDecodeWidth);
          return Image(
            image: size.width > target
                ? ResizeImage(image, width: target)
                : image,
            semanticLabel: description.isEmpty ? null : description,
            excludeFromSemantics: description.isEmpty,
            gaplessPlayback: true,
            errorBuilder: (_, _, _) => _Placeholder(description: description),
          );
        },
      ),
    );
  }
}

class _GatedImage extends StatefulWidget {
  const _GatedImage({
    required this.description,
    required this.build,
    super.key,
  });

  final String description;
  final Widget Function() build;

  @override
  State<_GatedImage> createState() => _GatedImageState();
}

class _GatedImageState extends State<_GatedImage> {
  bool _allowed = false;

  @override
  Widget build(BuildContext context) => _allowed
      ? widget.build()
      : _Placeholder(
          description: widget.description,
          onLoad: () => setState(() => _allowed = true),
        );
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({required this.description, this.onLoad});

  final String description;
  final VoidCallback? onLoad;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final text = description.trim().isEmpty
        ? l10n.surface_image_placeholder
        : description.trim();
    return Container(
      key: const Key('surface-image-placeholder'),
      padding: const EdgeInsets.symmetric(
        horizontal: HermesSpacing.md,
        vertical: HermesSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(HermesRadius.md),
      ),
      child: Row(
        children: [
          ExcludeSemantics(
            child: Icon(
              HermesIcons.image,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: HermesSpacing.md),
          Expanded(
            child: Semantics(
              image: true,
              label: text,
              child: ExcludeSemantics(
                child: Text(
                  text,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ),
          if (onLoad != null)
            TextButton(
              key: const Key('surface-image-load'),
              onPressed: onLoad,
              child: Text(l10n.surface_image_load),
            ),
        ],
      ),
    );
  }
}
