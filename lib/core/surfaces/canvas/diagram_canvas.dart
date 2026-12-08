/// A catalog `Diagram` too large for its card, as a canvas (openspec
/// `hermes-catalog-v1-1` C3-D8): which canvas it is linked to, and the
/// operations that fill that canvas the first time.
///
/// The app places the elements in a plain grid and marks each node and group
/// with `data.hermes_layout`; the canvas page lays them out once with dagre
/// and saves the positions as ordinary geometry (`web/canvas/CONTRACT.md`
/// note 19). Nothing here touches Flutter widgets or a socket.
library;

import 'dart:convert';
import 'dart:math' as math;

import 'package:crypto/crypto.dart';

import '../a2ui/hermes_diagram.dart'
    show HermesDiagramEdge, HermesDiagramGroup, HermesDiagramNode;
import 'canvas_document.dart' show CanvasKind;
import 'canvas_wire.dart';

/// The `data` key the canvas page reads as "lay me out once".
const diagramLayoutMark = 'hermes_layout';

/// One diagram of one surface, ready to become a canvas.
class DiagramCanvasSource {
  const DiagramCanvasSource({
    required this.surfaceId,
    required this.componentId,
    required this.title,
    required this.nodes,
    required this.edges,
    required this.groups,
    this.down,
  });

  /// The surface the diagram is drawn on, and its component id there: a
  /// surface may hold more than one diagram.
  final String surfaceId;
  final String componentId;

  /// The canvas's title (`ui.canvas.create`, 1 to 200 characters).
  final String title;
  final List<HermesDiagramNode> nodes;
  final List<HermesDiagramEdge> edges;
  final List<HermesDiagramGroup> groups;

  /// The diagram's direction; `null` when it does not say (the canvas then
  /// flows down).
  final bool? down;

  /// The `request_id` of the `ui.canvas.create` that makes its canvas. The
  /// gateway keeps it per conversation, so the same diagram always gets the
  /// same canvas back, after a restart too: that is the link.
  String get requestId =>
      'diagram_${surfaceId}_'
      '${sha256.convert(utf8.encode(componentId)).toString().substring(0, 16)}';
}

/// The fallback grid the app places nodes in until the page lays them out.
const _columns = 10;
const _nodeWidth = 160.0;
const _nodeHeight = 64.0;
const _columnGap = 40.0;
const _rowGap = 40.0;
const _groupPadding = 24.0;

String _clip(String text) => text.runes.length > CanvasLimits.maxLabelChars
    ? String.fromCharCodes(text.runes.take(CanvasLimits.maxLabelChars))
    : text;

/// The `create` operations for [source]'s canvas, in batches the gateway
/// takes (at most [CanvasLimits.maxOpsPerBatch] each): groups, then nodes,
/// then edges. Edges past the canvas's element limit are left out.
List<List<Map<String, dynamic>>> diagramCanvasBatches(
  DiagramCanvasSource source,
) {
  final mark = {diagramLayoutMark: source.down == false ? 'right' : 'down'};
  final slot = <String, ({double x, double y})>{
    for (final (index, node) in source.nodes.indexed)
      node.id: (
        x: (index % _columns) * (_nodeWidth + _columnGap),
        y: (index ~/ _columns) * (_nodeHeight + _rowGap),
      ),
  };
  final parent = <String, String>{};
  final ops = <Map<String, dynamic>>[];
  for (final group in source.groups) {
    // A canvas element has one parent: a node in two groups joins the first.
    final members = [
      for (final id in group.members)
        if (slot.containsKey(id) && !parent.containsKey(id)) id,
    ];
    for (final id in members) {
      parent[id] = group.id;
    }
    final boxes = [for (final id in members) slot[id]!];
    final left = boxes.isEmpty ? 0.0 : boxes.map((b) => b.x).reduce(math.min);
    final top = boxes.isEmpty ? 0.0 : boxes.map((b) => b.y).reduce(math.min);
    final right = boxes.isEmpty
        ? _nodeWidth
        : boxes.map((b) => b.x + _nodeWidth).reduce(math.max);
    final bottom = boxes.isEmpty
        ? _nodeHeight
        : boxes.map((b) => b.y + _nodeHeight).reduce(math.max);
    ops.add({
      'op': 'create',
      'element': {
        'id': group.id,
        'kind': CanvasKind.group,
        'label': _clip(group.label),
        'x': left - _groupPadding,
        'y': top - _groupPadding,
        'w': right - left + 2 * _groupPadding,
        'h': bottom - top + 2 * _groupPadding,
        'data': {...mark},
      },
    });
  }
  for (final node in source.nodes) {
    final at = slot[node.id]!;
    ops.add({
      'op': 'create',
      'element': {
        'id': node.id,
        'kind': CanvasKind.node,
        'label': _clip(node.label),
        'x': at.x,
        'y': at.y,
        'w': _nodeWidth,
        'h': _nodeHeight,
        if (node.tone.name != 'neutral') 'tone': node.tone.name,
        if (const {'pill', 'diamond'}.contains(node.shape)) 'shape': node.shape,
        'parent': ?parent[node.id],
        'data': {...mark},
      },
    });
  }
  // Diagram ids share the canvas's id pattern; edge ids must not collide
  // with them.
  final taken = {for (final op in ops) (op['element'] as Map)['id']};
  var serial = 0;
  for (final edge in source.edges) {
    if (ops.length >= CanvasLimits.maxElements) break;
    String id;
    do {
      id = 'e_${++serial}';
    } while (taken.contains(id));
    ops.add({
      'op': 'create',
      'element': {
        'id': id,
        'kind': CanvasKind.edge,
        'label': _clip(edge.label ?? ''),
        'source': edge.from,
        'target': edge.to,
        if (!edge.directed) 'directed': false,
      },
    });
  }
  return [
    for (
      var start = 0;
      start < ops.length;
      start += CanvasLimits.maxOpsPerBatch
    )
      ops.sublist(
        start,
        math.min(start + CanvasLimits.maxOpsPerBatch, ops.length),
      ),
  ];
}
