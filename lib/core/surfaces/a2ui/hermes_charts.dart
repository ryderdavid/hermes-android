import 'dart:math' as math;

import 'package:a2ui_core/a2ui_core.dart' show ComponentNode;
import 'package:a2ui_flutter/a2ui_flutter.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../l10n/l10n.dart';
import '../../theme/hermes_theme.dart';
import 'hermes_data_components.dart' show HermesLimits;
import 'hermes_support.dart';

/// One series of a chart, as read from the payload.
class HermesChartSeries {
  const HermesChartSeries(this.name, this.points);
  final String name;

  /// `x` is a number or a category label.
  final List<({Object x, double y})> points;
}

/// The series of a `Chart`'s `series` property, within the catalog limits:
/// at most six series of 500 points, or one of twelve for a pie.
List<HermesChartSeries> hermesChartSeries(Object? raw, {required bool pie}) =>
    hermesChartInput(raw, pie: pie).series;

/// The series of a chart, and whether any point had to be refused because
/// its `x` or `y` is not a number a chart can be given (not finite, beyond
/// [hermesNumberBound], or text that is not a number where `y` goes). A
/// chart with a refused point is not drawn: its summary is shown instead.
({List<HermesChartSeries> series, bool invalid}) hermesChartInput(
  Object? raw, {
  required bool pie,
}) {
  final series = <HermesChartSeries>[];
  var invalid = false;
  for (final item in hermesObjects(
    raw,
    limit: pie ? 1 : HermesLimits.chartSeries,
  )) {
    final points = <({Object x, double y})>[];
    for (final point in hermesObjects(
      item['points'],
      limit: pie ? HermesLimits.pieSlices : HermesLimits.chartPoints,
    )) {
      final x = point['x'];
      final y = hermesNumber(point['y']);
      if (y == null || (x is! num && x is! String)) {
        // A missing y is a gap; a y that is there but unusable is an error.
        if (point['y'] != null) invalid = true;
        continue;
      }
      if (x is num && hermesSafeNumber(x) == null) {
        invalid = true;
        continue;
      }
      points.add((x: x is num ? x.toDouble() : x as Object, y: y));
    }
    series.add(HermesChartSeries('${item['name'] ?? ''}', points));
  }
  return (series: series, invalid: invalid);
}

/// The lowest and highest of an axis, widened so that the span is never
/// zero and never so small beside the values that a step along it would
/// vanish in a double, and the step between labels: about one [steps]th of
/// the span, rounded to 1, 2 or 5 times a power of ten. Every chart axis
/// gets its step from here, so the chart package never has to find one (its
/// own search does not end for very large spans).
({double low, double high, double interval}) hermesAxis(
  double low,
  double high, {
  int steps = 4,
}) {
  if (!low.isFinite || !high.isFinite) {
    low = 0;
    high = 1;
  }
  if (high < low) (low, high) = (high, low);
  final magnitude = math.max(1.0, math.max(low.abs(), high.abs()));
  final least = magnitude * 1e-6;
  if (high - low < least) {
    final mid = low + (high - low) / 2;
    final half = low == high ? math.max(1.0, least) : least / 2;
    low = mid - half;
    high = mid + half;
  }
  return (
    low: low,
    high: high,
    interval: hermesNiceStep((high - low) / math.max(1, steps)),
  );
}

/// [raw] rounded to 1, 2, 5 or 10 times a power of ten, found with a
/// logarithm so that it is exact work for any finite number.
double hermesNiceStep(double raw) {
  if (!raw.isFinite || raw <= 0) return 1;
  final base = math.pow(10.0, (math.log(raw) / math.ln10).floor()).toDouble();
  if (!base.isFinite || base <= 0) return raw;
  final scaled = raw / base;
  final nice = scaled >= 7.6
      ? 10.0
      : scaled >= 2.6
      ? 5.0
      : scaled >= 1.6
      ? 2.0
      : 1.0;
  return nice * base;
}

String _xText(Object x) => x is num ? hermesNumberText(x) : '$x';

