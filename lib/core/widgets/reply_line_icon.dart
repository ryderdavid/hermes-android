import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// The reply footer's Reply glyph: a rounded, constant-stroke arrow that
/// matches the even weight of the Copy and Branch marks beside it (approved
/// mock: reply-arrow-comparison-v1, hmy-0zx).
///
/// Drawn natively from the Lucide "reply" icon (ISC License, Copyright (c)
/// Lucide Icons and Contributors; see NOTICE.md), on its 24-unit grid with
/// a nominal stroke of 2 units, round caps and round joins:
///
/// ```text
/// M20 18v-2a4 4 0 0 0-4-4H4
/// m9 17-5-5 5-5
/// ```
///
/// Like [Icon], it takes its size, colour and opacity from the ambient
/// [IconTheme] (an [IconButton] sets them), mirrors in right-to-left text
/// as Material's `reply` icon does, and adds nothing to the semantics tree;
/// the button carries the accessible name.
class ReplyLineIcon extends StatelessWidget {
  const ReplyLineIcon({this.size, this.color, super.key});

  /// Overrides the ambient [IconThemeData.size].
  final double? size;

  /// Overrides the ambient [IconThemeData.color].
  final Color? color;

  @override
  Widget build(BuildContext context) {
    // IconTheme.of always resolves a concrete theme (size, colour, opacity).
    final theme = IconTheme.of(context);
    final side = size ?? theme.size!;
    var paint = color ?? theme.color!;
    final opacity = theme.opacity;
    if (opacity != null && opacity != 1) {
      paint = paint.withValues(alpha: paint.a * opacity);
    }
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: side,
        child: CustomPaint(
          painter: ReplyLinePainter(
            color: paint,
            mirrored: Directionality.maybeOf(context) == TextDirection.rtl,
          ),
        ),
      ),
    );
  }
}

/// Paints [ReplyLineIcon] into a square of any size.
class ReplyLinePainter extends CustomPainter {
  const ReplyLinePainter({required this.color, this.mirrored = false});

  /// The icon's 24-unit design grid.
  static const double gridSize = 24;

  /// Stroke width on [gridSize]; 1.5dp at the footer's 18dp.
  static const double gridStrokeWidth = 2;

  final Color color;

  /// Flip horizontally, for right-to-left text.
  final bool mirrored;

  /// The two open subpaths on the 24-unit grid: the arrow's shaft with its
  /// rounded elbow, and its chevron head.
  static Path gridPath() {
    return Path()
      // M20 18 v-2 a4 4 0 0 0 -4 -4 H4: a quarter circle centred on (16, 16)
      // from (20, 16) back to (16, 12), anticlockwise on screen.
      ..moveTo(20, 18)
      ..lineTo(20, 16)
      ..arcTo(
        Rect.fromCircle(center: const Offset(16, 16), radius: 4),
        0,
        -math.pi / 2,
        false,
      )
      ..lineTo(4, 12)
      // m9 17 -5 -5 5 -5
      ..moveTo(9, 17)
      ..lineTo(4, 12)
      ..lineTo(9, 7);
  }

  /// The painted stroke width, in logical pixels, for a [side]-sized icon.
  static double strokeWidthFor(double side) =>
      gridStrokeWidth * side / gridSize;

  /// The stroke paint in grid units: the canvas is scaled to the icon.
  Paint strokePaint() => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = gridStrokeWidth
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..isAntiAlias = true;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(size.width, size.height) / gridSize;
    canvas.save();
    if (mirrored) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    canvas.scale(scale);
    // Scaled with the canvas, so the stroke is 2 grid units at any size.
    canvas.drawPath(gridPath(), strokePaint());
    canvas.restore();
  }

  @override
  bool shouldRepaint(ReplyLinePainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.mirrored != mirrored;
}
