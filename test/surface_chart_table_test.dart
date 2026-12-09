// Charts that do not fit fail closed to a table (openspec
// `hermes-catalog-v1-1`, task 3.1, design C3-D4): a chart whose data its
// kind cannot draw, or whose drawing throws, shows the same values as a
// Table with a one-line reason; the summary alone only when no table can be
// formed. The source chip and the screen-reader text stay.
import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/a2ui/hermes_charts.dart';
import 'package:hermes_android/core/surfaces/a2ui/hermes_data_components.dart';
import 'package:hermes_android/core/surfaces/a2ui/hermes_provenance.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';

import 'support/a2ui_harness.dart';
import 'support/a2ui_payloads.dart';
import 'support/catalog_payloads.dart';
import 'support/chart_table_payloads.dart';

Future<A2uiProbe> _pump(WidgetTester tester, SurfaceEnvelope surface) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = const Size(412, 900);
  addTearDown(tester.view.reset);
  final probe = await pumpA2ui(tester, surface);
  await tester.pump();
  expect(probe.failures, isEmpty);
  expect(find.byKey(const Key('surface-card-fallback')), findsNothing);
  expect(tester.takeException(), isNull);
  return probe;
}

Finder get _table => find.byKey(const Key('surface-chart-table'));

/// The fallback table's rows, header first, each as its cells' text.
List<List<String>> _rows(WidgetTester tester) => [
  for (final row
      in tester
          .widget<Table>(
            find.descendant(of: _table, matching: find.byType(Table)),
          )
          .children)
    [
      for (final cell in row.children)
        tester
            .widgetList<Text>(
              find.descendant(
                of: find.byWidget(cell),
                matching: find.byType(Text),
              ),
            )
            .single
            .data!,
    ],
];

List<String> _chips(WidgetTester tester) => [
  for (final text in tester.widgetList<Text>(
    find.descendant(
      of: find.byKey(HermesSourceChip.chipKey),
      matching: find.byType(Text),
    ),
  ))
    text.data!,
];

Map<String, dynamic> _series(String name, List<Map<String, Object?>> points) =>
    {'name': name, 'points': points};