/// What a screen reader is told about a chart: its summary, then each
/// series with its values.
String hermesChartDescription(
  AppLocalizations l10n,
  String summary,
  List<HermesChartSeries> series,
) {
  const most = 40;
  return [
    if (summary.trim().isNotEmpty) summary.trim(),
    for (final one in series)
      [
        if (one.name.isNotEmpty) '${one.name}: ',
        [
          for (final point in one.points.take(most))
            '${_xText(point.x)} ${hermesNumberText(point.y)}',
        ].join(', '),
        if (one.points.length > most) ' (+${one.points.length - most})',
      ].join(),
  ].join('. ');
}

/// A line, bar, scatter or pie chart. Colours come from the colour scheme;
/// the payload names a kind and gives numbers, nothing else. Its `summary`
/// and every value are exposed as the chart's semantics label, and the
/// summary is what is shown if the drawing fails.
Widget buildHermesChart(
  BuildContext context,
  ComponentNode<ComponentImplementation> node,
  ComponentProps props,
  ChildWidgetBuilder buildChild,
) {
  final theme = Theme.of(context);
  final kind = props.string('kind') ?? 'line';
  final input = hermesChartInput(props['series'], pie: kind == 'pie');
  final series = input.series;
  final summary = props.string('summary') ?? '';
  final spoken = hermesChartDescription(context.l10n, summary, series);
  final drawable = !input.invalid && series.any((one) => one.points.isNotEmpty);

  Widget chart;
  try {
    chart = !drawable
        ? _SummaryOnly(summary)
        : _HermesChart(
            kind: kind,
            series: series,
            xLabel: hermesText(props['xLabel']),
            yLabel: hermesText(props['yLabel']),
          );
  } catch (_) {
    chart = _SummaryOnly(summary);
  }
  return Semantics(
    container: true,
    image: true,
    label: spoken,
    child: ExcludeSemantics(
      child: DefaultTextStyle.merge(
        style: theme.textTheme.labelSmall,
        child: chart,
      ),
    ),
  );
}

class _SummaryOnly extends StatelessWidget {
  const _SummaryOnly(this.summary);
  final String summary;

  @override
  Widget build(BuildContext context) => Text(
    summary,
    key: const Key('surface-chart-summary'),
    style: Theme.of(context).textTheme.bodyMedium,
  );
}

class _HermesChart extends StatelessWidget {
  const _HermesChart({
    required this.kind,
    required this.series,
    this.xLabel,
    this.yLabel,
  });

  final String kind;
  final List<HermesChartSeries> series;
  final String? xLabel;
  final String? yLabel;

