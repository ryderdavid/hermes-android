import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/physics.dart';

import '../expressive/linear_indeterminate.dart';
import '../expressive/loading.dart';
import '../expressive/spring_widgets.dart';
import '../expressive/springs.dart';
import '../l10n/l10n.dart';
import '../theme/hermes_theme.dart';
import '../utils/chat_display_items.dart';
import 'activity_row.dart';
import 'turn_fold.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

/// The live card for the step a running turn is in (hmy-gz1l.1).
///
/// The model's sentence heads it, beside the M3 Expressive loading
/// indicator. Under it a still rail has one segment per call in the step
/// (canvas artboard 28): solid primary when done, the gentle M3
/// indeterminate worm while it runs ([IndeterminateLinearIndicator], a
/// darker primary line when stalled or under reduced motion), the outline
/// colour while it waits its turn. Only the running segment moves. A step with
/// one call has no rail. One action line names the newest running call and swaps
/// in place as calls change, so the card keeps its height. Tapping the rail
/// lists the step's calls with their times; tapping the action line opens
/// that call's details. When neither the calls nor their states have moved
/// for [stallAfter], the card turns to the warning colour and says so.
///
/// Motion (Material 3 Expressive spatial springs): a new card grows out of
/// the size of the "Working" pill it replaces ([NowLine]). When the step's
/// calls have all finished ([ChatLiveStepItem.folded]) the card folds down
/// into the chat's own past-tense rows: its margin, padding and background
/// go, the header and rail close, the earlier calls open as rows and the
/// action line turns into the last row in place. Once folded it is exactly
/// those rows, so the plain rows that replace it when the next step starts
/// look the same. With motion off both changes are instant.
class LiveStepCard extends StatefulWidget {
  const LiveStepCard({
    super.key,
    required this.item,
    this.fallbackText,
    this.onOpenCall,
    this.margin = EdgeInsets.zero,
    this.clock = DateTime.now,
  });

  static const stallAfter = Duration(minutes: 2);
  static const cardKey = Key('live-step-card');
  static const foldedKey = Key('live-step-folded');
  static const railKey = Key('live-step-rail');
  static const actionKey = Key('live-step-action');
  static const runningSegmentKey = Key('live-step-running-segment');

  /// The rail's line thickness (M3 Expressive progress track).
  static const railStroke = 4.0;

  final ChatLiveStepItem item;

  /// The header when the step has no sentence of its own (the gateway's
  /// current-step status line), before the running call's purpose.
  final String? fallbackText;

  final void Function(ChatActivityStep call)? onOpenCall;

  /// Space around the live card; it shrinks to nothing as the card folds,
  /// since plain rows sit flush in the chat.
  final EdgeInsets margin;

  final DateTime Function() clock;

  /// The pill's width the card grows from (see [NowLine]).
  static const pillWidth = 172.0;

  @override
  State<LiveStepCard> createState() => _LiveStepCardState();
}

