import 'package:material_ui/material_ui.dart';

import '../expressive/loading.dart';
import '../expressive/shapes.dart';
import '../l10n/l10n.dart';
import '../models/project_board.dart';
import '../services/project_board_client.dart';
import '../theme/hermes_theme.dart';
import '../widgets/project_board_parts.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

/// One card's journey (hmy-cc3m.6): Picked up, Worked (every attempt), Handed
/// off, Verifying, Landed, Closed in Beads. Each step is drawn from its own
/// state; a step Hermes recorded nothing for says "Not reported".
class ProjectExecutionScreen extends StatefulWidget {
  const ProjectExecutionScreen({
    required this.client,
    required this.projectId,
    required this.issueTitle,
    required this.card,
    this.clock = DateTime.now,
    super.key,
  });

  final ProjectBoardClient client;
  final String projectId;
  final String issueTitle;
  final LiveCard card;
  final DateTime Function() clock;

  @override
  State<ProjectExecutionScreen> createState() => _ProjectExecutionScreenState();
}

class _ProjectExecutionScreenState extends State<ProjectExecutionScreen> {
  CardJourney? _journey;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _read();
  }

  Future<void> _read() async {
    try {
      final journey = await widget.client.card(
        widget.projectId,
        widget.card.runId,
        widget.card.issueId,
      );
      if (!mounted) return;
      // Never step back: an older reply than the one shown is dropped.
      if (_journey != null && journey.cursor < _journey!.cursor) return;
      setState(() {
        _journey = journey;
        _failed = false;
      });
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final journey = _journey;
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.project_exec_title),
            Text(
              '${widget.card.issueId} · ${widget.issueTitle}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _read,
        child: journey == null
            ? ListView(
                children: [
                  if (_failed)
                    BoardStatePanel(
                      icon: HermesIcons.error,
                      title: l10n.project_exec_failed_read,
                      onRetry: _read,
                    )
                  else
                    const Padding(
                      padding: EdgeInsets.all(HermesSpacing.xxl),
                      child: WavyProgressIndicator(height: 10),
                    ),
                ],
              )
            : _Journey(journey: journey, now: widget.clock()),
      ),
    );
  }
}

