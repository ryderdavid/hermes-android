import 'dart:math' as math;

import 'package:a2ui_core/a2ui_core.dart' show ComponentNode;
import 'package:a2ui_flutter/a2ui_flutter.dart';
import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';
import '../../theme/hermes_theme.dart';
import 'hermes_data_components.dart' show HermesLimits;
import 'hermes_support.dart';

/// One node of a diagram, as the payload names it.
class HermesDiagramNode {
  const HermesDiagramNode(this.id, this.label, this.tone, this.shape);
  final String id;
  final String label;
  final HermesTone tone;
  final String shape;
}

class HermesDiagramEdge {
  const HermesDiagramEdge(this.from, this.to, this.label, this.directed);
  final String from;
  final String to;
  final String? label;
  final bool directed;
}

class HermesDiagramGroup {
  const HermesDiagramGroup(this.id, this.label, this.members);
  final String id;
  final String label;
  final List<String> members;
}

/// Where the app put everything. A payload has no coordinates.
class HermesDiagramLayout {
  const HermesDiagramLayout(this.size, this.nodes, this.groups);
  final Size size;
  final Map<String, Rect> nodes;
  final Map<String, Rect> groups;
}

/// A layered layout: each node sits one layer after its furthest
/// predecessor, layers run along the flow (`down` or `right`), and the nodes
/// of a layer are ordered by where their predecessors are. An edge that
/// closes a cycle does not move anything.
HermesDiagramLayout layoutHermesDiagram({
  required List<HermesDiagramNode> nodes,
  required List<HermesDiagramEdge> edges,
  required List<HermesDiagramGroup> groups,
  required Map<String, Size> sizes,
  required bool down,
  double gap = 20,
  double layerGap = 40,
  double groupPad = 12,
  double groupHeader = 22,
}) {
  final ids = [for (final node in nodes) node.id];
  final successors = <String, List<String>>{for (final id in ids) id: []};
  for (final edge in edges) {
    if (successors.containsKey(edge.from) &&
        successors.containsKey(edge.to) &&
        edge.from != edge.to) {
      successors[edge.from]!.add(edge.to);
    }
  }
  // Longest path from a source, ignoring edges back into the current path.
  final layer = <String, int>{};
  final onPath = <String>{};
  void visit(String id, int depth) {
    if (onPath.contains(id)) return;
    if ((layer[id] ?? -1) >= depth) return;
    layer[id] = depth;
    // A graph of forty nodes cannot be deeper than forty layers.
    if (depth >= ids.length) return;
    onPath.add(id);
    for (final next in successors[id]!) {
      visit(next, depth + 1);
    }
    onPath.remove(id);
  }

  final targets = {for (final list in successors.values) ...list};
  for (final id in ids) {
    if (!targets.contains(id)) visit(id, 0);
  }
  for (final id in ids) {
    if (!layer.containsKey(id)) visit(id, 0);
  }

  final layers = <int, List<String>>{};
  for (final id in ids) {
    layers.putIfAbsent(layer[id]!, () => []).add(id);
  }
  final order = layers.keys.toList()..sort();
  // Keep group members together, then follow the predecessors' positions.
  final groupOf = <String, String>{
    for (final group in groups)
      for (final member in group.members) member: group.id,
  };
  final position = <String, double>{};
  for (final index in order) {
    final row = layers[index]!;
    double weight(String id) {
      final before = [
        for (final edge in edges)
          if (edge.to == id && position.containsKey(edge.from))
            position[edge.from]!,
      ];
      return before.isEmpty
          ? ids.indexOf(id).toDouble()
          : before.reduce((a, b) => a + b) / before.length;
    }

    final weights = {for (final id in row) id: weight(id)};
    row.sort((a, b) {
      final byGroup = (groupOf[a] ?? '').compareTo(groupOf[b] ?? '');
      if (index == order.first && byGroup != 0) return byGroup;
      final byWeight = weights[a]!.compareTo(weights[b]!);
      return byWeight != 0
          ? byWeight
          : ids.indexOf(a).compareTo(ids.indexOf(b));
    });
    for (final (slot, id) in row.indexed) {
      position[id] = slot.toDouble();
    }
  }

  // Along the flow: `main`. Across it: `cross`.
  double mainOf(Size size) => down ? size.height : size.width;
  double crossOf(Size size) => down ? size.width : size.height;
  final inset = groups.isEmpty ? 4.0 : groupPad + 4;
  final lead = groups.isEmpty ? 4.0 : groupPad + groupHeader;
  final crossExtents = [
    for (final index in order)
      layers[index]!.fold(0.0, (sum, id) => sum + crossOf(sizes[id]!)) +
          gap * (layers[index]!.length - 1),
  ];
  final widest = crossExtents.fold(0.0, math.max);
  final rects = <String, Rect>{};
  var mainCursor = down ? lead : inset;
  for (final (slot, index) in order.indexed) {
    final row = layers[index]!;
    final thickness = row.map((id) => mainOf(sizes[id]!)).fold(0.0, math.max);
    var crossCursor = (down ? inset : lead) + (widest - crossExtents[slot]) / 2;
    for (final id in row) {
      final size = sizes[id]!;
      final mainStart = mainCursor + (thickness - mainOf(size)) / 2;
      rects[id] = down
          ? Rect.fromLTWH(crossCursor, mainStart, size.width, size.height)
          : Rect.fromLTWH(mainStart, crossCursor, size.width, size.height);
      crossCursor += crossOf(size) + gap;
    }
    mainCursor += thickness + layerGap;
  }
  final mainExtent = mainCursor - layerGap + inset;
  final crossExtent = (down ? inset : lead) + widest + inset;

  final groupRects = <String, Rect>{};
  for (final group in groups) {
    Rect? bounds;
    for (final member in group.members) {
      final rect = rects[member];
      if (rect == null) continue;
      bounds = bounds == null ? rect : bounds.expandToInclude(rect);
    }
    if (bounds == null) continue;
    groupRects[group.id] = Rect.fromLTRB(
      bounds.left - groupPad,
      bounds.top - groupHeader,
      bounds.right + groupPad,
      bounds.bottom + groupPad,
    );
  }
  var size = down
      ? Size(crossExtent, mainExtent)
      : Size(mainExtent, crossExtent);
  for (final rect in groupRects.values) {
    size = Size(
      math.max(size.width, rect.right + 4),
      math.max(size.height, rect.bottom + 4),
    );
  }
  return HermesDiagramLayout(size, rects, groupRects);
}

