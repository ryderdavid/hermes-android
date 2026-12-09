import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../../theme/hermes_theme.dart';
import 'canvas_document.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

/// The colour of a tone name (`ok`, `warn`, `bad`, `info`, `neutral`), from
/// the theme's roles.
Color canvasToneColor(String tone, ColorScheme scheme, HermesTokens tokens) =>
    switch (tone) {
      'ok' => tokens.success,
      'warn' => tokens.warning,
      'bad' => tokens.danger,
      'info' => tokens.running,
      _ => scheme.outline,
    };

/// The tone a fact's status is drawn in.
String canvasStatusTone(String status) => switch (status) {
  'running' => 'info',
  'waiting' => 'warn',
  'done' => 'ok',
  'failed' => 'bad',
  _ => 'neutral',
};

String canvasStatusLabel(AppLocalizations l10n, String status) =>
    switch (status) {
      'running' => l10n.canvas_status_running,
      'waiting' => l10n.canvas_status_waiting,
      'done' => l10n.canvas_status_done,
      'failed' => l10n.canvas_status_failed,
      'open' => l10n.canvas_status_open,
      'closed' => l10n.canvas_status_closed,
      _ => l10n.canvas_status_unknown,
    };

/// "Stale · last read 09:02", or the status label of a fresh fact.
String canvasFactLine(
  BuildContext context,
  CanvasFact fact, {
  DateTime Function(DateTime utc)? toLocal,
}) {
  final l10n = context.l10n;
  if (!fact.stale) return canvasStatusLabel(l10n, fact.status);
  final readAt = fact.readAt;
  if (readAt == null) return l10n.canvas_card_never_read;
  return l10n.canvas_card_stale_since(
    canvasClockTime(context, (toLocal ?? _toLocal)(readAt)),
  );
}

DateTime _toLocal(DateTime utc) => utc.toLocal();

/// A local time as the device shows clock times.
String canvasClockTime(BuildContext context, DateTime local) =>
    MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay.fromDateTime(local),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );

/// The compact, static drawing of a canvas in the transcript: boxes for
/// nodes, notes, images, groups and cards, lines for edges, fitted to the
/// card. Drawn natively; there is no WebView in the transcript.
class CanvasPreview extends StatelessWidget {
  const CanvasPreview({
    required this.document,
    required this.facts,
    this.editedAt,
    this.onOpen,
    this.summary = '',
    this.toLocal,
    this.maxHeight = 220,
    super.key,
  });

  final CanvasDocument document;

  /// Facts by card id, as the store holds them.
  final Map<String, dynamic> facts;

  /// When the document last changed, in local time, if known.
  final DateTime? editedAt;

  /// Opens the workspace. `null` when it cannot be opened here.
  final VoidCallback? onOpen;

  /// The text account of the canvas, for a screen reader.
  final String summary;

  /// Converts a fact's UTC reading time for display. Tests fix it.
  final DateTime Function(DateTime utc)? toLocal;
  final double maxHeight;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = HermesTokens.of(context);
    final l10n = context.l10n;
    final elements = document.elements;
    final edges = document.edges.length;
    final undrawn = elements.where((e) => !e.isEdge && !e.hasBox).length;
    final cards = document.cards.toList();
    final edited = editedAt;

    final caption = [
      l10n.canvas_elements_count('${elements.length - edges}'),
      l10n.canvas_edges_count('$edges'),
      if (edited != null) l10n.canvas_edited(canvasClockTime(context, edited)),
    ].join(' · ');

