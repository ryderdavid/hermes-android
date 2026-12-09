import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';

import '../surfaces/surface_wire.dart';
import '../theme/hermes_theme.dart';

/// Turns a [SurfaceSizeHint] into the height a surface body reserves at the
/// app's own width, type scale and text scale (transcript-placement-and-
/// streaming P4), and draws that height as component-shaped skeletons.
///
/// The figures follow how the Hermes catalog draws each kind inline: a row
/// is one Body Medium line (or its 20dp mark) with 6dp above and below, a
/// table row has 10dp above and below, a control is a 48dp target, a chart
/// is drawn no taller than the gateway's nominal 320dp-wide box, and a
/// diagram no taller than its 420dp inline box. Blocks are 8dp apart, as
/// the children of a basic Column are. It is a reservation, not a promise.
class SurfaceReservation {
  const SurfaceReservation._({
    required this.bodyLine,
    required this.row,
    required this.tableRow,
  });

  /// The measures of [context]: its type scale and text scale.
  factory SurfaceReservation.of(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scaler = MediaQuery.textScalerOf(context);
    double line(TextStyle? style, double fallback) =>
        scaler.scale(style?.fontSize ?? fallback) * (style?.height ?? 1.2);
    final bodyMedium = line(text.bodyMedium, 14);
    return SurfaceReservation._(
      // A surface's text is drawn in the card's Body Large.
      bodyLine: line(text.bodyLarge, 16),
      row: math.max(_rowMark, bodyMedium) + 2 * _rowPad,
      tableRow: bodyMedium + 2 * _tablePad,
    );
  }

  /// Space between two blocks: the gap of a basic Row or Column.
  static const gap = 8.0;

  /// The height of one control: the 48dp touch target.
  static const control = 48.0;

  static const _rowMark = 20.0;
  static const _rowPad = 6.0;
  static const _tablePad = 10.0;

  /// The width the gateway's chart aspects assume: a 1.6 chart is 200dp
  /// high, a pie 160dp, a sparkline 50dp, as the catalog draws them.
  static const _nominalChartWidth = 320.0;

  /// The tallest an inline diagram is drawn (`HermesDiagram.maxBoxHeight`).
  static const _diagramBox = 420.0;

  /// One line of surface text.
  final double bodyLine;

  /// One row (`StatusRow`, `Progress`, `FileRef`, a bar of a `BarList`).
  final double row;

  /// One table row, the header included.
  final double tableRow;

  static double _stacked(int count, double each) =>
      count <= 0 ? 0 : count * each + (count - 1) * gap;

  /// The height of each block of [hint] at [width], in order.
  List<double> heights(SurfaceSizeHint hint, double width) => [
    for (final block in hint.blocks)
      switch (block.kind) {
        SurfaceSizeBlockKind.text => block.amount * bodyLine,
        SurfaceSizeBlockKind.rows => _stacked(block.amount, row),
        // The header row is implied.
        SurfaceSizeBlockKind.table => (block.amount + 1) * tableRow,
        SurfaceSizeBlockKind.control => _stacked(block.amount, control),
        SurfaceSizeBlockKind.chart =>
          math.min(width, _nominalChartWidth) / block.aspect!,
        SurfaceSizeBlockKind.diagram => math.min(
          width / block.aspect!,
          _diagramBox,
        ),
        SurfaceSizeBlockKind.media => width * 9 / 16,
      },
  ];

  /// The whole height [hint] reserves at [width].
  double height(SurfaceSizeHint hint, double width) {
    final shown = heights(hint, width).where((h) => h > 0).toList();
    if (shown.isEmpty || !width.isFinite) return 0;
    return shown.fold(0.0, (sum, h) => sum + h) + (shown.length - 1) * gap;
  }

  @override
  bool operator ==(Object other) =>
      other is SurfaceReservation &&
      other.bodyLine == bodyLine &&
      other.row == row &&
      other.tableRow == tableRow;

  @override
  int get hashCode => Object.hash(bodyLine, row, tableRow);
}

/// A drawn surface body that is never shorter than what [hint] reserves
/// while [active]: the child is laid out at its own height, at the top, and
/// the box takes the larger of the two. Its shape is the same with or
/// without a hint, so the renderer below it stays mounted when the
/// reservation ends.
class SurfaceReservedBox extends SingleChildRenderObjectWidget {
  const SurfaceReservedBox({
    required this.hint,
    required this.active,
    required Widget super.child,
    super.key,
  });

