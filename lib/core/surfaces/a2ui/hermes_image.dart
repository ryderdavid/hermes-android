import 'dart:convert';
import 'dart:typed_data';

import 'package:a2ui_core/a2ui_core.dart' show ComponentNode;
import 'package:a2ui_flutter/a2ui_flutter.dart';
import 'package:a2ui_flutter/basic_catalog.dart';
import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';
import '../../theme/hermes_theme.dart';
import 'hermes_surface_scope.dart';

/// The largest inline (`data:`) image a surface draws, in decoded bytes.
const hermesInlineImageMaxBytes = 2 * 1024 * 1024;

final _dataImage = RegExp(
  r'^data:image/(png|jpeg|jpg|gif|webp);base64,',
  caseSensitive: false,
);

/// Where an `Image` url may be loaded from.
enum HermesImageSource {
  /// A `data:` URL of a raster image: drawn from its own bytes.
  inline,

  /// A web URL on the gateway of this connection: loaded when drawn.
  trusted,

  /// Any other web URL: loaded only after the owner taps "Load image".
  remote,

  /// Anything else: never loaded.
  refused,
}

HermesImageSource hermesImageSource(String url, Set<String> trustedOrigins) {
  if (_dataImage.hasMatch(url)) return HermesImageSource.inline;
  final uri = Uri.tryParse(url);
  if (uri == null ||
      uri.host.isEmpty ||
      (uri.scheme != 'http' && uri.scheme != 'https')) {
    return HermesImageSource.refused;
  }
  return trustedOrigins.contains(uri.origin)
      ? HermesImageSource.trusted
      : HermesImageSource.remote;
}

/// Basic `Image`, except that drawing a card never fetches an arbitrary
/// remote URL: that would tell a third party the card was opened. A `data:`
/// image is drawn from its bytes, an image on this connection's gateway is
/// loaded, and any other web image is a placeholder with its description
/// until the owner taps to load it.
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
      final bytes = _decode(url);
      if (bytes == null) return _Placeholder(description: description);
      return ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 400),
        child: Image.memory(
          bytes,
          semanticLabel: description.isEmpty ? null : description,
          excludeFromSemantics: description.isEmpty,
          errorBuilder: (_, _, _) => _Placeholder(description: description),
        ),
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
              Icons.image_outlined,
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