/// A node-and-arrow diagram from typed nodes, edges and groups. The app
/// computes the layout. A diagram that fits the card is drawn in place; a
/// larger one pans inside its own box. Its `summary`, nodes and connections
/// are its semantics label.
Widget buildHermesDiagram(
  BuildContext context,
  ComponentNode<ComponentImplementation> node,
  ComponentProps props,
  ChildWidgetBuilder buildChild,
) {
  final l10n = context.l10n;
  final nodes = [
    for (final item in hermesObjects(
      props['nodes'],
      limit: HermesLimits.diagramNodes,
    ))
      if (item['id'] is String)
        HermesDiagramNode(
          item['id']! as String,
          '${item['label'] ?? ''}',
          HermesTone.parse(item['tone']),
          '${item['shape'] ?? 'box'}',
        ),
  ];
  final known = {for (final node in nodes) node.id};
  final edges = [
    for (final item in hermesObjects(
      props['edges'],
      limit: HermesLimits.diagramEdges,
    ))
      // An edge to a node that is not there is left out.
      if (known.contains(item['from']) && known.contains(item['to']))
        HermesDiagramEdge(
          item['from']! as String,
          item['to']! as String,
          hermesText(item['label']),
          item['directed'] != false,
        ),
  ];
  final groups = [
    for (final item in hermesObjects(
      props['groups'],
      limit: HermesLimits.diagramGroups,
    ))
      if (item['id'] is String && item['members'] is List)
        HermesDiagramGroup(item['id']! as String, '${item['label'] ?? ''}', [
          for (final member in item['members']! as List)
            if (known.contains(member)) member as String,
        ]),
  ];
  final summary = props.string('summary') ?? '';
  if (nodes.isEmpty) return Text(summary);

  String name(String id) =>
      nodes.firstWhere((node) => node.id == id).label.trim();
  final spoken = [
    if (summary.trim().isNotEmpty) summary.trim(),
    l10n.surface_a11y_diagram_nodes(nodes.map((n) => n.label).join(', ')),
    if (edges.isNotEmpty)
      l10n.surface_a11y_diagram_edges(
        [
          for (final edge in edges)
            [
              l10n.surface_a11y_diagram_edge(name(edge.from), name(edge.to)),
              if (edge.label != null) ' (${edge.label})',
            ].join(),
        ].join('; '),
      ),
    for (final group in groups)
      if (group.members.isNotEmpty)
        // Generated argument order: members, name.
        l10n.surface_a11y_diagram_group(
          group.members.map(name).join(', '),
          group.label,
        ),
  ].join('. ');

  return Semantics(
    container: true,
    image: true,
    label: spoken,
    child: ExcludeSemantics(
      child: _DiagramView(
        nodes: nodes,
        edges: edges,
        groups: groups,
        // `null` when the surface does not say: the card's shape decides.
        down: switch (props.string('direction')) {
          'right' => false,
          'down' => true,
          _ => null,
        },
      ),
    ),
  );
}

