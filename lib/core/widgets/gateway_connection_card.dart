import 'package:flutter/material.dart';
import 'package:hermes_android/core/l10n/l10n.dart';

import '../models/gateway_connection_request.dart';

/// The phone's `manage_connections` card: one row per target, with explicit
/// Approve / Decline buttons for what Android can answer and Decline only
/// for what it cannot. It answers nothing on its own: no default action, no
/// answer on dismiss, and it disappears only when the user dismisses a
/// finished card.
class GatewayConnectionCard extends StatelessWidget {
  const GatewayConnectionCard({
    super.key,
    required this.request,
    required this.now,
    required this.onApprove,
    required this.onDecline,
    required this.onContinue,
    required this.onDismiss,
    this.sending = false,
    this.closed = false,
    this.error,
  });

  final GatewayConnectionRequest request;

  /// The clock the deadline is read against (injected for tests).
  final DateTime now;
  final ValueChanged<GatewayConnectionTarget> onApprove;
  final ValueChanged<GatewayConnectionTarget> onDecline;
  final VoidCallback onContinue;
  final VoidCallback onDismiss;

  /// An answer is in flight; every button waits for the gateway's frame.
  final bool sending;

  /// The gateway said the operation is gone (stale card).
  final bool closed;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final timedOut = !request.settled && request.isPastDeadline(now);
    final answerable = !closed && request.isOpen(now);
    final finished = request.settled || timedOut || closed;
    final remaining = request.deadline.difference(now);
    final minutes = (remaining.inSeconds / 60).ceil().clamp(0, 1 << 20);

    final String status;
    if (closed) {
      status = l10n.connection_closed;
    } else if (timedOut) {
      status = l10n.connection_timed_out;
    } else if (request.settled) {
      status = l10n.connection_settled;
    } else if (sending) {
      status = l10n.connection_sending;
    } else {
      status = l10n.connection_deadline(minutes);
    }

    return Semantics(
      key: const Key('connection-card'),
      container: true,
      liveRegion: true,
      label: l10n.connection_card_title,
      child: Card(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
        color: scheme.secondaryContainer,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.extension_outlined,
                    color: scheme.onSecondaryContainer,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.connection_card_title,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: scheme.onSecondaryContainer,
                      ),
                    ),
                  ),
                  if (finished)
                    TextButton(
                      key: const Key('connection-dismiss'),
                      onPressed: onDismiss,
                      child: Text(l10n.dismiss),
                    ),
                ],
              ),
              Text(
                status,
                key: const Key('connection-status'),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: scheme.onSecondaryContainer,
                ),
              ),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    l10n.connection_respond_failed(error!),
                    key: const Key('connection-error'),
                    style: TextStyle(color: scheme.error),
                  ),
                ),
              if (request.isDirectory && request.targets.isEmpty) ...[
                const SizedBox(height: 8),
                Text(l10n.connection_directory_unsupported),
                if (answerable)
                  Align(
                    alignment: Alignment.centerRight,
                    child: OutlinedButton(
                      key: const Key('connection-continue'),
                      onPressed: sending ? null : onContinue,
                      child: Text(l10n.connection_continue),
                    ),
                  ),
              ],
              for (final target in request.targets)
                _TargetRow(
                  target: target,
                  answerable: answerable && !sending,
                  onApprove: () => onApprove(target),
                  onDecline: () => onDecline(target),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TargetRow extends StatelessWidget {
  const _TargetRow({
    required this.target,
    required this.answerable,
    required this.onApprove,
    required this.onDecline,
  });

  final GatewayConnectionTarget target;
  final bool answerable;
  final VoidCallback onApprove;
  final VoidCallback onDecline;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final name = target.label;
    final title = switch (target.action) {
      'install' => l10n.connection_card_install(name),
      'enable' => l10n.connection_card_enable(name),
      _ => l10n.connection_card_connect(name),
    };
    final kind = switch (target.kind) {
      'mcp' => l10n.connection_kind_mcp,
      'plugin' => l10n.connection_kind_plugin,
      'skill' => l10n.connection_kind_skill,
      _ => l10n.connection_kind_connector,
    };
    final state = switch (target.state) {
      'pending' => l10n.connection_state_pending,
      'initiated' => l10n.connection_state_initiated,
      'connected' => l10n.connection_state_connected,
      'skipped' => l10n.connection_state_skipped,
      'failed' => l10n.connection_state_failed,
      'expired' => l10n.connection_state_expired,
      _ => target.state,
    };
    final unsupported = switch (target.unsupported) {
      GatewayConnectionUnsupported.needsCredentials =>
        l10n.connection_unsupported_credentials,
      GatewayConnectionUnsupported.signIn =>
        l10n.connection_unsupported_sign_in,
      GatewayConnectionUnsupported.unknown =>
        l10n.connection_unsupported_unknown,
      null => null,
    };
    final launch = target.launchTarget;
    return Padding(
      key: ValueKey('connection-target-${target.name}'),
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(title, style: theme.textTheme.titleMedium),
          ),
          Text('$kind · $state', style: theme.textTheme.bodySmall),
          if (target.description != null)
            Text(target.description!, style: theme.textTheme.bodyMedium),
          if (launch != null)
            Text(
              target.launchKind == 'remote'
                  ? l10n.connection_contacts(launch)
                  : l10n.connection_runs(launch),
              style: theme.textTheme.bodySmall?.copyWith(
                fontFamily: 'monospace',
              ),
            ),
          if (target.repo != null)
            Text(
              l10n.connection_source(
                target.sha == null
                    ? target.repo!
                    : '${target.repo!}@${target.sha!.substring(0, target.sha!.length.clamp(0, 12))}',
              ),
              style: theme.textTheme.bodySmall,
            ),
          if (target.detail != null &&
              (target.state == 'failed' || target.resolved))
            Text(target.detail!, style: theme.textTheme.bodySmall),
          if (unsupported != null && target.canDecline)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(unsupported, style: theme.textTheme.bodySmall),
            ),
          if (answerable && (target.canApprove || target.canDecline))
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                runSpacing: 4,
                children: [
                  if (target.canDecline)
                    OutlinedButton(
                      key: ValueKey('connection-decline-${target.name}'),
                      onPressed: onDecline,
                      child: Text(
                        l10n.connection_decline,
                        semanticsLabel: l10n.connection_decline_semantics(name),
                      ),
                    ),
                  if (target.canApprove)
                    FilledButton(
                      key: ValueKey('connection-approve-${target.name}'),
                      onPressed: onApprove,
                      child: Text(
                        l10n.connection_approve,
                        semanticsLabel: l10n.connection_approve_semantics(name),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
