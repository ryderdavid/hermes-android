// The Hermes catalog beyond its first slice: data, brainstorm, content and
// control components, drawn from real A2UI payloads by the real renderer.
import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/a2ui/hermes_catalog_checks.dart';
import 'package:hermes_android/core/surfaces/a2ui/hermes_diagram.dart';
import 'package:hermes_android/core/surfaces/a2ui/hermes_support.dart';
import 'package:hermes_android/core/surfaces/a2ui/hermes_surface_scope.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';
import 'package:hermes_android/core/widgets/markdown_code_block.dart';

import 'support/a2ui_harness.dart';
import 'support/a2ui_payloads.dart';
import 'support/catalog_payloads.dart';

Future<A2uiProbe> _pump(
  WidgetTester tester,
  SurfaceEnvelope surface, {
  Size size = const Size(412, 892),
}) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  final probe = await pumpA2ui(tester, surface);
  await tester.pump();
  return probe;
}

/// The actions a surface sent, as `[name, context]` pairs.
List<List<Object>> _sent(A2uiProbe probe) => [
  for (final (name, context) in probe.actions) [name, context],
];

void _expectDrawn(WidgetTester tester, A2uiProbe probe) {
  expect(probe.failures, isEmpty);
  expect(find.byKey(const Key('surface-card-fallback')), findsNothing);
  expect(tester.takeException(), isNull);
}

void _expectFallback(A2uiProbe probe, String code) {
  expect(probe.failures, ['invalid_payload:$code']);
  expect(find.byKey(const Key('surface-card-fallback')), findsOneWidget);
}

/// The semantics label that contains [text].
String _spoken(WidgetTester tester, String text) {
  final node = tester.getSemantics(
    find.bySemanticsLabel(RegExp(RegExp.escape(text))).first,
  );
  return node.label;
}

