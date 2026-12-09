import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/hermes_theme.dart';

/// The side of a user photo thumbnail, never wider than [maxWidth].
double userImageThumbnailSide({
  required double windowWidth,
  required double maxWidth,
}) => math.min((windowWidth * 0.36).clamp(104.0, 128.0), maxWidth);

/// A photo the user attached, drawn inside their bubble as a rounded
/// square thumbnail. The image covers the square without distortion and
/// is anchored top-start: a portrait keeps its top, a landscape keeps its
/// leading edge, a square is shown whole. [onTap] opens the uncropped
/// original; [onLongPress] keeps the bubble's own action.
class UserImageThumbnail extends StatelessWidget {
  const UserImageThumbnail({
    required this.image,
    required this.onTap,
    required this.semanticLabel,
    this.onLongPress,
    this.imageKey,
    this.pressKey,
    this.padded = true,
    super.key,
  });

  final ImageProvider image;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final String semanticLabel;

  /// Key of the drawn [Image], for tests and callers.
  final Key? imageKey;

  /// Key of the gesture surface.
  final Key? pressKey;

  /// Whether the tile carries its own 4 dp vertical padding. A tile inside a
  /// [SentImageWrap] run is spaced by the run instead.
  final bool padded;

  @override
  Widget build(BuildContext context) {
    final windowWidth = MediaQuery.sizeOf(context).width;
    return LayoutBuilder(
      builder: (context, constraints) {
        final side = userImageThumbnailSide(
          windowWidth: windowWidth,
          maxWidth: constraints.maxWidth.isFinite
              ? constraints.maxWidth
              : windowWidth,
        );
        return Padding(
          padding: padded
              ? const EdgeInsets.symmetric(vertical: 4)
              : EdgeInsets.zero,
          child: Semantics(
            button: true,
            image: true,
            label: semanticLabel,
            onTap: onTap,
            onLongPress: onLongPress,
            excludeSemantics: true,
            child: GestureDetector(
              key: pressKey,
              behavior: HitTestBehavior.opaque,
              onTap: onTap,
              onLongPress: onLongPress,
              child: SizedBox.square(
                dimension: side,
                child: ClipRRect(
                  borderRadius: HermesRadius.card,
                  child: Image(
                    key: imageKey,
                    image: image,
                    fit: BoxFit.cover,
                    alignment: AlignmentDirectional.topStart,
                    gaplessPlayback: true,
                    width: side,
                    height: side,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
