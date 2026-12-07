// Room reserved from the gateway's size_hint, one-line row text inline,
// surface events applied once per frame, and a card that keeps its element
// across revisions (openspec transcript-placement-and-streaming, tasks
// 4.1-4.4).
import 'dart:io';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/a2ui/a2ui_surface_renderer.dart';
import 'package:hermes_android/core/surfaces/chat_surfaces_binding.dart';
import 'package:hermes_android/core/surfaces/surface_local_state_store.dart';
import 'package:hermes_android/core/surfaces/surface_renderer.dart';
import 'package:hermes_android/core/surfaces/surface_store.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';
import 'package:hermes_android/core/surfaces/surfaces_preference.dart';
import 'package:hermes_android/core/utils/chat_display_items.dart';
import 'package:hermes_android/core/widgets/surface_card.dart';
import 'package:hermes_android/core/widgets/surface_skeleton.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/a2ui_payloads.dart';
import 'support/fake_surfaces.dart';
import 'support/l10n_test_utils.dart';

const _gatewayFixtures = 'test/fixtures/ui_surfaces/gateway';

/// A header and five rows, as the gateway hints it.
const _hint = {
  'v': 1,
  'blocks': [
    {'kind': 'text', 'lines': 1},
    {'kind': 'rows', 'count': 5},
  ],
};

Map<String, dynamic> _wire(
  SurfaceEnvelope surface, {
  Map<String, dynamic>? sizeHint,
}) => {
  'schema': 1,
  'surface_id': surface.surfaceId,
  'name': surface.name,
  'renderer': surface.renderer,
  'renderer_version': surface.rendererVersion,
  'catalog_id': surface.catalogId,
  'revision': surface.revision,
  'title': surface.title,
  'fallback_text': surface.fallbackText,
  'status': surface.status.wire,
  'actions': surface.actions,
  'payload': surface.payload,
  'size_hint': ?sizeHint,
};

Map<String, dynamic> _statusRow(String id, String label) => {
  'id': id,
  'component': 'StatusRow',
  'label': label,
  'status': 'ok',
};

/// A streaming surface whose five rows have not arrived yet.
SurfaceEnvelope _streamingShell() => a2uiEnvelope(
  a2uiMessages([
    a2uiCard('root', 'col'),
    a2uiColumn('col', ['head', 'r0', 'r1', 'r2', 'r3', 'r4']),
    a2uiText('head', 'Deploy status'),
  ]),
  status: SurfaceStatus.streaming,
);

/// The patch that brings row [index] in.
Map<String, dynamic> _rowPatch(int index) => {
  'surface_id': a2uiSurfaceId,
  'base_revision': index + 1,
  'revision': index + 2,
  'status': 'streaming',
  'messages': [
    {
      'version': '1.0',
      'updateComponents': {
        'surfaceId': a2uiSurfaceId,
        'components': [_statusRow('r$index', 'Region $index')],
      },
    },
  ],
};

/// Draws the store's surface as the chat would, and returns the card
/// frame's height after the snapshot and after each row patch.
Future<List<double>> _heightsWhileRowsFillIn(
  WidgetTester tester, {
  Map<String, dynamic>? sizeHint,
}) async {
  final store = SurfaceStore(fetch: (_) async => fail('no read is needed'));
  addTearDown(store.dispose);
  final registry = SurfaceRendererRegistry([A2uiSurfaceRenderer()]);
  final failures = <String>[];
  await tester.pumpWidget(
    testAppWithL10n(
      Scaffold(
        body: ListenableBuilder(
          listenable: store,
          builder: (context, _) {
            final entry = store.entry(a2uiSurfaceId);
            return ListView(
              children: [
                if (entry != null)
                  SurfaceCard.entry(
                    entry: entry,
                    registry: registry,
                    onRenderFailure: failures.add,
                  ),
              ],
            );
          },
        ),
      ),
    ),
  );
  final frame = find.byKey(const Key('surface-card-frame'));
  final heights = <double>[];
  store.applyEvent(SurfaceEventType.snapshot, {
    'surface': _wire(_streamingShell(), sizeHint: sizeHint),
  });
  await tester.pump();
  heights.add(tester.getSize(frame).height);
  for (var i = 0; i < 5; i++) {
    store.applyEvent(SurfaceEventType.patch, _rowPatch(i));
    await tester.pump();
    heights.add(tester.getSize(frame).height);
  }
  expect(find.text('Region 4'), findsOneWidget);
  expect(failures, isEmpty);
  return heights;
}

