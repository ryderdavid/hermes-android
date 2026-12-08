// A Diagram over 40 nodes is a poster that opens a linked canvas (openspec
// hermes-catalog-v1-1 C3-D8, task 7.2).
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/services/app_notices.dart';
import 'package:hermes_android/core/surfaces/a2ui/hermes_diagram.dart';
import 'package:hermes_android/core/surfaces/a2ui/hermes_support.dart';
import 'package:hermes_android/core/surfaces/canvas/canvas_binding.dart';
import 'package:hermes_android/core/surfaces/canvas/canvas_document.dart';
import 'package:hermes_android/core/surfaces/canvas/canvas_gateway.dart';
import 'package:hermes_android/core/surfaces/canvas/canvas_wire.dart';
import 'package:hermes_android/core/surfaces/canvas/diagram_canvas.dart';
import 'package:hermes_android/core/surfaces/surface_store.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';

import 'support/a2ui_harness.dart';
import 'support/l10n_test_utils.dart';

SurfaceEnvelope _fixture(String name) => SurfaceEnvelope.parse(
  (jsonDecode(
        File(
          'test/fixtures/ui_surfaces/gateway/render/$name.json',
        ).readAsStringSync(),
      )
      as Map<String, dynamic>)['envelope'],
)!;

/// The gateway's 200-node fixture with its edges made up to the schema's
/// 400, each added one from a stage to the one three after it.
SurfaceEnvelope _fixture200With400Edges() {
  final json =
      jsonDecode(
            File(
              'test/fixtures/ui_surfaces/gateway/render/'
              'valid_diagram_200_nodes_v1_1.json',
            ).readAsStringSync(),
          )
          as Map<String, dynamic>;
  final envelope = json['envelope'] as Map<String, dynamic>;
  final messages = (envelope['payload'] as Map)['messages'] as List;
  final components =
      ((messages.first as Map)['createSurface'] as Map)['components'] as List;
  final diagram =
      components.firstWhere((c) => (c as Map)['component'] == 'Diagram') as Map;
  final edges = diagram['edges'] as List;
  for (var i = 0; edges.length < 400; i++) {
    edges.add({'from': 'n$i', 'to': 'n${i + 3}'});
  }
  return SurfaceEnvelope.parse(envelope)!;
}

/// A catalog 1.1 surface holding one Diagram of [count] nodes in a chain.
SurfaceEnvelope _diagram(int count) => SurfaceEnvelope.parse({
  'schema': 1,
  'surface_id': 's_d1a9a40000aa',
  'name': 'chain',
  'renderer': 'a2ui',
  'renderer_version': '1.0',
  'catalog_id': hermesCatalogId,
  'revision': 1,
  'title': 'Chain',
  'fallback_text': 'A chain of $count stages.',
  'status': 'ready',
  'actions': <String>[],
  'payload': {
    'messages': [
      {
        'version': '1.0',
        'createSurface': {
          'surfaceId': 's_d1a9a40000aa',
          'catalogId': hermesCatalogId,
          'components': [
            {
              'id': 'root',
              'component': 'Diagram',
              'summary': 'A chain of $count stages.',
              'nodes': [
                for (var i = 0; i < count; i++)
                  {'id': 'n$i', 'label': 'Stage $i'},
              ],
              'edges': [
                for (var i = 1; i < count; i++)
                  {'from': 'n${i - 1}', 'to': 'n$i'},
              ],
            },
          ],
        },
      },
    ],
  },
  'created_at': '2026-12-07T10:00:00Z',
  'updated_at': '2026-12-07T10:00:00Z',
})!;

