import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/a2ui/hermes_diagram.dart';
import 'package:hermes_android/core/surfaces/a2ui/hermes_support.dart';
import 'package:hermes_android/core/surfaces/surface_layout_memory.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';

import 'support/a2ui_harness.dart';
import 'support/a2ui_payloads.dart';

/// Layout stability across revisions (openspec `hermes-catalog-v1-1`,
/// design C3-D5, tasks 4.1 and 4.2).

typedef _Graph = ({List<String> ids, List<(String, String)> edges});

/// A 20-node flow, five layers deep, with a side chain `n3 → n7 → n11`.
final _twenty = (
  ids: [for (var i = 0; i < 20; i++) 'n$i'],
  edges: const [
    ('n0', 'n1'), ('n0', 'n2'), ('n0', 'n3'), //
    ('n1', 'n4'), ('n1', 'n5'), ('n2', 'n5'), ('n2', 'n6'), ('n3', 'n7'),
    ('n4', 'n8'), ('n5', 'n8'), ('n5', 'n9'), ('n6', 'n9'), ('n6', 'n10'),
    ('n7', 'n11'), ('n8', 'n12'), ('n9', 'n12'), ('n9', 'n13'),
    ('n10', 'n13'), ('n10', 'n14'), ('n11', 'n14'), ('n12', 'n15'),
    ('n13', 'n15'), ('n13', 'n16'), ('n14', 'n16'), ('n14', 'n17'),
    ('n15', 'n18'), ('n16', 'n18'), ('n16', 'n19'), ('n17', 'n19'),
  ],
);

HermesDiagramLayout _layout(
  _Graph graph, {
  Map<String, HermesDiagramSlot>? previous,
  bool relayout = false,
}) => layoutHermesDiagram(
  nodes: [
    for (final id in graph.ids)
      HermesDiagramNode(id, id, HermesTone.neutral, 'box'),
  ],
  edges: [
    for (final (from, to) in graph.edges)
      HermesDiagramEdge(from, to, null, true),
  ],
  groups: const [],
  sizes: {for (final id in graph.ids) id: const Size(80, 48)},
  down: true,
  previous: previous,
  relayout: relayout,
);

/// The nodes of [before] that changed layer or relative order within their
/// layer in [after]. Layers are compared by rank among the shared nodes, so
/// a layer emptied by a removed node closing up counts as no move.
Set<String> _moved(
  Map<String, HermesDiagramSlot> before,
  Map<String, HermesDiagramSlot> after,
) {
  final shared = [
    for (final id in before.keys)
      if (after.containsKey(id)) id,
  ];
  int rank(Map<String, HermesDiagramSlot> of, String id) => ({
    for (final id in shared) of[id]!.layer,
  }.toList()..sort()).indexOf(of[id]!.layer);
  final moved = <String>{};
  for (final a in shared) {
    if (rank(before, a) != rank(after, a)) moved.add(a);
    for (final b in shared) {
      if (a == b || before[a]!.layer != before[b]!.layer) continue;
      if (after[a]!.layer != after[b]!.layer) continue;
      final wasBefore = before[a]!.order < before[b]!.order;
      if (wasBefore != after[a]!.order < after[b]!.order) moved.add(a);
    }
  }
  return moved;
}

