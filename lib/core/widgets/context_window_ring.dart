import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../models/context_window.dart';
import '../theme/hermes_theme.dart';

/// The spoken form of [view], e.g. "Context: about 64% left".
String contextWindowSemantics(BuildContext context, ContextWindowView view) {
  final l10n = context.l10n;
  final sample = view.sample;
  return switch (view.status) {
    ContextWindowStatus.available => l10n.context_window_semantics_left(
      sample!.approxPercentLeft,
    ),
    ContextWindowStatus.low => l10n.context_window_semantics_low(
      sample!.approxPercentLeft,
    ),
    ContextWindowStatus.compacting => l10n.context_window_semantics_summarizing,
    ContextWindowStatus.unavailable =>
      l10n.context_window_semantics_not_reported,
  };
}

/// Remaining model-window space as a small ring (design: context indicator
/// mock v1, concept A).
///
/// A full ring is an empty window; the arc drains clockwise from the top as
/// the conversation fills it. Each state has a shape cue besides colour:
/// low adds a "!" inside the ring, compacting replaces the amount with a
/// short arc that turns (still under reduced motion), and an unreported
/// amount is a dotted, empty track. The ring is decorative; its owner
/// speaks the state with [contextWindowSemantics].
class ContextWindowRing extends StatefulWidget {
  const ContextWindowRing({
    required this.view,
    this.size = 18,
    this.enabled = true,
    super.key,
  });

  final ContextWindowView view;
  final double size;

  /// Dimmed like the rest of a disabled control.
  final bool enabled;

  static const Key ringKey = Key('context-window-ring');

  @override
  State<ContextWindowRing> createState() => _ContextWindowRingState();
}

class _ContextWindowRingState extends State<ContextWindowRing>
    with SingleTickerProviderStateMixin {
  AnimationController? _spin;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncSpin();
  }

  @override
  void didUpdateWidget(ContextWindowRing oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncSpin();
  }

  void _syncSpin() {
    final spinning =
        widget.view.status == ContextWindowStatus.compacting &&
        !MediaQuery.disableAnimationsOf(context);
    if (spinning) {
      final spin = _spin ??= AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 1400),
      );
      if (!spin.isAnimating) spin.repeat();
    } else {
      _spin?.stop();
    }
  }

  @override
  void dispose() {
    _spin?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tokens = HermesTokens.of(context);
    final status = widget.view.status;
    Color dim(Color color) =>
        widget.enabled ? color : color.withValues(alpha: 0.38);
    final spin = _spin;
    final animating =
        status == ContextWindowStatus.compacting &&
        spin != null &&
        spin.isAnimating;
    final painter = _RingPainter(
      status: status,
      remaining: widget.view.sample?.remainingFraction ?? 0,
      track: dim(scheme.outlineVariant),
      outline: dim(scheme.outline),
      fill: dim(scheme.primary),
      low: dim(tokens.warning),
      turn: animating ? spin : null,
    );
    return ExcludeSemantics(
      child: SizedBox.square(
        key: ContextWindowRing.ringKey,
        dimension: widget.size,
        child: CustomPaint(painter: painter),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.status,
    required this.remaining,
    required this.track,
    required this.outline,
    required this.fill,
    required this.low,
    this.turn,
  }) : super(repaint: turn);

  final ContextWindowStatus status;
  final double remaining;
  final Color track;
  final Color outline;
  final Color fill;
  final Color low;
  final Animation<double>? turn;

  @override
  void paint(Canvas canvas, Size size) {
    // Geometry of the mock's 18-unit viewBox, scaled to [size].
    final unit = size.shortestSide / 18;
    final center = size.center(Offset.zero);
    final radius = 7 * unit;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4 * unit
      ..strokeCap = StrokeCap.round;
    const top = -math.pi / 2;

    switch (status) {
      case ContextWindowStatus.unavailable:
        final dot = Paint()
          ..style = PaintingStyle.fill
          ..color = outline;
        const dots = 12;
        for (var i = 0; i < dots; i++) {
          final angle = top + i * 2 * math.pi / dots;
          canvas.drawCircle(
            center + Offset(math.cos(angle), math.sin(angle)) * radius,
            0.8 * unit,
            dot,
          );
        }
      case ContextWindowStatus.compacting:
        canvas.drawCircle(center, radius, stroke..color = track);
        final start = top + 2 * math.pi * (turn?.value ?? 0);
        canvas.drawArc(
          rect,
          start,
          2 * math.pi * 0.28,
          false,
          stroke..color = fill,
        );
      case ContextWindowStatus.available:
      case ContextWindowStatus.low:
        final isLow = status == ContextWindowStatus.low;
        final color = isLow ? low : fill;
        canvas.drawCircle(center, radius, stroke..color = track);
        final sweep = 2 * math.pi * remaining.clamp(0.0, 1.0);
        if (sweep > 0) {
          canvas.drawArc(rect, top, sweep, false, stroke..color = color);
        }
        if (isLow) {
          final mark = Paint()
            ..style = PaintingStyle.fill
            ..color = color;
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(
                center.dx - 0.9 * unit,
                center.dy - 4.4 * unit,
                1.8 * unit,
                5.2 * unit,
              ),
              Radius.circular(0.9 * unit),
            ),
            mark,
          );
          canvas.drawCircle(center + Offset(0, 3.4 * unit), 1.05 * unit, mark);
        }
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.status != status ||
      old.remaining != remaining ||
      old.track != track ||
      old.outline != outline ||
      old.fill != fill ||
      old.low != low ||
      old.turn != turn;
}

/// The model sheet's Context row: the ring at a larger size, the remaining
/// amount in words when the gateway reported one, and what it measures.
class ContextWindowSummary extends StatelessWidget {
  const ContextWindowSummary({required this.view, super.key});

  final ContextWindowView view;

  static const Key summaryKey = Key('model-sheet-context');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final sample = view.sample;
    final (headline, detail) = switch (view.status) {
      ContextWindowStatus.available => (
        l10n.context_window_about_left(sample!.approxPercentLeft),
        _measures(context, sample),
      ),
      ContextWindowStatus.low => (
        l10n.context_window_low_about_left(sample!.approxPercentLeft),
        _measures(context, sample),
      ),
      ContextWindowStatus.compacting => (
        l10n.context_window_summarizing,
        l10n.context_window_summarizing_detail,
      ),
      ContextWindowStatus.unavailable => (
        l10n.context_window_not_reported,
        l10n.context_window_not_reported_detail,
      ),
    };
    return Semantics(
      key: summaryKey,
      container: true,
      label: '${contextWindowSemantics(context, view)}. $detail',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 4, 24, 8),
        child: Row(
          children: [
            ContextWindowRing(view: view, size: 36),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l10n.context_window_title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    headline,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyLarge,
                  ),
                  Text(
                    detail,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _measures(BuildContext context, ContextWindowSample sample) =>
      sample.estimated
      ? context.l10n.context_window_estimated_room_left
      : context.l10n.context_window_room_left;
}