  @override
  Widget build(BuildContext context) {
    final colors = hermesSeriesColors(context);
    final legend = kind == 'pie'
        ? [
            for (final (index, point) in series.first.points.indexed)
              (
                hermesSliceColor(context, index),
                '${_xText(point.x)}  ${hermesNumberText(point.y)}',
              ),
          ]
        : [
            if (series.length > 1)
              for (final (index, one) in series.indexed)
                (colors[index % colors.length], one.name),
          ];
    return Column(
      key: Key('surface-chart-$kind'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: kind == 'pie' ? 160 : 200,
          child: switch (kind) {
            'pie' => _pie(context),
            'bar' => _bar(context, colors),
            'scatter' => _scatter(context, colors),
            _ => _line(context, colors),
          },
        ),
        if (legend.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: HermesSpacing.sm),
            child: Wrap(
              spacing: HermesSpacing.md,
              runSpacing: HermesSpacing.xs,
              children: [
                for (final (color, text) in legend)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          text,
                          style: Theme.of(context).textTheme.labelMedium,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
      ],
    );
  }

  // Charts never animate: a value that follows a slider is drawn at once,
  // and nothing moves when the system asks for reduced motion.
  static const _still = Duration.zero;

  /// The category labels of the x axis in first-seen order with the
  /// position of each, or `null` when every x is a number. At most
  /// [HermesLimits.chartPoints] categories are kept; a point of a later
  /// one is not drawn.
  Map<String, int>? _categories({bool always = false}) {
    if (!always &&
        series.every((one) => one.points.every((point) => point.x is num))) {
      return null;
    }
    final positions = <String, int>{};
    for (final one in series) {
      for (final point in one.points) {
        if (positions.length >= HermesLimits.chartPoints) break;
        positions.putIfAbsent(_xText(point.x), () => positions.length);
      }
    }
    return positions;
  }

  /// The x axis of a chart whose every x is a number: its range, and a
  /// whole-number step when every x is a whole number, so hours are not
  /// labelled 0.5, 1, 1.5.
  ({double low, double high, double interval}) _xAxis() {
    var low = double.infinity;
    var high = double.negativeInfinity;
    var whole = true;
    for (final one in series) {
      for (final point in one.points) {
        final x = (point.x as num).toDouble();
        if (x != x.roundToDouble()) whole = false;
        low = math.min(low, x);
        high = math.max(high, x);
      }
    }
    final axis = hermesAxis(low, high, steps: 6);
    if (!whole || high <= low) return axis;
    return (
      low: axis.low,
      high: axis.high,
      interval: math.max(1, ((high - low) / 6).ceilToDouble()),
    );
  }

  ({double low, double high, double interval}) _yAxis({
    bool fromZero = false,
    Iterable<double>? values,
  }) {
    var low = double.infinity;
    var high = double.negativeInfinity;
    for (final y
        in values ??
            series.expand((one) => one.points.map((point) => point.y))) {
      low = math.min(low, y);
      high = math.max(high, y);
    }
    if (fromZero) {
      low = math.min(low, 0);
      high = math.max(high, 0);
    }
    final exact = hermesAxis(low, high);
    final pad = (exact.high - exact.low) * 0.08;
    return hermesAxis(
      fromZero && exact.low == 0 ? 0 : exact.low - pad,
      exact.high + pad,
    );
  }

  FlTitlesData _titles(
    BuildContext context, {
    required double yInterval,
    List<String>? categories,
    double? xInterval,
  }) {
    final theme = Theme.of(context);
    final style = theme.textTheme.labelSmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final compact = NumberFormat.compact(
      locale: Localizations.maybeLocaleOf(context)?.toLanguageTag(),
    );
    const none = AxisTitles(sideTitles: SideTitles(showTitles: false));
    Widget? name(String? text) =>
        text == null ? null : Text(text, style: style);
    // Room for about six labels along the bottom.
    final step = categories == null
        ? null
        : math.max(1, (categories.length / 6).ceil());
    return FlTitlesData(
      topTitles: none,
      rightTitles: none,
      leftTitles: AxisTitles(
        axisNameWidget: name(yLabel),
        axisNameSize: yLabel == null ? 0 : 18,
        sideTitles: SideTitles(
          showTitles: true,
          reservedSize: 40,
          interval: yInterval,
          getTitlesWidget: (value, meta) =>
              value == meta.min || value == meta.max
              ? const SizedBox.shrink()
              : SideTitleWidget(
                  meta: meta,
                  child: Text(compact.format(value), style: style),
                ),
        ),
      ),
      bottomTitles: AxisTitles(
        axisNameWidget: name(xLabel),
        axisNameSize: xLabel == null ? 0 : 18,
        sideTitles: SideTitles(
          showTitles: true,
          reservedSize: 24,
          interval: categories == null ? xInterval : step!.toDouble(),
          getTitlesWidget: (value, meta) {
            if (categories == null) {
              if (value == meta.min || value == meta.max) {
                return const SizedBox.shrink();
              }
              return SideTitleWidget(
                meta: meta,
                child: Text(compact.format(value), style: style),
              );
            }
            final index = value.round();
            if (value != index.toDouble() ||
                index < 0 ||
                index >= categories.length ||
                index % step! != 0) {
              return const SizedBox.shrink();
            }
            return SideTitleWidget(
              meta: meta,
              child: Text(
                categories[index],
                style: style,
                overflow: TextOverflow.ellipsis,
              ),
            );
          },
        ),
      ),
    );
  }

  FlGridData _grid(BuildContext context, double yInterval) => FlGridData(
    drawVerticalLine: false,
    horizontalInterval: yInterval,
    getDrawingHorizontalLine: (_) => FlLine(
      color: Theme.of(context).colorScheme.outlineVariant,
      strokeWidth: 1,
    ),
  );

  static final _noBorder = FlBorderData(show: false);

  /// Where a point sits along x, or `null` for a category past the limit.
  double? _x(Object x, Map<String, int>? categories) => categories == null
      ? (x as num).toDouble()
      : categories[_xText(x)]?.toDouble();

  Widget _line(BuildContext context, List<Color> colors) {
    final categories = _categories();
    final y = _yAxis();
    final x = categories == null ? _xAxis() : null;
    return LineChart(
      LineChartData(
        minY: y.low,
        maxY: y.high,
        minX: x?.low ?? -0.5,
        maxX: x?.high ?? categories!.length - 0.5,
        gridData: _grid(context, y.interval),
        borderData: _noBorder,
        titlesData: _titles(
          context,
          yInterval: y.interval,
          categories: categories?.keys.toList(growable: false),
          xInterval: x?.interval,
        ),
        lineTouchData: const LineTouchData(enabled: false),
        lineBarsData: [
          for (final (index, one) in series.indexed)
            LineChartBarData(
              spots: [
                for (final point in one.points)
                  if (_x(point.x, categories) case final double at)
                    FlSpot(at, point.y),
              ],
              color: colors[index % colors.length],
              barWidth: 2,
              dotData: FlDotData(show: one.points.length <= 12),
            ),
        ],
      ),
      duration: _still,
    );
  }

  Widget _scatter(BuildContext context, List<Color> colors) {
    final categories = _categories();
    final y = _yAxis();
    final x = categories == null ? _xAxis() : null;
    return ScatterChart(
      ScatterChartData(
        minY: y.low,
        maxY: y.high,
        minX: x?.low ?? -0.5,
        maxX: x?.high ?? categories!.length - 0.5,
        gridData: _grid(context, y.interval),
        borderData: _noBorder,
        titlesData: _titles(
          context,
          yInterval: y.interval,
          categories: categories?.keys.toList(growable: false),
          xInterval: x?.interval,
        ),
        scatterTouchData: ScatterTouchData(enabled: false),
        scatterSpots: [
          for (final (index, one) in series.indexed)
            for (final point in one.points)
              if (_x(point.x, categories) case final double at)
                ScatterSpot(
                  at,
                  point.y,
                  dotPainter: FlDotCirclePainter(
                    color: colors[index % colors.length],
                    radius: 4,
                  ),
                ),
        ],
      ),
      duration: _still,
    );
  }

  Widget _bar(BuildContext context, List<Color> colors) {
    // Bars are always by category: a numeric x is its own label.
    final categories = _categories(always: true)!;
    final labels = categories.keys.toList(growable: false);
    // One pass per series: the total of each category.
    final totals = [
      for (var index = 0; index < series.length; index++)
        List<double>.filled(labels.length, 0),
    ];
    for (final (index, one) in series.indexed) {
      for (final point in one.points) {
        final position = categories[_xText(point.x)];
        if (position == null) continue;
        // A sum of bounded values can still leave the bound.
        totals[index][position] =
            hermesSafeNumber(totals[index][position] + point.y) ??
            totals[index][position];
      }
    }
    final y = _yAxis(fromZero: true, values: totals.expand((list) => list));
    return LayoutBuilder(
      builder: (context, constraints) {
        final slot =
            (constraints.maxWidth - 48) /
            math.max(1, labels.length) /
            math.max(1, series.length);
        final width = (slot * 0.6).clamp(2.0, 28.0);
        return BarChart(
          BarChartData(
            minY: y.low,
            maxY: y.high,
            gridData: _grid(context, y.interval),
            borderData: _noBorder,
            titlesData: _titles(
              context,
              yInterval: y.interval,
              categories: labels,
            ),
            barTouchData: const BarTouchData(enabled: false),
            barGroups: [
              for (var position = 0; position < labels.length; position++)
                BarChartGroupData(
                  x: position,
                  barsSpace: 2,
                  barRods: [
                    for (var index = 0; index < series.length; index++)
                      BarChartRodData(
                        toY: totals[index][position],
                        color: colors[index % colors.length],
                        width: width,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(3),
                        ),
                      ),
                  ],
                ),
            ],
          ),
          duration: _still,
        );
      },
    );
  }

  Widget _pie(BuildContext context) {
    final points = [
      for (final point in series.first.points)
        if (point.y > 0) point,
    ];
    if (points.isEmpty) return const SizedBox.shrink();
    return PieChart(
      PieChartData(
        sectionsSpace: 2,
        centerSpaceRadius: 36,
        pieTouchData: PieTouchData(enabled: false),
        sections: [
          for (final (index, point) in series.first.points.indexed)
            if (point.y > 0)
              PieChartSectionData(
                value: point.y,
                color: hermesSliceColor(context, index),
                radius: 40,
                showTitle: false,
              ),
        ],
      ),
      duration: _still,
    );
  }
}