class _DiagramView extends StatelessWidget {
  const _DiagramView({
    required this.nodes,
    required this.edges,
    required this.groups,
    required this.down,
  });

  final List<HermesDiagramNode> nodes;
  final List<HermesDiagramEdge> edges;
  final List<HermesDiagramGroup> groups;

  /// The flow's direction, or `null` to choose by the card's shape.
  final bool? down;

  /// From this width a card counts as wide: an undirected diagram then
  /// flows to the right when that fits.
  static const wideCard = 480.0;

  /// The widest the gap between two layers is stretched to fill the card.
  static const maxLayerGap = 120.0;

  /// The tallest a diagram's own box gets before it pans.
  static const maxBoxHeight = 420.0;
  static const _nodePadding = EdgeInsets.symmetric(
    horizontal: 14,
    vertical: 10,
  );
  static const _maxLabelWidth = 150.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textStyle = theme.textTheme.labelLarge!.copyWith(
      color: scheme.onSurface,
    );
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);

    final sizes = <String, Size>{};
    for (final node in nodes) {
      final painter = TextPainter(
        text: TextSpan(text: node.label, style: textStyle),
        textDirection: direction,
        textScaler: scaler,
        maxLines: 3,
      )..layout(maxWidth: _maxLabelWidth);
      final extra = node.shape == 'diamond' ? 1.5 : 1.0;
      sizes[node.id] = Size(
        ((painter.width + _nodePadding.horizontal) * extra).ceilToDouble(),
        math.max(
          48,
          ((painter.height + _nodePadding.vertical) * extra).ceilToDouble(),
        ),
      );
      painter.dispose();
    }
    HermesDiagramLayout layoutFor(bool down, {double layerGap = 40}) =>
        layoutHermesDiagram(
          nodes: nodes,
          edges: edges,
          groups: groups,
          sizes: sizes,
          down: down,
          layerGap: layerGap,
        );

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.hasBoundedWidth ? constraints.maxWidth : null;
        var down = this.down ?? true;
        var layout = layoutFor(down);
        if (this.down == null && width != null) {
          // The surface left the direction open. A wide card takes the
          // flow sideways when that fits; so does any card whose top-down
          // flow would have to pan while the sideways one would not.
          final sideways = layoutFor(false);
          final sidewaysFits =
              sideways.size.width <= width &&
              sideways.size.height <= maxBoxHeight;
          final downFits =
              layout.size.width <= width && layout.size.height <= maxBoxHeight;
          if (sidewaysFits && (width >= wideCard || !downFits)) {
            down = false;
            layout = sideways;
          }
        }
        if (!down && width != null && layout.size.width < width) {
          // A sideways flow uses the card's width: the layers are spread
          // out, up to a limit, instead of huddling at the start edge.
          final layers = {
            for (final rect in layout.nodes.values) rect.left.round(),
          }.length;
          if (layers > 1) {
            final spread = (40 + (width - layout.size.width) / (layers - 1))
                .clamp(40.0, maxLayerGap);
            final wider = layoutFor(false, layerGap: spread);
            if (wider.size.width <= width) layout = wider;
          }
        }
        return _box(context, constraints, layout, down);
      },
    );
  }

  Widget _box(
    BuildContext context,
    BoxConstraints constraints,
    HermesDiagramLayout layout,
    bool down,
  ) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textStyle = theme.textTheme.labelLarge!.copyWith(
      color: scheme.onSurface,
    );
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);

    final canvas = SizedBox.fromSize(
      key: const Key('surface-diagram-canvas'),
      size: layout.size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _DiagramPainter(
                layout: layout,
                edges: edges,
                groups: groups,
                down: down,
                edgeColor: scheme.onSurfaceVariant,
                groupFill: scheme.surfaceContainerHighest.withValues(
                  alpha: 0.5,
                ),
                groupBorder: scheme.outlineVariant,
                labelStyle: theme.textTheme.labelSmall!.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
                labelBackground:
                    theme.cardTheme.color ?? scheme.surfaceContainerLow,
                direction: direction,
                scaler: scaler,
              ),
            ),
          ),
          for (final node in nodes)
            Positioned.fromRect(
              rect: layout.nodes[node.id]!,
              child: _NodeBox(node: node, style: textStyle),
            ),
        ],
      ),
    );

    final fits =
        (!constraints.hasBoundedWidth ||
            layout.size.width <= constraints.maxWidth) &&
        layout.size.height <= maxBoxHeight;
    if (fits) {
      return Align(
        // A sideways flow sits in the middle of what is left of the width.
        alignment: down
            ? AlignmentDirectional.centerStart
            : AlignmentDirectional.center,
        child: canvas,
      );
    }
    // Larger than the card: pan inside a box of its own.
    return ClipRRect(
      borderRadius: BorderRadius.circular(HermesRadius.md),
      child: SizedBox(
        key: const Key('surface-diagram-pan'),
        width: constraints.hasBoundedWidth ? constraints.maxWidth : null,
        height: math.min(layout.size.height, maxBoxHeight),
        child: InteractiveViewer(
          constrained: false,
          scaleEnabled: false,
          boundaryMargin: const EdgeInsets.all(8),
          child: canvas,
        ),
      ),
    );
  }
}

