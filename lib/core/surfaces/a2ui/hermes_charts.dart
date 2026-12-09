import 'dart:math' as math;

import 'package:a2ui_core/a2ui_core.dart' show ComponentNode;
import 'package:a2ui_flutter/a2ui_flutter.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../l10n/l10n.dart';
import '../../theme/hermes_theme.dart';
import 'hermes_data_components.dart' show HermesLimits, hermesTable;
import 'hermes_provenance.dart';
import 'hermes_support.dart';

/// A point's interval (catalog 1.1): the range its true value lies in.
typedef HermesInterval = ({double lo, double hi});

/// One series of a chart, as read from the payload.
class HermesChartSeries {
  const HermesChartSeries(
    this.name,
    this.points, {
    this.provenance,
    this.level,
    this.intervals = const [],
  });
  final String name;

  /// `x` is a number or a category label.
  final List<({Object x, double y})> points;

  /// The series' provenance, the chart's unless the series overrides it;
  /// `null` for a chart written under catalog version 1.
  final HermesProvenance? provenance;

  /// The confidence level of [intervals], e.g. 0.9.
  final double? level;

  /// One entry per point of [points], `null` where a point has none. Empty
  /// when no point has one, and always empty on illustrative data.
  final List<HermesInterval?> intervals;

  /// Drawn dashed and marked in the legend.
  bool get isEstimate => provenance?.isEstimate ?? false;

  bool get hasIntervals => intervals.any((one) => one != null);
}

/// The series of a `Chart`'s `series` property, within the catalog limits:
/// at most six series of 500 points, or one of twelve for a pie.
List<HermesChartSeries> hermesChartSeries(Object? raw, {required bool pie}) =>
    hermesChartInput(raw, pie: pie).series;

/// The series of a chart, and whether any point had to be refused because
/// its `x` or `y` is not a number a chart can be given (not finite, beyond
/// [hermesNumberBound], or text that is not a number where `y` goes). A
/// chart with a refused point is not drawn: its summary is shown instead.
///
/// [provenance] is the chart's; a series may override it. Intervals with
/// `lo` above `hi`, and any on illustrative data, are not drawn (the gateway
/// refuses both).
({List<HermesChartSeries> series, bool invalid}) hermesChartInput(
  Object? raw, {
  required bool pie,
  HermesProvenance? provenance,
}) {
  final series = <HermesChartSeries>[];
  var invalid = false;
  for (final item in hermesObjects(
    raw,
    limit: pie ? 1 : HermesLimits.chartSeries,
  )) {
    final own =
        HermesProvenance.parse(hermesPlain(item['provenance'])) ?? provenance;
    final points = <({Object x, double y})>[];
    final intervals = <HermesInterval?>[];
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
      intervals.add(
        own == HermesProvenance.illustrative ? null : _interval(point),
      );
    }
    final level = hermesNumber(item['level']);
    series.add(
      HermesChartSeries(
        '${item['name'] ?? ''}',
        points,
        provenance: own,
        level: level != null && level > 0 && level < 1 ? level : null,
        intervals: intervals.any((one) => one != null) ? intervals : const [],
      ),
    );
  }
  return (series: series, invalid: invalid);
}

HermesInterval? _interval(Map<String, Object?> point) {
  final raw = hermesPlain(point['interval']);
  if (raw is! Map) return null;
  final lo = hermesNumber(raw['lo']);
  final hi = hermesNumber(raw['hi']);
  if (lo == null || hi == null || lo > hi) return null;
  return (lo: lo, hi: hi);
}

/// Why a chart is shown as a table instead (design C3-D4).
enum HermesChartUnfit {
  /// A pie with more slices than [HermesLimits.pieSlices].
  slices,

  /// A series with more points than [HermesLimits.chartPoints].
  points,

  /// A line or scatter whose x values are numbers and text at once.
  mixedX,

  /// A value that is not a number a chart can be given.
  notNumbers,

  /// The chart could not be drawn.
  failed,
}

