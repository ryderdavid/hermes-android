// Honest numbers (openspec `hermes-catalog-v1-1`, tasks 2.1-2.4): the
// source chip under every Chart, Metric and Sparkline, estimates drawn
// dashed and labelled, interval bands, and what a screen reader is told.
import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/a2ui/hermes_provenance.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';
import 'package:hermes_android/core/widgets/reply_footer.dart';

import 'support/a2ui_harness.dart';
import 'support/a2ui_payloads.dart';
import 'support/catalog_payloads.dart';

Future<A2uiProbe> _pump(WidgetTester tester, SurfaceEnvelope surface) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = const Size(412, 1200);
  addTearDown(tester.view.reset);
  final probe = await pumpA2ui(tester, surface);
  await tester.pump();
  expect(probe.failures, isEmpty);
  expect(find.byKey(const Key('surface-card-fallback')), findsNothing);
  expect(tester.takeException(), isNull);
  return probe;
}

/// The text of every source chip, in order.
List<String> _chips(WidgetTester tester) => [
  for (final text in tester.widgetList<Text>(
    find.descendant(
      of: find.byKey(HermesSourceChip.chipKey),
      matching: find.byType(Text),
    ),
  ))
    text.data!,
];

/// The semantics label that contains [text].
String _spoken(WidgetTester tester, String text) => tester
    .getSemantics(find.bySemanticsLabel(RegExp(RegExp.escape(text))).first)
    .label;

LineChartData _line(WidgetTester tester) =>
    tester.widget<LineChart>(find.byType(LineChart)).data;

