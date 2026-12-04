import 'dart:async';

import 'package:flutter/material.dart';

import '../expressive/loading.dart';
import '../l10n/l10n.dart';
import '../theme/hermes_theme.dart';
import '../utils/chat_display_items.dart';
import 'activity_row.dart';
import 'turn_fold.dart';
import 'wavy_rail.dart';

/// The live card for the step a running turn is in (hmy-gz1l.1).
///
/// The model's sentence heads it. Under it a rail has one segment per call
/// in the step: a straight line when done, a dim line while it waits its
/// turn, and a wave sliding inside the segment while it runs. A step with
/// one call has no segments to fill, so a short worm crawls along the whole
/// rail instead ([WavyRail]). One action line names the newest running call and swaps
/// in place as calls change, so the card keeps its height. Tapping the rail
/// lists the step's calls with their times; tapping the action line opens
/// that call's details. When neither the calls nor their states have moved
/// for [stallAfter], the card turns to the warning colour and says so.
class LiveStepCard extends StatefulWidget {
  const LiveStepCard({
    super.key,
    required this.item,
    this.fallbackText,
    this.onOpenCall,
    this.clock = DateTime.now,
  });

  static const stallAfter = Duration(minutes: 2);
  static const cardKey = Key('live-step-card');
  static const railKey = Key('live-step-rail');
  static const actionKey = Key('live-step-action');
  static const squiggleKey = Key('live-step-squiggle');
  static const wormKey = Key('live-step-worm');

  final ChatLiveStepItem item;

  /// The header when the step has no sentence of its own (the gateway's
  /// current-step status line), before the running call's purpose.
  final String? fallbackText;

  final void Function(ChatActivityStep call)? onOpenCall;
  final DateTime Function() clock;

  @override
  State<LiveStepCard> createState() => _LiveStepCardState();
}

class _LiveStepCardState extends State<LiveStepCard>
    with TickerProviderStateMixin {
  late final Timer _tick;
  late final AnimationController _wave = AnimationController(
    vsync: this,
    duration: WavyRail.waveCycle,
  );
  late final AnimationController _crawl = AnimationController(
    vsync: this,
    duration: WavyRail.crawlCycle,
  );
  late DateTime _movedAt;
  late String _signature;
  bool _open = false;

  @override
  void initState() {
    super.initState();
    _movedAt = widget.clock();
    _signature = _signatureOf(widget.item);
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    // Motion off holds the wave still and parks the worm mid-rail.
    if (still) {
      _wave
        ..stop()
        ..value = 0;
      _crawl
        ..stop()
        ..value = 0.5;
    } else {
      if (!_wave.isAnimating) _wave.repeat();
      if (!_crawl.isAnimating) _crawl.repeat();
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
  }

  @override
  void dispose() {
    _tick.cancel();
    _wave.dispose();
    _crawl.dispose();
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
  Widget build(BuildContext context) {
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

    // A stall freezes the moving parts, in the warning colour: nothing on
    // the rail moves because nothing in the step has.
    final moving = stalled ? kAlwaysCompleteAnimation : _wave;
    final crawling = stalled ? const AlwaysStoppedAnimation(0.5) : _crawl;
    final runColor = stalled ? tokens.warning : scheme.primary;

    Widget line(Color color) => Container(
      height: WavyRail.stroke,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(WavyRail.stroke / 2),
      ),
    );

    Widget segment(ChatActivityStep? call) {
      final a = call?.activity;
      return Expanded(
        child: switch (a) {
          null => line(scheme.outlineVariant),
          _ when call!.isRunning => RailSquiggle(
            key: LiveStepCard.squiggleKey,
            color: runColor,
            phase: moving,
          ),
          _ when a.isFailed => line(scheme.error),
          _ => line(scheme.primary),
        },
      );
    }

    final oneCall = item.segmentCount == 1 && item.calls.single.isRunning;
    final segments = <Widget>[
      if (oneCall)
        Expanded(
          child: RailWorm(
            key: LiveStepCard.wormKey,
            color: runColor,
            trackColor: scheme.outlineVariant,
            crawl: crawling,
          ),
        )
      else ...[
        for (final call in item.calls) segment(call),
        for (var i = item.calls.length; i < item.segmentCount; i++)
          segment(null),
      ],
    ];

    final mark = stalled
        ? Icon(Icons.hourglass_bottom_rounded, size: 28, color: accent)
        : still
        ? Icon(Icons.timelapse_rounded, size: 28, color: accent)
        : ExpressiveLoadingIndicator(size: 28, contained: false, color: accent);

    return Semantics(
      container: true,
      label: [l10n.now_line_label, header, ?stall, count].join(', '),
      child: Container(
        key: LiveStepCard.cardKey,
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(24),
          border: stalled
              ? Border.all(color: tokens.warning.withValues(alpha: 0.5))
              : null,
        ),
        child: Column(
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
            // AnimatedSize asserts with a zero duration, so motion off
            // swaps the list in without it.
            if (still)
              _open
                  ? Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Column(
                        children: [
                          for (final call in item.calls)
                            if (call != current) _historyLine(context, call),
                        ],
                      ),
                    )
                  : const SizedBox(width: double.infinity)
            else
              AnimatedSize(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: _open
                    ? Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Column(
                          children: [
                            for (final call in item.calls)
                              if (call != current) _historyLine(context, call),
                          ],
                        ),
                      )
                    : const SizedBox(width: double.infinity),
              ),
            Semantics(
              button: widget.onOpenCall != null,
              child: InkWell(
                key: LiveStepCard.actionKey,
                borderRadius: BorderRadius.circular(12),
                onTap: widget.onOpenCall == null
                    ? null
                    : () => widget.onOpenCall!(current),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 40),
                  child: AnimatedSwitcher(
                    duration: still
                        ? Duration.zero
                        : const Duration(milliseconds: 280),
                    switchInCurve: Curves.easeOutCubic,
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween(
                          begin: const Offset(0, 0.35),
                          end: Offset.zero,
                        ).animate(animation),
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
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                        if (callElapsed != null) ...[
                          const SizedBox(width: 8),
                          Text(
                            formatTurnDuration(context, callElapsed),
                            style: theme.textTheme.labelMedium?.copyWith(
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
          ],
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
        ? Icon(Icons.error_outline, size: 18, color: scheme.error)
        : a.isTerminal
        ? Icon(Icons.check_rounded, size: 18, color: scheme.primary)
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
