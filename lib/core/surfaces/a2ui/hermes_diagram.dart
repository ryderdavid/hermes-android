import 'dart:async';
import 'dart:math' as math;

import 'package:a2ui_core/a2ui_core.dart' show ComponentNode;
import 'package:a2ui_flutter/a2ui_flutter.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';

import '../../expressive/spring_route.dart';
import '../../l10n/l10n.dart';
import '../../theme/hermes_theme.dart';
import '../surface_layout_memory.dart';
import 'hermes_data_components.dart' show HermesLimits;
import 'hermes_diagram_poster.dart';
import 'hermes_support.dart';
import 'hermes_surface_scope.dart';
import 'hermes_walkthrough.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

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

/// Where a node sits in a laid-out diagram: its layer along the flow and its
/// slot across it. A surface keeps these from one revision to the next so a
/// new revision does not reshuffle what the owner was looking at (design
/// C3-D5).
typedef HermesDiagramSlot = ({int layer, int order});

/// Where the app put everything. A payload has no coordinates.
class HermesDiagramLayout {
  const HermesDiagramLayout(
    this.size,
    this.nodes,
    this.groups, {
    this.placement = const {},
  });
  final Size size;
  final Map<String, Rect> nodes;
  final Map<String, Rect> groups;

  /// Each node's layer and slot, for the next revision to keep.
  final Map<String, HermesDiagramSlot> placement;
}

