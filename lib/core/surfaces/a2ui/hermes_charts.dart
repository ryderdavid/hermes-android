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
List<HermesChartSeries> hermesChartSeries(Object? raw, {required bool pie}) {
  final series = <HermesChartSeries>[];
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
      if (y == null || (x is! num && x is! String)) continue;
      if (x is num && !x.isFinite) continue;
      points.add((x: x as Object, y: y));
    }
    series.add(HermesChartSeries('${item['name'] ?? ''}', points));
  }
  return series;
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
  final series = hermesChartSeries(props['series'], pie: kind == 'pie');
  final summary = props.string('summary') ?? '';
  final spoken = hermesChartDescription(context.l10n, summary, series);
  final drawable = series.any((one) => one.points.isNotEmpty);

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

  /// The category labels of the x axis, or `null` when every x is a number.
  List<String>? get _categories {
    final numeric = series.every(
      (one) => one.points.every((point) => point.x is num),
    );
    if (numeric) return null;
    final labels = <String>[];
    for (final one in series) {
      for (final point in one.points) {
        final label = _xText(point.x);
        if (!labels.contains(label)) labels.add(label);
      }
    }
    return labels;
  }

  /// A whole-number step for the x axis when every x is a whole number, so
  /// hours are not labelled 0.5, 1, 1.5.
  double? get _wholeXInterval {
    var low = double.infinity;
    var high = double.negativeInfinity;
    for (final one in series) {
      for (final point in one.points) {
        final x = point.x;
        if (x is! num || x != x.roundToDouble()) return null;
        low = math.min(low, x.toDouble());
        high = math.max(high, x.toDouble());
      }
    }
    if (!low.isFinite || high <= low) return null;
    return math.max(1, ((high - low) / 6).ceilToDouble());
  }

  (double, double) _yRange({bool fromZero = false}) {
    var low = double.infinity;
    var high = double.negativeInfinity;
    for (final one in series) {
      for (final point in one.points) {
        low = math.min(low, point.y);
        high = math.max(high, point.y);
      }
    }
    if (fromZero) {
      low = math.min(low, 0);
      high = math.max(high, 0);
    }
    if (low == high) {
      low -= 1;
      high += 1;
    }
    final pad = (high - low) * 0.08;
    return (fromZero && low == 0 ? 0 : low - pad, high + pad);
  }

  FlTitlesData _titles(
    BuildContext context, {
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
          interval: categories == null ? xInterval : 1,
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

  FlGridData _grid(BuildContext context) => FlGridData(
    drawVerticalLine: false,
    getDrawingHorizontalLine: (_) => FlLine(
      color: Theme.of(context).colorScheme.outlineVariant,
      strokeWidth: 1,
    ),
  );

  static final _noBorder = FlBorderData(show: false);

  double _x(Object x, List<String>? categories) => categories == null
      ? (x as num).toDouble()
      : categories.indexOf(_xText(x)).toDouble();

  Widget _line(BuildContext context, List<Color> colors) {
    final categories = _categories;
    final (low, high) = _yRange();
    return LineChart(
      LineChartData(
        minY: low,
        maxY: high,
        minX: categories == null ? null : -0.5,
        maxX: categories == null ? null : categories.length - 0.5,
        gridData: _grid(context),
        borderData: _noBorder,
        titlesData: _titles(
          context,
          categories: categories,
          xInterval: _wholeXInterval,
        ),
        lineTouchData: const LineTouchData(enabled: false),
        lineBarsData: [
          for (final (index, one) in series.indexed)
            LineChartBarData(
              spots: [
                for (final point in one.points)
                  FlSpot(_x(point.x, categories), point.y),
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
    final categories = _categories;
    final (low, high) = _yRange();
    return ScatterChart(
      ScatterChartData(
        minY: low,
        maxY: high,
        minX: categories == null ? null : -0.5,
        maxX: categories == null ? null : categories.length - 0.5,
        gridData: _grid(context),
        borderData: _noBorder,
        titlesData: _titles(
          context,
          categories: categories,
          xInterval: _wholeXInterval,
        ),
        scatterTouchData: ScatterTouchData(enabled: false),
        scatterSpots: [
          for (final (index, one) in series.indexed)
            for (final point in one.points)
              ScatterSpot(
                _x(point.x, categories),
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
    final categories = <String>[];
    for (final one in series) {
      for (final point in one.points) {
        final label = _xText(point.x);
        if (!categories.contains(label)) categories.add(label);
      }
    }
    final (low, high) = _yRange(fromZero: true);
    return LayoutBuilder(
      builder: (context, constraints) {
        final slot =
            (constraints.maxWidth - 48) /
            math.max(1, categories.length) /
            math.max(1, series.length);
        final width = (slot * 0.6).clamp(2.0, 28.0);
        return BarChart(
          BarChartData(
            minY: low,
            maxY: high,
            gridData: _grid(context),
            borderData: _noBorder,
            titlesData: _titles(context, categories: categories),
            barTouchData: const BarTouchData(enabled: false),
            barGroups: [
              for (final (position, category) in categories.indexed)
                BarChartGroupData(
                  x: position,
                  barsSpace: 2,
                  barRods: [
                    for (final (index, one) in series.indexed)
                      BarChartRodData(
                        toY: one.points
                            .where((point) => _xText(point.x) == category)
                            .fold(0.0, (sum, point) => sum + point.y),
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
