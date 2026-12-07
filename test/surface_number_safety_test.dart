// Review finding H1: a number a model wrote must never be able to hold the
// UI thread. Every case here builds and paints under a short timeout; a
// regression shows as a timeout, not as a failed expectation.
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/a2ui/hermes_charts.dart';
import 'package:hermes_android/core/surfaces/a2ui/hermes_data_components.dart';
import 'package:hermes_android/core/surfaces/a2ui/hermes_support.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';

import 'support/a2ui_harness.dart';
import 'support/a2ui_payloads.dart';
import 'support/catalog_payloads.dart';

const _quick = Timeout(Duration(seconds: 20));

SurfaceEnvelope _chart(
  String kind,
  Object series, {
  Map<String, dynamic>? data,
}) => a2uiEnvelope(
  a2uiMessages([
    a2uiCard('root', 'chart'),
    {
      'id': 'chart',
      'component': 'Chart',
      'kind': kind,
      'series': series,
      'summary': 'The summary.',
    },
  ], data: data),
);

Future<A2uiProbe> _pump(WidgetTester tester, SurfaceEnvelope envelope) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = const Size(412, 892);
  addTearDown(tester.view.reset);
  final probe = await pumpA2ui(tester, envelope);
  await tester.pump();
  return probe;
}

void main() {
  test('a number is usable only when finite and within the bound', () {
    expect(hermesNumber(12), 12);
    expect(hermesNumber('12.5'), 12.5);
    expect(hermesNumber(1e15), 1e15);
    expect(hermesNumber(-1e15), -1e15);
    for (final bad in <Object?>[
      1e30,
      1e308,
      -1e308,
      double.nan,
      double.infinity,
      double.negativeInfinity,
      'NaN',
      'Infinity',
      '1e30',
      '-1e308',
      'twelve',
      null,
      <Object?>[],
    ]) {
      expect(hermesNumber(bad), isNull, reason: '$bad');
    }
    expect(
      hermesHasUnsafeNumber({
        'a': [
          1,
          {'b': 1e30},
        ],
      }),
      isTrue,
    );
    expect(hermesHasUnsafeNumber({'a': 1e15, 'b': 'x'}), isFalse);
  });

  test('an axis always has a span and a step that ends', () {
    for (final (low, high) in <(double, double)>[
      (0, 0),
      (5, 5),
      (1e15, 1e15),
      (-1e15, 1e15),
      (1, 1 + 1e-15),
      (-3, 7),
      (double.infinity, double.negativeInfinity),
      (double.nan, 4),
    ]) {
      final axis = hermesAxis(low, high);
      expect(axis.high > axis.low, isTrue, reason: '$low..$high');
      expect(axis.interval > 0 && axis.interval.isFinite, isTrue);
      // A step can be added to the low end and be seen.
      expect(axis.low + axis.interval > axis.low, isTrue, reason: '$low');
      // And the axis is walked in a handful of steps.
      expect((axis.high - axis.low) / axis.interval <= 12, isTrue);
    }
    expect(hermesNiceStep(0.26), closeTo(0.5, 1e-9));
    expect(hermesNiceStep(1e30) / 1e30, closeTo(1, 1e-9));
    expect(hermesNiceStep(0), 1);
  });

  group('a chart with an absurd number', () {
    for (final y in <num>[1e30, 1e308, -1e308]) {
      testWidgets('y $y written in the payload shows the fallback card', (
        tester,
      ) async {
        final probe = await _pump(
          tester,
          _chart('line', [
            chartSeries('s', [(0, 1), (1, y), (2, 3)]),
          ]),
        );
        expect(probe.failures, ['number_out_of_range']);
        expect(find.byKey(const Key('surface-card-fallback')), findsOneWidget);
        expect(find.byType(LineChart), findsNothing);
        expect(tester.takeException(), isNull);
      }, timeout: _quick);
    }

    for (final kind in ['line', 'bar', 'scatter', 'pie']) {
      for (final y in ['NaN', '1e30', '1e308', '-1e308', 'Infinity']) {
        testWidgets('$kind with y "$y" from the data model shows a table', (
          tester,
        ) async {
          final probe = await _pump(
            tester,
            _chart(
              kind,
              a2uiPath('/series'),
              data: {
                'series': [
                  {
                    'name': 's',
                    'points': [
                      {'x': 0, 'y': 1},
                      {'x': 1, 'y': y},
                    ],
                  },
                ],
              },
            ),
          );
          expect(probe.failures, isEmpty);
          // Fails closed to a table of the values, as written (C3-D4).
          expect(find.byKey(const Key('surface-chart-table')), findsOneWidget);
          expect(
            find.text('Shown as a table: some values are not numbers'),
            findsOneWidget,
          );
          expect(find.text(y), findsOneWidget);
          expect(find.byKey(Key('surface-chart-$kind')), findsNothing);
          expect(tester.takeException(), isNull);
        }, timeout: _quick);
      }
    }

    testWidgets(
      'a value computed past the bound on the device is not drawn',
      (tester) async {
        final probe = await _pump(
          tester,
          _chart('line', [
            {
              'name': 's',
              'points': [
                {'x': 0, 'y': 1},
                {
                  'x': 1,
                  'y': {
                    '@call': 'multiply',
                    'args': {'a': 1e15, 'b': 1e15},
                  },
                },
              ],
            },
          ]),
        );
        expect(probe.failures, isEmpty);
        expect(find.byKey(const Key('surface-chart-table')), findsOneWidget);
        expect(find.byType(LineChart), findsNothing);
      },
      timeout: _quick,
    );
  });

  group('extreme but legal values are drawn', () {
    final cases = <String, List<(Object, num)>>{
      'the bound itself': [(0, 1e15), (1, -1e15)],
      'a zero range': [(0, 5), (1, 5), (2, 5)],
      'a zero range at the bound': [(0, 1e15), (1, 1e15)],
      'one point': [(3, 0)],
      'a tiny range beside large values': [(0, 1e12), (1, 1e12 + 0.001)],
      'tiny values': [(0, 1e-300), (1, 2e-300)],
      'a huge x': [(-1e15, 1), (1e15, 2)],
    };
    for (final kind in ['line', 'bar', 'scatter']) {
      for (final entry in cases.entries) {
        testWidgets('$kind: ${entry.key}', (tester) async {
          final probe = await _pump(
            tester,
            _chart(kind, [chartSeries('s', entry.value)]),
          );
          expect(probe.failures, isEmpty);
          expect(find.byKey(Key('surface-chart-$kind')), findsOneWidget);
          expect(tester.takeException(), isNull);
        }, timeout: _quick);
      }
    }
  });

  testWidgets('six series of 500 category points build in linear time', (
    tester,
  ) async {
    for (final kind in ['bar', 'line']) {
      final watch = Stopwatch()..start();
      final probe = await _pump(
        tester,
        _chart(kind, [
          for (var s = 0; s < HermesLimits.chartSeries; s++)
            chartSeries('s$s', [
              for (var i = 0; i < HermesLimits.chartPoints; i++) ('s$s-c$i', i),
            ]),
        ]),
      );
      expect(probe.failures, isEmpty);
      expect(find.byKey(Key('surface-chart-$kind')), findsOneWidget);
      // 3000 distinct labels: only the first 500 categories are kept.
      expect(watch.elapsed, lessThan(const Duration(seconds: 10)));
    }
  }, timeout: _quick);

  testWidgets('other number widgets ignore an absurd value', (tester) async {
    final probe = await _pump(
      tester,
      a2uiEnvelope(
        a2uiMessages(
          [
            a2uiCard('root', 'col'),
            a2uiColumn('col', ['spark', 'bars', 'progress']),
            {
              'id': 'spark',
              'component': 'Sparkline',
              'values': a2uiPath('/values'),
            },
            {'id': 'bars', 'component': 'BarList', 'items': a2uiPath('/items')},
            {
              'id': 'progress',
              'component': 'Progress',
              'value': a2uiPath('/big'),
            },
          ],
          data: {
            'big': '1e308',
            'values': [1, '1e30', 2, 'NaN', 3],
            'items': [
              {'label': 'A', 'value': '1e300'},
              {'label': 'B', 'value': 2},
            ],
          },
        ),
      ),
    );
    expect(probe.failures, isEmpty);
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('surface-sparkline')), findsOneWidget);
    expect(find.text('B'), findsOneWidget);
  }, timeout: _quick);

  testWidgets('a long data-bound list is built a page at a time', (
    tester,
  ) async {
    await _pump(
      tester,
      a2uiEnvelope(
        a2uiMessages(
          [
            a2uiCard('root', 'list'),
            {
              'id': 'list',
              'component': 'List',
              'children': {'path': '/rows', 'componentId': 'row'},
            },
            a2uiText('row', a2uiPath('label')),
          ],
          data: {
            'rows': [
              for (var i = 0; i < 1000; i++) {'label': 'Row $i'},
            ],
          },
        ),
      ),
    );
    int rows() => find
        .textContaining(RegExp(r'^Row \d+$'), skipOffstage: false)
        .evaluate()
        .length;
    expect(rows(), HermesLimits.listPage);
    expect(find.text('Show 40 more', skipOffstage: false), findsOneWidget);

    final more = find.byKey(
      const Key('surface-list-more'),
      skipOffstage: false,
    );
    await tester.ensureVisible(more);
    await tester.pumpAndSettle();
    await tester.tap(more);
    await tester.pump();
    expect(rows(), HermesLimits.listPage * 2);
    expect(find.text('Row 79', skipOffstage: false), findsOneWidget);
    expect(find.text('Row 80', skipOffstage: false), findsNothing);
  }, timeout: _quick);
}