void main() {
  group('when a chart does not fit', () {
    test('a pie over 12 slices, mixed x on a line or scatter, more '
        'points than drawn, or a value that is not a number', () {
      Map<String, Object?> slice(int i) => {'x': 's$i', 'y': 1};
      expect(
        hermesChartUnfit(
          [
            _series('a', [for (var i = 0; i < 20; i++) slice(i)]),
          ],
          kind: 'pie',
          invalid: false,
        ),
        (why: HermesChartUnfit.slices, count: 20),
      );
      expect(
        hermesChartUnfit(
          [
            _series('a', [for (var i = 0; i < 12; i++) slice(i)]),
          ],
          kind: 'pie',
          invalid: false,
        ),
        isNull,
      );
      final mixed = [
        _series('a', [
          {'x': 1, 'y': 1},
          {'x': 'two', 'y': 2},
        ]),
      ];
      for (final kind in ['line', 'scatter']) {
        expect(
          hermesChartUnfit(mixed, kind: kind, invalid: false)?.why,
          HermesChartUnfit.mixedX,
        );
      }
      // Bars put every x on a category axis.
      expect(hermesChartUnfit(mixed, kind: 'bar', invalid: false), isNull);
      expect(
        hermesChartUnfit(
          [
            _series('a', [
              for (var i = 0; i <= HermesLimits.chartPoints; i++)
                {'x': i, 'y': i},
            ]),
          ],
          kind: 'line',
          invalid: false,
        )?.why,
        HermesChartUnfit.points,
      );
      expect(
        hermesChartUnfit(
          [
            _series('a', [
              {'x': 1, 'y': 1},
            ]),
          ],
          kind: 'line',
          invalid: true,
        )?.why,
        HermesChartUnfit.notNumbers,
      );
    });
  });

  group('the table', () {
    test('has the x column, then one per series, in first-seen order', () {
      final table = hermesChartTable(
        [
          _series('p50', [
            {'x': 1, 'y': 80},
            {'x': 'two', 'y': 'NaN'},
          ]),
          _series('', [
            {'x': 'two', 'y': 190},
            {'x': 3, 'y': 320.5},
          ]),
        ],
        pie: false,
        xHeading: 'Hour',
        valueHeading: 'Value',
      )!;
      expect(table.columns.map((column) => column['label']), [
        'Hour',
        'p50',
        'Value',
      ]);
      expect(table.rows, [
        {'x': 1, 's0': 80},
        // A value that is not a usable number is shown as written.
        {'x': 'two', 's0': 'NaN', 's1': 190},
        {'x': 3, 's1': 320.5},
      ]);
    });

    test('gives a second point at one x its own row', () {
      final table = hermesChartTable(
        [
          _series('a', [
            {'x': 'Q1', 'y': 1},
            {'x': 'Q1', 'y': 2},
          ]),
        ],
        pie: false,
        xHeading: 'x',
        valueHeading: 'y',
      )!;
      expect(table.rows, [
        {'x': 'Q1', 's0': 1},
        {'x': 'Q1', 's0': 2},
      ]);
    });

    test('stops at 200 rows', () {
      final table = hermesChartTable(
        [
          _series('a', [
            for (var i = 0; i < 300; i++) {'x': i, 'y': i},
          ]),
          _series('b', [
            for (var i = 299; i >= 0; i--) {'x': i, 'y': i},
          ]),
        ],
        pie: false,
        xHeading: 'x',
        valueHeading: 'y',
      )!;
      expect(table.rows, hasLength(HermesLimits.tableRows));
      expect(table.rows.last, {'x': 199, 's0': 199, 's1': 199});
    });

    test('cannot be formed when no point has an x', () {
      expect(
        hermesChartTable(
          [
            _series('a', [
              {'y': 'abc'},
            ]),
          ],
          pie: false,
          xHeading: 'x',
          valueHeading: 'y',
        ),
        isNull,
      );
    });
  });

  testWidgets('a stored 20-slice pie is a two-column table with the reason', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _pump(tester, twentySlicePieSurface());
    expect(find.byType(PieChart), findsNothing);
    expect(_table, findsOneWidget);
    final rows = _rows(tester);
    expect(rows.first, ['Item', 'Share']);
    expect(rows, hasLength(21));
    expect(rows[1], ['Folder 1', '1']);
    expect(rows.last, ['Folder 20', '20']);
    expect(
      find.text('Shown as a table: 20 slices are more than a pie can show'),
      findsOneWidget,
    );
    // The honesty fields survive: the chip, and the summary stays the
    // screen-reader text (the table's cells are not read one by one).
    expect(_chips(tester), ['% · scan, 2026-12']);
    final spoken = tester
        .getSemantics(find.bySemanticsLabel(RegExp('Folder 20 holds')))
        .label;
    expect(spoken, startsWith('Folder 20 holds the most.'));
    expect(spoken, endsWith('%, scan, 2026-12'));
    expect(find.bySemanticsLabel(RegExp('^Share: ')), findsNothing);
    handle.dispose();
  });

  testWidgets('a line whose x values mix numbers and text is a table', (
    tester,
  ) async {
    await _pump(tester, mixedXLineSurface());
    expect(find.byType(LineChart), findsNothing);
    expect(_rows(tester), [
      ['Hour', 'p50', 'p95'],
      ['1', '80', '180'],
      ['two', '82', '190'],
      ['3', '95', '320'],
    ]);
    expect(
      find.text('Shown as a table: its x values mix numbers and text'),
      findsOneWidget,
    );
    expect(_chips(tester), ['ms · sampled, last hour · estimate']);
  });

  testWidgets('a renderer that throws shows the values as a table, and the '
      'transcript keeps scrolling', (tester) async {
    debugHermesChartDraw = () => throw StateError('chart package failed');
    addTearDown(() => debugHermesChartDraw = null);
    await _pump(tester, lineChartSurface());
    expect(find.byType(LineChart), findsNothing);
    expect(_table, findsOneWidget);
    expect(_rows(tester).first, ['Hour', 'p50', 'p95']);
    expect(_rows(tester)[3], ['2', '95', '320']);
    expect(
      find.text('Shown as a table: the chart could not be drawn'),
      findsOneWidget,
    );
    expect(_chips(tester), ['Source not stated']);
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('after the surface'), findsOneWidget);
  });

  testWidgets('a chart that fits is still drawn as a chart', (tester) async {
    await _pump(tester, lineChartSurface());
    expect(find.byType(LineChart), findsOneWidget);
    expect(_table, findsNothing);
  });

  testWidgets('data that cannot form a table shows the summary alone', (
    tester,
  ) async {
    await _pump(
      tester,
      catalogSurface(
        's_none',
        'Nothing',
        [
          a2uiCard('root', 'chart'),
          chartComponent('chart', 'line', [
            {'name': 'a', 'points': a2uiPath('/points')},
          ], summary: 'No usable values.'),
        ],
        data: {
          'points': [
            {'x': true, 'y': 'abc'},
          ],
        },
      ),
    );
    expect(_table, findsNothing);
    expect(find.byKey(const Key('surface-chart-summary')), findsOneWidget);
    expect(_chips(tester), ['Source not stated']);
  });
}