class _LiveStepCardState extends State<LiveStepCard>
    with TickerProviderStateMixin {
  /// The default effects spring over the step switch's duration, at its
  /// real speed (it settles in the first ~200 ms).
  static const Curve _fadeIn = SpringCurve(
    HermesSprings.effectsDefault,
    settleSeconds: 0.5,
  );

  /// Ticks the clocks once a second while the card is live; a folded card
  /// shows no clock, so it stops.
  Timer? _tick;
  // Spring-driven, so unbounded: a spatial spring may overshoot 1.
  late final AnimationController _enter = AnimationController.unbounded(
    vsync: this,
  );
  late final AnimationController _fold = AnimationController.unbounded(
    vsync: this,
  );
  late DateTime _movedAt;
  late String _signature;
  bool _open = false;
  bool _entered = false;

  @override
  void initState() {
    super.initState();
    _movedAt = widget.clock();
    _signature = _signatureOf(widget.item);
    _syncTick();
  }

  void _syncTick() {
    if (widget.item.folded) {
      _tick?.cancel();
      _tick = null;
    } else {
      _tick ??= Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (!_entered) {
      _entered = true;
      _fold.value = widget.item.folded ? 1 : 0;
      if (still || widget.item.folded) {
        _enter.value = 1;
      } else {
        _spring(_enter, 1);
      }
    }
  }

  @override
  void didUpdateWidget(LiveStepCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final signature = _signatureOf(widget.item);
    if (signature != _signature) {
      _signature = signature;
      _movedAt = widget.clock();
    }
    _syncTick();
    if (widget.item.folded != oldWidget.item.folded) {
      final target = widget.item.folded ? 1.0 : 0.0;
      if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
        _fold.value = target;
      } else {
        // The slower spatial spring, so the fold reads as one movement.
        _spring(_fold, target, spring: HermesSprings.spatialSlow);
      }
    }
  }

  /// Runs [controller] to [target] on the spatial spring, then lands it
  /// exactly there: a spring stops within a small tolerance of its target.
  void _spring(
    AnimationController controller,
    double target, {
    SpringDescription spring = HermesSprings.spatialDefault,
  }) {
    controller
        .animateWith(SpringSimulation(spring, controller.value, target, 0))
        .whenCompleteOrCancel(() {
          if (mounted &&
              !controller.isAnimating &&
              (controller.value - target).abs() < 0.01) {
            controller.value = target;
          }
        });
  }

  @override
  void dispose() {
    _tick?.cancel();
    _enter.dispose();
    _fold.dispose();
    super.dispose();
  }

  static String _signatureOf(ChatLiveStepItem item) => [
    item.segmentCount,
    for (final call in item.calls) '${call.id}:${call.activity!.phase.name}',
  ].join('|');

  String _clock(Duration d) {
    final s = d.isNegative ? 0 : d.inSeconds;
    return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
  }

  Duration? _took(ChatActivityStep call) {
    final a = call.activity!;
    if (a.durationSeconds case final seconds?) {
      return Duration(milliseconds: (seconds * 1000).round());
    }
    final start = a.startedAt;
    final end = a.lastActivityAt;
    if (start == null || end == null) return null;
    return end.difference(start);
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: Listenable.merge([_enter, _fold]),
    builder: (context, _) => _morph(context),
  );

  Widget _row(ChatActivityStep call) => ActivityRow.tool(
    key: ValueKey<String>('activity-${call.id}'),
    activity: call.activity!,
    onTap: widget.onOpenCall == null ? null : () => widget.onOpenCall!(call),
  );

  /// Clips [child] to [factor] of its height (0 closed, 1 open).
  Widget _reveal(double factor, Widget child) => ClipRect(
    child: Align(
      alignment: Alignment.topCenter,
      heightFactor: factor.clamp(0.0, 1.0),
      child: child,
    ),
  );

  Widget _morph(BuildContext context) {
    final item = widget.item;
    final fold = _fold.value;
    final t = fold.clamp(0.0, 1.0);
    if (item.folded && t >= 1 && !_fold.isAnimating) {
      return Column(
        key: LiveStepCard.foldedKey,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [for (final call in item.calls) _row(call)],
      );
    }
    final live = _live(context, fold: t);
    final grow = _enter.value;
    if (grow >= 1 || t > 0) return live;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final from = width.isFinite && width > 0
            ? (LiveStepCard.pillWidth / width).clamp(0.0, 1.0)
            : 1.0;
        return ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Align(
            alignment: Alignment.topLeft,
            widthFactor: (from + (1 - from) * grow).clamp(0.0, 1.0),
            heightFactor: (0.3 + 0.7 * grow).clamp(0.0, 1.0),
            child: live,
          ),
        );
      },
    );
  }

  Widget _live(BuildContext context, {required double fold}) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = HermesTokens.of(context);
    final item = widget.item;
    final now = widget.clock();
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final stalledFor = now.difference(_movedAt);
    final stalled = stalledFor >= LiveStepCard.stallAfter;
    final current = item.current ?? item.calls.last;
    final currentActivity = current.activity!;
    // When the sentence already shows above as the turn's opening message,
    // the header says "Working" rather than repeat it or the action line.
    final header = item.spoken
        ? l10n.now_line_working
        : item.text ??
              widget.fallbackText ??
              activityPurposeLine(currentActivity) ??
              currentActivity.displayName;
    final position = item.calls.indexOf(current) + 1;
    final firstStart = item.calls
        .map((c) => c.activity!.startedAt)
        .whereType<DateTime>()
        .fold<DateTime?>(null, (a, b) => a == null || b.isBefore(a) ? b : a);
    final elapsed = firstStart == null
        ? null
        : _clock(now.difference(firstStart));
    final callElapsed = currentActivity.startedAt == null
        ? null
        : now.difference(currentActivity.startedAt!);
    final count = l10n.live_step_count(position, item.segmentCount);
    final stall = stalled ? l10n.now_line_stalled(stalledFor.inMinutes) : null;
    final railLabel = [count, ?elapsed].join(' · ');
    final accent = stalled ? tokens.warning : scheme.primary;
    final background = stalled
        ? Color.lerp(tokens.warning, scheme.surface, 0.86)!
        : Color.lerp(scheme.primaryContainer, scheme.surface, 0.55)!;

    // Done calls are solid primary, the running one a darker primary tone,
    // the ones still to run the outline colour; a stall turns the running
    // one the warning colour.
    final runColor = stalled
        ? tokens.warning
        : Color.lerp(scheme.primary, scheme.primaryContainer, 0.5)!;

    Widget line(Color color, {Key? key}) => Container(
      key: key,
      height: LiveStepCard.railStroke,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(LiveStepCard.railStroke / 2),
      ),
    );

    Widget segment(ChatActivityStep? call) {
      final a = call?.activity;
      return Expanded(
        child: switch (a) {
          null => line(scheme.outlineVariant),
          // The running call alone carries the gentle M3 worm (hmy-h1vj);
          // a stall or reduced motion holds a still line.
          _ when call!.isRunning =>
            stalled || still
                ? line(runColor, key: LiveStepCard.runningSegmentKey)
                : const IndeterminateLinearIndicator(
                    key: LiveStepCard.runningSegmentKey,
                    thickness: LiveStepCard.railStroke,
                  ),
          _ when a.isFailed => line(scheme.error),
          _ => line(scheme.primary),
        },
      );
    }

    // A step with one call has nothing to fill: no rail.
    final railShown = item.segmentCount > 1;
    final segments = <Widget>[
      for (final call in item.calls) segment(call),
      for (var i = item.calls.length; i < item.segmentCount; i++) segment(null),
    ];

    final mark = stalled
        ? Icon(HermesIcons.hourglassBottom, size: 28, color: accent)
        : still
        ? Icon(HermesIcons.timelapse, size: 28, color: accent)
        : ExpressiveLoadingIndicator(size: 28, contained: false, color: accent);

    // Folding (0 → 1): the margin, padding and background go, the top of
    // the card closes fast, the earlier calls open as rows one after
    // another, and the action line cross-fades into the last call's row.
    final earlier = [
      for (final call in item.calls)
        if (call != item.calls.last) call,
    ];
    double rowOpen(int i) {
      final start = (0.1 + i * 0.06).clamp(0.0, 0.4);
      return ((fold - start) / (1 - start)).clamp(0.0, 1.0);
    }

    final top = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExcludeSemantics(child: mark),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 3),
                child: ExcludeSemantics(
                  child: Text(
                    header,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w500,
                      color: scheme.onSurface,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (railShown)
          Semantics(
            button: true,
            expanded: _open,
            label: _open
                ? l10n.live_step_hide_calls
                : l10n.live_step_show_calls,
            excludeSemantics: true,
            child: InkWell(
              key: LiveStepCard.railKey,
              borderRadius: BorderRadius.circular(12),
              onTap: () => setState(() => _open = !_open),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 40),
                child: Row(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          for (final (i, s) in segments.indexed) ...[
                            if (i > 0) const SizedBox(width: 4),
                            s,
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      railLabel,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: stalled
                            ? tokens.warning
                            : scheme.onSurfaceVariant,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        if (stall != null)
          Padding(
            padding: const EdgeInsets.only(left: 5, bottom: 2),
            child: Text(
              stall,
              style: theme.textTheme.labelLarge?.copyWith(
                color: tokens.warning,
              ),
            ),
          ),
        // The earlier calls open on the default spatial spring and
        // retarget if tapped mid-way (hmy-fipa); reduced motion swaps them.
        SpringReveal(
          open: _open,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Column(
              children: [
                for (final call in item.calls)
                  if (call != current) _historyLine(context, call),
              ],
            ),
          ),
        ),
      ],
    );

    return Semantics(
      container: fold == 0,
      label: fold == 0
          ? [l10n.now_line_label, header, ?stall, count].join(', ')
          : null,
      child: Padding(
        padding: EdgeInsets.lerp(widget.margin, EdgeInsets.zero, fold)!,
        child: Container(
          key: fold == 0 ? LiveStepCard.cardKey : null,
          padding: EdgeInsets.lerp(
            const EdgeInsets.fromLTRB(16, 14, 16, 12),
            EdgeInsets.zero,
            fold,
          ),
          decoration: BoxDecoration(
            color: background.withValues(alpha: background.a * (1 - fold)),
            borderRadius: BorderRadius.circular(24 * (1 - fold)),
            border: stalled && fold == 0
                ? Border.all(color: tokens.warning.withValues(alpha: 0.5))
                : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              _reveal(
                1 - fold,
                Opacity(opacity: (1 - 2 * fold).clamp(0.0, 1.0), child: top),
              ),
              if (fold > 0)
                for (final (i, call) in earlier.indexed)
                  _reveal(
                    rowOpen(i),
                    Opacity(opacity: rowOpen(i), child: _row(call)),
                  ),
              Stack(
                alignment: AlignmentDirectional.centerStart,
                children: [
                  Opacity(
                    opacity: (1 - 2 * fold).clamp(0.0, 1.0),
                    child: IgnorePointer(
                      ignoring: fold > 0,
                      child: Semantics(
                        button: widget.onOpenCall != null,
                        child: InkWell(
                          key: LiveStepCard.actionKey,
                          borderRadius: BorderRadius.circular(12),
                          onTap: widget.onOpenCall == null
                              ? null
                              : () => widget.onOpenCall!(current),
                          // 48 dp: the M3 minimum touch target.
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 48),
                            // A new step rises on the default spatial
                            // spring and fades in on the default effects
                            // spring, each at its real speed over the
                            // switch (HermesSprings.spatialDuration).
                            child: AnimatedSwitcher(
                              duration: still
                                  ? Duration.zero
                                  : HermesSprings.spatialDuration,
                              transitionBuilder: (child, animation) =>
                                  FadeTransition(
                                    opacity: CurvedAnimation(
                                      parent: animation,
                                      curve: _fadeIn,
                                      reverseCurve: _fadeIn.flipped,
                                    ),
                                    child: SlideTransition(
                                      position:
                                          Tween(
                                            begin: const Offset(0, 0.35),
                                            end: Offset.zero,
                                          ).animate(
                                            CurvedAnimation(
                                              parent: animation,
                                              curve: HermesSprings.spatial,
                                            ),
                                          ),
                                      child: child,
                                    ),
                                  ),
                              child: Row(
                                key: ValueKey(current.id),
                                children: [
                                  const SizedBox(width: 5),
                                  Icon(
                                    activityIconFor(currentActivity.name),
                                    size: 18,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      activityPurposeLine(currentActivity) ??
                                          activitySummaryLine(currentActivity),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.bodyMedium
                                          ?.copyWith(
                                            color: scheme.onSurfaceVariant,
                                          ),
                                    ),
                                  ),
                                  if (callElapsed != null) ...[
                                    const SizedBox(width: 8),
                                    Text(
                                      formatTurnDuration(context, callElapsed),
                                      style: theme.textTheme.labelMedium
                                          ?.copyWith(
                                            color: tokens.muted,
                                            fontFeatures: const [
                                              FontFeature.tabularFigures(),
                                            ],
                                          ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (fold > 0)
                    Opacity(
                      opacity: ((fold - 0.25) / 0.75).clamp(0.0, 1.0),
                      child: _row(item.calls.last),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _historyLine(BuildContext context, ChatActivityStep call) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = HermesTokens.of(context);
    final a = call.activity!;
    final took = a.isTerminal ? _took(call) : null;
    final icon = a.isFailed
        ? Icon(HermesIcons.error, size: 18, color: scheme.error)
        : a.isTerminal
        ? Icon(HermesIcons.check, size: 18, color: scheme.primary)
        : Icon(activityIconFor(a.name), size: 18, color: scheme.onSurface);
    return InkWell(
      onTap: widget.onOpenCall == null ? null : () => widget.onOpenCall!(call),
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(5, 6, 0, 6),
        child: Row(
          children: [
            icon,
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                activityPurposeLine(a) ?? activitySummaryLine(a),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
            if (took != null)
              Text(
                formatTurnDuration(context, took),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: tokens.muted,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