/// The gateway's `ui.canvas.create` and `ui.canvas.apply`, in memory: one
/// canvas per request id, as the gateway keeps them per conversation.
class _Gateway extends ChangeNotifier
    implements CanvasGateway, CanvasGatewayExtras {
  @override
  bool canCreateCanvas = true;
  @override
  bool takesSelection = false;
  @override
  bool get canvasSupported => true;
  @override
  Listenable get supportChanges => this;

  final Map<String, String> _byRequest = {};
  final Map<String, CanvasDocument> documents = {};
  final Map<String, int> revisions = {};
  final List<String> creates = [];
  final List<List<Map<String, dynamic>>> applied = [];

  SurfaceEnvelope _envelope(String surfaceId, String title) =>
      SurfaceEnvelope.parse({
        'schema': 1,
        'surface_id': surfaceId,
        'name': 'canvas_${documents.length}',
        'renderer': 'canvas',
        'renderer_version': '1',
        'revision': revisions[surfaceId],
        'title': title,
        'fallback_text': 'Empty canvas.',
        'status': 'ready',
        'actions': ['ask_about', 'start_thread'],
        'payload': {
          'document': documents[surfaceId]!.toJson(),
          'facts': <String, dynamic>{},
        },
        'message_id': '77',
        'created_at': '2026-12-07T10:00:00Z',
        'updated_at': '2026-12-07T10:00:00Z',
      })!;

  @override
  Future<SurfaceEnvelope> createCanvas({
    required String title,
    required String requestId,
  }) async {
    creates.add(requestId);
    final surfaceId = _byRequest.putIfAbsent(requestId, () {
      final id = 's_c0ffee0000${(10 + documents.length).toRadixString(16)}';
      documents[id] = CanvasDocument.parse({
        'schema': 1,
        'elements': <Object>[],
      })!;
      revisions[id] = 1;
      return id;
    });
    // A repeat returns the canvas as it is now.
    return _envelope(surfaceId, title);
  }

  @override
  Future<int> apply({
    required String surfaceId,
    required int baseRevision,
    required String requestId,
    required List<Map<String, dynamic>> ops,
  }) async {
    applied.add(ops);
    expect(baseRevision, revisions[surfaceId]);
    expect(ops.length, lessThanOrEqualTo(CanvasLimits.maxOpsPerBatch));
    documents[surfaceId] = documents[surfaceId]!.apply(ops).document;
    return revisions[surfaceId] = revisions[surfaceId]! + 1;
  }

  @override
  Future<CanvasWatchResult> watch(String surfaceId) async =>
      const CanvasWatchResult(revision: null, facts: {});
  @override
  Future<void> unwatch(String surfaceId) async {}
  @override
  Future<CanvasImageResult> getImage(String surfaceId, String imageId) =>
      throw UnimplementedError();
  @override
  Future<CanvasImageResult> putImage(String surfaceId, Uint8List bytes) =>
      throw UnimplementedError();
}

