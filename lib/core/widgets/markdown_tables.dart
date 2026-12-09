import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// A Markdown table column as wide as its content, up to [max]; longer cells
/// wrap at [max]. Being an [IntrinsicColumnWidth], it makes flutter_markdown
/// put a wide table in its own sideways scroller instead of squeezing every
/// column into the bubble (canvas artboard 31).
class CappedIntrinsicColumnWidth extends IntrinsicColumnWidth {
  const CappedIntrinsicColumnWidth({this.max = 220});

  final double max;

  @override
  double minIntrinsicWidth(Iterable<RenderBox> cells, double containerWidth) =>
      math.min(super.minIntrinsicWidth(cells, containerWidth), max);

  @override
  double maxIntrinsicWidth(Iterable<RenderBox> cells, double containerWidth) =>
      math.min(super.maxIntrinsicWidth(cells, containerWidth), max);
}

/// The box a Markdown table is drawn in: a rounded outline, cells padded.
abstract final class MarkdownTables {
  static const columnWidth = CappedIntrinsicColumnWidth();
  static const cellPadding = EdgeInsets.fromLTRB(10, 8, 10, 8);

  static TableBorder border(ColorScheme scheme) => TableBorder.all(
    color: scheme.outlineVariant,
    borderRadius: BorderRadius.circular(12),
  );
}
