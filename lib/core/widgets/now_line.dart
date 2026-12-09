import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../expressive/loading.dart';
import '../theme/hermes_theme.dart';
import '../utils/chat_display_items.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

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

/// The "Working" pill under a running turn while no step card runs: before
/// the first tool call and between steps. It shows the moving Expressive
/// mark (a still icon with motion off) and how long the turn has run, and
/// it has the live card's colours, since a new card grows out of it. When
/// neither the step nor the tool count has changed for [stallAfter], it
/// turns to the warning colour and says how long nothing has moved. Screen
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
    final motionOff = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final still = widget.clock().difference(_movedAt);
    final stalled = still >= NowLine.stallAfter;
    final step = state.step ?? l10n.now_line_working;
    final started = state.startedAt;
    final ran = started == null
        ? null
        : widget.clock().toUtc().difference(started.toUtc());
    final elapsed = ran == null ? null : _clock(ran);
    final tools = state.toolCount > 0
        ? l10n.now_line_tools(state.toolCount)
        : null;
    final stall = stalled ? l10n.now_line_stalled(still.inMinutes) : null;
    final accent = stalled ? tokens.warning : scheme.primary;
    // The same colours as the live card it grows into (LiveStepCard).
    final background = stalled
        ? Color.lerp(tokens.warning, scheme.surface, 0.86)!
        : Color.lerp(scheme.primaryContainer, scheme.surface, 0.55)!;
    final mark = stalled
        ? Icon(HermesIcons.hourglassBottom, size: 20, color: accent)
        : motionOff
        ? Icon(HermesIcons.timelapse, size: 20, color: accent)
        : ExpressiveLoadingIndicator(size: 20, contained: false, color: accent);
    final text = [stall ?? step, ?elapsed].join(' · ');
    return Padding(
      key: NowLine.lineKey,
      padding: EdgeInsetsDirectional.fromSTEB(widget.inset, 6, widget.inset, 6),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Semantics(
          container: true,
          label: [l10n.now_line_label, step, ?stall, ?tools].join(', '),
          child: ExcludeSemantics(
            child: Container(
              padding: const EdgeInsetsDirectional.fromSTEB(14, 10, 16, 10),
              decoration: BoxDecoration(
                color: background,
                borderRadius: BorderRadius.circular(22),
                border: stalled
                    ? Border.all(color: tokens.warning.withValues(alpha: 0.5))
                    : null,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  mark,
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      text,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w500,
                        color: stalled ? tokens.warning : scheme.onSurface,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  static String _clock(Duration d) {
    final s = d.isNegative ? 0 : d.inSeconds;
    return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
  }
}
