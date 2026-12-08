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
      final batches = diagramCanvasBatches(source);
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
