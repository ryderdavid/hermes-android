import 'package:material_ui/material_ui.dart';
import 'package:hermes_android/core/l10n/l10n.dart';

import '../models/connection_card_record.dart';
import '../models/gateway_connection_request.dart';
import '../theme/hermes_theme.dart';
import 'hermes_components.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

/// The phone's `manage_connections` card, drawn inline in the transcript
/// right after the tool call that opened it (hmy-7ps).
///
/// One row per target with explicit Approve / Decline for what Android can
/// answer and Decline only for what it cannot. It answers nothing on its
/// own and has no Dismiss. Once the gateway acknowledges an answer the row's
/// controls are replaced, in the same reserved space, by a read-only
/// outcome (Approved / Declined); the card keeps its place and footprint.
/// Approval is not success: the row's state line reports what the backend
/// did with it (working, done, failed) separately from the outcome.
///
/// Controls are offered only while [live] (a gateway frame for this
/// operation arrived in this chat) and the operation is open. A card
/// restored from history is inert.
class GatewayConnectionCard extends StatelessWidget {
  const GatewayConnectionCard({
    super.key,
    required this.record,
    required this.now,
    required this.onApprove,
    required this.onDecline,
    required this.onContinue,
    this.live = true,
    this.sending = false,
    this.error,
  });

  final ConnectionCardRecord record;

  /// The clock the deadline is read against (injected for tests).
  final DateTime now;
  final ValueChanged<ConnectionCardRow> onApprove;
  final ValueChanged<ConnectionCardRow> onDecline;
  final VoidCallback onContinue;

  /// A live frame for this operation reached the chat; without one the
  /// card is a record and offers no control.
  final bool live;

  /// An answer is in flight; every control waits for the gateway.
  final bool sending;
  final String? error;

  bool get _answerable => live && record.isOpen(now);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final timedOut =
        !record.settled && !record.closed && record.isPastDeadline(now);
    final remaining = record.deadline.difference(now);
    final minutes = (remaining.inSeconds / 60).ceil().clamp(0, 1 << 20);