/// Why the `series` of a chart of [kind] cannot be drawn by that kind, or
/// `null` when they can. [invalid] is [hermesChartInput]'s verdict on the
/// values. The gateway refuses the same shapes at write time; this is the
/// backstop for stored and data-bound charts.
({HermesChartUnfit why, int count})? hermesChartUnfit(
  Object? raw, {
  required String kind,
  required bool invalid,
}) {
  final pie = kind == 'pie';
  var numbers = false;
  var texts = false;
  for (final item in hermesObjects(
    raw,
    limit: pie ? 1 : HermesLimits.chartSeries,
  )) {
    final points = hermesObjects(
      item['points'],
      limit: HermesLimits.chartPoints + 1,
    );
    if (pie && points.length > HermesLimits.pieSlices) {
      return (why: HermesChartUnfit.slices, count: points.length);
    }
    if (points.length > HermesLimits.chartPoints) {
      return (why: HermesChartUnfit.points, count: points.length);
    }
    for (final point in points) {
      switch (point['x']) {
        case num _:
          numbers = true;
        case String _:
          texts = true;
      }
    }
  }
  // Bars put every x on a category axis; only line and scatter need one kind.
  if (numbers && texts && !pie && kind != 'bar') {
    return (why: HermesChartUnfit.mixedX, count: 0);
  }
  if (invalid) return (why: HermesChartUnfit.notNumbers, count: 0);
  return null;
}

/// A chart's values as the columns and rows of a catalog `Table`: the x
/// column, then one per series, one row per x in first-seen order, at most
/// [HermesLimits.tableRows] rows. A series with two points at one x gets a
/// second row there. A value that is not a usable number is shown as
/// written. `null` when no point has an x a row can be keyed by.
({List<Map<String, Object?>> columns, List<Map<String, Object?>> rows})?
hermesChartTable(
  Object? raw, {
  required bool pie,
  required String xHeading,
  required String valueHeading,
}) {
  final series = hermesObjects(raw, limit: pie ? 1 : HermesLimits.chartSeries);
  final rows = <String, Map<String, Object?>>{};
  for (final (index, item) in series.indexed) {
    final seen = <String, int>{};
    for (final point in hermesObjects(
      item['points'],
      limit: HermesLimits.chartPoints,
    )) {
      final x = point['x'];
      if (x is! num && x is! String) continue;
      final text = _xText(x as Object);
      // The nth point of this series at x goes in the nth row for x.
      final nth = seen[text] = (seen[text] ?? 0) + 1;
      final key = '$nth $text';
      if (!rows.containsKey(key)) {
        if (rows.length >= HermesLimits.tableRows) continue;
        rows[key] = {'x': x};
      }
      rows[key]!['s$index'] = switch (hermesPlain(point['y'])) {
        final num n => hermesSafeNumber(n) ?? hermesNumberText(n),
        final String written => written,
        _ => null,
      };
    }
  }
  if (rows.isEmpty) return null;
  return (
    columns: [
      {'key': 'x', 'label': xHeading},
      for (final (index, item) in series.indexed)
        {
          'key': 's$index',
          'label': switch ('${item['name'] ?? ''}'.trim()) {
            '' => valueHeading,
            final name => name,
          },
          'format': 'number',
        },
    ],
    rows: rows.values.toList(growable: false),
  );
}

/// Stands in for the chart package in tests: called as each chart is
/// drawn, and made to throw to prove a failed drawing falls back.
@visibleForTesting
void Function()? debugHermesChartDraw;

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

/// How a series' numbers are qualified for a screen reader: "estimated,
/// 90% interval". Empty for a measured series without intervals.
String hermesSeriesQualifier(AppLocalizations l10n, HermesChartSeries one) {
  final level = one.level;
  return [
    if (one.isEstimate) one.provenance!.spoken(l10n),
    if (one.hasIntervals)
      level == null
          ? l10n.surface_a11y_interval
          : l10n.surface_a11y_interval_level(
              NumberFormat.percentPattern(l10n.localeName).format(level),
            ),
  ].join(', ');
}

