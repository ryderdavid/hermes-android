import 'dart:math' as math;

import 'package:flutter/material.dart';

/// A squircle (superellipse, exponent 4) filling its box: the Material 3
/// Expressive shape the approved mock clips user photo thumbnails to.
class SquircleClipper extends CustomClipper<Path> {
  const SquircleClipper();

  @override
  Path getClip(Size size) => squirclePath(Offset.zero & size);

  @override
  bool shouldReclip(SquircleClipper oldClipper) => false;
}

/// The outline of a superellipse `|x|^4 + |y|^4 = 1` inscribed in [rect].
Path squirclePath(Rect rect) {
  const steps = 128;
  final path = Path();
  final center = rect.center;
  final a = rect.width / 2;
  final b = rect.height / 2;
  for (var i = 0; i <= steps; i++) {
    final t = i * 2 * math.pi / steps;
    final c = math.cos(t);
    final s = math.sin(t);
    // x = a·sgn(cos)·|cos|^(2/n) with n = 4.
    final x = a * c.sign * math.sqrt(c.abs());
    final y = b * s.sign * math.sqrt(s.abs());
    final p = center + Offset(x, y);
    if (i == 0) {
      path.moveTo(p.dx, p.dy);
    } else {
      path.lineTo(p.dx, p.dy);
    }
  }
  return path..close();
}

/// The side of a user photo thumbnail: half the window width, between
/// 144dp and 176dp as in the mock, never wider than [maxWidth].
double userImageThumbnailSide({
  required double windowWidth,
  required double maxWidth,
}) => math.min((windowWidth / 2).clamp(144.0, 176.0), maxWidth);

/// A photo the user attached, drawn inside their bubble as a square
/// squircle thumbnail. The image covers the square without distortion and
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
          padding: const EdgeInsets.symmetric(vertical: 4),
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
                child: ClipPath(
                  clipper: const SquircleClipper(),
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