    final Widget drawing;
    if (document.isEmpty) {
      drawing = Padding(
        key: const Key('canvas-preview-empty'),
        padding: const EdgeInsets.all(HermesSpacing.xl),
        child: Row(
          children: [
            Icon(HermesIcons.draw, color: tokens.muted),
            const SizedBox(width: HermesSpacing.md),
            Expanded(
              child: Text(
                l10n.canvas_empty,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: tokens.muted,
                ),
              ),
            ),
          ],
        ),
      );
    } else {
      drawing = LayoutBuilder(
        builder: (context, constraints) {
          final bounds = _bounds(document);
          final width = constraints.maxWidth;
          final natural = bounds == null || bounds.width <= 0
              ? maxHeight
              : width * bounds.height / bounds.width;
          final height = natural.clamp(96.0, maxHeight);
          return SizedBox(
            width: width,
            height: height,
            child: CustomPaint(
              key: const Key('canvas-preview-drawing'),
              painter: CanvasPreviewPainter(
                document: document,
                facts: facts,
                scheme: scheme,
                tokens: tokens,
                labelStyle: theme.textTheme.labelSmall ?? const TextStyle(),
                textScaler: MediaQuery.textScalerOf(context),
                textDirection: Directionality.of(context),
              ),
            ),
          );
        },
      );
    }

    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(child: drawing),
        if (cards.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              HermesSpacing.md,
              HermesSpacing.sm,
              HermesSpacing.md,
              0,
            ),
            child: Wrap(
              spacing: HermesSpacing.sm,
              runSpacing: HermesSpacing.xs,
              children: [
                for (final card in cards.take(_maxChips))
                  CanvasFactChip(
                    key: ValueKey<String>('canvas-chip-${card.id}'),
                    card: card,
                    fact: CanvasFact.parse(facts[card.id]),
                    toLocal: toLocal,
                  ),
                if (cards.length > _maxChips)
                  Text(
                    '+${cards.length - _maxChips}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: tokens.muted,
                    ),
                  ),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.all(HermesSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                caption,
                key: const Key('canvas-preview-caption'),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: tokens.muted,
                ),
              ),
              if (undrawn > 0)
                Text(
                  l10n.canvas_preview_partial('$undrawn'),
                  key: const Key('canvas-preview-partial'),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: tokens.muted,
                  ),
                ),
            ],
          ),
        ),
      ],
    );

    return Semantics(
      container: true,
      button: onOpen != null,
      label: l10n.canvas_preview_a11y(summary),
      child: Card(
        key: const Key('canvas-preview'),
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onOpen, child: body),
      ),
    );
  }

  static const _maxChips = 4;
}

/// A live card's state as a chip: a dot in the tone of its status, its
/// title, and the status. A stale card is outlined and muted, with the time
/// of its last good reading: never drawn as healthy.
class CanvasFactChip extends StatelessWidget {
  const CanvasFactChip({
    required this.card,
    required this.fact,
    this.toLocal,
    super.key,
  });

  final CanvasElement card;
  final CanvasFact fact;
  final DateTime Function(DateTime utc)? toLocal;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = HermesTokens.of(context);
    final stale = fact.stale;
    final tone = stale
        ? tokens.muted
        : canvasToneColor(canvasStatusTone(fact.status), scheme, tokens);
    final title = (fact.title ?? '').trim().isNotEmpty
        ? fact.title!.trim()
        : card.label.trim();
    final line = canvasFactLine(context, fact, toLocal: toLocal);
    return Semantics(
      label: title.isEmpty ? line : '$title, $line',
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: stale ? null : scheme.surfaceContainerHighest,
            border: stale ? Border.all(color: scheme.outlineVariant) : null,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              stale
                  ? Icon(HermesIcons.history, size: 12, color: tone)
                  : Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: tone,
                        shape: BoxShape.circle,
                      ),
                    ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  title.isEmpty ? line : '$title · $line',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: stale ? tokens.muted : scheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Rect? _bounds(CanvasDocument document) {
  Rect? bounds;
  for (final element in document.elements) {
    if (!element.hasBox) continue;
    final rect = Rect.fromLTWH(
      element.x,
      element.y,
      math.max(element.w, 1),
      math.max(element.h, 1),
    );
    bounds = bounds == null ? rect : bounds.expandToInclude(rect);
  }
  return bounds;
}

/// Paints a whole document, scaled to fit. Colours come from the theme.
class CanvasPreviewPainter extends CustomPainter {
  CanvasPreviewPainter({
    required this.document,
    required this.facts,
    required this.scheme,
    required this.tokens,
    required this.labelStyle,
    required this.textScaler,
    required this.textDirection,
  });

  final CanvasDocument document;
  final Map<String, dynamic> facts;
  final ColorScheme scheme;
  final HermesTokens tokens;
  final TextStyle labelStyle;
  final TextScaler textScaler;
  final TextDirection textDirection;

  static const _padding = 10.0;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = _bounds(document);
    if (bounds == null) return;
    final scale = math.min(
      (size.width - 2 * _padding) / bounds.width,
      (size.height - 2 * _padding) / bounds.height,
    );
    if (!scale.isFinite || scale <= 0) return;
    final dx = (size.width - bounds.width * scale) / 2 - bounds.left * scale;
    final dy = (size.height - bounds.height * scale) / 2 - bounds.top * scale;
    Rect place(CanvasElement e) => Rect.fromLTWH(
      e.x * scale + dx,
      e.y * scale + dy,
      math.max(e.w * scale, 2),
      math.max(e.h * scale, 2),
    );

    final rects = <String, Rect>{
      for (final element in document.elements)
        if (element.hasBox) element.id: place(element),
    };
    final boxes = document.elements.where((e) => e.hasBox).toList();