/// A layered layout: each node sits one layer after its furthest
/// predecessor, layers run along the flow (`down` or `right`), and the nodes
/// of a layer are ordered by where their predecessors are. An edge that
/// closes a cycle does not move anything.
///
/// With a [previous] placement (the last revision of the same surface) the
/// nodes it names keep their layer and their order within it, and only new
/// nodes are placed and swept (design C3-D5). A layout from scratch is made
/// instead when the revision asks for one ([relayout], "tidy up") or when
/// the kept positions would break the diagram's bounds.
HermesDiagramLayout layoutHermesDiagram({
  required List<HermesDiagramNode> nodes,
  required List<HermesDiagramEdge> edges,
  required List<HermesDiagramGroup> groups,
  required Map<String, Size> sizes,
  required bool down,
  Map<String, HermesDiagramSlot>? previous,
  bool relayout = false,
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
  final rows =
      (previous == null || relayout
          ? null
          : _keptLayers(ids, successors, previous)) ??
      _freshLayers(ids, successors, edges, groups);
  return _place(
    rows,
    groups: groups,
    sizes: sizes,
    down: down,
    gap: gap,
    layerGap: layerGap,
    groupPad: groupPad,
    groupHeader: groupHeader,
  );
}

/// The layers from scratch, each in its order across the flow.
List<List<String>> _freshLayers(
  List<String> ids,
  Map<String, List<String>> successors,
  List<HermesDiagramEdge> edges,
  List<HermesDiagramGroup> groups,
) {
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
  return [for (final index in order) layers[index]!];
}

/// The layers with the [previous] revision's nodes where they were, or
/// `null` when nothing can be kept or keeping would break the bounds.
///
/// A kept node stays in its layer unless a new edge from a node at or below
/// it, one that closes no cycle, forces it lower; it then moves and is
/// placed like a new node. New nodes take the layer after their furthest
/// predecessor and a slot by the barycenter of their neighbours; sweeps
/// reorder only them. Layers emptied by removed nodes close up, which moves
/// nothing relative to anything else.
List<List<String>>? _keptLayers(
  List<String> ids,
  Map<String, List<String>> successors,
  Map<String, HermesDiagramSlot> previous,
) {
  final kept = [
    for (final id in ids)
      if (previous.containsKey(id)) id,
  ];
  if (kept.isEmpty) return null;
  // The layers the kept nodes were in, with the removed nodes' gaps closed.
  final oldLayers = {for (final id in kept) previous[id]!.layer}.toList()
    ..sort();
  final floor = {
    for (final id in kept) id: oldLayers.indexOf(previous[id]!.layer),
  };
  final index = {for (final (i, id) in ids.indexed) id: i};
  // Kept nodes first, as they were laid out; new nodes in payload order.
  int byRank(String a, String b) {
    final slotA = previous[a];
    final slotB = previous[b];
    if (slotA != null && slotB != null) {
      final byLayer = floor[a]!.compareTo(floor[b]!);
      if (byLayer != 0) return byLayer;
      final byOrder = slotA.order.compareTo(slotB.order);
      if (byOrder != 0) return byOrder;
    } else if (slotA != null || slotB != null) {
      return slotA != null ? -1 : 1;
    }
    return index[a]!.compareTo(index[b]!);
  }

  bool reaches(String from, String to, (String, String) without) {
    final seen = {from};
    final queue = [from];
    while (queue.isNotEmpty) {
      final id = queue.removeLast();
      for (final next in successors[id]!) {
        if ((id, next) == without) continue;
        if (next == to) return true;
        if (seen.add(next)) queue.add(next);
      }
    }
    return false;
  }

  // Edges that count for layering. An edge between kept nodes that points
  // up (or along a layer) and closes a cycle is a return arc, as in a
  // layout from scratch; so is any edge a depth-first walk in rank order
  // finds back into its own path.
  final forward = <String, List<String>>{for (final id in ids) id: []};
  final ignored = <(String, String)>{};
  for (final from in kept) {
    for (final to in successors[from]!) {
      if (floor.containsKey(to) &&
          floor[to]! <= floor[from]! &&
          reaches(to, from, (from, to))) {
        ignored.add((from, to));
      }
    }
  }
  final state = <String, int>{}; // 1: on the walk's path, 2: done.
  void walk(String id) {
    state[id] = 1;
    for (final next in [...successors[id]!]..sort(byRank)) {
      if (ignored.contains((id, next))) continue;
      if (state[next] == 1) continue;
      forward[id]!.add(next);
      if (state[next] == null) walk(next);
    }
    state[id] = 2;
  }

  final ranked = [...ids]..sort(byRank);
  for (final id in ranked) {
    if (state[id] == null) walk(id);
  }

  // Longest path over what is kept: each node at least where it was, and
  // after its furthest predecessor.
  final pending = {for (final id in ids) id: 0};
  for (final list in forward.values) {
    for (final to in list) {
      pending[to] = pending[to]! + 1;
    }
  }
  final layer = <String, int>{for (final id in ids) id: floor[id] ?? 0};
  final ready = [
    for (final id in ranked)
      if (pending[id] == 0) id,
  ];
  while (ready.isNotEmpty) {
    final id = ready.removeAt(0);
    for (final next in forward[id]!) {
      layer[next] = math.max(layer[next]!, layer[id]! + 1);
      pending[next] = pending[next]! - 1;
      if (pending[next] == 0) ready.add(next);
    }
  }
  // Close the gaps left by nodes that moved away.
  final used = layer.values.toSet().toList()..sort();
  for (final id in ids) {
    layer[id] = used.indexOf(layer[id]!);
  }
  // Kept positions that would break the bounds: start again.
  if (ids.length > HermesLimits.diagramInlineNodes ||
      used.length > HermesLimits.diagramInlineNodes) {
    return null;
  }

  // A kept node that moved is placed like a new one.
  final anchored = {
    for (final id in kept)
      if (layer[id] == used.indexOf(floor[id]!)) id,
  };
  final rows = [for (final _ in used) <String>[]];
  for (final id in ranked) {
    if (anchored.contains(id)) rows[layer[id]!].add(id);
  }
  final position = <String, double>{
    for (final row in rows)
      for (final (slot, id) in row.indexed) id: slot.toDouble(),
  };
  final neighbours = <String, Set<String>>{for (final id in ids) id: {}};
  for (final MapEntry(key: from, value: list) in successors.entries) {
    for (final to in list) {
      neighbours[from]!.add(to);
      neighbours[to]!.add(from);
    }
  }
  final free = [
    for (final id in ids)
      if (!anchored.contains(id)) id,
  ];

  // Puts the layer's free nodes back among its kept ones, by the barycenter
  // of their placed neighbours; the kept ones keep their order.
  void insert(int at) {
    final row = rows[at];
    final loose = [
      for (final id in free)
        if (layer[id] == at) id,
    ];
    if (loose.isEmpty) return;
    row.removeWhere(loose.contains);
    final centre = <String, double>{};
    for (final id in loose) {
      final known = [for (final other in neighbours[id]!) ?position[other]];
      centre[id] = known.isEmpty
          ? double.infinity
          : known.reduce((a, b) => a + b) / known.length;
    }
    loose.sort((a, b) {
      final byCentre = centre[a]!.compareTo(centre[b]!);
      return byCentre != 0 ? byCentre : index[a]!.compareTo(index[b]!);
    });
    final merged = <String>[];
    var next = 0;
    for (final (slot, id) in row.indexed) {
      while (next < loose.length && centre[loose[next]]! < slot) {
        merged.add(loose[next++]);
      }
      merged.add(id);
    }
    merged.addAll(loose.skip(next));
    rows[at] = merged;
    for (final (slot, id) in merged.indexed) {
      position[id] = slot.toDouble();
    }
  }

  // Each free node is placed once top to bottom, then swept up and down.
  final count = rows.length;
  for (var at = 0; at < count; at++) {
    insert(at);
  }
  for (var sweep = 0; sweep < 2; sweep++) {
    for (var at = count - 1; at >= 0; at--) {
      insert(at);
    }
    for (var at = 0; at < count; at++) {
      insert(at);
    }
  }
  return rows;
}

/// Coordinates for [rows], each a layer in its order across the flow.
HermesDiagramLayout _place(
  List<List<String>> rows, {
  required List<HermesDiagramGroup> groups,
  required Map<String, Size> sizes,
  required bool down,
  required double gap,
  required double layerGap,
  required double groupPad,
  required double groupHeader,
}) {
  // Along the flow: `main`. Across it: `cross`.
  double mainOf(Size size) => down ? size.height : size.width;
  double crossOf(Size size) => down ? size.width : size.height;
  final inset = groups.isEmpty ? 4.0 : groupPad + 4;
  final lead = groups.isEmpty ? 4.0 : groupPad + groupHeader;
  final crossExtents = [
    for (final row in rows)
      row.fold(0.0, (sum, id) => sum + crossOf(sizes[id]!)) +
          gap * (row.length - 1),
  ];
  final widest = crossExtents.fold(0.0, math.max);
  final rects = <String, Rect>{};
  var mainCursor = down ? lead : inset;
  for (final (slot, row) in rows.indexed) {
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
  return HermesDiagramLayout(
    size,
    rects,
    groupRects,
    placement: {
      for (final (layer, row) in rows.indexed)
        for (final (order, id) in row.indexed) id: (layer: layer, order: order),
    },
  );
}

/// A node-and-arrow diagram from typed nodes, edges and groups. The app
/// computes the layout. Over 40 nodes it is a poster that opens the diagram
/// in the canvas instead (design C3-D8). A diagram that fits the card is
/// drawn in place; a
/// larger one is drawn scaled to fit, with an expand control that opens it
/// where it pans and zooms. Inline it takes no drag (placement rule G1), so
/// a drag on it scrolls the chat. Its `summary`, nodes and connections are
/// its semantics label. Walkthrough `frames` add a stepper under it that
/// highlights each frame's nodes and dims the rest (design C3-D6).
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
  // `null` when the surface does not say: the card's shape decides.
  final down = switch (props.string('direction')) {
    'right' => false,
    'down' => true,
    _ => null,
  };
  // Over the card's budget the diagram opens in the canvas (design C3-D8).
  if (nodes.length > HermesLimits.diagramInlineNodes) {
    return HermesDiagramPoster(
      key: NodeKey(node.instanceId),
      componentId: node.instanceId,
      nodes: nodes,
      edges: edges,
      groups: groups,
      summary: summary,
      down: down,
    );
  }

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

  Widget drawing(ValueListenable<HermesFrameFocus>? focus) => Semantics(
    container: true,
    image: true,
    label: spoken,
    // The drawing is excluded inside: only the expand control is heard
    // beside the label.
    child: _DiagramView(
      nodes: nodes,
      edges: edges,
      groups: groups,
      down: down,
      title: summary.trim(),
      spoken: spoken,
      kept: _KeptLayout.of(context, node),
      // The owner asked for a tidy diagram: this revision starts afresh.
      // Catalog v1 does not admit the property yet, so until the catalog
      // carries it a payload cannot set it.
      relayout: props['relayout'] == true,
      focus: focus,
    ),
  );

  final frames = hermesFrames(props['frames'], known);
  if (frames.isEmpty) return drawing(null);
  return HermesWalkthrough(
    key: NodeKey(node.instanceId),
    frames: frames,
    ids: known,
    builder: (context, focus) => drawing(focus),
  );
}

/// Where a diagram's nodes were in the surface's earlier revision, and
/// where to note where they are now (design C3-D5).
class _KeptLayout {
  const _KeptLayout(this.memory, this.surfaceId, this.part, this.revision);
  final SurfaceLayoutMemory memory;
  final String surfaceId;
  final String part;
  final int revision;

  static _KeptLayout? of(
    BuildContext context,
    ComponentNode<ComponentImplementation> node,
  ) {
    final scope = HermesSurfaceScope.maybeOf(context);
    final memory = scope?.layouts;
    final surfaceId = scope?.surfaceId;
    if (memory == null || surfaceId == null) return null;
    return _KeptLayout(memory, surfaceId, node.instanceId, scope!.revision);
  }

  Map<String, HermesDiagramSlot>? get basis =>
      memory.basis<Map<String, HermesDiagramSlot>>(surfaceId, part, revision);

  void remember(
    Map<String, HermesDiagramSlot> placement,
    Map<String, HermesDiagramSlot>? basis,
  ) => memory.remember(
    surfaceId,
    part,
    revision,
    placement: placement,
    basis: basis,
  );
}

class _DiagramView extends StatelessWidget {
  const _DiagramView({
    required this.nodes,
    required this.edges,
    required this.groups,
    required this.down,
    required this.title,
    required this.spoken,
    this.kept,
    this.relayout = false,
    this.focus,
  });

  final List<HermesDiagramNode> nodes;
  final List<HermesDiagramEdge> edges;
  final List<HermesDiagramGroup> groups;

  /// The flow's direction, or `null` to choose by the card's shape.
  final bool? down;

  /// The expanded view's title (the surface's summary) and its semantics
  /// label.
  final String title;
  final String spoken;

  /// Where the nodes were in the surface's last revision. `null`: laid out
  /// from scratch.
  final _KeptLayout? kept;

  /// This revision asks to be laid out from scratch ("tidy up").
  final bool relayout;

  /// What the walkthrough highlights; `null` without frames.
  final ValueListenable<HermesFrameFocus>? focus;

  /// From this width a card counts as wide: an undirected diagram then
  /// flows to the right when that fits.
  static const wideCard = 480.0;

  /// The widest the gap between two layers is stretched to fill the card.
  static const maxLayerGap = 120.0;

  /// The tallest a diagram's own box gets before it is scaled down.
  static const maxBoxHeight = 420.0;

  /// The smallest scale an inline diagram is drawn at; below it the part
  /// that does not fit is clipped and the expanded view shows the rest.
  /// Deviation: no M3 source; hand-tuned so 14sp labels stay above 8sp.
  static const minInlineScale = 0.6;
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
    final previous = kept?.basis;
    HermesDiagramLayout layoutFor(bool down, {double layerGap = 40}) =>
        layoutHermesDiagram(
          nodes: nodes,
          edges: edges,
          groups: groups,
          sizes: sizes,
          down: down,
          layerGap: layerGap,
          previous: previous,
          relayout: relayout,
        );

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.hasBoundedWidth ? constraints.maxWidth : null;
        var down = this.down ?? true;
        var layout = layoutFor(down);
        if (this.down == null && width != null) {
          // The surface left the direction open. A wide card takes the
          // flow sideways when that fits; so does any card whose top-down
          // flow would have to shrink while the sideways one would not.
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
        kept?.remember(layout.placement, previous);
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
    _DiagramCanvas draw(HermesFrameFocus focus) => _DiagramCanvas(
      key: const Key('surface-diagram-canvas'),
      nodes: nodes,
      edges: edges,
      groups: groups,
      layout: layout,
      down: down,
      focus: focus,
    );
    final focus = this.focus;
    final canvas = ExcludeSemantics(
      child: focus == null
          ? draw(HermesFrameFocus.none)
          // Only the drawing follows a highlight change, not the layout.
          : ListenableBuilder(
              listenable: focus,
              builder: (context, _) => draw(focus.value),
            ),
    );
    // A sideways flow sits in the middle of what is left of the width.
    final alignment = down
        ? AlignmentDirectional.centerStart
        : AlignmentDirectional.center;

    final fits =
        (!constraints.hasBoundedWidth ||
            layout.size.width <= constraints.maxWidth) &&
        layout.size.height <= maxBoxHeight;
    if (fits) return Align(alignment: alignment, child: canvas);

    // Larger than the card: drawn scaled to fit, down to a readable floor,
    // and never panned inline (placement rule G1). A drag on it goes to the
    // chat; pan and zoom are in the expanded view.
    final maxWidth = constraints.hasBoundedWidth
        ? constraints.maxWidth
        : layout.size.width;
    final scale = math.max(
      minInlineScale,
      math.min(maxWidth / layout.size.width, maxBoxHeight / layout.size.height),
    );
    final shown = Size(
      math.min(layout.size.width * scale, maxWidth),
      math.min(layout.size.height * scale, maxBoxHeight),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Align(
          alignment: alignment,
          child: ClipRect(
            child: SizedBox.fromSize(
              key: const Key('surface-diagram-fit'),
              size: shown,
              // Clipped at the floor, the middle of the drawing shows:
              // that is where a top-down flow's first layers are.
              child: OverflowBox(
                alignment: Alignment.topCenter,
                minWidth: 0,
                minHeight: 0,
                maxWidth: double.infinity,
                maxHeight: double.infinity,
                child: Transform.scale(
                  scale: scale,
                  alignment: Alignment.topCenter,
                  child: canvas,
                ),
              ),
            ),
          ),
        ),
        // The expand button: filled tonal, 48dp target, in its own row
        // under the drawing at the end, as the Sequence's is. Floated over
        // the drawing it covered nodes (hmy-b9hc.3.11).
        const SizedBox(height: HermesSpacing.sm),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: IconButton.filledTonal(
            key: const Key('surface-diagram-expand'),
            tooltip: context.l10n.surface_diagram_expand,
            icon: const Icon(HermesIcons.fullscreen),
            onPressed: () => _expand(context, layout, down),
          ),
        ),
      ],
    );
  }

  /// Opens the diagram where it pans and zooms, at full size. It fades in
  /// and out on the effects spring, and at once under reduced motion
  /// (hmy-b9hc.3.10).
  void _expand(BuildContext context, HermesDiagramLayout layout, bool down) {
    unawaited(
      showSpringDialog<void>(
        context: context,
        builder: (context) => _ExpandedDiagram(
          title: title,
          spoken: spoken,
          canvas: _DiagramCanvas(
            key: const Key('surface-diagram-expanded-canvas'),
            nodes: nodes,
            edges: edges,
            groups: groups,
            layout: layout,
            down: down,
            // The frame shown when it was opened.
            focus: focus?.value ?? HermesFrameFocus.none,
          ),
        ),
      ),
    );
  }
}