  final SurfaceSizeHint? hint;
  final bool active;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderReservedBox(_reserve(context));

  @override
  void updateRenderObject(
    BuildContext context,
    covariant RenderObject renderObject,
  ) => (renderObject as _RenderReservedBox).reserve = _reserve(context);

  (SurfaceSizeHint, SurfaceReservation)? _reserve(BuildContext context) {
    final hint = this.hint;
    if (hint == null || !active) return null;
    return (hint, SurfaceReservation.of(context));
  }
}

class _RenderReservedBox extends RenderProxyBox {
  _RenderReservedBox(this._reserve);

  (SurfaceSizeHint, SurfaceReservation)? _reserve;
  set reserve((SurfaceSizeHint, SurfaceReservation)? value) {
    if (value == _reserve) return;
    _reserve = value;
    markNeedsLayout();
  }

  double _floor(double width) => switch (_reserve) {
    (final hint, final measures) => measures.height(hint, width),
    null => 0,
  };

  @override
  double computeMinIntrinsicHeight(double width) =>
      math.max(super.computeMinIntrinsicHeight(width), _floor(width));

  @override
  double computeMaxIntrinsicHeight(double width) =>
      math.max(super.computeMaxIntrinsicHeight(width), _floor(width));

  @override
  void performLayout() {
    final floor = _floor(constraints.maxWidth);
    final child = this.child;
    if (child == null) {
      size = constraints.constrain(Size(constraints.maxWidth, floor));
      return;
    }
    child.layout(constraints, parentUsesSize: true);
    size = constraints.constrain(
      Size(child.size.width, math.max(child.size.height, floor)),
    );
  }
}

/// Static placeholders shaped like the components a surface's [hint] names,
/// exactly as tall as its [SurfaceReservation]. No shimmer: reduced motion
/// needs no special case. [label] is what a screen reader hears meanwhile.
class SurfaceSkeleton extends StatelessWidget {
  const SurfaceSkeleton({required this.hint, required this.label, super.key});

  final SurfaceSizeHint hint;
  final String label;

  @override
  Widget build(BuildContext context) {
    final fill = Theme.of(context).colorScheme.surfaceContainerHighest;
    return Semantics(
      label: label,
      child: ExcludeSemantics(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final heights = SurfaceReservation.of(
              context,
            ).heights(hint, constraints.maxWidth);
            final parts = <Widget>[
              for (final (i, block) in hint.blocks.indexed)
                if (heights[i] > 0)
                  SizedBox(height: heights[i], child: _block(block, fill)),
            ];
            return Column(
              key: const Key('surface-skeleton'),
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              spacing: SurfaceReservation.gap,
              children: parts,
            );
          },
        ),
      ),
    );
  }

  static Widget _rect(Color fill, double radius) => DecoratedBox(
    decoration: BoxDecoration(
      color: fill,
      borderRadius: BorderRadius.circular(radius),
    ),
  );

  static Widget _block(SurfaceSizeBlock block, Color fill) {
    switch (block.kind) {
      case SurfaceSizeBlockKind.text:
        // One bar per line, the last one shorter, as a paragraph ends.
        return Column(
          children: [
            for (var i = 0; i < block.amount; i++)
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: FractionallySizedBox(
                    widthFactor: i == block.amount - 1 && block.amount > 1
                        ? 0.6
                        : 1,
                    heightFactor: 0.6,
                    child: _rect(fill, HermesRadius.sm),
                  ),
                ),
              ),
          ],
        );
      case SurfaceSizeBlockKind.rows:
      case SurfaceSizeBlockKind.control:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: SurfaceReservation.gap,
          children: [
            for (var i = 0; i < block.amount; i++)
              Expanded(child: _rect(fill, HermesRadius.md)),
          ],
        );
      case SurfaceSizeBlockKind.table:
        return _rect(fill, HermesRadius.md);
      case SurfaceSizeBlockKind.chart:
      case SurfaceSizeBlockKind.diagram:
      case SurfaceSizeBlockKind.media:
        return _rect(fill, HermesRadius.lg);
    }
  }
}
