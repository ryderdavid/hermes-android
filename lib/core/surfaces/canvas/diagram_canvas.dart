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

/// The `data` key that marks a canvas whose fill is not finished. A fill
/// of more than one batch puts it on its first element and removes it in
/// its last batch, so an interrupted fill is found and resumed.
const diagramFillMark = 'hermes_fill';

/// Document bytes the fill leaves free under the canvas's limit, for the
/// layout's positions and the owner's first edits.
const _byteHeadroom = 16384;

/// The elements that make [source]'s canvas, and how many of its edges do
/// not fit in one.
DiagramCanvasFill diagramCanvasFill(DiagramCanvasSource source) =>
    DiagramCanvasFill.of(
      nodes: source.nodes,
      edges: source.edges,
      groups: source.groups,
      down: source.down,
    );

/// The `create` operations that fill a diagram's canvas: groups, then
/// nodes, then edges. Every group and node is kept; edges past the
/// canvas's element or byte limit are left out, and [edgesLeftOut] says
/// how many (the poster tells the owner).
class DiagramCanvasFill {
  DiagramCanvasFill._(this.creates, this.edgesLeftOut);

  factory DiagramCanvasFill.of({
    required List<HermesDiagramNode> nodes,
    required List<HermesDiagramEdge> edges,
    required List<HermesDiagramGroup> groups,
    bool? down,
  }) {
    final mark = {diagramLayoutMark: down == false ? 'right' : 'down'};
    final slot = <String, ({double x, double y})>{
      for (final (index, node) in nodes.indexed)
        node.id: (
          x: (index % _columns) * (_nodeWidth + _columnGap),
          y: (index ~/ _columns) * (_nodeHeight + _rowGap),
        ),
    };
    final parent = <String, String>{};
    final ops = <Map<String, dynamic>>[];
    for (final group in groups) {
      // A canvas element has one parent: a node in two groups joins the
      // first.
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
    for (final node in nodes) {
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
          if (const {'pill', 'diamond'}.contains(node.shape))
            'shape': node.shape,
          'parent': ?parent[node.id],
          'data': {...mark},
        },
      });
    }
    // The document as the gateway counts it: compact JSON in UTF-8.
    int size(Map<String, dynamic> element) =>
        utf8.encode(jsonEncode(element)).length + 1;
    var bytes = utf8.encode('{"schema":1,"elements":[]}').length;
    for (final op in ops) {
      bytes += size(op['element'] as Map<String, dynamic>);
    }
    // The fill mark, should the fill take more than one batch.
    bytes += utf8.encode(',"$diagramFillMark":"pending"').length;
    // Diagram ids share the canvas's id pattern; edge ids must not collide
    // with them.
    final taken = {for (final op in ops) (op['element'] as Map)['id']};
    var serial = 0;
    var leftOut = 0;
    for (final edge in edges) {
      var next = serial;
      String id;
      do {
        id = 'e_${++next}';
      } while (taken.contains(id));
      final element = <String, dynamic>{
        'id': id,
        'kind': CanvasKind.edge,
        'label': _clip(edge.label ?? ''),
        'source': edge.from,
        'target': edge.to,
        if (!edge.directed) 'directed': false,
      };
      final cost = size(element);
      if (ops.length >= CanvasLimits.maxElements ||
          bytes + cost > CanvasLimits.maxDocumentBytes - _byteHeadroom) {
        leftOut++;
        continue;
      }
      serial = next;
      bytes += cost;
      ops.add({'op': 'create', 'element': element});
    }
    if (ops.length > CanvasLimits.maxOpsPerBatch) {
      final first = ops.first['element'] as Map<String, dynamic>;
      first['data'] = {...first['data'] as Map, diagramFillMark: 'pending'};
    }
    return DiagramCanvasFill._(ops, leftOut);
  }

  /// Every `create`, in order.
  final List<Map<String, dynamic>> creates;

  /// The diagram's edges that are not on the canvas.
  final int edgesLeftOut;

  /// The operations still to send to a canvas that holds [present]
  /// (element JSON by id), in batches the gateway takes (at most
  /// [CanvasLimits.maxOpsPerBatch] each). An empty canvas gets everything.
  /// One whose fill was cut short gets the batches that never arrived: a
  /// batch is atomic, so one with any element present was applied, and what
  /// the owner removed since is not put back. The last batch removes
  /// [diagramFillMark].
  List<List<Map<String, dynamic>>> batches([
    Map<String, Map<String, dynamic>> present = const {},
  ]) {
    final ops = [...creates];
    final first = creates.isEmpty
        ? null
        : creates.first['element'] as Map<String, dynamic>;
    final marked = present[first?['id']] ?? first;
    final data = marked?['data'];
    if (data is Map && data.containsKey(diagramFillMark)) {
      final rest = {...data}..remove(diagramFillMark);
      ops.add({
        'op': 'update',
        'id': marked!['id'],
        'patch': {'data': rest.isEmpty ? null : rest},
      });
    }
    final have = {...present.keys};
    final batches = <List<Map<String, dynamic>>>[];
    for (
      var start = 0;
      start < ops.length;
      start += CanvasLimits.maxOpsPerBatch
    ) {
      final batch = ops.sublist(
        start,
        math.min(start + CanvasLimits.maxOpsPerBatch, ops.length),
      );
      final elements = [
        for (final op in batch)
          if (op['op'] == 'create') op['element'] as Map<String, dynamic>,
      ];
      if (elements.any((e) => present.containsKey(e['id']))) continue;
      final send = <Map<String, dynamic>>[];
      for (final op in batch) {
        final element = op['element'];
        if (element is! Map<String, dynamic>) {
          send.add(op);
          continue;
        }
        // Nothing refers to what the owner removed meanwhile.
        if (element['kind'] == CanvasKind.edge &&
            !(have.contains(element['source']) &&
                have.contains(element['target']))) {
          continue;
        }
        final parent = element['parent'];
        send.add(
          parent == null || have.contains(parent)
              ? op
              : {
                  'op': 'create',
                  'element': {...element}..remove('parent'),
                },
        );
        have.add(element['id'] as String);
      }
      if (send.isNotEmpty) batches.add(send);
    }
    return batches;
  }
}
