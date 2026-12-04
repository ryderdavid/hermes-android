import 'dart:async';

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../theme/hermes_theme.dart';
import '../utils/chat_display_items.dart';
import 'turn_fold.dart';

/// What the live "Now" line under a running turn says (hmy-gz1l.1).
///
/// [step] is the gateway's current step (`status.update` kind `step`, sent
/// from the model's own interim text or a tool's purpose), else the newest
/// tool's purpose or name; `null` reads as "Working". [startedAt] is when the
/// turn began, `null` when unknown (the elapsed time is then left out).
class NowLineState {
  const NowLineState({this.step, this.startedAt, this.toolCount = 0});

  final String? step;
  final DateTime? startedAt;
  final int toolCount;

  /// The state for the turn at the end of [items] (the chat's display
  /// items): its tool calls are the ones after the last user message.
  /// [gatewayStep] wins over any tool label when set.
  static NowLineState of(
    List<Object?> items, {
    String? gatewayStep,
    DateTime? startedAt,
  }) {
    var tools = 0;
    String? newestTool;
    String? runningTool;
    for (var i = items.length - 1; i >= 0; i--) {
      final item = items[i];
      if (item is Map && item['role'] == 'user') break;
      if (item is ChatActivityStep && !item.isReasoning) {
        tools++;
        final activity = item.activity!;
        final label = activity.purpose ?? activity.displayName;
        newestTool ??= label;
        if (runningTool == null && item.isRunning) runningTool = label;
      }
    }
    final step = gatewayStep?.trim();
    return NowLineState(
      step: step != null && step.isNotEmpty ? step : runningTool ?? newestTool,
      startedAt: startedAt,
      toolCount: tools,
    );
  }
}

/// One line pinned under a running turn: what the agent is doing now, how
/// long the turn has run and how many tools it has called. When neither the
/// step nor the tool count has changed for [stallAfter], it turns to the
/// warning colour and says how long nothing has moved, so a stuck turn is
/// visible without reading the rows. The elapsed time ticks once a second;
/// nothing else moves, so reduced motion needs no special case. Screen
/// readers hear the step and the tool count, not every tick.
class NowLine extends StatefulWidget {
  const NowLine({
    super.key,
    required this.state,
    this.inset = 16,
    this.clock = DateTime.now,
  });

  static const lineKey = Key('now-line');

  final NowLineState state;
  final double inset;
  final DateTime Function() clock;

  static const stallAfter = Duration(minutes: 2);

  @override
  State<NowLine> createState() => _NowLineState();
}

class _NowLineState extends State<NowLine> {
  late final Timer _tick;

  /// When the step or the tool count last changed.
  late DateTime _movedAt;

  @override
  void initState() {
    super.initState();
    _movedAt = widget.clock();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void didUpdateWidget(NowLine oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state.step != widget.state.step ||
        oldWidget.state.toolCount != widget.state.toolCount) {
      _movedAt = widget.clock();
    }
  }

  @override
  void dispose() {
    _tick.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = HermesTokens.of(context);
    final state = widget.state;
    final still = widget.clock().difference(_movedAt);
    final stalled = still >= NowLine.stallAfter;
    final step = state.step ?? l10n.now_line_working;
    final started = state.startedAt;
    final ran = started == null
        ? null
        : widget.clock().toUtc().difference(started.toUtc());
    final elapsed = ran == null
        ? null
        : formatTurnDuration(context, ran.isNegative ? Duration.zero : ran);
    final tools = state.toolCount > 0
        ? l10n.now_line_tools(state.toolCount)
        : null;
    final stall = stalled ? l10n.now_line_stalled(still.inMinutes) : null;
    final caption = [?stall, ?elapsed, ?tools].join('  ·  ');
    return Padding(
      key: NowLine.lineKey,
      padding: EdgeInsetsDirectional.fromSTEB(widget.inset, 8, widget.inset, 8),
      child: Semantics(
        container: true,
        label: [l10n.now_line_label, step, ?stall, ?tools].join(', '),
        child: ExcludeSemantics(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHigh,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  stalled
                      ? Icons.hourglass_bottom_rounded
                      : Icons.timelapse_rounded,
                  size: 16,
                  color: stalled ? tokens.warning : scheme.primary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        step,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w500,
                          color: scheme.onSurface,
                        ),
                      ),
                    ),
                    if (caption.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        caption,
                        maxLines: 1,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: stalled
                              ? tokens.warning
                              : scheme.onSurfaceVariant,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