    final String status;
    var showsError = false;
    if (record.closed) {
      status = l10n.connection_closed;
    } else if (timedOut) {
      status = l10n.connection_timed_out;
    } else if (record.settled) {
      status = l10n.connection_settled;
    } else if (sending) {
      status = l10n.connection_sending;
    } else if (error != null) {
      status = l10n.connection_respond_failed(error!);
      showsError = true;
    } else if (record.allDecided || record.continued) {
      status = l10n.connection_answered;
    } else if (!live) {
      status = l10n.connection_waiting_gateway;
    } else {
      status = l10n.connection_deadline(minutes);
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Semantics(
        key: const Key('connection-card'),
        container: true,
        label: l10n.connection_card_title,
        child: HermesCard(
          padding: const EdgeInsets.fromLTRB(
            HermesSpacing.lg,
            HermesSpacing.md,
            HermesSpacing.lg,
            HermesSpacing.sm,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(HermesIcons.extension, color: scheme.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.connection_card_title,
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                ],
              ),
              Semantics(
                liveRegion: true,
                // One line, so a changing status never moves the rows below;
                // only an undelivered answer (before any outcome) may wrap.
                child: Text(
                  status,
                  key: const Key('connection-status'),
                  maxLines: showsError ? 3 : 1,
                  overflow: TextOverflow.ellipsis,
                  semanticsLabel: status,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: showsError ? scheme.error : scheme.onSurfaceVariant,
                  ),
                ),
              ),
              if (record.isDirectory && record.rows.isEmpty) ...[
                const SizedBox(height: 8),
                Text(l10n.connection_directory_unsupported),
                if (record.offeredContinue)
                  _ActionSlot(
                    key: const Key('connection-continue-slot'),
                    showControls:
                        _answerable && !record.continued && !record.settled,
                    outcome: _outcome(
                      context,
                      record.continued
                          ? l10n.connection_outcome_continued
                          : _unansweredOutcome(context, timedOut),
                      subject: l10n.connection_continue,
                      outcomeKey: const Key('connection-continue-outcome'),
                    ),
                    controls: [
                      OutlinedButton(
                        key: const Key('connection-continue'),
                        onPressed: sending ? null : onContinue,
                        child: Text(l10n.connection_continue),
                      ),
                    ],
                  ),
              ],
              for (final row in record.rows)
                _TargetRow(
                  row: row,
                  live: live,
                  answerable: _answerable,
                  sending: sending,
                  timedOut: timedOut,
                  closed: record.closed,
                  onApprove: () => onApprove(row),
                  onDecline: () => onDecline(row),
                  outcomeFor: (text, subject) => _outcome(
                    context,
                    text,
                    subject: subject,
                    approved: row.decision == ConnectionDecision.approved,
                    outcomeKey: ValueKey('connection-outcome-${row.name}'),
                  ),
                  unansweredOutcome: _unansweredOutcome(context, timedOut),
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _unansweredOutcome(BuildContext context, bool timedOut) {
    final l10n = context.l10n;
    if (record.closed) return l10n.connection_outcome_closed;
    if (timedOut) return l10n.connection_outcome_timed_out;
    return l10n.connection_outcome_unanswered;
  }

  Widget _outcome(
    BuildContext context,
    String text, {
    required String subject,
    required Key outcomeKey,
    bool approved = false,
  }) {
    final theme = Theme.of(context);
    final tokens = HermesTokens.of(context);
    return Semantics(
      key: outcomeKey,
      container: true,
      liveRegion: true,
      readOnly: true,
      label: context.l10n.connection_outcome_semantics(text, subject),
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (approved) ...[
            Icon(HermesIcons.check, size: 18, color: tokens.success),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelLarge?.copyWith(
                color: approved
                    ? theme.colorScheme.onSurface
                    : theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The space a row's controls occupy. The controls are always laid out, so
/// the slot keeps its size; when they are not offered they are invisible,
/// untappable and absent from semantics, and [outcome] is drawn in their
/// place.
class _ActionSlot extends StatelessWidget {
  const _ActionSlot({
    super.key,
    required this.showControls,
    required this.outcome,
    required this.controls,
  });

  final bool showControls;
  final Widget outcome;
  final List<Widget> controls;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Stack(
        children: [
          Visibility(
            visible: showControls,
            maintainSize: true,
            maintainAnimation: true,
            maintainState: true,
            child: ExcludeSemantics(
              excluding: !showControls,
              child: SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 8,
                  runSpacing: 4,
                  children: controls,
                ),
              ),
            ),
          ),
          if (!showControls)
            Positioned.fill(
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: outcome,
              ),
            ),
        ],
      ),
    );
  }
}

class _TargetRow extends StatelessWidget {
  const _TargetRow({
    required this.row,
    required this.live,
    required this.answerable,
    required this.sending,
    required this.timedOut,
    required this.closed,
    required this.onApprove,
    required this.onDecline,
    required this.outcomeFor,
    required this.unansweredOutcome,
  });

  final ConnectionCardRow row;
  final bool live;
  final bool answerable;
  final bool sending;
  final bool timedOut;
  final bool closed;
  final VoidCallback onApprove;
  final VoidCallback onDecline;
  final Widget Function(String text, String subject) outcomeFor;
  final String unansweredOutcome;

  static const _declinableStates = {
    'pending',
    'initiated',
    'failed',
    'expired',
  };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final name = row.label;
    final title = switch (row.action) {
      'install' => l10n.connection_card_install(name),
      'enable' => l10n.connection_card_enable(name),
      _ => l10n.connection_card_connect(name),
    };
    final kind = switch (row.kind) {
      'mcp' => l10n.connection_kind_mcp,
      'plugin' => l10n.connection_kind_plugin,
      'skill' => l10n.connection_kind_skill,
      _ => l10n.connection_kind_connector,
    };
    // A restored card never claims a state it can no longer observe.
    final unobserved =
        !live && const {'pending', 'initiated'}.contains(row.state);
    final state = unobserved
        ? (row.state == 'pending' && timedOut
              ? l10n.connection_state_expired
              : l10n.connection_state_unknown)
        : switch (row.state) {
            'pending' => l10n.connection_state_pending,
            'initiated' => l10n.connection_state_initiated,
            'connected' => l10n.connection_state_connected,
            'skipped' => l10n.connection_state_skipped,
            'failed' => l10n.connection_state_failed,
            'expired' => l10n.connection_state_expired,
            _ => row.state,
          };
    final detail = row.state == 'failed' ? row.detail : null;
    final stateLine = detail == null
        ? '$kind · $state'
        : '$kind · $state — $detail';
    final unsupported = switch (row.unsupported) {
      GatewayConnectionUnsupported.needsCredentials =>
        l10n.connection_unsupported_credentials,
      GatewayConnectionUnsupported.signIn =>
        l10n.connection_unsupported_sign_in,
      GatewayConnectionUnsupported.unknown =>
        l10n.connection_unsupported_unknown,
      null => null,
    };
    final launch = row.launchTarget;

    final open = answerable && row.decision == null && !row.resolved;
    final canApprove = open && row.offeredApprove && row.state == 'pending';
    final canDecline =
        open && row.offeredDecline && _declinableStates.contains(row.state);
    final showControls = canApprove || canDecline;
    final outcomeText = switch (row.decision) {
      ConnectionDecision.approved => l10n.connection_outcome_approved,
      ConnectionDecision.declined => l10n.connection_outcome_declined,
      // The row moved on without an answer from this phone.
      null
          when const {'initiated', 'connected', 'failed'}.contains(row.state) =>
        l10n.connection_outcome_elsewhere,
      null => unansweredOutcome,
    };

    return Padding(
      key: ValueKey('connection-target-${row.name}'),
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(title, style: theme.textTheme.titleMedium),
          ),
          Text(
            stateLine,
            key: ValueKey('connection-state-${row.name}'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            semanticsLabel: stateLine,
            style: theme.textTheme.bodySmall,
          ),
          if (row.description != null)
            Text(row.description!, style: theme.textTheme.bodyMedium),
          if (launch != null)
            Text(
              row.launchKind == 'remote'
                  ? l10n.connection_contacts(launch)
                  : l10n.connection_runs(launch),
              style: theme.textTheme.bodySmall?.copyWith(
                fontFamily: 'monospace',
              ),
            ),
          if (row.repo != null)
            Text(
              l10n.connection_source(
                row.sha == null
                    ? row.repo!
                    : '${row.repo!}@${row.sha!.substring(0, row.sha!.length.clamp(0, 12))}',
              ),
              style: theme.textTheme.bodySmall,
            ),
          if (unsupported != null && row.offeredDecline)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(unsupported, style: theme.textTheme.bodySmall),
            ),
          if (row.hasActionSlot)
            _ActionSlot(
              key: ValueKey('connection-actions-${row.name}'),
              showControls: showControls,
              outcome: outcomeFor(outcomeText, title),
              controls: [
                if (row.offeredDecline)
                  OutlinedButton(
                    key: ValueKey('connection-decline-${row.name}'),
                    onPressed: canDecline && !sending ? onDecline : null,
                    child: Text(
                      l10n.connection_decline,
                      semanticsLabel: l10n.connection_decline_semantics(name),
                    ),
                  ),
                if (row.offeredApprove)
                  FilledButton(
                    key: ValueKey('connection-approve-${row.name}'),
                    onPressed: canApprove && !sending ? onApprove : null,
                    child: Text(
                      l10n.connection_approve,
                      semanticsLabel: l10n.connection_approve_semantics(name),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
