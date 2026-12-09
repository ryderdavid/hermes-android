import 'dart:async';
import 'dart:math' as math;

import 'package:a2ui_core/a2ui_core.dart' show ComponentNode;
import 'package:a2ui_flutter/a2ui_flutter.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';

import '../../expressive/spring_route.dart';
import '../../l10n/l10n.dart';
import '../../theme/hermes_theme.dart';
import 'hermes_support.dart';
import 'hermes_walkthrough.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

/// The catalog's limits on a `Sequence` (catalog 1.1, design C3-D7).
abstract final class HermesSequenceLimits {
  static const actors = 8;
  static const messages = 40;

  /// Columns an inline card shows on a phone (under [compactWidth]).
  static const compactColumns = 4;

  /// Under this window width the inline card shows [compactColumns].
  static const compactWidth = 600.0;
}

/// How a message is drawn (catalog `kind`; `sync` when left out).
enum HermesSequenceKind {
  /// Waits for an answer: a solid line, a filled arrowhead.
  sync,

  /// Does not wait: a solid line, an open arrowhead.
  async,

  /// Answers an earlier message: a dashed line, an open arrowhead.
  reply,

  /// An actor's action on itself: a loop on its lifeline.
  self;

  static HermesSequenceKind parse(Object? raw) => switch (raw) {
    'async' => async,
    'reply' => reply,
    'self' => self,
    _ => sync,
  };
}

/// One participant: a column with a lifeline.
class HermesSequenceActor {
  const HermesSequenceActor(this.id, this.label);
  final String id;
  final String label;
}

/// One message: a row, between the columns of [from] and [to] (indexes
/// into the actors). Its optional [id] is what a walkthrough frame names.
class HermesSequenceMessage {
  const HermesSequenceMessage(
    this.from,
    this.to,
    this.label,
    this.kind, {
    this.id,
  });
  final int from;
  final int to;
  final String label;
  final HermesSequenceKind kind;
  final String? id;
}

/// A sequence diagram: actors as columns with lifelines, messages as rows
/// in order, laid out by the app (design C3-D7). Labels clamp to two lines
/// inline. On a phone a sequence of more than four actors shows the first
/// four and a hint; the expanded view shows every column in full and
/// scrolls sideways. The screen reader hears the summary, the actors, then
/// each message in order. Walkthrough `frames` add a stepper under it that
/// highlights each frame's actors and messages and dims the rest (design
/// C3-D6).
Widget buildHermesSequence(
  BuildContext context,
  ComponentNode<ComponentImplementation> node,
  ComponentProps props,
  ChildWidgetBuilder buildChild,
) {
  final l10n = context.l10n;
  final actors = <HermesSequenceActor>[];
  final index = <String, int>{};
  for (final item in hermesObjects(
    props['actors'],
    limit: HermesSequenceLimits.actors,
  )) {
    final id = item['id'];
    if (id is! String || index.containsKey(id)) continue;
    index[id] = actors.length;
    actors.add(HermesSequenceActor(id, '${item['label'] ?? ''}'.trim()));
  }
  final messages = [
    for (final item in hermesObjects(
      props['messages'],
      limit: HermesSequenceLimits.messages,
    ))
      // A message naming an actor that is not there is left out.
      if (index[item['from']] case final from?)
        if (index[item['to']] case final to?)
          HermesSequenceMessage(
            from,
            to,
            '${item['label'] ?? ''}'.trim(),
            from == to
                ? HermesSequenceKind.self
                : switch (HermesSequenceKind.parse(item['kind'])) {
                    // A loop needs one actor; between two it is a call.
                    HermesSequenceKind.self => HermesSequenceKind.sync,
                    final kind => kind,
                  },
            id: item['id'] is String ? item['id']! as String : null,
          ),
  ];
  final summary = (props.string('summary') ?? '').trim();
  if (actors.length < 2 || messages.isEmpty) return Text(summary);

  final spokenActors = l10n.surface_a11y_sequence_actors(
    actors.map((actor) => actor.label).join(', '),
  );
  final spokenMessages = [
    for (final (position, message) in messages.indexed)
      _spokenMessage(context, position + 1, actors, message),
  ];
  Widget drawing(ValueListenable<HermesFrameFocus>? focus) => Semantics(
    container: true,
    label: summary,
    explicitChildNodes: true,
    child: _SequenceView(
      actors: actors,
      messages: messages,
      title: summary,
      spokenActors: spokenActors,
      spokenMessages: spokenMessages,
      focus: focus,
    ),
  );

  final frames = hermesFrames(props['frames'], {
    ...index.keys,
    for (final message in messages) ?message.id,
  });
  if (frames.isEmpty) return drawing(null);
  return HermesWalkthrough(
    key: NodeKey(node.instanceId),
    frames: frames,
    ids: {...index.keys, for (final message in messages) ?message.id},
    builder: (context, focus) => drawing(focus),
  );
}