    // Groups sit behind everything else.
    for (final element in boxes.where((e) => e.kind == CanvasKind.group)) {
      _group(canvas, rects[element.id]!, element);
    }
    for (final edge in document.edges) {
      final from = rects[edge.source], to = rects[edge.target];
      if (from != null && to != null) _edge(canvas, from, to, edge.directed);
    }
    for (final element in boxes.where((e) => e.kind != CanvasKind.group)) {
      final rect = rects[element.id]!;
      switch (element.kind) {
        case CanvasKind.node:
          _node(canvas, rect, element);
        case CanvasKind.note:
          _note(canvas, rect, element);
        case CanvasKind.image:
          _image(canvas, rect, element);
        case CanvasKind.card:
          _card(canvas, rect, element);
        default:
          _placeholder(canvas, rect, element);
      }
    }
  }

  Paint _stroke(Color color, [double width = 1]) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..color = color;

  Paint _fill(Color color) => Paint()..color = color;

  void _label(
    Canvas canvas,
    Rect rect,
    String text, {
    Color? color,
    Alignment alignment = Alignment.center,
  }) {
    if (text.trim().isEmpty || rect.width < 28 || rect.height < 12) return;
    final painter = TextPainter(
      text: TextSpan(
        text: text.trim(),
        style: labelStyle.copyWith(
          color: color ?? scheme.onSurface,
          fontSize: 10,
          height: 1.1,
        ),
      ),
      textDirection: textDirection,
      textScaler: textScaler,
      textAlign: alignment == Alignment.center
          ? TextAlign.center
          : TextAlign.start,
      maxLines: rect.height > 30 ? 2 : 1,
      ellipsis: '…',
    )..layout(maxWidth: math.max(rect.width - 6, 1));
    if (painter.height > rect.height) {
      painter.dispose();
      return;
    }
    final inner = rect.deflate(3);
    final offset = alignment == Alignment.center
        ? Offset(
            inner.left + (inner.width - painter.width) / 2,
            inner.top + (inner.height - painter.height) / 2,
          )
        : inner.topLeft;
    painter.paint(canvas, offset);
    painter.dispose();
  }

  void _group(Canvas canvas, Rect rect, CanvasElement element) {
    final shape = RRect.fromRectAndRadius(rect, const Radius.circular(8));
    canvas
      ..drawRRect(shape, _fill(scheme.surfaceContainerLow))
      ..drawRRect(shape, _stroke(scheme.outlineVariant));
    _label(
      canvas,
      Rect.fromLTWH(rect.left, rect.top, rect.width, math.min(rect.height, 16)),
      element.label,
      color: tokens.muted,
      alignment: Alignment.topLeft,
    );
  }

  void _edge(Canvas canvas, Rect from, Rect to, bool directed) {
    final a = from.center, b = to.center;
    final start = _edgePoint(from, b), end = _edgePoint(to, a);
    final paint = _stroke(scheme.outline, 1.2);
    canvas.drawLine(start, end, paint);
    if (!directed) return;
    final angle = math.atan2(end.dy - start.dy, end.dx - start.dx);
    const head = 5.0;
    final path = Path()
      ..moveTo(end.dx, end.dy)
      ..lineTo(
        end.dx - head * math.cos(angle - 0.5),
        end.dy - head * math.sin(angle - 0.5),
      )
      ..lineTo(
        end.dx - head * math.cos(angle + 0.5),
        end.dy - head * math.sin(angle + 0.5),
      )
      ..close();
    canvas.drawPath(path, _fill(scheme.outline));
  }

  /// Where the line from [rect]'s centre towards [towards] leaves [rect].
  Offset _edgePoint(Rect rect, Offset towards) {
    final c = rect.center;
    final dx = towards.dx - c.dx, dy = towards.dy - c.dy;
    if (dx == 0 && dy == 0) return c;
    final tx = dx == 0 ? double.infinity : (rect.width / 2) / dx.abs();
    final ty = dy == 0 ? double.infinity : (rect.height / 2) / dy.abs();
    final t = math.min(math.min(tx, ty), 1.0);
    return Offset(c.dx + dx * t, c.dy + dy * t);
  }

  void _node(Canvas canvas, Rect rect, CanvasElement element) {
    final tone = canvasToneColor(element.tone, scheme, tokens);
    final fill = _fill(scheme.surfaceContainerHighest);
    final stroke = _stroke(tone, element.tone == 'neutral' ? 1 : 1.6);
    switch (element.shape) {
      case 'diamond':
        final path = Path()
          ..moveTo(rect.center.dx, rect.top)
          ..lineTo(rect.right, rect.center.dy)
          ..lineTo(rect.center.dx, rect.bottom)
          ..lineTo(rect.left, rect.center.dy)
          ..close();
        canvas
          ..drawPath(path, fill)
          ..drawPath(path, stroke);
      case 'pill':
        final shape = RRect.fromRectAndRadius(
          rect,
          Radius.circular(rect.shortestSide / 2),
        );
        canvas
          ..drawRRect(shape, fill)
          ..drawRRect(shape, stroke);
      default:
        final shape = RRect.fromRectAndRadius(rect, const Radius.circular(6));
        canvas
          ..drawRRect(shape, fill)
          ..drawRRect(shape, stroke);
    }
    _label(canvas, rect, element.label);
  }