/// What a screen reader is told about a chart: its summary, then each
/// series with how its numbers are qualified and its values.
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
        if (one.name.isNotEmpty) one.name,
        if (hermesSeriesQualifier(l10n, one) case final qualifier
            when qualifier.isNotEmpty)
          ' ($qualifier)',
        if (one.name.isNotEmpty || hermesSeriesQualifier(l10n, one).isNotEmpty)
          ': ',
        [
          for (final (index, point) in one.points.take(most).indexed)
            [
              '${_xText(point.x)} ${hermesNumberText(point.y)}',
              // The band's bounds, so they are heard and not only seen
              // (hmy-b9hc.3.9). A zero-width interval adds nothing.
              if (one.intervals.elementAtOrNull(index) case final interval?
                  when interval.lo != interval.hi)
                ' (${l10n.surface_a11y_interval_bounds(hermesNumberText(interval.lo), hermesNumberText(interval.hi))})',
            ].join(),
        ].join(', '),
        if (one.points.length > most) ' (+${one.points.length - most})',
      ].join(),
  ].join('. ');
}

/// A line, bar, scatter or pie chart. Colours come from the colour scheme;
/// the payload names a kind and gives numbers, nothing else. Its `summary`
/// and every value are exposed as the chart's semantics label. Data its
/// kind cannot draw, or a drawing that fails, is shown as a table of the
/// same values with a note giving the reason; the summary alone only when
/// no table can be formed either (design C3-D4).
Widget buildHermesChart(
  BuildContext context,
  ComponentNode<ComponentImplementation> node,
  ComponentProps props,
  ChildWidgetBuilder buildChild,
) {
  final theme = Theme.of(context);
  final kind = props.string('kind') ?? 'line';
  final input = hermesChartInput(
    props['series'],
    pie: kind == 'pie',
    provenance: HermesProvenance.parse(props.string('provenance')),
  );
  final series = input.series;
  final summary = props.string('summary') ?? '';
  final note = HermesSourceNote.of(
    props,
    series: [for (final one in series) one.provenance],
  );
  final spoken = [
    hermesChartDescription(context.l10n, summary, series),
    note.spokenLabel(context),
  ].join('. ');
  final xLabel = hermesText(props['xLabel']);
  final yLabel = hermesText(props['yLabel']);

  // Read only when the chart cannot be drawn.
  Widget fallback(HermesChartUnfit why, [int count = 0]) {
    final l10n = context.l10n;
    final table = hermesChartTable(
      props['series'],
      pie: kind == 'pie',
      xHeading: xLabel ?? l10n.surface_chart_table_x,
      valueHeading: yLabel ?? l10n.surface_chart_table_value,
    );
    if (table == null) return _SummaryOnly(summary);
    final reason = switch (why) {
      HermesChartUnfit.slices => l10n.surface_chart_unfit_slices(count),
      HermesChartUnfit.points => l10n.surface_chart_unfit_points,
      HermesChartUnfit.mixedX => l10n.surface_chart_unfit_mixed_x,
      HermesChartUnfit.notNumbers => l10n.surface_chart_unfit_values,
      HermesChartUnfit.failed => l10n.surface_chart_unfit_failed,
    };
    return KeyedSubtree(
      key: const Key('surface-chart-table'),
      child: hermesTable(
        context,
        columns: table.columns,
        rows: table.rows,
        caption: l10n.surface_chart_table_note(reason),
      ),
    );
  }

  final unfit = hermesChartUnfit(
    props['series'],
    kind: kind,
    invalid: input.invalid,
  );
  final Widget chart;
  if (unfit != null) {
    chart = fallback(unfit.why, unfit.count);
  } else if (!series.any((one) => one.points.isNotEmpty)) {
    chart = _SummaryOnly(summary);
  } else {
    chart = _HermesChart(
      kind: kind,
      series: series,
      xLabel: xLabel,
      yLabel: yLabel,
      onFailure: () => fallback(HermesChartUnfit.failed),
    );
  }
  return Semantics(
    container: true,
    image: true,
    label: spoken,
    child: ExcludeSemantics(
      child: DefaultTextStyle.merge(
        style: theme.textTheme.labelSmall,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            chart,
            const SizedBox(height: HermesSpacing.sm),
            HermesSourceChip(note),
          ],
        ),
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
    required this.onFailure,
    this.xLabel,
    this.yLabel,
  });

  final String kind;
  final List<HermesChartSeries> series;
  final String? xLabel;
  final String? yLabel;

  /// What is shown instead when drawing throws.
  final Widget Function() onFailure;

  @override
  Widget build(BuildContext context) {
    try {
      debugHermesChartDraw?.call();
      return _draw(context);
    } catch (_) {
      return onFailure();
    }
  }

  Widget _draw(BuildContext context) {
    final colors = hermesSeriesColors(context);
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final legend = kind == 'pie'
        ? [
            for (final (index, point) in series.first.points.indexed)
              (
                hermesSliceColor(context, index),
                '${_xText(point.x)}  ${hermesNumberText(point.y)}',
                null,
              ),
          ]
        : [
            if (series.length > 1)
              for (final (index, one) in series.indexed)
                (
                  colors[index % colors.length],
                  one.name,
                  one.isEstimate ? one.provenance!.word(l10n) : null,
                ),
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
                for (final (color, text, suffix) in legend)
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
                        child: Text.rich(
                          TextSpan(
                            text: text,
                            children: [
                              // An estimate or illustration says so.
                              if (suffix != null)
                                TextSpan(
                                  text: ' $suffix',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                            ],
                          ),
                          style: theme.textTheme.labelMedium,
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

  /// The stroke of an estimated or illustrative series: 6dp on, 4dp off
  /// (design C3-D3; M3 has no dashed-line token).
  static const dash = [6, 4];

  /// The opacity of an interval band over its series colour (C3-D3).
  /// Deviation: no M3 token for a chart band (catalog v1.1 design.md).
  static const bandOpacity = 0.2;

  /// The stroke along a band's low and high edges, in the series colour,
  /// so the band's extent meets the 3:1 floor for a needed graphic that
  /// its 20% fill does not (hmy-b9hc.3.9). Deviation: no M3 source for the
  /// width; thinner than the series' own 2dp line so the line stays first.
  static const bandEdgeWidth = 1.0;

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
    final y = _yAxis(
      values: [
        for (final one in series) ...[
          for (final point in one.points) point.y,
          for (final interval in one.intervals)
            if (interval != null) ...[interval.lo, interval.hi],
        ],
      ],
    );
    final x = categories == null ? _xAxis() : null;
    // Each interval band is filled between two thin edge lines, its lows
    // and its highs, listed after the series lines and drawn beneath them.
    List<FlSpot> bound(HermesChartSeries one, bool high) => [
      for (final (index, point) in one.points.indexed)
        if (_x(point.x, categories) case final double at)
          if (one.intervals[index] case final interval?)
            FlSpot(at, high ? interval.hi : interval.lo)
          else
            FlSpot.nullSpot,
    ];
    final banded = [
      for (final (index, one) in series.indexed)
        if (one.hasIntervals) index,
    ];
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
              dashArray: one.isEstimate ? dash : null,
              dotData: FlDotData(show: one.points.length <= 12),
            ),
          for (final index in banded)
            for (final high in const [false, true])
              LineChartBarData(
                spots: bound(series[index], high),
                color: colors[index % colors.length],
                barWidth: bandEdgeWidth,
                dotData: const FlDotData(show: false),
              ),
        ],
        betweenBarsData: [
          for (final (order, index) in banded.indexed)
            BetweenBarsData(
              fromIndex: series.length + order * 2,
              toIndex: series.length + order * 2 + 1,
              color: colors[index % colors.length].withValues(
                alpha: bandOpacity,
              ),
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
                  // An estimate is a ring, the scatter form of a dashed line.
                  dotPainter: FlDotCirclePainter(
                    color: one.isEstimate
                        ? colors[index % colors.length].withValues(alpha: 0)
                        : colors[index % colors.length],
                    radius: one.isEstimate ? 3.25 : 4,
                    strokeColor: colors[index % colors.length],
                    strokeWidth: one.isEstimate ? 1.5 : 0,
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
        try {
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
                          // An estimate is a pale bar with a dashed outline.
                          color: series[index].isEstimate
                              ? colors[index % colors.length].withValues(
                                  alpha: bandOpacity,
                                )
                              : colors[index % colors.length],
                          borderSide: series[index].isEstimate
                              ? BorderSide(
                                  color: colors[index % colors.length],
                                  width: 1.5,
                                )
                              : null,
                          borderDashArray: series[index].isEstimate
                              ? dash
                              : null,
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
        } catch (_) {
          // Built at layout, after [build] has returned.
          return onFailure();
        }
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