String _spokenMessage(
  BuildContext context,
  int position,
  List<HermesSequenceActor> actors,
  HermesSequenceMessage message,
) {
  final l10n = context.l10n;
  final from = actors[message.from].label;
  final to = actors[message.to].label;
  final index = '$position';
  return switch (message.kind) {
    HermesSequenceKind.sync => l10n.surface_a11y_sequence_message(
      index,
      from,
      to,
      message.label,
    ),
    HermesSequenceKind.async => l10n.surface_a11y_sequence_message_async(
      index,
      from,
      to,
      message.label,
    ),
    HermesSequenceKind.reply => l10n.surface_a11y_sequence_message_reply(
      index,
      from,
      to,
      message.label,
    ),
    HermesSequenceKind.self => l10n.surface_a11y_sequence_message_self(
      index,
      from,
      message.label,
    ),
  };
}

class _SequenceView extends StatelessWidget {
  const _SequenceView({
    required this.actors,
    required this.messages,
    required this.title,
    required this.spokenActors,
    required this.spokenMessages,
    this.focus,
  });

  final List<HermesSequenceActor> actors;
  final List<HermesSequenceMessage> messages;

  /// The expanded view's title: the summary.
  final String title;
  final String spokenActors;
  final List<String> spokenMessages;

  /// What the walkthrough highlights; `null` without frames.
  final ValueListenable<HermesFrameFocus>? focus;