class _NodeBox extends StatelessWidget {
  const _NodeBox({required this.node, required this.style});
  final HermesDiagramNode node;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final fill = node.tone.fill(context);
    final border = node.tone.accent(context);
    final label = Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Text(
          node.label,
          style: style,
          maxLines: 3,
          textAlign: TextAlign.center,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
    if (node.shape == 'diamond') {
      return CustomPaint(
        painter: _DiamondPainter(fill: fill, border: border),
        child: label,
      );
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        color: fill,
        border: Border.all(color: border, width: 1.5),
        borderRadius: BorderRadius.circular(
          node.shape == 'pill' ? 999 : HermesRadius.sm,
        ),
      ),
      child: label,
    );
  }
}

class _DiamondPainter extends CustomPainter {
  const _DiamondPainter({required this.fill, required this.border});
  final Color fill;
  final Color border;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width / 2, 0)
      ..lineTo(size.width, size.height / 2)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(0, size.height / 2)
      ..close();
    canvas
      ..drawPath(path, Paint()..color = fill)
      ..drawPath(
        path,
        Paint()
          ..color = border
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
  }

  @override
  bool shouldRepaint(_DiamondPainter oldDelegate) =>
      oldDelegate.fill != fill || oldDelegate.border != border;
}

class _DiagramPainter extends CustomPainter {
  const _DiagramPainter({
    required this.layout,
    required this.edges,
    required this.groups,
    required this.down,
    required this.edgeColor,
    required this.groupFill,
    required this.groupBorder,
    required this.labelStyle,
    required this.labelBackground,
    required this.direction,
    required this.scaler,
  });