void main() {
  group('Chart', () {
    testWidgets('a line chart is drawn and reads its summary and values', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final probe = await _pump(tester, lineChartSurface());
      _expectDrawn(tester, probe);
      expect(find.byType(LineChart), findsOneWidget);
      final label = _spoken(tester, 'Latency peaked');
      expect(label, contains('Latency peaked at hour 2: p95 reached 320 ms.'));
      expect(label, contains('p50: 0 80, 1 82, 2 95'));
      expect(label, contains('p95: 0 180, 1 190, 2 320'));
      // A legend names both series; the axis titles are shown.
      expect(find.text('p50'), findsOneWidget);
      expect(find.text('p95'), findsOneWidget);
      expect(find.text('Hour'), findsOneWidget);
      expect(find.text('ms'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('bar, scatter and pie are drawn with their values spoken', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      var probe = await _pump(tester, barChartSurface());
      _expectDrawn(tester, probe);
      expect(find.byType(BarChart), findsOneWidget);
      expect(
        _spoken(tester, 'Compute fell'),
        contains('2026: Compute 540, Storage 310, Network 120'),
      );

      probe = await _pump(tester, scatterChartSurface());
      _expectDrawn(tester, probe);
      expect(find.byType(ScatterChart), findsOneWidget);
      expect(_spoken(tester, 'Duration grows'), contains('Runs: 1 12, 2 19'));

      probe = await _pump(tester, pieChartSurface());
      _expectDrawn(tester, probe);
      expect(find.byType(PieChart), findsOneWidget);
      expect(
        _spoken(tester, 'Media is 61%'),
        contains('Media 61, Backups 24, Other 15'),
      );
      // Each slice is named in the legend with its value.
      expect(find.text('Media  61'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('a chart follows a slider with no request', (tester) async {
      final handle = tester.ensureSemantics();
      final probe = await _pump(
        tester,
        gatewayRender('valid_chart_follows_slider'),
      );
      _expectDrawn(tester, probe);
      expect(_spoken(tester, 'Balance now'), contains('In a year 1040'));

      final slider = tester.widget<Slider>(find.byType(Slider));
      slider.onChanged!(8);
      await tester.pump();
      expect(_spoken(tester, 'Balance now'), contains('In a year 1080'));
      expect(probe.actions, isEmpty);
      handle.dispose();
    });

    testWidgets('series colours come from the colour scheme', (tester) async {
      final probe = await _pump(tester, lineChartSurface());
      _expectDrawn(tester, probe);
      final scheme = Theme.of(tester.element(find.byType(LineChart)))
          .colorScheme;
      final bars = tester.widget<LineChart>(find.byType(LineChart)).data;
      expect(bars.lineBarsData[0].color, scheme.primary);
      expect(bars.lineBarsData[1].color, scheme.tertiary);
    });

    testWidgets('over its limits a chart is not drawn', (tester) async {
      for (final (surface, code) in [
        (
          catalogSurface('s_x', 'Too many series', [
            chartComponent('root', 'line', [
              for (var index = 0; index < 7; index++)
                chartSeries('s$index', [(0, 1)]),
            ]),
          ]),
          'limit',
        ),
        (
          catalogSurface('s_x', 'Too many points', [
            chartComponent('root', 'line', [
              chartSeries('s', [for (var x = 0; x < 501; x++) (x, x)]),
            ]),
          ]),
          'limit',
        ),
        (
          catalogSurface('s_x', 'Two pies', [
            chartComponent('root', 'pie', [
              chartSeries('a', [('x', 1)]),
              chartSeries('b', [('y', 1)]),
            ]),
          ]),
          'limit',
        ),
        (
          catalogSurface('s_x', 'Thirteen slices', [
            chartComponent('root', 'pie', [
              chartSeries('a', [for (var x = 0; x < 13; x++) ('s$x', 1)]),
            ]),
          ]),
          'limit',
        ),
        (
          catalogSurface('s_x', 'Radar', [
            chartComponent('root', 'radar', [
              chartSeries('a', [(0, 1)]),
            ]),
          ]),
          'enum',
        ),
      ]) {
        final probe = await _pump(tester, surface);
        _expectFallback(probe, code);
        expect(find.byType(LineChart), findsNothing);
        expect(find.byType(PieChart), findsNothing);
        await tester.pumpWidget(const SizedBox.shrink());
      }
    });

    testWidgets('a bound series over the limit is a table, not refused', (
      tester,
    ) async {
      final probe = await _pump(
        tester,
        catalogSurface(
          's_bound',
          'Bound',
          [
            {
              'id': 'root',
              'component': 'Chart',
              'kind': 'line',
              'series': a2uiPath('/series'),
              'summary': 'Many points.',
            },
          ],
          data: {
            'series': [
              {
                'name': 'all',
                'points': [
                  for (var x = 0; x < 620; x++) {'x': x, 'y': x},
                ],
              },
            ],
          },
        ),
      );
      _expectDrawn(tester, probe);
      // More points than a chart draws: the values as a table of at most
      // 200 rows (C3-D4). x and y are equal, so a kept row shows its number
      // twice.
      expect(find.byType(LineChart), findsNothing);
      expect(find.byKey(const Key('surface-chart-table')), findsOneWidget);
      expect(
        find.text('Shown as a table: it has more points than a chart can draw'),
        findsOneWidget,
      );
      expect(find.text('199'), findsNWidgets(2));
      expect(find.text('200'), findsNothing);
    });
  });

  group('Sparkline and BarList', () {
    testWidgets('a sparkline reads its label, latest value and values', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final probe = await _pump(tester, sparklineSurface());
      _expectDrawn(tester, probe);
      expect(find.byKey(const Key('surface-sparkline')), findsOneWidget);
      final label = _spoken(tester, 'WAN latency');
      expect(label, contains('latest 14 ms now'));
      expect(label, contains('11 values from 12 to 30'));
      expect(label, contains('Values: 12, 13, 12, 14, 30'));
      handle.dispose();
    });

    testWidgets('a bar list reads each bar and scales to the largest', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final probe = await _pump(tester, barListSurface());
      _expectDrawn(tester, probe);
      expect(find.bySemanticsLabel('Mac Studio: 41.2 GB'), findsOneWidget);
      expect(find.bySemanticsLabel('Pixel 10: 2.1 GB'), findsOneWidget);
      final bars = tester
          .widgetList<FractionallySizedBox>(find.byType(FractionallySizedBox))
          .map((box) => box.widthFactor!)
          .toList();
      expect(bars.first, 1.0);
      expect(bars.last, closeTo(2.1 / 41.2, 1e-9));
      handle.dispose();
    });

    testWidgets('lists over their limits are not drawn', (tester) async {
      var probe = await _pump(
        tester,
        catalogSurface('s_x', 'Bars', [
          {
            'id': 'root',
            'component': 'BarList',
            'items': [
              for (var index = 0; index < 31; index++)
                {'label': 'i$index', 'value': index},
            ],
          },
        ]),
      );
      _expectFallback(probe, 'limit');
      await tester.pumpWidget(const SizedBox.shrink());
      probe = await _pump(
        tester,
        catalogSurface('s_x', 'Spark', [
          {
            'id': 'root',
            'component': 'Sparkline',
            'values': [for (var index = 0; index < 501; index++) index],
          },
        ]),
      );
      _expectFallback(probe, 'limit');
    });
  });

  group('Table', () {
    testWidgets('cells are read with their headings; numbers are grouped', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final probe = await _pump(tester, tableSurface());
      _expectDrawn(tester, probe);
      expect(find.text('2,534'), findsOneWidget);
      expect(find.bySemanticsLabel('Passed: 2,534'), findsOneWidget);
      expect(find.bySemanticsLabel('Green: No'), findsOneWidget);
      expect(
        _spoken(tester, 'Table, 3 rows'),
        contains('Columns: Suite, Passed, Green. As of 14:02'),
      );
      // A number column is aligned to the end.
      expect(tester.widget<Text>(find.text('2,534')).textAlign, TextAlign.end);
      handle.dispose();
    });

    testWidgets(
      'a wide table scrolls sideways inside itself and adds no vertical '
      'scroll area',
      (tester) async {
        final probe = await _pump(tester, tableSurface(rows: 30, columns: 8));
        _expectDrawn(tester, probe);
        final scroll = find.byKey(const Key('surface-table-scroll'));
        final table = tester.getSize(find.byType(Table));
        expect(table.width, greaterThan(tester.getSize(scroll).width));
        expect(
          tester.widget<SingleChildScrollView>(scroll).scrollDirection,
          Axis.horizontal,
        );
        // The only vertical scrollable is the transcript's own list.
        final vertical = tester
            .widgetList<Scrollable>(find.byType(Scrollable))
            .where((s) => s.axisDirection == AxisDirection.down);
        expect(vertical, hasLength(1));
        // Dragging the table sideways moves it, not the page.
        final before = tester.getTopLeft(find.text('Suite')).dx;
        await tester.drag(scroll, const Offset(-200, 0));
        await tester.pump();
        expect(tester.getTopLeft(find.text('Suite')).dx, lessThan(before));
        // It says that there is more: a bar under it shows the part in
        // view, and the thumb moves with the table.
        final bar = find.byKey(const Key('surface-table-scrollbar'));
        final thumb = find.byKey(const Key('surface-table-scrollbar-thumb'));
        expect(bar, findsOneWidget);
        expect(
          tester.getSize(thumb).width,
          lessThan(tester.getSize(bar).width),
        );
        final thumbAt = tester.getTopLeft(thumb).dx;
        // Scrolled to the end, the last column is whole and clear of the
        // card's edge.
        final position = tester
            .state<ScrollableState>(
              find.descendant(of: scroll, matching: find.byType(Scrollable)),
            )
            .position;
        position.jumpTo(position.maxScrollExtent);
        await tester.pump();
        final tableRect = tester.getRect(find.byType(Table));
        final view = tester.getRect(scroll);
        expect(tableRect.right, lessThanOrEqualTo(view.right - 8));
        expect(tester.getTopLeft(thumb).dx, greaterThan(thumbAt));
        expect(
          tester.getRect(thumb).right,
          closeTo(tester.getRect(bar).right, 0.5),
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('a bound row list over 200 is cut; a literal one is refused', (
      tester,
    ) async {
      Map<String, dynamic> table(Object rows) => {
        'id': 'root',
        'component': 'Table',
        'columns': [
          {'key': 'n', 'label': 'N'},
        ],
        'rows': rows,
      };
      final many = [
        for (var index = 0; index < 230; index++) {'n': 'row $index'},
      ];
      var probe = await _pump(
        tester,
        catalogSurface(
          's_t',
          'Bound',
          [table(a2uiPath('/rows'))],
          data: {'rows': many},
        ),
      );
      _expectDrawn(tester, probe);
      expect(tester.widget<Table>(find.byType(Table)).children, hasLength(201));

      await tester.pumpWidget(const SizedBox.shrink());
      probe = await _pump(tester, catalogSurface('s_t', 'Lit', [table(many)]));
      _expectFallback(probe, 'limit');

      await tester.pumpWidget(const SizedBox.shrink());
      probe = await _pump(
        tester,
        catalogSurface('s_t', 'Nine columns', [
          {
            'id': 'root',
            'component': 'Table',
            'columns': [
              for (var index = 0; index < 9; index++)
                {'key': 'k$index', 'label': 'K$index'},
            ],
            'rows': <Object>[],
          },
        ]),
      );
      _expectFallback(probe, 'limit');
    });
  });

  group('Diagram', () {
    testWidgets('is laid out by the app and reads its structure', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final probe = await _pump(tester, diagramSurface());
      _expectDrawn(tester, probe);
      for (final label in ['Merge', 'Build', 'Tests pass?', 'Ship', 'Fix']) {
        expect(find.text(label), findsOneWidget);
      }
      // Top to bottom: each layer is below the one before.
      double top(String label) => tester.getTopLeft(find.text(label)).dy;
      expect(top('Merge'), lessThan(top('Build')));
      expect(top('Build'), lessThan(top('Tests pass?')));
      expect(top('Tests pass?'), lessThan(top('Ship')));
      expect(top('Ship'), closeTo(top('Fix'), 12));

      final label = _spoken(tester, 'A merge is built');
      expect(label, contains('Nodes: Merge, Build, Tests pass?, Ship, Fix'));
      expect(label, contains('Merge to Build'));
      expect(label, contains('Tests pass? to Ship (yes)'));
      expect(label, contains('Group CI: Build, Tests pass?'));
      // It fits the card: no pan box.
      expect(find.byKey(const Key('surface-diagram-pan')), findsNothing);
      handle.dispose();
    });

    testWidgets('direction right runs left to right', (tester) async {
      final probe = await _pump(
        tester,
        diagramSurface(direction: 'right'),
        size: const Size(900, 700),
      );
      _expectDrawn(tester, probe);
      double left(String label) => tester.getTopLeft(find.text(label)).dx;
      expect(left('Merge'), lessThan(left('Build')));
      expect(left('Build'), lessThan(left('Tests pass?')));
    });

    // Three steps in a row: small enough to fit a card either way.
    SurfaceEnvelope chain({String? direction}) =>
        catalogSurface('s_chain', 'Steps', [
          {
            'id': 'root',
            'component': 'Diagram',
            'direction': ?direction,
            'nodes': [
              {'id': 'a', 'label': 'Plan'},
              {'id': 'b', 'label': 'Build'},
              {'id': 'c', 'label': 'Ship'},
            ],
            'edges': [
              {'from': 'a', 'to': 'b'},
              {'from': 'b', 'to': 'c'},
            ],
            'summary': 'Plan, build, ship.',
          },
        ]);

    testWidgets('direction right uses the width of the card', (tester) async {
      final probe = await _pump(
        tester,
        chain(direction: 'right'),
        size: const Size(900, 700),
      );
      _expectDrawn(tester, probe);
      final frame = tester.getRect(find.byKey(const Key('surface-card-frame')));
      final canvas = tester.getRect(
        find.byKey(const Key('surface-diagram-canvas')),
      );
      // Spread over most of the card, and in the middle of what is left.
      expect(canvas.width, greaterThan(frame.width * 0.6));
      expect(canvas.width, lessThanOrEqualTo(frame.width));
      expect(canvas.left - frame.left, closeTo(frame.right - canvas.right, 2));
      expect(find.byKey(const Key('surface-diagram-pan')), findsNothing);
    });

    testWidgets('with no direction a wide card runs left to right and a '
        'narrow one top to bottom', (tester) async {
      double left(String label) => tester.getTopLeft(find.text(label)).dx;
      double top(String label) => tester.getTopLeft(find.text(label)).dy;

      var probe = await _pump(tester, chain(), size: const Size(900, 700));
      _expectDrawn(tester, probe);
      expect(left('Plan'), lessThan(left('Build')));
      expect(left('Build'), lessThan(left('Ship')));
      expect(top('Plan'), closeTo(top('Build'), 4));

      probe = await _pump(tester, chain(), size: const Size(360, 900));
      _expectDrawn(tester, probe);
      expect(top('Plan'), lessThan(top('Build')));
      expect(top('Build'), lessThan(top('Ship')));

      // Said explicitly, down stays down on a wide card.
      probe = await _pump(
        tester,
        chain(direction: 'down'),
        size: const Size(900, 700),
      );
      _expectDrawn(tester, probe);
      expect(top('Plan'), lessThan(top('Build')));
    });

    // Twelve steps in a row: far wider than a phone's card.
    SurfaceEnvelope wide({String direction = 'right'}) =>
        catalogSurface('s_big', 'Wide', [
          {
            'id': 'root',
            'component': 'Diagram',
            'direction': direction,
            'nodes': [
              for (var index = 0; index < 12; index++)
                {'id': 'n$index', 'label': 'Step number $index'},
            ],
            'edges': [
              for (var index = 0; index < 11; index++)
                {'from': 'n$index', 'to': 'n${index + 1}'},
            ],
            'summary': 'Twelve steps in a row.',
          },
        ]);

    testWidgets('a diagram larger than the card is drawn scaled to fit with '
        'an expand control, and never pans inline', (tester) async {
      final probe = await _pump(tester, wide());
      _expectDrawn(tester, probe);
      final fit = find.byKey(const Key('surface-diagram-fit'));
      expect(fit, findsOneWidget);
      final frame = tester.getRect(find.byKey(const Key('surface-card-frame')));
      expect(tester.getRect(fit).right, lessThanOrEqualTo(frame.right));
      expect(tester.getSize(fit).height, lessThanOrEqualTo(420));
      // Nothing inline takes a 2D drag (G1).
      expect(find.byType(InteractiveViewer), findsNothing);
      expect(find.byKey(const Key('surface-diagram-expand')), findsOneWidget);
      // A diagram that fits has no expand control.
      await tester.pumpWidget(const SizedBox.shrink());
      await _pump(tester, diagramSurface());
      expect(find.byKey(const Key('surface-diagram-expand')), findsNothing);
    });

    testWidgets('the expand control covers no part of the drawing '
        '(hmy-b9hc.3.11)', (tester) async {
      // The walkthrough diagram on a 412dp phone, whose end node sat under
      // the floating button, and the twelve steps.
      for (final surface in [framesDiagramSurface(), wide()]) {
        final probe = await _pump(tester, surface);
        _expectDrawn(tester, probe);
        final drawing = tester.getRect(
          find.byKey(const Key('surface-diagram-fit')),
        );
        final expand = tester.getRect(
          find.byKey(const Key('surface-diagram-expand')),
        );
        expect(
          drawing.overlaps(expand),
          isFalse,
          reason: '${surface.surfaceId}: $drawing, $expand',
        );
        // It sits under the drawing, at the end.
        expect(expand.top, greaterThanOrEqualTo(drawing.bottom));
        await tester.pumpWidget(const SizedBox.shrink());
      }
    });

    testWidgets('a vertical or diagonal drag on an inline diagram scrolls the '
        'chat', (tester) async {
      // Top to bottom, the twelve steps are taller than the inline box,
      // and the transcript scrolls.
      final probe = await _pump(
        tester,
        wide(direction: 'down'),
        size: const Size(412, 360),
      );
      _expectDrawn(tester, probe);
      final list = tester.state<ScrollableState>(find.byType(Scrollable).first);
      final fit = find.byKey(const Key('surface-diagram-fit'));
      expect(list.position.pixels, 0);
      expect(list.position.maxScrollExtent, greaterThan(120));
      await tester.dragFrom(
        tester.getCenter(fit),
        const Offset(0, -120),
        touchSlopY: 0,
      );
      await tester.pumpAndSettle();
      final afterVertical = list.position.pixels;
      expect(afterVertical, greaterThan(60));

      await tester.dragFrom(
        tester.getCenter(fit) + const Offset(0, 40),
        const Offset(-80, 80),
      );
      await tester.pumpAndSettle();
      expect(list.position.pixels, lessThan(afterVertical - 30));
      _expectDrawn(tester, probe);
    });

    testWidgets('the expanded diagram pans and zooms', (tester) async {
      final handle = tester.ensureSemantics();
      final probe = await _pump(tester, wide());
      _expectDrawn(tester, probe);
      await tester.tap(find.byKey(const Key('surface-diagram-expand')));
      await tester.pumpAndSettle();
      final viewer = find.byKey(const Key('surface-diagram-expanded'));
      expect(viewer, findsOneWidget);
      // The expanded view is read like the inline one.
      expect(
        _spoken(tester, 'Twelve steps in a row'),
        contains('Step number 0 to Step number 1'),
      );
      final widget = tester.widget<InteractiveViewer>(viewer);
      expect(widget.panEnabled, isTrue);
      expect(widget.scaleEnabled, isTrue);
      expect(widget.maxScale, greaterThan(1));

      final canvas = find.byKey(const Key('surface-diagram-expanded-canvas'));
      final before = tester.getTopLeft(canvas);
      await tester.drag(viewer, const Offset(-200, 0));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(canvas).dx, lessThan(before.dx - 100));

      // A pinch zooms in.
      final widthBefore = tester.getRect(canvas).width;
      final center = tester.getCenter(viewer);
      final first = await tester.startGesture(center - const Offset(20, 0));
      final second = await tester.startGesture(center + const Offset(20, 0));
      await tester.pump();
      for (var step = 1; step <= 5; step++) {
        await first.moveTo(center - Offset(20.0 + step * 20, 0));
        await second.moveTo(center + Offset(20.0 + step * 20, 0));
        await tester.pump();
      }
      await first.up();
      await second.up();
      await tester.pumpAndSettle();
      expect(tester.getRect(canvas).width, greaterThan(widthBefore * 1.5));

      await tester.tap(find.byType(CloseButton));
      await tester.pumpAndSettle();
      expect(viewer, findsNothing);
      handle.dispose();
    });

    testWidgets('over the node limit, or with a dangling edge, the fallback', (
      tester,
    ) async {
      Map<String, dynamic> diagram(int nodes, {String to = 'n0'}) => {
        'id': 'root',
        'component': 'Diagram',
        'nodes': [
          for (var index = 0; index < nodes; index++)
            {'id': 'n$index', 'label': 'N$index'},
        ],
        'edges': [
          {'from': 'n0', 'to': to},
        ],
        'summary': 'S',
      };
      var probe = await _pump(
        tester,
        catalogSurface('s_d', 'Forty-one', [diagram(41)]),
      );
      _expectFallback(probe, 'limit');
      await tester.pumpWidget(const SizedBox.shrink());
      probe = await _pump(
        tester,
        catalogSurface('s_d', 'Dangling', [diagram(2, to: 'nowhere')]),
      );
      _expectFallback(probe, 'dangling_reference');
      await tester.pumpWidget(const SizedBox.shrink());
      probe = await _pump(
        tester,
        catalogSurface('s_d', 'Forty', [diagram(40)]),
      );
      _expectDrawn(tester, probe);
    });

    test('the layout ends on a cycle and keeps every node apart', () {
      final nodes = [
        for (final id in ['a', 'b', 'c', 'd'])
          HermesDiagramNode(id, id, HermesTone.neutral, 'box'),
      ];
      final layout = layoutHermesDiagram(
        nodes: nodes,
        edges: const [
          HermesDiagramEdge('a', 'b', null, true),
          HermesDiagramEdge('b', 'c', null, true),
          HermesDiagramEdge('c', 'a', null, true),
          HermesDiagramEdge('a', 'd', null, true),
        ],
        groups: const [],
        sizes: {for (final node in nodes) node.id: const Size(80, 48)},
        down: true,
      );
      expect(layout.nodes.keys, containsAll(['a', 'b', 'c', 'd']));
      final rects = layout.nodes.values.toList();
      for (var i = 0; i < rects.length; i++) {
        for (var j = i + 1; j < rects.length; j++) {
          expect(rects[i].overlaps(rects[j]), isFalse);
        }
        expect(
          Offset.zero & layout.size,
          predicate<Rect>((bounds) => bounds.contains(rects[i].center)),
        );
      }
      expect(layout.nodes['b']!.top, layout.nodes['d']!.top);
    });
  });

  group('OptionCompare', () {
    testWidgets(
      'narrow: stacked, with a Recommended badge and Choose buttons',
      (tester) async {
        final handle = tester.ensureSemantics();
        final probe = await _pump(tester, optionCompareSurface());
        _expectDrawn(tester, probe);
        expect(find.byKey(const Key('surface-compare-stack')), findsOneWidget);
        expect(find.byKey(const Key('surface-recommended')), findsOneWidget);
        expect(
          tester.getTopLeft(find.text('Plan A')).dy,
          lessThan(tester.getTopLeft(find.text('Plan B')).dy),
        );
        expect(
          _spoken(tester, 'Plan B. Recommended'),
          contains('Cost: 28 GBP / month. Space: 1 TB. Egress: Free'),
        );

        await tester.tap(find.byKey(const Key('surface-choose-b')));
        await tester.pump();
        expect(_sent(probe), [
          [
            'choose',
            {'option': 'b'},
          ],
        ]);
        expect(
          tester.getSize(find.byKey(const Key('surface-choose-b'))).height,
          greaterThanOrEqualTo(48),
        );
        expect(find.bySemanticsLabel('Choose Plan B'), findsOneWidget);
        handle.dispose();
      },
    );

    testWidgets('wide: side by side with the criteria on the same lines', (
      tester,
    ) async {
      final probe = await _pump(
        tester,
        optionCompareSurface(),
        size: const Size(900, 700),
      );
      _expectDrawn(tester, probe);
      expect(find.byKey(const Key('surface-compare-grid')), findsOneWidget);
      final a = tester.getTopLeft(find.text('Plan A'));
      final b = tester.getTopLeft(find.text('Plan B'));
      final c = tester.getTopLeft(find.text('Plan C'));
      expect(a.dy, b.dy);
      expect(a.dx, lessThan(b.dx));
      expect(b.dx, lessThan(c.dx));
      // "Cost" of every option is on one line, "Space" on the next.
      final costs = tester.widgetList(find.text('Cost')).length;
      expect(costs, 3);
      final costTops = {
        for (final element in find.text('Cost').evaluate())
          (element.renderObject! as RenderBox).localToGlobal(Offset.zero).dy,
      };
      expect(costTops, hasLength(1));
      // Plan C has no Egress: its cell says so instead of shifting rows.
      expect(find.text('—'), findsOneWidget);
    });

    testWidgets('one option, five options, or two recommended: the fallback', (
      tester,
    ) async {
      Map<String, dynamic> option(String id, {bool recommended = false}) => {
        'id': id,
        'title': id,
        'points': <Object>[],
        'recommended': recommended,
      };
      for (final (options, code) in [
        ([option('a')], 'limit'),
        ([for (final id in 'abcde'.split('')) option(id)], 'limit'),
        (
          [option('a', recommended: true), option('b', recommended: true)],
          'duplicate_id',
        ),
        ([option('a'), option('a')], 'duplicate_id'),
      ]) {
        final probe = await _pump(
          tester,
          catalogSurface('s_o', 'Options', [
            {'id': 'root', 'component': 'OptionCompare', 'options': options},
          ]),
        );
        _expectFallback(probe, code);
        await tester.pumpWidget(const SizedBox.shrink());
      }
    });
  });

  group('DecisionCard', () {
    testWidgets('choices are buttons; the recommended one is marked', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final probe = await _pump(tester, decisionCardSurface());
      _expectDrawn(tester, probe);
      expect(find.text('Ship the release today?'), findsOneWidget);
      expect(find.text('The changelog is not reviewed yet.'), findsOneWidget);
      expect(find.text('All 412 tests pass'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('surface-decision-ship')),
          matching: find.byKey(const Key('surface-recommended')),
        ),
        findsOneWidget,
      );
      expect(
        tester.widget(find.byKey(const Key('surface-decision-ship'))),
        isA<FilledButton>(),
      );
      expect(
        find.bySemanticsLabel('Ship, Recommended, All 412 tests pass'),
        findsOneWidget,
      );
      for (final id in ['ship', 'wait', 'drop']) {
        expect(
          tester.getSize(find.byKey(Key('surface-decision-$id'))).height,
          greaterThanOrEqualTo(48),
        );
      }

      await tester.tap(find.byKey(const Key('surface-decision-wait')));
      await tester.pump();
      expect(_sent(probe), [
        [
          'decide',
          {'choice': 'wait'},
        ],
      ]);
      handle.dispose();
    });

    testWidgets('a recommendation that is no choice is refused', (
      tester,
    ) async {
      final probe = await _pump(
        tester,
        catalogSurface('s_d', 'Decide', [
          {
            'id': 'root',
            'component': 'DecisionCard',
            'question': 'Q?',
            'recommendation': 'other',
            'choices': [
              for (final id in ['a', 'b'])
                {
                  'id': id,
                  'label': id,
                  'action': {
                    'event': {'name': 'decide', 'context': <String, Object>{}},
                  },
                },
            ],
          },
        ]),
      );
      _expectFallback(probe, 'dangling_reference');
    });
  });

  group('content and control', () {
    testWidgets('badges wrap at their own width and say their tone', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final probe = await _pump(tester, contentSurface());
      _expectDrawn(tester, probe);
      expect(find.byKey(const Key('surface-badge')), findsNWidgets(5));
      // No badge is cut short.
      for (final label in ['beta', 'passing', 'slow', 'blocked', 'new']) {
        final text = tester.renderObject<RenderParagraph>(find.text(label));
        expect(text.didExceedMaxLines, isFalse, reason: label);
      }
      expect(find.bySemanticsLabel('blocked, Error'), findsOneWidget);
      expect(find.bySemanticsLabel('beta'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('a code block is the chat\'s own, with copy and wrap', (
      tester,
    ) async {
      final copied = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied.add((call.arguments as Map)['text'] as String);
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      final probe = await _pump(tester, contentSurface());
      _expectDrawn(tester, probe);
      final block = find.byType(MarkdownCodeBlock);
      expect(block, findsOneWidget);
      expect(find.text('bash'), findsOneWidget);
      final buttons = find.descendant(
        of: block,
        matching: find.byType(IconButton),
      );
      expect(buttons, findsNWidgets(2));
      for (final element in buttons.evaluate()) {
        expect(element.size!.width, greaterThanOrEqualTo(48));
        expect(element.size!.height, greaterThanOrEqualTo(48));
      }
      await tester.tap(buttons.last);
      await tester.pump();
      expect(copied.single, contains('restic backup ~/ObsidianVault'));
      await tester.pump(const Duration(seconds: 3));
      // Wrap turns the sideways scroll off.
      await tester.tap(buttons.first);
      await tester.pump();
      expect(
        find.descendant(
          of: block,
          matching: find.byType(SingleChildScrollView),
        ),
        findsNothing,
      );
    });

    testWidgets('markup in a code block or a label is shown as text', (
      tester,
    ) async {
      final probe = await _pump(
        tester,
        catalogSurface('s_m', 'Markup', [
          a2uiColumn('root', ['code', 'badge']),
          {
            'id': 'code',
            'component': 'CodeBlock',
            'code': '<script>alert(1)</script>',
          },
          {'id': 'badge', 'component': 'Badge', 'label': '<b>bold</b>'},
        ]),
      );
      _expectDrawn(tester, probe);
      expect(find.text('<script>alert(1)</script>'), findsOneWidget);
      expect(find.text('<b>bold</b>'), findsOneWidget);
    });

    testWidgets('a file reference displays; the chat can supply its own card', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final probe = await _pump(tester, contentSurface());
      _expectDrawn(tester, probe);
      final ref = find.byKey(const Key('surface-file-ref'));
      expect(ref, findsOneWidget);
      expect(find.text('Backup summary'), findsOneWidget);
      expect(find.text('reports/2026-11/backup-summary.md'), findsOneWidget);
      expect(tester.getSize(ref).height, greaterThanOrEqualTo(48));
      expect(
        find.bySemanticsLabel(
          'File, Backup summary, reports/2026-11/backup-summary.md',
        ),
        findsOneWidget,
      );
      handle.dispose();

      // With a builder from the chat, that widget stands in.
      final surface = gatewayRender('valid_file_ref');
      final opened = <(String, String)>[];
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HermesSurfaceScope(
              fileRefBuilder: (context, path, kind, label) {
                opened.add((path, kind));
                return Text('chat file card: $path');
              },
              child: Builder(
                builder: (context) =>
                    HermesSurfaceScope.maybeOf(context)!
                        .fileRefBuilder!(context, 'a/b.txt', 'file', null)!,
              ),
            ),
          ),
        ),
      );
      expect(find.text('chat file card: a/b.txt'), findsOneWidget);
      expect(opened, [('a/b.txt', 'file')]);
      expect(surface.hasPayload, isTrue);
    });

    testWidgets('a toggle writes its value, then runs its action', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final probe = await _pump(tester, contentSurface());
      _expectDrawn(tester, probe);
      final toggle = find.byKey(const Key('surface-toggle'));
      expect(tester.widget<SwitchListTile>(toggle).value, isTrue);
      expect(tester.getSize(toggle).height, greaterThanOrEqualTo(48));
      expect(find.text('When the run finishes'), findsOneWidget);

      await tester.tap(toggle);
      await tester.pump();
      expect(tester.widget<SwitchListTile>(toggle).value, isFalse);
      // The action carries the value already written.
      expect(_sent(probe), [
        [
          'set_notify',
          {'on': false},
        ],
      ]);
      await tester.tap(toggle);
      await tester.pump();
      expect(_sent(probe).last, [
        'set_notify',
        {'on': true},
      ]);
      handle.dispose();
    });

    testWidgets('a toggle without an action only changes the data model', (
      tester,
    ) async {
      final probe = await _pump(
        tester,
        catalogSurface(
          's_t',
          'Toggle',
          [
            a2uiColumn('root', ['toggle', 'echo']),
            {
              'id': 'toggle',
              'component': 'Toggle',
              'label': 'Dark',
              'value': a2uiPath('/dark'),
            },
            a2uiText(
              'echo',
              a2uiCall('formatString', {'value': r'dark is ${/dark}'}),
            ),
          ],
          data: {'dark': false},
        ),
      );
      _expectDrawn(tester, probe);
      expect(find.text('dark is false'), findsOneWidget);
      await tester.tap(find.byKey(const Key('surface-toggle')));
      await tester.pump();
      expect(find.text('dark is true'), findsOneWidget);
      expect(probe.actions, isEmpty);
    });
  });

  group('the checks', () {
    test('components outside the Hermes additions are not judged', () {
      expect(
        hermesComponentProblem({'component': 'Text', 'text': 'x'}),
        isNull,
      );
      expect(
        hermesComponentProblem({'component': 'Badge', 'label': 'x'}),
        isNull,
      );
      expect(
        hermesComponentProblem({
          'component': 'Badge',
          'label': 'x',
          'tone': 'purple',
        }),
        'enum',
      );
      expect(
        hermesComponentProblem({'component': 'CodeBlock', 'code': 'x' * 20001}),
        'limit',
      );
    });
  });
}