  void _note(Canvas canvas, Rect rect, CanvasElement element) {
    final tone = canvasToneColor(element.tone, scheme, tokens);
    canvas
      ..drawRect(rect, _fill(scheme.secondaryContainer))
      ..drawRect(
        Rect.fromLTWH(
          rect.left,
          rect.top,
          math.min(3, rect.width),
          rect.height,
        ),
        _fill(tone),
      );
    _label(canvas, rect, element.label, color: scheme.onSecondaryContainer);
  }

  void _image(Canvas canvas, Rect rect, CanvasElement element) {
    final shape = RRect.fromRectAndRadius(rect, const Radius.circular(4));
    canvas
      ..drawRRect(shape, _fill(scheme.surfaceContainerHigh))
      ..drawRRect(shape, _stroke(scheme.outlineVariant));
    // A small landscape glyph: this is a picture.
    if (rect.width >= 16 && rect.height >= 14) {
      final s = math.min(rect.shortestSide * 0.4, 18.0);
      final c = rect.center;
      final hills = Path()
        ..moveTo(c.dx - s, c.dy + s * 0.6)
        ..lineTo(c.dx - s * 0.3, c.dy - s * 0.3)
        ..lineTo(c.dx + s * 0.1, c.dy + s * 0.2)
        ..lineTo(c.dx + s * 0.45, c.dy - s * 0.1)
        ..lineTo(c.dx + s, c.dy + s * 0.6)
        ..close();
      canvas
        ..drawPath(hills, _fill(tokens.muted))
        ..drawCircle(
          Offset(c.dx + s * 0.55, c.dy - s * 0.55),
          s * 0.16,
          _fill(tokens.muted),
        );
    }
  }

  void _card(Canvas canvas, Rect rect, CanvasElement element) {
    final fact = CanvasFact.parse(facts[element.id]);
    final shape = RRect.fromRectAndRadius(rect, const Radius.circular(8));
    canvas.drawRRect(shape, _fill(scheme.surfaceContainerHighest));
    final tone = fact.stale
        ? tokens.muted
        : canvasToneColor(canvasStatusTone(fact.status), scheme, tokens);
    if (fact.stale) {
      _dashed(canvas, rect, tokens.muted);
    } else {
      canvas.drawRRect(shape, _stroke(tone, 1.6));
    }
    // The status dot: hollow when stale.
    if (rect.width >= 14 && rect.height >= 14) {
      final dot = Offset(rect.left + 8, rect.top + 8);
      canvas.drawCircle(dot, 3, fact.stale ? _stroke(tone, 1.2) : _fill(tone));
    }
    final title = (fact.title ?? '').trim().isNotEmpty
        ? fact.title!
        : element.label;
    _label(
      canvas,
      rect,
      title,
      color: fact.stale ? tokens.muted : scheme.onSurface,
    );
  }

  /// An element of a kind this build does not draw: kept, shown as a box.
  void _placeholder(Canvas canvas, Rect rect, CanvasElement element) {
    _dashed(canvas, rect, scheme.outline);
    _label(canvas, rect, element.label, color: tokens.muted);
  }

  void _dashed(Canvas canvas, Rect rect, Color color) {
    final paint = _stroke(color);
    const dash = 4.0, gap = 3.0;
    void line(Offset a, Offset b) {
      final length = (b - a).distance;
      if (length <= 0) return;
      final unit = (b - a) / length;
      for (var d = 0.0; d < length; d += dash + gap) {
        canvas.drawLine(
          a + unit * d,
          a + unit * math.min(d + dash, length),
          paint,
        );
      }
    }

    line(rect.topLeft, rect.topRight);
    line(rect.topRight, rect.bottomRight);
    line(rect.bottomRight, rect.bottomLeft);
    line(rect.bottomLeft, rect.topLeft);
  }

  @override
  bool shouldRepaint(CanvasPreviewPainter oldDelegate) =>
      !identical(oldDelegate.document, document) ||
      !identical(oldDelegate.facts, facts) ||
      oldDelegate.scheme != scheme ||
      oldDelegate.textScaler != textScaler;
}
