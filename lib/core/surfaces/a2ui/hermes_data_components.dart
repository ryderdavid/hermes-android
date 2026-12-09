import 'dart:math' as math;

import 'package:a2ui_core/a2ui_core.dart' show ComponentNode;
import 'package:a2ui_flutter/a2ui_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../l10n/l10n.dart';
import '../../theme/hermes_theme.dart';
import '../../widgets/back_gesture_inset.dart';
import 'hermes_provenance.dart';
import 'hermes_support.dart';
import 'hermes_surface_scope.dart';

/// Catalog limits a renderer applies to lists read from the data model.
abstract final class HermesLimits {
  static const tableColumns = 8;
  static const tableRows = 200;
  static const barListItems = 30;
  static const sparklineValues = 500;
  static const chartSeries = 6;
  static const chartPoints = 500;
  static const pieSlices = 12;

  /// A `Diagram`'s lists in catalog 1.1 (design C3-D8).
  static const diagramNodes = 200;
  static const diagramEdges = 400;
  static const diagramGroups = 10;

  /// The same lists in catalog 1, which a surface stored under it keeps.
  static const diagramNodesV1 = 40;
  static const diagramEdgesV1 = 80;

  /// The most nodes a `Diagram` is drawn with in the card. A larger one is
  /// a poster that opens it in the canvas (design C3-D8).
  static const diagramInlineNodes = 40;
  static const compareOptions = 4;
  static const comparePoints = 8;
  static const decisionChoices = 5;
  static const codeCharacters = 20000;

  /// Children of a `List` built at first, and with each "Show more".
  static const listPage = 40;

  /// Children of a `List` ever built.
  static const listItems = 400;
}

// ── Table ───────────────────────────────────────────────────────────────

/// Rows and columns of short values. A table wider than the card scrolls
/// sideways inside itself; it is laid out in full height, so the transcript
/// is the only thing that scrolls up and down.
Widget buildHermesTable(
  BuildContext context,
  ComponentNode<ComponentImplementation> node,
  ComponentProps props,
  ChildWidgetBuilder buildChild,
) => hermesTable(
  context,
  columns: hermesObjects(
    props['columns'],
    limit: HermesLimits.tableColumns,
  ).where((column) => column['key'] is String).toList(),
  rows: hermesObjects(props['rows'], limit: HermesLimits.tableRows),
  caption: hermesText(props['caption']),
);