class _Journey extends StatelessWidget {
  const _Journey({required this.journey, required this.now});
  final CardJourney journey;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final started = journey.pickedUpAt;
    final elapsed = started == null
        ? null
        : ((now.millisecondsSinceEpoch ~/ 1000 - started) ~/ 60).clamp(
            0,
            99999,
          );
    final verificationDone = journey.verification == JourneyState.done;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        HermesSpacing.lg,
        0,
        HermesSpacing.lg,
        HermesSpacing.xxl,
      ),
      children: [
        Row(
          children: [
            _Stat(
              value: elapsed == null
                  ? '–'
                  : l10n.project_board_minutes(elapsed),
              label: l10n.project_exec_so_far,
            ),
            const SizedBox(width: HermesSpacing.sm),
            _Stat(
              value: '${journey.attempts.length}',
              label: l10n.project_exec_attempts,
            ),
          ],
        ),
        const SizedBox(height: HermesSpacing.lg),
        _Step(
          state: journey.pickedUp,
          title: l10n.project_exec_picked_up,
          detail: [
            if (journey.attempts.firstOrNull?.route != null)
              '${journey.attempts.first.route!.provider} ${journey.attempts.first.route!.model}',
            if (journey.baseSha != null)
              l10n.project_exec_from_base(
                journey.baseSha!.substring(
                  0,
                  journey.baseSha!.length.clamp(0, 7),
                ),
              ),
          ].join(' · '),
        ),
        _Step(
          state: journey.attempts.isEmpty
              ? JourneyState.pending
              : (journey.card.phase == LivePhase.working
                    ? JourneyState.active
                    : JourneyState.done),
          title: l10n.project_exec_worked,
          body: journey.attempts.isEmpty
              ? null
              : Material(
                  color: scheme.surfaceContainerLow,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(HermesRadius.md),
                  ),
                  child: Column(
                    children: [
                      for (final attempt in journey.attempts)
                        ListTile(
                          dense: true,
                          leading: Icon(
                            attempt.outcome == null
                                ? HermesIcons.radioButtonCheckedFill
                                : attempt.outcome == 'completed'
                                ? HermesIcons.checkCircleFill
                                : HermesIcons.error,
                            color:
                                attempt.outcome == null ||
                                    attempt.outcome == 'completed'
                                ? scheme.primary
                                : scheme.error,
                            size: 18,
                          ),
                          title: Text(
                            l10n.project_exec_attempt_row(
                              attempt.n,
                              attempt.outcome ??
                                  l10n.project_exec_attempt_running,
                            ),
                          ),
                          subtitle: attempt.error == null
                              ? null
                              : Text(
                                  attempt.error!,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                        ),
                    ],
                  ),
                ),
        ),
        _Step(
          state: journey.handoff,
          title: l10n.project_exec_handed_off,
          detail: journey.handoff == JourneyState.done
              ? [
                  if (journey.evidence.isNotEmpty)
                    l10n.project_exec_criteria(journey.evidence.length),
                  if (journey.changedPaths != null)
                    l10n.project_exec_files(journey.changedPaths!),
                ].join(' · ')
              : null,
          body: journey.handoffSummary == null
              ? null
              : Text(
                  journey.handoffSummary!,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
        ),
        _Step(
          state: journey.verification,
          title: verificationDone
              ? l10n.project_exec_verified
              : l10n.project_exec_verifying,
          detail:
              journey.verification == JourneyState.failed &&
                  journey.verificationReason != null
              ? l10n.project_exec_failed(journey.verificationReason!)
              : null,
          body: journey.checks.isEmpty
              ? null
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final check in journey.checks)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          children: [
                            Icon(
                              check.value
                                  ? HermesIcons.check
                                  : HermesIcons.close,
                              size: 16,
                              color: check.value
                                  ? scheme.primary
                                  : scheme.error,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                check.key,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: text.bodySmall,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
        ),
        _Step(
          state: journey.landing,
          title: l10n.project_exec_landed,
          detail: journey.landedSha != null
              ? l10n.project_exec_landed_sha(
                  journey.landedSha!.substring(
                    0,
                    journey.landedSha!.length.clamp(0, 12),
                  ),
                )
              : (journey.landing == JourneyState.pending
                    ? l10n.project_exec_landing_pending
                    : null),
        ),
        _Step(
          state: journey.closed,
          title: l10n.project_exec_closed,
          detail: journey.closed == JourneyState.pending
              ? l10n.project_exec_closed_pending
              : null,
          last: true,
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Expanded(
      child: Material(
        color: scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(HermesRadius.lg),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: HermesSpacing.md,
            vertical: 10,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: text.titleLarge?.copyWith(fontWeight: FontWeight.w600),
              ),
              Text(
                label,
                style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One step on the rail: a filled check (done), the busy shape (active), a
/// red mark (failed), an empty ring (pending), or a dashed ring with
/// "Not reported" — never shown as done.
class _Step extends StatelessWidget {
  const _Step({
    required this.state,
    required this.title,
    this.detail,
    this.body,
    this.last = false,
  });
  final JourneyState state;
  final String title;
  final String? detail;
  final Widget? body;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final l10n = context.l10n;
    final done = state == JourneyState.done;
    final active = state == JourneyState.active;
    final quiet = state == JourneyState.pending || state == JourneyState.notReported;
    final node = switch (state) {
      JourneyState.done => CircleAvatar(
        radius: 12,
        backgroundColor: scheme.primary,
        child: Icon(HermesIcons.check, size: 15, color: scheme.onPrimary),
      ),
      JourneyState.active => ShapeMark(
        style: const MarkStyle(ExpressiveShape.cookie, MarkTone.primary),
        size: 28,
        colors: (scheme.primary, scheme.onPrimary),
        motion: reduceMotion(context) ? MarkMotion.none : MarkMotion.morph,
      ),
      JourneyState.failed => CircleAvatar(
        radius: 12,
        backgroundColor: scheme.error,
        child: Icon(HermesIcons.close, size: 15, color: scheme.onError),
      ),
      _ => Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: scheme.outlineVariant, width: 2),
        ),
      ),
    };
    final subtitle = switch (state) {
      JourneyState.notReported => l10n.project_exec_not_reported,
      JourneyState.pending => detail ?? l10n.project_exec_not_yet,
      JourneyState.active =>
        detail == null || detail!.isEmpty ? l10n.project_exec_now : detail!,
      _ => detail,
    };
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: text.titleSmall?.copyWith(
            fontWeight: FontWeight.w600,
            color: quiet
                ? scheme.onSurfaceVariant
                : (active ? scheme.onPrimaryContainer : scheme.onSurface),
          ),
        ),
        if (subtitle != null && subtitle.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              subtitle,
              style: text.bodySmall?.copyWith(
                color: state == JourneyState.failed
                    ? scheme.error
                    : scheme.onSurfaceVariant,
              ),
            ),
          ),
        if (body != null)
          Padding(
            padding: const EdgeInsets.only(top: HermesSpacing.sm),
            child: body,
          ),
        if (active) ...[
          const SizedBox(height: HermesSpacing.sm),
          WavyProgressIndicator(
            height: 10,
            animate: !reduceMotion(context),
            color: scheme.primary,
            trackColor: scheme.primary.withValues(alpha: 0.16),
          ),
        ],
      ],
    );
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 28,
            child: Column(
              children: [
                SizedBox(height: 28, child: Center(child: node)),
                if (!last)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: done ? scheme.primary : scheme.outlineVariant,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: HermesSpacing.md),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: HermesSpacing.lg, top: 3),
              child: active
                  ? Material(
                      color: liveFill(scheme),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(HermesRadius.lg),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(HermesSpacing.md),
                        child: content,
                      ),
                    )
                  : content,
            ),
          ),
        ],
      ),
    );
  }
}