  /// A column's width in the expanded view, at least.
  static const expandedColumn = 120.0;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final compact =
        MediaQuery.sizeOf(context).width < HermesSequenceLimits.compactWidth;
    final visible =
        compact && actors.length > HermesSequenceLimits.compactColumns
        ? HermesSequenceLimits.compactColumns
        : actors.length;
    final hidden = actors.length - visible;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : visible * expandedColumn;
        final geometry = _Geometry(
          width: width,
          actors: actors.length,
          visible: visible,
        );
        _SequenceGrid gridAt(HermesFrameFocus focus) => _SequenceGrid(
          key: const Key('surface-sequence-grid'),
          actors: actors,
          messages: messages,
          geometry: geometry,
          maxLines: 2,
          spokenActors: spokenActors,
          spokenMessages: spokenMessages,
          focus: focus,
        );
        final measured = gridAt(HermesFrameFocus.none);
        final focus = this.focus;
        final grid = focus == null
            ? measured
            : ListenableBuilder(
                listenable: focus,
                builder: (context, _) => gridAt(focus.value),
              );
        if (hidden == 0 && !measured.clamps(context)) return grid;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            grid,
            const SizedBox(height: HermesSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: hidden == 0
                      ? const SizedBox.shrink()
                      : Text(
                          l10n.surface_sequence_more_actors(hidden),
                          key: const Key('surface-sequence-more'),
                          style: Theme.of(context).textTheme.bodySmall!
                              .copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                        ),
                ),
                IconButton.filledTonal(
                  key: const Key('surface-sequence-expand'),
                  tooltip: l10n.surface_sequence_expand,
                  icon: const Icon(HermesIcons.fullscreen),
                  onPressed: () => _expand(context),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  /// Opens every column at full size, where it scrolls sideways and down
  /// (one axis each; placement rule G2). It fades in and out on the effects
  /// spring, and at once under reduced motion (hmy-b9hc.3.10).
  void _expand(BuildContext context) {
    unawaited(
      showSpringDialog<void>(
        context: context,
        builder: (context) => Dialog.fullscreen(
          child: Scaffold(
            appBar: AppBar(
              leading: const CloseButton(),
              title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
            body: LayoutBuilder(
              builder: (context, constraints) {
                const margin = HermesSpacing.lg;
                final width = math.max(
                  constraints.maxWidth - 2 * margin,
                  actors.length * expandedColumn,
                );
                return Semantics(
                  container: true,
                  label: title,
                  explicitChildNodes: true,
                  child: SingleChildScrollView(
                    key: const Key('surface-sequence-expanded'),
                    padding: const EdgeInsets.symmetric(vertical: margin),
                    child: SingleChildScrollView(
                      key: const Key('surface-sequence-expanded-scroll'),
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: margin),
                      child: _SequenceGrid(
                        key: const Key('surface-sequence-expanded-grid'),
                        actors: actors,
                        messages: messages,
                        geometry: _Geometry(
                          width: width,
                          actors: actors.length,
                          visible: actors.length,
                        ),
                        maxLines: null,
                        spokenActors: spokenActors,
                        spokenMessages: spokenMessages,
                        // The frame shown when it was opened.
                        focus: focus?.value ?? HermesFrameFocus.none,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Where the columns are, start-based (mirrored by the directionality).
/// Actors past [visible] share a narrow gutter at the end edge, where their
/// messages point.
class _Geometry {
  _Geometry({required this.width, required int actors, required this.visible})
    : gutter = actors > visible ? 28 : 0;

  final double width;
  final int visible;
  final double gutter;

  double get column => (width - gutter) / visible;

  /// The lifeline of actor [index]: its column's middle, or the gutter's.
  double x(int index) =>
      index < visible ? (index + 0.5) * column : width - gutter / 2;

  /// The span a message's label takes, start-based: between its two
  /// lifelines, and at least one and a half columns wide, so a short word
  /// is not broken on a phone (its backing keeps the lifelines it crosses
  /// clear of the text).
  (double, double) labelSpan(HermesSequenceMessage message) {
    final from = x(message.from);
    final to = x(message.to);
    var start = math.min(from, to) + HermesSpacing.xs;
    var end = math.max(from, to) - HermesSpacing.xs;
    final least = math.min(width, column * 1.5) - HermesSpacing.sm;
    if (end - start < least) {
      final middle = (from + to) / 2;
      start = middle - least / 2;
      end = middle + least / 2;
    }
    if (start < 0) (start, end) = (0, end - start);
    if (end > width) (start, end) = (start - (end - width), width);
    return (math.max(0, start), end);
  }
}

/// Row heights. A one-line message row is 40dp, the size the gateway's
/// `size_hint` gives a table row; deviation: no M3 source, sized to it.
abstract final class _Metrics {
  static const labelTop = 8.0;
  static const labelGap = 2.0;
  static const arrowZone = 14.0;
  static const lead = 8.0;
  static const tail = 8.0;
  static const headerPadding = EdgeInsets.symmetric(
    horizontal: HermesSpacing.xs,
    vertical: 10,
  );
  static const headerInset = 2.0;

  /// The backing behind a label, so a lifeline it crosses does not run
  /// through the text.
  static const labelPadding = EdgeInsets.symmetric(horizontal: 2);
}

class _SequenceGrid extends StatelessWidget {
  const _SequenceGrid({
    required this.actors,
    required this.messages,
    required this.geometry,
    required this.maxLines,
    required this.spokenActors,
    required this.spokenMessages,
    this.focus = HermesFrameFocus.none,
    super.key,
  });

  final List<HermesSequenceActor> actors;
  final List<HermesSequenceMessage> messages;
  final _Geometry geometry;

  /// Lines a label or heading takes at most; `null` for all of them.
  final int? maxLines;
  final String spokenActors;
  final List<String> spokenMessages;

  /// What the walkthrough highlights (a `primary` outline on
  /// `primaryContainer`) and dims (design.md, Material Expressive
  /// conformance).
  final HermesFrameFocus focus;

  /// A `primary` outline drawn over a highlighted part, so it does not
  /// move its text. Deviation: 1.5dp, the stroke of the lifelines and
  /// arrows, no M3 source (design.md).
  static Decoration? _outline(ColorScheme scheme, double highlight, double r) =>
      highlight == 0
      ? null
      : BoxDecoration(
          border: Border.all(
            color: scheme.primary.withValues(alpha: highlight),
            width: 1.5,
          ),
          borderRadius: BorderRadius.circular(r),
        );

  TextStyle _labelStyle(ThemeData theme) =>
      theme.textTheme.bodySmall!.copyWith(color: theme.colorScheme.onSurface);

  TextStyle _headerStyle(ThemeData theme) =>
      theme.textTheme.titleSmall!.copyWith(color: theme.colorScheme.onSurface);

  /// The text width inside an actor's heading box.
  double get _headerWidth =>
      geometry.column -
      2 * _Metrics.headerInset -
      _Metrics.headerPadding.horizontal;

  /// Whether [text] wraps only where a line may break (between words, or
  /// between CJK characters) within [width]: its widest unbreakable run
  /// fits. When not, a heading is one ellipsized line instead of a word
  /// broken mid-way (hmy-b9hc.3.11); the full name is in the semantics.
  static bool _wordsFit(
    String text,
    TextStyle style,
    double width,
    TextScaler scaler,
    TextDirection direction,
  ) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: direction,
      textScaler: scaler,
    )..layout();
    final fits = painter.minIntrinsicWidth <= math.max(0, width);
    painter.dispose();
    return fits;
  }

  /// Whether a label or heading is cut at [maxLines], or a heading is
  /// ellipsized because a word of it does not fit.
  bool clamps(BuildContext context) {
    final theme = Theme.of(context);
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    bool cut(String text, TextStyle style, double width) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: direction,
        textScaler: scaler,
        maxLines: maxLines,
      )..layout(maxWidth: math.max(0, width));
      final exceeded = painter.didExceedMaxLines;
      painter.dispose();
      return exceeded;
    }

    final headerWidth = _headerWidth;
    for (final actor in actors.take(geometry.visible)) {
      final style = _headerStyle(theme);
      if (!_wordsFit(actor.label, style, headerWidth, scaler, direction) ||
          cut(actor.label, style, headerWidth)) {
        return true;
      }
    }
    for (final message in messages) {
      final (start, end) = geometry.labelSpan(message);
      final width = end - start - _Metrics.labelPadding.horizontal;
      if (cut(message.label, _labelStyle(theme), width)) return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final lifelines = [
      for (var index = 0; index < geometry.visible; index++) geometry.x(index),
    ];
    Color arrowFor(HermesSequenceMessage? message) {
      if (message == null) return scheme.onSurfaceVariant;
      final amount = focus.highlight(message.id);
      final color = Color.lerp(
        scheme.onSurfaceVariant,
        scheme.primary,
        amount,
      )!;
      return color.withValues(alpha: color.a * focus.opacityOf(amount));
    }

    HermesSequenceRowPainter painter([HermesSequenceMessage? message]) =>
        HermesSequenceRowPainter(
          lifelines: lifelines,
          gutter: geometry.gutter > 0 ? geometry.x(geometry.visible) : null,
          message: message,
          from: message == null ? 0 : geometry.x(message.from),
          to: message == null ? 0 : geometry.x(message.to),
          arrowZone: _Metrics.arrowZone,
          lifeline: scheme.outlineVariant,
          arrow: arrowFor(message),
          textDirection: Directionality.of(context),
        );
    final headerStyle = _headerStyle(theme);
    final labelStyle = _labelStyle(theme);
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    // Per heading: whether it may wrap, or must be one ellipsized line.
    final wraps = [
      for (final actor in actors.take(geometry.visible))
        _wordsFit(actor.label, headerStyle, _headerWidth, scaler, direction),
    ];
    // The card's own colour, as behind a diagram's edge labels.
    final backing = theme.cardTheme.color ?? scheme.surfaceContainerLow;

    return SizedBox(
      width: geometry.width,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            label: spokenActors,
            child: ExcludeSemantics(
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (index, actor)
                        in actors.take(geometry.visible).indexed)
                      SizedBox(
                        width: geometry.column,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: _Metrics.headerInset,
                          ),
                          child: _header(
                            scheme,
                            focus.highlight(actor.id),
                            Padding(
                              padding: _Metrics.headerPadding,
                              child: Center(
                                child: Text(
                                  actor.label,
                                  style: headerStyle.copyWith(
                                    color: Color.lerp(
                                      headerStyle.color,
                                      scheme.onPrimaryContainer,
                                      focus.highlight(actor.id),
                                    ),
                                  ),
                                  maxLines: wraps[index] ? maxLines : 1,
                                  softWrap: wraps[index],
                                  overflow: maxLines == null && wraps[index]
                                      ? null
                                      : TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    if (geometry.gutter > 0) SizedBox(width: geometry.gutter),
                  ],
                ),
              ),
            ),
          ),
          SizedBox(
            height: _Metrics.lead,
            child: CustomPaint(painter: painter()),
          ),
          for (final (position, message) in messages.indexed)
            Semantics(
              key: Key('surface-sequence-message-$position'),
              label: spokenMessages[position],
              child: ExcludeSemantics(
                child: CustomPaint(
                  painter: painter(message),
                  child: _label(message, labelStyle, backing, scheme),
                ),
              ),
            ),
          SizedBox(
            height: _Metrics.tail,
            child: CustomPaint(painter: painter()),
          ),
        ],
      ),
    );
  }

  /// An actor's heading box, highlighted by [highlight] and dimmed when a
  /// frame passes it by.
  Widget _header(ColorScheme scheme, double highlight, Widget child) => Opacity(
    opacity: focus.opacityOf(highlight),
    child: DecoratedBox(
      position: DecorationPosition.foreground,
      decoration:
          _outline(scheme, highlight, HermesRadius.sm) ?? const BoxDecoration(),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Color.lerp(
            scheme.surfaceContainer,
            scheme.primaryContainer,
            highlight,
          ),
          borderRadius: BorderRadius.circular(HermesRadius.sm),
        ),
        child: child,
      ),
    ),
  );

  Widget _label(
    HermesSequenceMessage message,
    TextStyle style,
    Color backing,
    ColorScheme scheme,
  ) {
    final (start, end) = geometry.labelSpan(message);
    final highlight = focus.highlight(message.id);
    return Padding(
      padding: EdgeInsetsDirectional.only(
        start: start,
        end: math.max(0, geometry.width - end),
        top: _Metrics.labelTop,
        bottom: _Metrics.arrowZone + _Metrics.labelGap,
      ),
      child: Center(
        child: Opacity(
          opacity: focus.opacityOf(highlight),
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration:
                _outline(scheme, highlight, HermesRadius.xs) ??
                const BoxDecoration(),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Color.lerp(backing, scheme.primaryContainer, highlight),
                borderRadius: BorderRadius.circular(HermesRadius.xs),
              ),
              child: Padding(
                padding: _Metrics.labelPadding,
                child: Text(
                  message.label,
                  style: style.copyWith(
                    color: Color.lerp(
                      style.color,
                      scheme.onPrimaryContainer,
                      highlight,
                    ),
                  ),
                  maxLines: maxLines,
                  overflow: maxLines == null ? null : TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One row of a sequence: the lifelines through it and, for a message
/// row, its arrow in the bottom [arrowZone]. Coordinates are start-based;
/// the canvas is mirrored right to left.
class HermesSequenceRowPainter extends CustomPainter {
  const HermesSequenceRowPainter({
    required this.lifelines,
    required this.gutter,
    required this.message,
    required this.from,
    required this.to,
    required this.arrowZone,
    required this.lifeline,
    required this.arrow,
    required this.textDirection,
  });

  final List<double> lifelines;

  /// The shared lifeline of the actors not shown, or `null`.
  final double? gutter;

  /// The message drawn in this row; `null` for lifelines only.
  final HermesSequenceMessage? message;
  final double from;
  final double to;
  final double arrowZone;
  final Color lifeline;
  final Color arrow;
  final TextDirection textDirection;

  /// Dash and gap of a reply, and of the hidden actors' lifeline.
  /// Deviation: M3 has no dashed-line token; the 6dp/4dp of the chart's
  /// estimated series (design.md, Material Expressive conformance).
  static const dash = 6.0;
  static const dashGap = 4.0;
  static const _loopWidth = 16.0;
  static const _headLength = 8.0;
  static const _headSpread = 0.45;

  @override
  void paint(Canvas canvas, Size size) {
    if (textDirection == TextDirection.rtl) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    final line = Paint()
      ..color = lifeline
      ..strokeWidth = 1.5;
    for (final x in lifelines) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), line);
    }
    if (gutter case final x?) {
      _dashed(canvas, Offset(x, 0), Offset(x, size.height), line);
    }
    final message = this.message;
    if (message == null) return;

    final stroke = Paint()
      ..color = arrow
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    final y = size.height - arrowZone / 2;
    if (message.kind == HermesSequenceKind.self) {
      // Out from the lifeline, down, and back into it.
      final width = math.max(6.0, math.min(_loopWidth, size.width - from - 2));
      final top = size.height - arrowZone + 2;
      final bottom = size.height - 2;
      canvas.drawPath(
        Path()
          ..moveTo(from, top)
          ..lineTo(from + width, top)
          ..lineTo(from + width, bottom)
          ..lineTo(from + 2, bottom),
        stroke,
      );
      _head(canvas, Offset(from + 2, bottom), math.pi, filled: true);
      return;
    }
    // Both ends among the actors not shown: a short arrow into the gutter.
    final start = from == to ? from - _loopWidth : from;
    final sign = to >= start ? 1.0 : -1.0;
    final a = Offset(start + sign * 2, y);
    final b = Offset(to - sign * 2, y);
    if (message.kind == HermesSequenceKind.reply) {
      _dashed(canvas, a, b, stroke);
    } else {
      canvas.drawLine(a, b, stroke);
    }
    _head(
      canvas,
      b,
      sign > 0 ? 0 : math.pi,
      filled: message.kind == HermesSequenceKind.sync,
    );
  }

  void _head(Canvas canvas, Offset tip, double angle, {required bool filled}) {
    final left = Offset(
      tip.dx - _headLength * math.cos(angle - _headSpread),
      tip.dy - _headLength * math.sin(angle - _headSpread),
    );
    final right = Offset(
      tip.dx - _headLength * math.cos(angle + _headSpread),
      tip.dy - _headLength * math.sin(angle + _headSpread),
    );
    final paint = Paint()
      ..color = arrow
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round
      ..style = filled ? PaintingStyle.fill : PaintingStyle.stroke;
    final path = Path()
      ..moveTo(left.dx, left.dy)
      ..lineTo(tip.dx, tip.dy)
      ..lineTo(right.dx, right.dy);
    if (filled) path.close();
    canvas.drawPath(path, paint);
  }

  void _dashed(Canvas canvas, Offset a, Offset b, Paint paint) {
    final length = (b - a).distance;
    if (length == 0) return;
    final step = (b - a) / length;
    for (var at = 0.0; at < length; at += dash + dashGap) {
      final end = math.min(at + dash, length);
      canvas.drawLine(a + step * at, a + step * end, paint);
    }
  }

  @override
  bool shouldRepaint(HermesSequenceRowPainter oldDelegate) =>
      oldDelegate.message != message ||
      oldDelegate.from != from ||
      oldDelegate.to != to ||
      oldDelegate.gutter != gutter ||
      oldDelegate.lifeline != lifeline ||
      oldDelegate.arrow != arrow ||
      oldDelegate.textDirection != textDirection ||
      !_sameList(oldDelegate.lifelines, lifelines);

  static bool _sameList(List<double> a, List<double> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