void main() {
  test('adding one node to a 20-node diagram moves no existing node', () {
    final first = _layout(_twenty).placement;
    // A new node connected to two existing ones.
    final added = (
      ids: [..._twenty.ids, 'x'],
      edges: [..._twenty.edges, ('n0', 'x'), ('x', 'n5')],
    );
    // Laid out from scratch, the same revision does move nodes: the test
    // would catch a layout that ignored the previous placement.
    expect(_moved(first, _layout(added).placement), isNotEmpty);

    final kept = _layout(added, previous: first);
    expect(_moved(first, kept.placement), isEmpty);
    for (final id in _twenty.ids) {
      expect(kept.placement[id]!.layer, first[id]!.layer, reason: id);
    }
    // The new node sits after its predecessor and before its successor.
    expect(kept.placement['x']!.layer, 1);
    expect(kept.placement['n5']!.layer, 2);
    final rects = kept.nodes.values.toList();
    for (var i = 0; i < rects.length; i++) {
      for (var j = i + 1; j < rects.length; j++) {
        expect(rects[i].overlaps(rects[j]), isFalse);
      }
    }
  });

  test('removing a node reorders none of the others', () {
    final first = _layout(_twenty).placement;
    final removed = (
      ids: [..._twenty.ids]..remove('n3'),
      edges: [
        for (final edge in _twenty.edges)
          if (edge.$1 != 'n3' && edge.$2 != 'n3') edge,
      ],
    );
    // From scratch, n7 would become a source and its chain would move up.
    expect(_moved(first, _layout(removed).placement), isNotEmpty);

    final kept = _layout(removed, previous: first).placement;
    expect(_moved(first, kept), isEmpty);
    for (final id in removed.ids) {
      expect(kept[id]!.layer, first[id]!.layer, reason: id);
    }
  });

  test('a removed node leaves no empty layer and no gap in its layer', () {
    final graph = (
      ids: ['a', 'b', 'c', 'd'],
      edges: const [('a', 'b'), ('b', 'c'), ('a', 'd')],
    );
    final first = _layout(graph).placement;
    final kept = _layout((
      ids: ['a', 'c', 'd'],
      edges: const [('a', 'd')],
    ), previous: first).placement;
    // `c` keeps its layer below `a`, and `d` closes up to slot 0.
    expect(_moved(first, kept), isEmpty);
    expect(kept['d']!.order, 0);
    expect({for (final slot in kept.values) slot.layer}, {0, 1, 2});
  });

  test('a kept placement lays out the same revision the same way', () {
    final first = _layout(_twenty).placement;
    expect(_layout(_twenty, previous: first).placement, first);
  });

  test('an edge that closes a cycle moves nothing', () {
    final first = _layout(_twenty).placement;
    final cycle = (ids: _twenty.ids, edges: [..._twenty.edges, ('n18', 'n0')]);
    expect(_moved(first, _layout(cycle, previous: first).placement), isEmpty);
  });

  test('a new edge that forces a node lower moves it and what follows', () {
    final first = _layout(_twenty).placement;
    // n7 was on layer 2; an edge from n10 (layer 3) has to point down.
    final forced = (ids: _twenty.ids, edges: [..._twenty.edges, ('n10', 'n7')]);
    final kept = _layout(forced, previous: first).placement;
    expect(kept['n7']!.layer, greaterThan(kept['n10']!.layer));
    for (final (from, to) in forced.edges) {
      expect(kept[to]!.layer, greaterThan(kept[from]!.layer), reason: to);
    }
    // Only n7 and what it leads to move; everything else stays.
    final below = {'n7', 'n11', 'n14', 'n16', 'n17', 'n18', 'n19'};
    expect(_moved(first, kept), contains('n7'));
    expect(_moved(first, kept).difference(below), isEmpty);
  });

  group('tidy up', () {
    final first = _layout(_twenty).placement;
    final added = (
      ids: [..._twenty.ids, 'x'],
      edges: [..._twenty.edges, ('n0', 'x'), ('x', 'n5')],
    );

    test('a revision marked for re-layout is laid out from scratch', () {
      final fresh = _layout(added).placement;
      final tidied = _layout(added, previous: first, relayout: true);
      expect(tidied.placement, fresh);
      expect(
        tidied.placement,
        isNot(_layout(added, previous: first).placement),
      );
    });

    test('kept positions that break the bounds are laid out afresh', () {
      // Over the 40-node budget the kept positions cannot all be held.
      final big = (
        ids: [...added.ids, for (var i = 0; i < 20; i++) 'm$i'],
        edges: [
          ...added.edges,
          ('n0', 'm0'),
          for (var i = 1; i < 20; i++) ('m${i - 1}', 'm$i'),
        ],
      );
      expect(big.ids, hasLength(41));
      final kept = _layout(big, previous: first).placement;
      expect(kept, _layout(big).placement);
      expect(_moved(first, kept), isNotEmpty);
      // Within the bounds the same kind of revision keeps every node.
      final within = (
        ids: [...added.ids, for (var i = 0; i < 5; i++) 'm$i'],
        edges: [
          ...added.edges,
          ('n0', 'm0'),
          for (var i = 1; i < 5; i++) ('m${i - 1}', 'm$i'),
        ],
      );
      expect(
        _moved(first, _layout(within, previous: first).placement),
        isEmpty,
      );
    });
  });

  group('kept per surface', () {
    test('a revision is laid out from the last earlier one, every time', () {
      final memory = SurfaceLayoutMemory();
      expect(memory.basis<String>('s', 'd', 1), isNull);
      memory.remember('s', 'd', 1, placement: 'one', basis: null);
      // Drawn again at revision 1: still from scratch.
      expect(memory.basis<String>('s', 'd', 1), isNull);
      expect(memory.basis<String>('s', 'd', 2), 'one');
      memory.remember('s', 'd', 2, placement: 'two', basis: 'one');
      expect(memory.basis<String>('s', 'd', 2), 'one');
      expect(memory.basis<String>('s', 'd', 3), 'two');
      // An older revision neither reads nor overwrites the newer one.
      expect(memory.basis<String>('s', 'd', 1), isNull);
      memory.remember('s', 'd', 1, placement: 'old', basis: null);
      expect(memory.basis<String>('s', 'd', 3), 'two');
      expect(memory.basis<String>('s', 'other', 3), isNull);
      expect(memory.basis<String>('t', 'd', 3), isNull);
    });

    test('the least recently drawn surfaces are dropped first', () {
      final memory = SurfaceLayoutMemory(maxSurfaces: 2);
      memory
        ..remember('a', 'd', 1, placement: 'a', basis: null)
        ..remember('b', 'd', 1, placement: 'b', basis: null);
      expect(memory.basis<String>('a', 'd', 2), 'a');
      memory.remember('c', 'd', 1, placement: 'c', basis: null);
      expect(memory.basis<String>('a', 'd', 2), 'a');
      expect(memory.basis<String>('b', 'd', 2), isNull);
      memory.remove('a');
      expect(memory.basis<String>('a', 'd', 2), isNull);
    });

    SurfaceEnvelope revision(int revision, _Graph graph) => a2uiEnvelope(
      a2uiMessages([
        a2uiCard('root', 'diagram'),
        {
          'id': 'diagram',
          'component': 'Diagram',
          'nodes': [
            for (final id in graph.ids) {'id': id, 'label': id},
          ],
          'edges': [
            for (final (from, to) in graph.edges) {'from': from, 'to': to},
          ],
          'summary': 'A flow of ${graph.ids.length} steps.',
          'direction': 'down',
        },
      ], surfaceId: 's_flow'),
      surfaceId: 's_flow',
      revision: revision,
      title: 'Flow',
    );

    testWidgets('a new revision of a drawn diagram keeps its nodes', (
      tester,
    ) async {
      final memory = SurfaceLayoutMemory();
      final added = (
        ids: [..._twenty.ids, 'x'],
        edges: [..._twenty.edges, ('n0', 'x'), ('x', 'n5')],
      );
      var probe = await pumpA2ui(tester, revision(1, _twenty), layouts: memory);
      expect(probe.failures, isEmpty);
      final first = memory.basis<Map<String, HermesDiagramSlot>>(
        's_flow',
        'diagram',
        2,
      )!;
      expect(first, _layout(_twenty).placement);

      probe = await pumpA2ui(tester, revision(2, added), layouts: memory);
      expect(probe.failures, isEmpty);
      final second = memory.basis<Map<String, HermesDiagramSlot>>(
        's_flow',
        'diagram',
        3,
      )!;
      expect(second.keys, contains('x'));
      expect(_moved(first, second), isEmpty);
      // What is drawn follows the kept order: n4, n5 and n6 share a layer.
      double left(String id) => tester.getCenter(find.text(id)).dx;
      final drawn = ['n4', 'n5', 'n6']
        ..sort((a, b) => left(a).compareTo(left(b)));
      final kept = ['n4', 'n5', 'n6']
        ..sort((a, b) => second[a]!.order.compareTo(second[b]!.order));
      expect(drawn, kept);
    });
  });
}