/// Counts the layouts of its subtree.
class _LayoutProbe extends SingleChildRenderObjectWidget {
  const _LayoutProbe({required this.onLayout, required super.child});

  final VoidCallback onLayout;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderLayoutProbe(onLayout);
}

class _RenderLayoutProbe extends RenderProxyBox {
  _RenderLayoutProbe(this.onLayout);

  final VoidCallback onLayout;

  @override
  void performLayout() {
    onLayout();
    super.performLayout();
  }
}

Future<ChatSurfacesBinding> _binding(WidgetTester tester) async {
  final binding = ChatSurfacesBinding(
    gateway: FakeSurfacesGateway(),
    localState: SurfaceLocalStateStore(
      scope: 'reservation-test',
      preferences: SharedPreferences.getInstance(),
      debounce: const Duration(milliseconds: 10),
    ),
  );
  addTearDown(binding.dispose);
  return binding;
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    surfacesEnabled.value = true;
  });
  tearDown(() => surfacesEnabled.value = false);

  group('size_hint on the wire (4.1)', () {
    test('is read from every gateway fixture envelope that carries one', () {
      var seen = 0;
      void visit(Object? node) {
        if (node is Map) {
          if (node.containsKey('size_hint') && node.containsKey('schema')) {
            final raw = node['size_hint'] as Map;
            final envelope = SurfaceEnvelope.parse(node);
            if (envelope != null) {
              seen++;
              expect(
                envelope.sizeHint?.blocks.length,
                (raw['blocks'] as List).length,
              );
            }
          }
          node.values.forEach(visit);
        } else if (node is List) {
          node.forEach(visit);
        }
      }

      for (final file in Directory(
        _gatewayFixtures,
      ).listSync(recursive: true)) {
        if (file is File && file.path.endsWith('.json')) {
          visit(jsonDecode(file.readAsStringSync()));
        }
      }
      expect(seen, greaterThan(10));
    });

    test('reads blocks, skips unknown kinds, refuses another version', () {
      final hint = SurfaceSizeHint.parse({
        'v': 1,
        'blocks': [
          {'kind': 'text', 'lines': 1},
          {'kind': 'rows', 'count': 5},
          {'kind': 'chart', 'aspect': 1.6},
          {'kind': 'hologram', 'depth': 3},
          {'kind': 'rows', 'count': -1},
          {'kind': 'media'},
        ],
      })!;
      expect(hint.blocks, const [
        SurfaceSizeBlock(SurfaceSizeBlockKind.text, amount: 1),
        SurfaceSizeBlock(SurfaceSizeBlockKind.rows, amount: 5),
        SurfaceSizeBlock(SurfaceSizeBlockKind.chart, aspect: 1.6),
        SurfaceSizeBlock(SurfaceSizeBlockKind.media),
      ]);
      expect(
        SurfaceSizeHint.parse({'v': 2, 'blocks': _hint['blocks']}),
        isNull,
      );
      expect(
        SurfaceSizeHint.parse({
          'v': 1,
          'blocks': [
            {'kind': 'hologram'},
          ],
        }),
        isNull,
      );
      expect(SurfaceSizeHint.parse(null), isNull);
    });

    test('an envelope without one has none; it is kept with the payload '
        'let go and through a patch', () {
      final plain = SurfaceEnvelope.parse(_wire(_streamingShell()))!;
      expect(plain.sizeHint, isNull);
      final hinted = SurfaceEnvelope.parse(
        _wire(_streamingShell(), sizeHint: _hint),
      )!;
      expect(hinted.sizeHint!.blocks, hasLength(2));
      expect(hinted.withoutPayload().sizeHint, same(hinted.sizeHint));
      expect(hinted.copyWith(revision: 2).sizeHint, same(hinted.sizeHint));
    });
  });

  group('reserved height (4.1)', () {
    testWidgets('a surface with a hint never changes height as rows fill in', (
      tester,
    ) async {
      final heights = await _heightsWhileRowsFillIn(tester, sizeHint: _hint);
      expect(heights.toSet(), hasLength(1), reason: '$heights');
    });

    testWidgets('a surface without one behaves as before: it grows', (
      tester,
    ) async {
      final heights = await _heightsWhileRowsFillIn(tester);
      for (var i = 1; i < heights.length; i++) {
        expect(heights[i], greaterThan(heights[i - 1]), reason: '$heights');
      }
    });

    testWidgets('the first frame reserves the room with component skeletons', (
      tester,
    ) async {
      final hint = SurfaceSizeHint.parse(_hint);
      final registry = SurfaceRendererRegistry([A2uiSurfaceRenderer()]);
      Widget loading(SurfaceSizeHint? hint) => testAppWithL10n(
        Scaffold(
          body: ListView(
            children: [
              SurfaceCard(
                surfaceId: a2uiSurfaceId,
                title: 'Deploy',
                fallbackText: 'Five regions deploying.',
                status: SurfaceStatus.streaming,
                registry: registry,
                loading: true,
                sizeHint: hint,
              ),
            ],
          ),
        ),
      );
      await tester.pumpWidget(loading(hint));
      final skeleton = find.byKey(const Key('surface-skeleton'));
      expect(skeleton, findsOneWidget);
      final context = tester.element(skeleton);
      expect(
        tester.getSize(skeleton).height,
        SurfaceReservation.of(
          context,
        ).height(hint!, tester.getSize(skeleton).width),
      );
      // A screen reader hears the summary meanwhile.
      expect(find.bySemanticsLabel('Five regions deploying.'), findsOneWidget);
      final loadingHeight = tester
          .getSize(find.byKey(const Key('surface-card-frame')))
          .height;

      // Drawn and streaming, the card's frame is exactly as tall: the
      // footer that says it is drawing is there in both (surface-streaming).
      final streamed = await _heightsWhileRowsFillIn(tester, sizeHint: _hint);
      expect(streamed.first, loadingHeight);

      // No hint: the summary stands in, as before.
      await tester.pumpWidget(loading(null));
      expect(find.byKey(const Key('surface-skeleton')), findsNothing);
      expect(find.text('Five regions deploying.'), findsOneWidget);
    });
  });

  group('row text (4.2)', () {
    final label =
        'Rolling out the release to every region in the fleet, '
        'one availability zone at a time, then verifying the health checks.';

    SurfaceEnvelope rowSurface() => a2uiEnvelope(
      a2uiMessages([
        a2uiCard('root', 'col'),
        a2uiColumn('col', ['row']),
        _statusRow('row', label),
      ]),
    );

    testWidgets('a 120-character label is one line inline', (tester) async {
      expect(label.length, 120);
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final store = SurfaceStore();
      addTearDown(store.dispose);
      store.applySnapshot(rowSurface());
      await tester.pumpWidget(
        testAppWithL10n(
          Scaffold(
            body: ListView(
              children: [
                SurfaceCard.entry(
                  entry: store.entry(a2uiSurfaceId)!,
                  registry: SurfaceRendererRegistry([A2uiSurfaceRenderer()]),
                ),
              ],
            ),
          ),
        ),
      );
      final text = find.byKey(const Key('surface-status-row-label'));
      final widget = tester.widget<Text>(text);
      expect(widget.maxLines, 1);
      expect(widget.overflow, TextOverflow.ellipsis);
      final paragraph = tester.renderObject<RenderParagraph>(
        find.descendant(of: text, matching: find.byType(RichText)),
      );
      expect(paragraph.didExceedMaxLines, isTrue);
      final line = widget.style!.fontSize! * widget.style!.height!;
      expect(tester.getSize(text).height, closeTo(line, 0.5));
    });

    testWidgets('the expanded view shows it in full', (tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        testAppWithL10n(
          Scaffold(
            body: Builder(
              builder: (context) => A2uiSurfaceRenderer().buildWorkspace(
                context,
                SurfaceRenderRequest(
                  envelope: rowSurface(),
                  onFailure: (reason) => fail(reason),
                ),
              ),
            ),
          ),
        ),
      );
      final text = find.byKey(const Key('surface-status-row-label'));
      final widget = tester.widget<Text>(text);
      expect(widget.maxLines, isNull);
      final line = widget.style!.fontSize! * widget.style!.height!;
      expect(tester.getSize(text).height, greaterThan(line * 1.5));
    });
  });

  group('coalescing (4.3)', () {
    testWidgets('five events in one frame cause one layout', (tester) async {
      final binding = await _binding(tester);
      var layouts = 0;
      await tester.pumpWidget(
        testAppWithL10n(
          Scaffold(
            body: ListenableBuilder(
              listenable: binding,
              builder: (context, _) => ListView(
                children: [
                  _LayoutProbe(
                    onLayout: () => layouts++,
                    child: binding.buildItem(
                      context,
                      const ChatSurfaceItem(surfaceId: a2uiSurfaceId),
                    )!,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      binding.applyEvent(SurfaceEventType.snapshot, {
        'surface': _wire(
          a2uiEnvelope(
            a2uiMessages(
              [
                a2uiCard('root', 'col'),
                a2uiColumn('col', ['value']),
                a2uiText('value', a2uiPath('/value')),
              ],
              data: {'value': 'v0'},
            ),
          ),
        ),
      });
      await tester.pumpAndSettle();
      expect(find.text('v0'), findsOneWidget);

      var notifications = 0;
      binding.store.addListener(() => notifications++);
      layouts = 0;
      for (var i = 1; i <= 5; i++) {
        binding.applyEvent(SurfaceEventType.patch, {
          'surface_id': a2uiSurfaceId,
          'base_revision': i,
          'revision': i + 1,
          'messages': [
            {
              'version': '1.0',
              'updateDataModel': {
                'surfaceId': a2uiSurfaceId,
                'path': '/value',
                'value': 'v$i',
              },
            },
          ],
        });
      }
      // Nothing is applied before the frame.
      expect(binding.store.entry(a2uiSurfaceId)!.revision, 1);
      expect(notifications, 0);

      await tester.pump();
      expect(binding.store.entry(a2uiSurfaceId)!.revision, 6);
      expect(find.text('v5'), findsOneWidget);
      expect(notifications, 1);
      expect(layouts, 1);
      // Let the local state's debounced write land.
      await tester.pump(const Duration(milliseconds: 20));
    });
  });

  group('stable keys (4.4)', () {
    testWidgets('a new revision keeps the same element, even as rows above '
        'it change', (tester) async {
      final binding = await _binding(tester);
      final items = ValueNotifier<List<Object?>>([
        'a',
        'b',
        const ChatSurfaceItem(surfaceId: a2uiSurfaceId),
      ]);
      addTearDown(items.dispose);
      SurfaceEnvelope revision(int n, String label) => a2uiEnvelope(
        a2uiMessages([
          a2uiCard('root', 'col'),
          a2uiColumn('col', ['label']),
          a2uiText('label', label),
        ]),
        revision: n,
      );
      await tester.pumpWidget(
        testAppWithL10n(
          Scaffold(
            body: ListenableBuilder(
              listenable: Listenable.merge([binding, items]),
              builder: (context, _) {
                final list = items.value;
                return ListView.builder(
                  itemCount: list.length,
                  findChildIndexCallback: (key) =>
                      ChatSurfacesBinding.indexOfItemKey(key, list),
                  itemBuilder: (context, index) {
                    final item = list[index];
                    if (item is String) {
                      return SizedBox(
                        key: ValueKey<String>('row:$item'),
                        height: 40,
                        child: Text(item),
                      );
                    }
                    return binding.buildItem(context, item)!;
                  },
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      binding.applyEvent(SurfaceEventType.snapshot, {
        'surface': _wire(revision(1, 'First take')),
      });
      await tester.pumpAndSettle();
      expect(find.text('First take'), findsOneWidget);
      final host = tester.state(find.byType(SurfaceCardHost));
      final card = tester.state(find.byType(SurfaceCard));

      // Revision 2 arrives in the same frame as a row above is folded away.
      items.value = ['b', const ChatSurfaceItem(surfaceId: a2uiSurfaceId)];
      binding.applyEvent(SurfaceEventType.snapshot, {
        'surface': _wire(revision(2, 'Second take')),
      });
      await tester.pumpAndSettle();
      expect(find.text('Second take'), findsOneWidget);
      expect(tester.state(find.byType(SurfaceCardHost)), same(host));
      expect(tester.state(find.byType(SurfaceCard)), same(card));
    });

    test('only a surface card key is looked up', () {
      const items = ['x', ChatSurfaceItem(surfaceId: 's_1')];
      expect(
        ChatSurfacesBinding.indexOfItemKey(
          const ValueKey<String>('surface:s_1'),
          items,
        ),
        1,
      );
      expect(
        ChatSurfacesBinding.indexOfItemKey(
          const ValueKey<String>('surface:s_2'),
          items,
        ),
        isNull,
      );
      expect(
        ChatSurfacesBinding.indexOfItemKey(const ValueKey<String>('x'), items),
        isNull,
      );
    });
  });
}