Future<void> _pumpWithCanvas(
  WidgetTester tester,
  SurfaceEnvelope envelope,
  ChatCanvasBinding binding,
) async {
  await tester.pumpWidget(
    testAppWithL10n(
      Scaffold(
        body: CanvasScope(
          binding: binding,
          child: ListView(children: [a2uiSurfaceCard(envelope)]),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
}

void main() {
  group('in the card', () {
    testWidgets(
      '41 nodes (the gateway fixture) show a poster, not the drawing',
      (tester) async {
        final probe = await pumpA2ui(
          tester,
          _fixture('valid_diagram_41_nodes_v1_1'),
        );
        expect(probe.failures, isEmpty);
        expect(find.byKey(const Key('diagram-poster')), findsOneWidget);
        expect(find.text('41 nodes'), findsOneWidget);
        expect(find.text('Open in canvas'), findsOneWidget);
        // No node of the diagram is drawn.
        expect(find.text('Stage 0'), findsNothing);
        // Without a chat that serves canvases, it says so and cannot open.
        expect(
          find.text("This connection can't open canvases."),
          findsOneWidget,
        );
        final button = tester.widget<ButtonStyleButton>(
          find.byKey(const Key('diagram-poster-open')),
        );
        expect(button.onPressed, isNull);
      },
    );

    testWidgets('200 nodes (the gateway fixture) show a poster too', (
      tester,
    ) async {
      final probe = await pumpA2ui(
        tester,
        _fixture('valid_diagram_200_nodes_v1_1'),
      );
      expect(probe.failures, isEmpty);
      expect(find.text('200 nodes'), findsOneWidget);
    });

    testWidgets('200 nodes and 298 edges fit the canvas: no notice', (
      tester,
    ) async {
      await pumpA2ui(tester, _fixture('valid_diagram_200_nodes_v1_1'));
      expect(
        find.byKey(const Key('diagram-poster-edges-left-out')),
        findsNothing,
      );
    });

    testWidgets('200 nodes and 400 edges say how many edges are left out', (
      tester,
    ) async {
      final probe = await pumpA2ui(tester, _fixture200With400Edges());
      expect(probe.failures, isEmpty);
      expect(find.text('200 nodes'), findsOneWidget);
      // 500 elements: 200 nodes, 1 group and 299 edges; 101 do not fit.
      expect(
        find.text("101 connections don't fit in the canvas and are left out."),
        findsOneWidget,
      );
    });

    testWidgets('40 nodes are drawn natively and no canvas is made', (
      tester,
    ) async {
      final gateway = _Gateway();
      final binding = ChatCanvasBinding(
        store: SurfaceStore(),
        gateway: gateway,
      );
      addTearDown(binding.dispose);
      await _pumpWithCanvas(tester, _diagram(40), binding);
      expect(find.byKey(const Key('diagram-poster')), findsNothing);
      expect(find.text('Stage 0'), findsWidgets);
      expect(gateway.creates, isEmpty);
    });
  });

  group('open in canvas', () {
    testWidgets(
      'creates and fills a linked canvas once, and reuses it on reopen',
      (tester) async {
        final envelope = _fixture('valid_diagram_41_nodes_v1_1');
        final gateway = _Gateway();
        final opened = <String>[];
        final placed = <String>[];
        final binding = ChatCanvasBinding(
          store: SurfaceStore(),
          gateway: gateway,
          openWorkspace: opened.add,
        )..onCreated = placed.add;
        addTearDown(binding.dispose);
        await _pumpWithCanvas(tester, envelope, binding);

        await tester.tap(find.byKey(const Key('diagram-poster-open')));
        await tester.pumpAndSettle();
        expect(gateway.creates, hasLength(1));
        final canvasId = gateway.documents.keys.single;
        expect(opened, [canvasId]);
        expect(placed, [canvasId]);
        // 41 nodes, one group and 60 edges, all marked for the page's layout
        // in the diagram's direction.
        final document = gateway.documents[canvasId]!;
        final kinds = [for (final e in document.elements) e.kind];
        expect(kinds.where((k) => k == CanvasKind.node), hasLength(41));
        expect(kinds.where((k) => k == CanvasKind.group), hasLength(1));
        expect(kinds.where((k) => k == CanvasKind.edge), hasLength(60));
        for (final element in document.elements) {
          if (element.kind == CanvasKind.edge) continue;
          expect(element.json['data'], {diagramLayoutMark: 'right'});
        }
        // The store holds the filled canvas at once, for the page's `init`.
        expect(
          CanvasDocument.ofPayload(
            binding.store.envelope(canvasId)!.payload,
          )!.elements,
          hasLength(102),
        );
        final fills = gateway.applied.length;

        // Reopen in the same chat: the same canvas, nothing sent again.
        await tester.tap(find.byKey(const Key('diagram-poster-open')));
        await tester.pumpAndSettle();
        expect(opened, [canvasId, canvasId]);
        expect(gateway.creates, hasLength(1));
        expect(gateway.applied, hasLength(fills));

        // The owner moves a node; later the chat is opened again (a new
        // binding, as after a restart). The same request id finds the same
        // canvas, which is not filled or laid out again.
        gateway.documents[canvasId] = document.apply([
          {
            'op': 'update',
            'id': 'n0',
            'patch': {'x': 900, 'y': 900},
          },
        ]).document;
        final again = <String>[];
        final restarted = ChatCanvasBinding(
          store: SurfaceStore(),
          gateway: gateway,
          openWorkspace: again.add,
        );
        addTearDown(restarted.dispose);
        await _pumpWithCanvas(tester, envelope, restarted);
        await tester.tap(find.byKey(const Key('diagram-poster-open')));
        await tester.pumpAndSettle();
        expect(again, [canvasId]);
        expect(gateway.creates, [gateway.creates.first, gateway.creates.first]);
        expect(gateway.applied, hasLength(fills));
        final moved = CanvasDocument.ofPayload(
          restarted.store.envelope(canvasId)!.payload,
        )!.elements.firstWhere((e) => e.id == 'n0');
        expect(moved.json['x'], 900);
      },
    );

    testWidgets(
      '200 nodes and 400 edges: every node and as many edges as fit',
      (tester) async {
        final gateway = _Gateway();
        final binding = ChatCanvasBinding(
          store: SurfaceStore(),
          gateway: gateway,
          openWorkspace: (_) {},
        );
        addTearDown(binding.dispose);
        await _pumpWithCanvas(tester, _fixture200With400Edges(), binding);
        await tester.tap(find.byKey(const Key('diagram-poster-open')));
        await tester.pumpAndSettle();
        final document = gateway.documents.values.single;
        final kinds = [for (final e in document.elements) e.kind];
        expect(kinds, hasLength(CanvasLimits.maxElements));
        expect(kinds.where((k) => k == CanvasKind.node), hasLength(200));
        expect(kinds.where((k) => k == CanvasKind.group), hasLength(1));
        expect(kinds.where((k) => k == CanvasKind.edge), hasLength(299));
        // The fill finished: no mark is left on it.
        expect(
          document.elements.where(
            (e) =>
                (e.json['data'] as Map?)?.containsKey(diagramFillMark) ?? false,
          ),
          isEmpty,
        );
      },
    );

    testWidgets(
      'a fill cut short after its first batch is finished on the next open',
      (tester) async {
        final envelope = _fixture('valid_diagram_200_nodes_v1_1');
        final gateway = _Gateway();
        // The app dies during the second batch: the gateway applied it, but
        // the answer never came.
        final dying = ChatCanvasBinding(
          store: SurfaceStore(),
          gateway: _DiesOnApply(gateway, after: 1),
          openWorkspace: (_) {},
        );
        await _pumpWithCanvas(tester, envelope, dying);
        await tester.tap(find.byKey(const Key('diagram-poster-open')));
        await tester.pumpAndSettle();
        dying.dispose();
        appNotices.dismiss();
        final canvasId = gateway.documents.keys.single;
        expect(gateway.applied, hasLength(2));
        final cut = gateway.documents[canvasId]!;
        expect(cut.elements, hasLength(2 * CanvasLimits.maxOpsPerBatch));
        expect(cut.elements.first.json['data'], {
          diagramLayoutMark: 'right',
          diagramFillMark: 'pending',
        });

        // The chat is opened again: the canvas is found unfinished, and
        // only what is missing is sent.
        final opened = <String>[];
        final restarted = ChatCanvasBinding(
          store: SurfaceStore(),
          gateway: gateway,
          openWorkspace: opened.add,
        );
        addTearDown(restarted.dispose);
        await _pumpWithCanvas(tester, envelope, restarted);
        await tester.tap(find.byKey(const Key('diagram-poster-open')));
        await tester.pumpAndSettle();
        expect(opened, [canvasId]);
        expect(gateway.applied, hasLength(3));
        final document = gateway.documents[canvasId]!;
        // 200 nodes, 1 group, 298 edges, each once, and the mark removed.
        expect(document.elements, hasLength(499));
        expect({for (final e in document.elements) e.id}, hasLength(499));
        expect(document.elements.first.json['data'], {
          diagramLayoutMark: 'right',
        });
        expect(
          CanvasDocument.ofPayload(
            restarted.store.envelope(canvasId)!.payload,
          )!.elements,
          hasLength(499),
        );

        // Finished now: a later open sends nothing.
        final later = ChatCanvasBinding(
          store: SurfaceStore(),
          gateway: gateway,
          openWorkspace: (_) {},
        );
        addTearDown(later.dispose);
        await _pumpWithCanvas(tester, envelope, later);
        await tester.tap(find.byKey(const Key('diagram-poster-open')));
        await tester.pumpAndSettle();
        expect(gateway.applied, hasLength(3));
      },
    );

    testWidgets('a failed create says so and the next tap tries again', (
      tester,
    ) async {
      final gateway = _Gateway()..canCreateCanvas = true;
      final binding = ChatCanvasBinding(
        store: SurfaceStore(),
        gateway: _FailingOnce(gateway),
        openWorkspace: (_) {},
      );
      addTearDown(binding.dispose);
      await _pumpWithCanvas(
        tester,
        _fixture('valid_diagram_41_nodes_v1_1'),
        binding,
      );
      await tester.tap(find.byKey(const Key('diagram-poster-open')));
      await tester.pumpAndSettle();
      expect(appNotices.toast?.message, "Couldn't open the canvas.");
      appNotices.dismiss();
      await tester.tap(find.byKey(const Key('diagram-poster-open')));
      await tester.pumpAndSettle();
      expect(gateway.documents, hasLength(1));
    });
  });

  group('the canvas elements of a diagram', () {
    List<HermesDiagramNode> nodes(int count) => [
      for (var i = 0; i < count; i++)
        HermesDiagramNode('n$i', 'Stage $i', HermesTone.neutral, 'box'),
    ];

    test('fit the canvas limits: 200 nodes and 400 edges', () {
      final source = DiagramCanvasSource(
        surfaceId: 's_d1a9a40000aa',
        componentId: 'root',
        title: 'Big',
        nodes: nodes(200),
        edges: [
          for (var i = 0; i < 400; i++)
            HermesDiagramEdge(
              'n${i % 200}',
              'n${(i * 7 + 1) % 200}',
              null,
              true,
            ),
        ],
        groups: const [
          HermesDiagramGroup('core', 'Core', ['n0', 'n1']),
        ],
        down: false,
      );
      final fill = diagramCanvasFill(source);
      expect(fill.edgesLeftOut, 400 - (500 - 201));
      final batches = fill.batches();
      expect(
        batches.every((b) => b.length <= CanvasLimits.maxOpsPerBatch),
        isTrue,
      );
      var document = CanvasDocument.parse({'schema': 1, 'elements': []})!;
      for (final batch in batches) {
        document = document.apply(batch).document;
      }
      expect(document.elements, hasLength(CanvasLimits.maxElements));
      expect(
        document.elements.where((e) => e.kind == CanvasKind.node),
        hasLength(200),
      );
      expect(
        document.elements.firstWhere((e) => e.id == 'n1').json['parent'],
        'core',
      );
      expect(document.elements.first.json['data'], {
        diagramLayoutMark: 'right',
      });
    });

    test('resume a cut fill: only what is missing, not what the owner '
        'removed', () {
      final source = DiagramCanvasSource(
        surfaceId: 's_d1a9a40000aa',
        componentId: 'root',
        title: 'Chain',
        nodes: nodes(300),
        edges: [
          for (var i = 1; i < 300; i++)
            HermesDiagramEdge('n${i - 1}', 'n$i', null, true),
        ],
        groups: const [],
      );
      final fill = diagramCanvasFill(source);
      expect(fill.edgesLeftOut, 300 + 299 - 500);
      final batches = fill.batches();
      expect(batches, hasLength(3));
      var document = CanvasDocument.parse({'schema': 1, 'elements': []})!;
      document = document.apply(batches.first).document;
      // The owner deletes a node of the first batch before the fill goes on.
      document = document.apply([
        {'op': 'delete', 'id': 'n5'},
      ]).document;
      final rest = fill.batches({
        for (final e in document.elements) e.id: e.json,
      });
      for (final batch in rest) {
        document = document.apply(batch).document;
      }
      final ids = {for (final e in document.elements) e.id};
      expect(ids, isNot(contains('n5')));
      expect(ids, contains('n299'));
      expect(
        document.elements
            .where((e) => e.json['data'] is Map)
            .every(
              (e) => !(e.json['data'] as Map).containsKey(diagramFillMark),
            ),
        isTrue,
      );
    });

    test('a fill of one batch carries no mark', () {
      final fill = diagramCanvasFill(
        DiagramCanvasSource(
          surfaceId: 's_d1a9a40000aa',
          componentId: 'root',
          title: 'Small',
          nodes: nodes(41),
          edges: const [],
          groups: const [],
        ),
      );
      final batches = fill.batches();
      expect(batches, hasLength(1));
      expect(batches.single.every((op) => op['op'] == 'create'), isTrue);
    });

    test('long labels: edges stop under the document byte limit', () {
      // The longest ids and labels the schema allows, in 4-byte characters.
      String id(int i) => 'n${i}_'.padRight(48, 'x');
      final fill = diagramCanvasFill(
        DiagramCanvasSource(
          surfaceId: 's_d1a9a40000aa',
          componentId: 'root',
          title: 'Wide',
          nodes: [
            for (var i = 0; i < 200; i++)
              HermesDiagramNode(id(i), '𝔸' * 120, HermesTone.neutral, 'box'),
          ],
          edges: [
            for (var i = 0; i < 400; i++)
              HermesDiagramEdge(
                id(i % 200),
                id((i + 1) % 200),
                '𝔸' * 80,
                true,
              ),
          ],
          groups: const [],
        ),
      );
      var document = CanvasDocument.parse({'schema': 1, 'elements': []})!;
      for (final batch in fill.batches()) {
        document = document.apply(batch).document;
      }
      expect(
        document.elements.where((e) => e.kind == CanvasKind.node),
        hasLength(200),
      );
      expect(
        utf8.encode(jsonEncode(document.toJson())).length,
        lessThanOrEqualTo(CanvasLimits.maxDocumentBytes),
      );
      // Fewer edges than the element limit would allow.
      expect(fill.edgesLeftOut, greaterThan(400 - (500 - 200)));
      expect(
        document.elements.where((e) => e.kind == CanvasKind.edge),
        hasLength(400 - fill.edgesLeftOut),
      );
    });

    test('link one diagram to one canvas by a stable request id', () {
      DiagramCanvasSource source(String surface, String component) =>
          DiagramCanvasSource(
            surfaceId: surface,
            componentId: component,
            title: 't',
            nodes: nodes(1),
            edges: const [],
            groups: const [],
          );
      final id = source('s_d1a9a40000aa', 'root').requestId;
      expect(id, source('s_d1a9a40000aa', 'root').requestId);
      expect(id, isNot(source('s_d1a9a40000aa', 'other').requestId));
      expect(id, isNot(source('s_d1a9a40000ab', 'root').requestId));
      expect(id.length, lessThanOrEqualTo(128));
    });
  });
}

/// Refuses the first `ui.canvas.create`, then behaves like [inner].
class _FailingOnce implements CanvasGateway, CanvasGatewayExtras {
  _FailingOnce(this.inner);
  final _Gateway inner;
  var _failed = false;

  @override
  bool get canCreateCanvas => inner.canCreateCanvas;
  @override
  bool get takesSelection => false;
  @override
  bool get canvasSupported => true;
  @override
  Listenable get supportChanges => inner;

  @override
  Future<SurfaceEnvelope> createCanvas({
    required String title,
    required String requestId,
  }) {
    if (!_failed) {
      _failed = true;
      throw StateError('no answer');
    }
    return inner.createCanvas(title: title, requestId: requestId);
  }

  @override
  Future<int> apply({
    required String surfaceId,
    required int baseRevision,
    required String requestId,
    required List<Map<String, dynamic>> ops,
  }) => inner.apply(
    surfaceId: surfaceId,
    baseRevision: baseRevision,
    requestId: requestId,
    ops: ops,
  );

  @override
  Future<CanvasWatchResult> watch(String surfaceId) => inner.watch(surfaceId);
  @override
  Future<void> unwatch(String surfaceId) => inner.unwatch(surfaceId);
  @override
  Future<CanvasImageResult> getImage(String surfaceId, String imageId) =>
      inner.getImage(surfaceId, imageId);
  @override
  Future<CanvasImageResult> putImage(String surfaceId, Uint8List bytes) =>
      inner.putImage(surfaceId, bytes);
}

/// Lets [after] `ui.canvas.apply` calls through; the next is applied by the
/// gateway, but its answer is lost (the app died). Later calls fail too.
class _DiesOnApply implements CanvasGateway, CanvasGatewayExtras {
  _DiesOnApply(this.inner, {required this.after});
  final _Gateway inner;
  final int after;
  var _calls = 0;

  @override
  bool get canCreateCanvas => inner.canCreateCanvas;
  @override
  bool get takesSelection => false;
  @override
  bool get canvasSupported => true;
  @override
  Listenable get supportChanges => inner;

  @override
  Future<SurfaceEnvelope> createCanvas({
    required String title,
    required String requestId,
  }) => inner.createCanvas(title: title, requestId: requestId);

  @override
  Future<int> apply({
    required String surfaceId,
    required int baseRevision,
    required String requestId,
    required List<Map<String, dynamic>> ops,
  }) async {
    final call = ++_calls;
    if (call > after + 1) throw StateError('gone');
    final revision = await inner.apply(
      surfaceId: surfaceId,
      baseRevision: baseRevision,
      requestId: requestId,
      ops: ops,
    );
    if (call > after) throw StateError('gone');
    return revision;
  }

  @override
  Future<CanvasWatchResult> watch(String surfaceId) => inner.watch(surfaceId);
  @override
  Future<void> unwatch(String surfaceId) => inner.unwatch(surfaceId);
  @override
  Future<CanvasImageResult> getImage(String surfaceId, String imageId) =>
      inner.getImage(surfaceId, imageId);
  @override
  Future<CanvasImageResult> putImage(String surfaceId, Uint8List bytes) =>
      inner.putImage(surfaceId, bytes);
}