void main() {
  group('the source chip', () {
    testWidgets('a measured metric shows its unit and the local time', (
      tester,
    ) async {
      await _pump(tester, gatewayRender('valid_metric_card_v1_1'));
      final time = formatReplyTimestamp(
        DateTime.parse('2026-11-28T08:00:00Z'),
        DateTime.now(),
        'en',
      );
      // Measured: no provenance word.
      expect(_chips(tester), ['USD · $time']);
      expect(_spoken(tester, 'Monthly cost'), contains('USD, $time'));
    });

    testWidgets('a forecast chart names the unit, the time and estimate', (
      tester,
    ) async {
      await _pump(tester, forecastChartSurface());
      expect(_chips(tester), ['USD · model, 2026-12 · estimate']);
    });

    testWidgets('a stored version 1 chart reads "Source not stated"', (
      tester,
    ) async {
      final surface = lineChartSurface();
      expect(surface.catalogId, hermesCatalogV1Id);
      await _pump(tester, surface);
      expect(_chips(tester), ['Source not stated']);
      // Otherwise unchanged: solid lines, no bands.
      final data = _line(tester);
      expect(data.lineBarsData, hasLength(2));
      expect(data.lineBarsData.every((bar) => bar.dashArray == null), isTrue);
      expect(data.betweenBarsData, isEmpty);
    });

    testWidgets('a gateway version 1 fixture still renders with the chip', (
      tester,
    ) async {
      final surface = gatewayRender('valid_chart_line');
      expect(surface.catalogId, hermesCatalogV1Id);
      await _pump(tester, surface);
      expect(_chips(tester), ['Source not stated']);
    });

    testWidgets('Metric and Sparkline each carry a chip', (tester) async {
      await _pump(tester, honestMetricsSurface());
      expect(_chips(tester), [
        'USD · invoice, Nov 2026',
        'ms · sampled, last hour · estimate',
      ]);
      expect(
        _spoken(tester, 'p95 latency'),
        endsWith('ms, sampled, last hour, estimated'),
      );
    });

    testWidgets('a gateway sparkline fixture shows its chip', (tester) async {
      await _pump(tester, gatewayRender('valid_sparkline_v1_1'));
      expect(_chips(tester).single, startsWith('ms · '));
    });
  });

  group('estimates', () {
    testWidgets('the measured line is solid and the estimate dashed', (
      tester,
    ) async {
      await _pump(tester, forecastChartSurface());
      final bars = _line(tester).lineBarsData;
      expect(bars[0].dashArray, isNull);
      expect(bars[1].dashArray, [6, 4]);
      // The legend marks the second series as an estimate.
      final legend = tester.widget<Text>(
        find.byWidgetPredicate(
          (widget) =>
              widget is Text &&
              widget.textSpan?.toPlainText() == 'Forecast estimate',
        ),
      );
      expect(legend, isNotNull);
      expect(find.text('Actual'), findsOneWidget);
    });

    testWidgets('an interval is a band at 20% of the series colour', (
      tester,
    ) async {
      await _pump(tester, forecastChartSurface());
      final data = _line(tester);
      // Two series lines, then the low and high edges of the one band:
      // thin strokes in the series colour (hmy-b9hc.3.9).
      expect(data.lineBarsData, hasLength(4));
      for (final edge in data.lineBarsData.sublist(2)) {
        expect(edge.show, isTrue);
        expect(edge.barWidth, 1);
        expect(edge.color, data.lineBarsData[1].color);
        expect(edge.dotData.show, isFalse);
      }
      expect(data.lineBarsData[2].spots.map((spot) => spot.y), [
        51,
        51,
        53,
        55,
      ]);
      expect(data.lineBarsData[3].spots.map((spot) => spot.y), [
        51,
        59,
        65,
        71,
      ]);
      final band = data.betweenBarsData.single;
      expect((band.fromIndex, band.toIndex), (2, 3));
      expect(band.color!.a, closeTo(0.2, 0.01));
      final forecast = data.lineBarsData[1].color!;
      expect(band.color!.withValues(alpha: 1), forecast.withValues(alpha: 1));
      // The axis makes room for the highest bound.
      expect(data.maxY, greaterThanOrEqualTo(71));
    });

    testWidgets('an illustration gets no band', (tester) async {
      final surface = honestSurface('s_ill', 'Example', [
        a2uiCard('root', 'chart'),
        {
          ...chartComponent('chart', 'line', [
            {
              'name': 'Shape',
              'points': [
                {
                  'x': 1,
                  'y': 2,
                  'interval': {'lo': 1, 'hi': 3},
                },
                {'x': 2, 'y': 4},
              ],
            },
          ], summary: 'An example shape.'),
          ...honesty('illustrative', unit: 'count', asOf: 'example'),
        },
      ]);
      await _pump(tester, surface);
      final data = _line(tester);
      expect(data.lineBarsData, hasLength(1));
      expect(data.lineBarsData.single.dashArray, [6, 4]);
      expect(data.betweenBarsData, isEmpty);
      expect(_chips(tester), ['count · example · illustration']);
    });

    testWidgets('illustrative bars are pale with a dashed outline', (
      tester,
    ) async {
      await _pump(tester, illustrativeBarSurface());
      final rods = [
        for (final group
            in tester.widget<BarChart>(find.byType(BarChart)).data.barGroups)
          ...group.barRods,
      ];
      expect(rods, isNotEmpty);
      for (final rod in rods) {
        expect(rod.borderDashArray, [6, 4]);
        expect(rod.color!.a, closeTo(0.2, 0.01));
      }
      expect(find.text('Plan A illustration'), findsOneWidget);
    });
  });

  group('the screen-reader summary', () {
    testWidgets('names the estimated series and its interval level', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _pump(tester, forecastChartSurface());
      final spoken = _spoken(tester, 'Cost rose to 51');
      expect(spoken, contains('Forecast (estimated, 90% interval): '));
      // The measured series is not qualified.
      expect(spoken, contains('Actual: 1 40'));
      expect(spoken, endsWith('USD, model, 2026-12, estimated'));
      handle.dispose();
    });

    testWidgets('reads each point\'s interval bounds (hmy-b9hc.3.9)', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _pump(tester, forecastChartSurface());
      final spoken = _spoken(tester, 'Cost rose to 51');
      expect(
        spoken,
        contains(
          'Forecast (estimated, 90% interval): 3 51, '
          '4 55 (interval 51 to 59), 5 59 (interval 53 to 65), '
          '6 63 (interval 55 to 71)',
        ),
      );
      // A series without intervals reads its values alone.
      expect(spoken, contains('Actual: 1 40, 2 44, 3 51.'));
      handle.dispose();
    });

    testWidgets('names an illustrative series', (tester) async {
      final handle = tester.ensureSemantics();
      await _pump(tester, illustrativeBarSurface());
      expect(
        _spoken(tester, 'An example only'),
        contains('Plan B (illustrative): Q1 20'),
      );
      handle.dispose();
    });

    testWidgets('a gateway forecast fixture reads its 90% interval', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _pump(tester, gatewayRender('valid_chart_forecast_v1_1'));
      expect(
        _spoken(tester, 'Cost rose from'),
        contains('Forecast (estimated, 90% interval)'),
      );
      handle.dispose();
    });
  });

  group('catalog ids', () {
    testWidgets('a 1.1 component without provenance is refused under 1.1', (
      tester,
    ) async {
      final components = [
        a2uiCard('root', 'm'),
        a2uiMetric('m', 'Monthly cost', r'$1,240'),
      ];
      final probe = await pumpA2ui(
        tester,
        catalogSurface('s_m', 'Cost', components, catalogId: hermesCatalogId),
      );
      await tester.pump();
      expect(probe.failures, hasLength(1));
      expect(find.byKey(const Key('surface-card-fallback')), findsOneWidget);
    });

    testWidgets('the same component named as version 1 is drawn', (
      tester,
    ) async {
      await _pump(
        tester,
        catalogSurface('s_m', 'Cost', [
          a2uiCard('root', 'm'),
          a2uiMetric('m', 'Monthly cost', r'$1,240'),
        ]),
      );
      expect(_chips(tester), ['Source not stated']);
    });

    testWidgets('a catalog this build does not draw is refused', (
      tester,
    ) async {
      final probe = await pumpA2ui(
        tester,
        catalogSurface('s_m', 'Cost', [
          a2uiCard('root', 'm'),
          a2uiMetric('m', 'Monthly cost', r'$1,240'),
        ], catalogId: 'https://example.com/other/catalog.json'),
      );
      await tester.pump();
      expect(probe.failures.single, contains('unsupported_catalog'));
    });
  });
}