/// The drawing of a laid-out diagram at its own size: groups, edges and
/// node boxes.
class _DiagramCanvas extends StatelessWidget {
  const _DiagramCanvas({
    required this.nodes,
    required this.edges,
    required this.groups,
    required this.layout,
    required this.down,
    this.focus = HermesFrameFocus.none,
    super.key,
  });

  final List<HermesDiagramNode> nodes;
  final List<HermesDiagramEdge> edges;
  final List<HermesDiagramGroup> groups;
  final HermesDiagramLayout layout;
  final bool down;

  /// What the walkthrough highlights and dims.
  final HermesFrameFocus focus;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textStyle = theme.textTheme.labelLarge!.copyWith(
      color: scheme.onSurface,
    );
    return SizedBox.fromSize(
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
                direction: Directionality.of(context),
                scaler: MediaQuery.textScalerOf(context),
                focus: focus,
                highlightColor: scheme.primary,
              ),
            ),
          ),
          for (final node in nodes)
            Positioned.fromRect(
              key: Key('surface-diagram-node-${node.id}'),
              rect: layout.nodes[node.id]!,
              child: Opacity(
                opacity: focus.opacity(node.id),
                child: _NodeBox(
                  node: node,
                  style: textStyle,
                  highlight: focus.highlight(node.id),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The expanded view of a diagram: a full-screen dialog where the drawing
/// pans and zooms (placement rule G1). Closed by its close button or back.
class _ExpandedDiagram extends StatelessWidget {
  const _ExpandedDiagram({
    required this.title,
    required this.spoken,
    required this.canvas,
  });

  final String title;
  final String spoken;
  final _DiagramCanvas canvas;

  /// How far the owner may zoom in.
  static const maxScale = 4.0;

  @override
  Widget build(BuildContext context) {
    return Dialog.fullscreen(
      child: Scaffold(
        appBar: AppBar(
          leading: const CloseButton(),
          title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
        body: LayoutBuilder(
          builder: (context, constraints) {
            const margin = HermesSpacing.lg;
            final size = canvas.layout.size;
            // Zooming out stops where the whole diagram is in view.
            final fit = size.isEmpty
                ? 1.0
                : math.min(
                    (constraints.maxWidth - 2 * margin) / size.width,
                    (constraints.maxHeight - 2 * margin) / size.height,
                  );
            return Semantics(
              container: true,
              image: true,
              label: spoken,
              child: ExcludeSemantics(
                child: InteractiveViewer(
                  key: const Key('surface-diagram-expanded'),
                  constrained: false,
                  minScale: math.min(1, math.max(fit, 0.1)),
                  maxScale: maxScale,
                  boundaryMargin: const EdgeInsets.all(margin),
                  child: Padding(
                    padding: const EdgeInsets.all(margin),
                    child: canvas,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _NodeBox extends StatelessWidget {
  const _NodeBox({required this.node, required this.style, this.highlight = 0});
  final HermesDiagramNode node;
  final TextStyle style;

  /// How highlighted a walkthrough frame has it, 0 to 1: a `primary`
  /// outline on `primaryContainer` (design.md, Material Expressive
  /// conformance). Deviation: the outline thickens from 1.5dp to 2dp, no
  /// M3 source (design.md).
  final double highlight;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fill = Color.lerp(
      node.tone.fill(context),
      scheme.primaryContainer,
      highlight,
    )!;
    final border = Color.lerp(
      node.tone.accent(context),
      scheme.primary,
      highlight,
    )!;
    final label = Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Text(
          node.label,
          style: style.copyWith(
            color: Color.lerp(
              style.color,
              scheme.onPrimaryContainer,
              highlight,
            ),
          ),
          maxLines: 3,
          textAlign: TextAlign.center,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
    if (node.shape == 'diamond') {
      return CustomPaint(
        painter: _DiamondPainter(
          fill: fill,
          border: border,
          width: 1.5 + highlight / 2,
        ),
        child: label,
      );
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        color: fill,
        border: Border.all(color: border, width: 1.5 + highlight / 2),
        borderRadius: BorderRadius.circular(
          node.shape == 'pill' ? 999 : HermesRadius.sm,
        ),
      ),
      child: label,
    );
  }
}

class _DiamondPainter extends CustomPainter {
  const _DiamondPainter({
    required this.fill,
    required this.border,
    this.width = 1.5,
  });
  final Color fill;
  final Color border;
  final double width;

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
          ..strokeWidth = width,
      );
  }

  @override
  bool shouldRepaint(_DiamondPainter oldDelegate) =>
      oldDelegate.fill != fill ||
      oldDelegate.border != border ||
      oldDelegate.width != width;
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
    this.focus = HermesFrameFocus.none,
    this.highlightColor,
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

  /// A walkthrough frame highlights an edge between two nodes it
  /// highlights and dims the others.
  final HermesFrameFocus focus;
  final Color? highlightColor;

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

  TextPainter _text(String text, double maxWidth, [double opacity = 1]) =>
      TextPainter(
        text: TextSpan(
          text: text,
          style: opacity == 1
              ? labelStyle
              : labelStyle.copyWith(
                  color: labelStyle.color?.withValues(
                    alpha: labelStyle.color!.a * opacity,
                  ),
                ),
        ),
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

    for (final edge in edges) {
      final from = layout.nodes[edge.from];
      final to = layout.nodes[edge.to];
      if (from == null || to == null) continue;
      final amount = math.min(
        focus.highlight(edge.from),
        focus.highlight(edge.to),
      );
      final opacity = focus.opacityOf(amount);
      final full = Color.lerp(edgeColor, highlightColor ?? edgeColor, amount)!;
      final color = full.withValues(alpha: full.a * opacity);
      final stroke = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5;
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
        canvas.drawPath(head, Paint()..color = color);
      }
      final text = edge.label;
      if (text != null) {
        final label = _text(text, 120, opacity);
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
      oldDelegate.labelBackground != labelBackground ||
      oldDelegate.focus != focus ||
      oldDelegate.highlightColor != highlightColor;
}