/// A catalog `Table` from columns and rows already read: each column a map
/// with `key`, `label` and optional `align` and `format`, each row a map
/// from column key to value. A `Chart` that cannot be drawn is shown this
/// way too.
Widget hermesTable(
  BuildContext context, {
  required List<Map<String, Object?>> columns,
  required List<Map<String, Object?>> rows,
  String? caption,
}) {
  final theme = Theme.of(context);
  final l10n = context.l10n;
  if (columns.isEmpty) return const SizedBox.shrink();
  final number = NumberFormat.decimalPattern(
    Localizations.maybeLocaleOf(context)?.toLanguageTag(),
  );

  bool endAligned(Map<String, Object?> column) =>
      column['align'] == 'end' ||
      (column['align'] == null && column['format'] == 'number');
  String cell(Map<String, Object?> row, Map<String, Object?> column) {
    final value = row[column['key']];
    return switch (value) {
      null => '',
      final num n when column['format'] == 'number' => number.format(n),
      final num n => hermesNumberText(n),
      final bool flag => flag ? l10n.surface_table_yes : l10n.surface_table_no,
      _ => '$value',
    };
  }

  String label(Map<String, Object?> column) => '${column['label'] ?? ''}';
  final headStyle = theme.textTheme.labelLarge?.copyWith(
    color: theme.colorScheme.onSurfaceVariant,
  );
  final cellStyle = theme.textTheme.bodyMedium;
  final line = BorderSide(color: theme.colorScheme.outlineVariant);

  Widget box(String text, TextStyle? style, bool end, {String? spoken}) =>
      Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: HermesSpacing.sm,
          vertical: 10,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 240),
          child: Semantics(
            label: spoken,
            child: ExcludeSemantics(
              excluding: spoken != null,
              child: Text(
                text,
                style: style,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                textAlign: end ? TextAlign.end : TextAlign.start,
              ),
            ),
          ),
        ),
      );

  final table = Table(
    defaultColumnWidth: const IntrinsicColumnWidth(flex: 1),
    defaultVerticalAlignment: TableCellVerticalAlignment.middle,
    border: TableBorder(horizontalInside: line),
    children: [
      TableRow(
        children: [
          for (final column in columns)
            box(label(column), headStyle, endAligned(column)),
        ],
      ),
      for (final row in rows)
        TableRow(
          children: [
            for (final column in columns)
              box(
                cell(row, column),
                cellStyle,
                endAligned(column),
                // Each cell is read with its heading: "Lines: 120".
                spoken: '${label(column)}: ${cell(row, column)}',
              ),
          ],
        ),
    ],
  );

  return Semantics(
    container: true,
    label: [
      l10n.surface_a11y_table(columns.map(label).join(', '), rows.length),
      ?caption,
    ].join('. '),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        _TableScroller(table: table),
        if (caption != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: ExcludeSemantics(
              child: Text(
                caption,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

// ── BarList ─────────────────────────────────────────────────────────────

/// A table in its card: as wide as the card when it fits, and scrolling
/// sideways when it does not. A table that scrolls says so at rest: a thin
/// bar under it shows which part is in view (drawn still, with no fade, so
/// it is there under reduced motion too), and there is room after the last
/// column so that it is never flush against the card's edge.
class _TableScroller extends StatefulWidget {
  const _TableScroller({required this.table});

  final Widget table;

  @override
  State<_TableScroller> createState() => _TableScrollerState();
}

class _TableScrollerState extends State<_TableScroller> {
  /// How much of the table is before, in and after the view.
  (double, double, double)? _extents;

  bool _note(ScrollMetrics metrics) {
    if (metrics.axis != Axis.horizontal) return false;
    final next = metrics.maxScrollExtent <= 0.5
        ? null
        : (metrics.extentBefore, metrics.extentInside, metrics.extentAfter);
    if (next != _extents && mounted) setState(() => _extents = next);
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final extents = _extents;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        NotificationListener<ScrollMetricsNotification>(
          onNotification: (notification) => _note(notification.metrics),
          child: NotificationListener<ScrollUpdateNotification>(
            onNotification: (notification) => _note(notification.metrics),
            child: LayoutBuilder(
              // A swipe in from the screen edge stays the back gesture (G4).
              builder: (context, constraints) => BackGestureInset(
                child: SingleChildScrollView(
                  key: const Key('surface-table-scroll'),
                  scrollDirection: Axis.horizontal,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minWidth: constraints.hasBoundedWidth
                          ? constraints.maxWidth
                          : 0,
                    ),
                    child: Padding(
                      padding: EdgeInsetsDirectional.only(
                        end: extents == null ? 0 : HermesSpacing.sm,
                      ),
                      child: widget.table,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        if (extents != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: ExcludeSemantics(
              child: DecoratedBox(
                key: const Key('surface-table-scrollbar'),
                decoration: BoxDecoration(
                  color: scheme.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
                child: Align(
                  alignment: AlignmentDirectional(
                    extents.$1 + extents.$3 <= 0
                        ? -1
                        : -1 + 2 * extents.$1 / (extents.$1 + extents.$3),
                    0,
                  ),
                  child: FractionallySizedBox(
                    widthFactor:
                        (extents.$2 / (extents.$1 + extents.$2 + extents.$3))
                            .clamp(0.1, 1.0),
                    child: DecoratedBox(
                      key: const Key('surface-table-scrollbar-thumb'),
                      decoration: BoxDecoration(
                        color: scheme.onSurfaceVariant,
                        borderRadius: BorderRadius.circular(2),
                      ),
                      child: const SizedBox(height: 4),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// A ranked list of labelled horizontal bars.
Widget buildHermesBarList(
  BuildContext context,
  ComponentNode<ComponentImplementation> node,
  ComponentProps props,
  ChildWidgetBuilder buildChild,
) {
  final theme = Theme.of(context);
  final items = [
    for (final item in hermesObjects(
      props['items'],
      limit: HermesLimits.barListItems,
    ))
      (
        label: '${item['label'] ?? ''}',
        value: math.max(0.0, hermesNumber(item['value']) ?? 0),
        display:
            hermesText(item['display']) ??
            hermesNumberText(hermesNumber(item['value']) ?? 0),
      ),
  ];
  if (items.isEmpty) return const SizedBox.shrink();
  final declared = hermesNumber(props['max']);
  final largest = items.map((item) => item.value).fold(0.0, math.max);
  final full = declared != null && declared > 0 ? declared : largest;
  final muted = theme.colorScheme.onSurfaceVariant;

  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: [
      for (final item in items)
        Semantics(
          container: true,
          label: '${item.label}: ${item.display}',
          child: ExcludeSemantics(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Expanded(
                    flex: 4,
                    child: Text(
                      item.label,
                      maxLines: HermesSurfaceScope.rowTextLines(context),
                      overflow: HermesSurfaceScope.rowTextOverflow(context),
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                  const SizedBox(width: HermesSpacing.sm),
                  Expanded(
                    flex: 6,
                    child: _Bar(
                      fraction: full <= 0
                          ? 0
                          : (item.value / full).clamp(0.0, 1.0),
                    ),
                  ),
                  const SizedBox(width: HermesSpacing.sm),
                  ConstrainedBox(
                    constraints: const BoxConstraints(minWidth: 44),
                    child: Text(
                      item.display,
                      textAlign: TextAlign.end,
                      style: theme.textTheme.labelLarge?.copyWith(color: muted),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
    ],
  );
}

class _Bar extends StatelessWidget {
  const _Bar({required this.fraction});
  final double fraction;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: SizedBox(
        height: 8,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: scheme.surfaceContainerHighest),
            FractionallySizedBox(
              alignment: AlignmentDirectional.centerStart,
              widthFactor: fraction,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: scheme.primary,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Sparkline ───────────────────────────────────────────────────────────

/// A small line with no axes, with its name and newest value.
Widget buildHermesSparkline(
  BuildContext context,
  ComponentNode<ComponentImplementation> node,
  ComponentProps props,
  ChildWidgetBuilder buildChild,
) {
  final theme = Theme.of(context);
  final l10n = context.l10n;
  final plain = hermesPlain(props['values']);
  var values = [
    if (plain is List)
      for (final value in plain) ?hermesNumber(value),
  ];
  if (values.length > HermesLimits.sparklineValues) {
    values = values.sublist(values.length - HermesLimits.sparklineValues);
  }
  final label = hermesText(props['label']);
  final latest = hermesText(props['latest']);
  final muted = theme.colorScheme.onSurfaceVariant;
  final note = HermesSourceNote.of(props);
  final spoken = [
    ?label,
    if (latest != null) l10n.surface_a11y_latest(latest),
    if (values.isNotEmpty)
      // Generated argument order: count, high, low.
      l10n.surface_a11y_range(
        values.length,
        hermesNumberText(values.reduce(math.max)),
        hermesNumberText(values.reduce(math.min)),
      ),
    if (values.isNotEmpty)
      l10n.surface_a11y_values(_spokenValues(values.map(hermesNumberText))),
    note.spokenLabel(context),
  ].join('. ');
  return Semantics(
    container: true,
    image: true,
    label: spoken,
    child: ExcludeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (label != null || latest != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(label ?? '', style: theme.textTheme.labelLarge),
                  ),
                  if (latest != null)
                    Text(
                      latest,
                      style: theme.textTheme.labelLarge?.copyWith(color: muted),
                    ),
                ],
              ),
            ),
          SizedBox(
            height: 48,
            child: CustomPaint(
              key: const Key('surface-sparkline'),
              painter: _SparklinePainter(
                values: values,
                line: theme.colorScheme.primary,
                fill: theme.colorScheme.primary.withValues(alpha: 0.14),
              ),
            ),
          ),
          const SizedBox(height: HermesSpacing.sm),
          HermesSourceChip(note),
        ],
      ),
    ),
  );
}

/// At most forty values read aloud; the rest are counted.
String _spokenValues(Iterable<String> values) {
  final list = values.toList();
  const most = 40;
  if (list.length <= most) return list.join(', ');
  return '${list.sublist(list.length - most).join(', ')} '
      '(+${list.length - most})';
}

class _SparklinePainter extends CustomPainter {
  const _SparklinePainter({
    required this.values,
    required this.line,
    required this.fill,
  });

  final List<double> values;
  final Color line;
  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty || size.isEmpty) return;
    final low = values.reduce(math.min);
    final high = values.reduce(math.max);
    final span = high - low;
    const inset = 2.0;
    Offset at(int index) {
      final x = values.length == 1
          ? size.width / 2
          : size.width * index / (values.length - 1);
      final t = span == 0 ? 0.5 : (values[index] - low) / span;
      return Offset(x, inset + (size.height - 2 * inset) * (1 - t));
    }

    final stroke = Paint()
      ..color = line
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    if (values.length == 1) {
      canvas.drawCircle(at(0), 3, Paint()..color = line);
      return;
    }
    final path = Path()..moveTo(at(0).dx, at(0).dy);
    for (var index = 1; index < values.length; index++) {
      path.lineTo(at(index).dx, at(index).dy);
    }
    final area = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas
      ..drawPath(area, Paint()..color = fill)
      ..drawPath(path, stroke);
  }

  @override
  bool shouldRepaint(_SparklinePainter oldDelegate) =>
      oldDelegate.line != line ||
      oldDelegate.fill != fill ||
      oldDelegate.values.length != values.length ||
      !_same(oldDelegate.values, values);

  static bool _same(List<double> a, List<double> b) {
    for (var index = 0; index < a.length; index++) {
      if (a[index] != b[index]) return false;
    }
    return true;
  }
}