  final HermesDiagramLayout layout;
  final List<HermesDiagramEdge> edges;
  final List<HermesDiagramGroup> groups;
  final bool down;
  final Color edgeColor;
  final Color groupFill;
  final Color groupBorder;
  final TextStyle labelStyle;
  final Color labelBackground;
  final TextDirection direction;
  final TextScaler scaler;

  /// Where the line from [inside] toward [toward] leaves [rect].
  static Offset _edgeOf(Rect rect, Offset toward) {
    final center = rect.center;
    final dx = toward.dx - center.dx;
    final dy = toward.dy - center.dy;
    if (dx == 0 && dy == 0) return center;
    final scaleX = dx == 0 ? double.infinity : (rect.width / 2) / dx.abs();
    final scaleY = dy == 0 ? double.infinity : (rect.height / 2) / dy.abs();
    final scale = math.min(scaleX, scaleY);
    return Offset(center.dx + dx * scale, center.dy + dy * scale);
  }

  TextPainter _text(String text, double maxWidth) => TextPainter(
    text: TextSpan(text: text, style: labelStyle),
    textDirection: direction,
    textScaler: scaler,
    maxLines: 1,
    ellipsis: '…',
  )..layout(maxWidth: maxWidth);

  @override
  void paint(Canvas canvas, Size size) {
    for (final group in groups) {
      final rect = layout.groups[group.id];
      if (rect == null) continue;
      final rounded = RRect.fromRectAndRadius(rect, const Radius.circular(12));
      canvas
        ..drawRRect(rounded, Paint()..color = groupFill)
        ..drawRRect(
          rounded,
          Paint()
            ..color = groupBorder
            ..style = PaintingStyle.stroke,
        );
      final label = _text(group.label, math.max(0, rect.width - 16));
      label
        ..paint(canvas, Offset(rect.left + 8, rect.top + 4))
        ..dispose();
    }

    final stroke = Paint()
      ..color = edgeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (final edge in edges) {
      final from = layout.nodes[edge.from];
      final to = layout.nodes[edge.to];
      if (from == null || to == null) continue;
      final start = _edgeOf(from, to.center);
      final end = _edgeOf(to, from.center);
      canvas.drawLine(start, end, stroke);
      if (edge.directed) {
        final angle = math.atan2(end.dy - start.dy, end.dx - start.dx);
        const length = 8.0;
        const spread = 0.45;
        final head = Path()
          ..moveTo(end.dx, end.dy)
          ..lineTo(
            end.dx - length * math.cos(angle - spread),
            end.dy - length * math.sin(angle - spread),
          )
          ..lineTo(
            end.dx - length * math.cos(angle + spread),
            end.dy - length * math.sin(angle + spread),
          )
          ..close();
        canvas.drawPath(head, Paint()..color = edgeColor);
      }
      final text = edge.label;
      if (text != null) {
        final label = _text(text, 120);
        final middle = Offset((start.dx + end.dx) / 2, (start.dy + end.dy) / 2);
        final box = Rect.fromCenter(
          center: middle,
          width: label.width + 8,
          height: label.height + 4,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(box, const Radius.circular(4)),
          Paint()..color = labelBackground,
        );
        label
          ..paint(canvas, Offset(box.left + 4, box.top + 2))
          ..dispose();
      }
    }
  }

  @override
  bool shouldRepaint(_DiagramPainter oldDelegate) =>
      oldDelegate.layout != layout ||
      oldDelegate.edgeColor != edgeColor ||
      oldDelegate.groupFill != groupFill ||
      oldDelegate.labelBackground != labelBackground;
}
