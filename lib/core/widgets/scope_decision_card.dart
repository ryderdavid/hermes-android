/// Native Material 3 Expressive owner-only consent card for cross-project and
/// first-repository access decisions (`scope_decision`).
library;

import 'package:material_ui/material_ui.dart';

import '../expressive/spring_widgets.dart';
import '../l10n/l10n.dart';
import '../models/session_scope.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';
import '../theme/hermes_theme.dart';
import 'surface_card.dart' show surfaceCardMaxWidth;

typedef ScopeDecisionSubmit =
    Future<void> Function(
      ScopeDecisionRequest request,
      String decision, {
      String? chosenProjectId,
    });

/// Blocking owner decision card showing current scope, destination project,
/// requesting actor (parent or delegated worker), operation, and explicit
/// actions limited strictly to `request.allowedDecisions`.
class ScopeDecisionCard extends StatefulWidget {
  final ScopeDecisionRequest request;
  final ScopeDecisionSubmit onDecide;
  final String? settledDecision;

  const ScopeDecisionCard({
    super.key,
    required this.request,
    required this.onDecide,
    this.settledDecision,
  });

  @override
  State<ScopeDecisionCard> createState() => _ScopeDecisionCardState();
}

class _ScopeDecisionCardState extends State<ScopeDecisionCard> {
  bool _submitting = false;
  String? _localDecision;
  String? _error;

  String? get _effectiveDecision => widget.settledDecision ?? _localDecision;

  Future<void> _handleTap(String decision) async {
    if (_submitting || _effectiveDecision != null) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await widget.onDecide(
        widget.request,
        decision,
        chosenProjectId: decision == 'bind' || decision == 'switch'
            ? widget.request.destinationProjectId
            : null,
      );
      if (mounted) {
        setState(() => _localDecision = decision);
      }
    } catch (err) {
      if (mounted) {
        setState(() => _error = err.toString());
      }
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  String _currentScopeLabel(BuildContext context) {
    final req = widget.request;
    final l10n = context.l10n;
    if (req.currentMode == 'project') {
      return req.currentProjectName?.isNotEmpty == true
          ? req.currentProjectName!
          : (req.currentProjectId ?? l10n.scope_decision_scope_current_project);
    }
    if (req.currentMode == 'quick_chat') {
      return l10n.scope_decision_scope_quick_chat;
    }
    return l10n.scope_decision_scope_unassigned;
  }

  String _destinationLabel() {
    final req = widget.request;
    if (req.destinationProjectName?.isNotEmpty == true) {
      return req.destinationProjectName!;
    }
    if (req.destinationProjectId?.isNotEmpty == true) {
      return req.destinationProjectId!;
    }
    return req.destinationRoot?.isNotEmpty == true
        ? req.destinationRoot!
        : req.targetPath;
  }

  String _actorLabel(BuildContext context) {
    final req = widget.request;
    final l10n = context.l10n;
    if (req.isSubagent) {
      return req.subagentId?.isNotEmpty == true
          ? l10n.scope_decision_actor_worker(req.subagentId!)
          : l10n.scope_decision_actor_worker_unnamed;
    }
    return l10n.scope_decision_actor_main;
  }

  String _decisionLabel(BuildContext context, String decision) {
    final l10n = context.l10n;
    return switch (decision) {
      'bind' => l10n.scope_decision_action_bind,
      'switch' => l10n.scope_decision_action_switch,
      'allow_once' => l10n.scope_decision_action_allow_once,
      'deny' => l10n.scope_decision_action_deny,
      _ => decision,
    };
  }

  String _title(BuildContext context) => widget.request.currentMode == 'project'
      ? context.l10n.scope_decision_title_cross_project
      : context.l10n.scope_decision_title_project;

  /// What the settled card says (hmy-06un): the decision, in past tense.
  String _receiptLabel(BuildContext context, String decision) {
    final l10n = context.l10n;
    return switch (decision) {
      'bind' => l10n.scope_decision_receipt_bound(_destinationLabel()),
      'switch' => l10n.scope_decision_receipt_switched(_destinationLabel()),
      'allow_once' => l10n.scope_decision_receipt_allowed_once,
      'deny' => l10n.scope_decision_receipt_denied,
      _ => decision,
    };
  }

  @override
  Widget build(BuildContext context) {
    final req = widget.request;
    final settled = _effectiveDecision;
    // The standard surface card frame (SurfaceCard): the same insets, the
    // readable measure at the start of the row, and the theme's card.
    return Padding(
      key: Key('scope-decision-card-${req.requestId}'),
      padding: const EdgeInsets.fromLTRB(
        HermesSpacing.lg,
        HermesSpacing.xs,
        HermesSpacing.lg,
        HermesSpacing.sm,
      ),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: surfaceCardMaxWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Decided: the card folds away on a spatial spring and a
              // one-line receipt takes its place, as an answered form keeps
              // only its receipt. Under reduced motion both change at once.
              SpringReveal(open: settled == null, child: _buildLive(context)),
              SpringReveal(
                open: settled != null,
                child: settled == null
                    ? const SizedBox.shrink()
                    : _buildReceipt(context, settled),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLive(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final req = widget.request;
    final l10n = context.l10n;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(HermesSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Icon(HermesIcons.shield, color: scheme.primary, size: 20),
                const SizedBox(width: HermesSpacing.sm),
                Expanded(
                  child: Text(
                    _title(context),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: HermesSpacing.md),
            _DetailRow(
              label: l10n.scope_decision_label_current_scope,
              value: _currentScopeLabel(context),
            ),
            _DetailRow(
              label: l10n.scope_decision_label_destination,
              value: _destinationLabel(),
            ),
            _DetailRow(
              label: l10n.scope_decision_label_actor,
              value: _actorLabel(context),
            ),
            if (req.isSubagent && (req.subagentGoal?.isNotEmpty ?? false))
              _DetailRow(
                label: l10n.scope_decision_label_worker_goal,
                value: req.subagentGoal!,
              ),
            _DetailRow(
              label: l10n.scope_decision_label_operation,
              value: '${req.operation} (${req.accessMode})',
            ),
            if (req.targetPath.isNotEmpty)
              _DetailRow(
                label: l10n.scope_decision_label_target,
                value: req.targetPath,
              ),
            if (_error != null) ...[
              const SizedBox(height: HermesSpacing.sm),
              Text(
                _error!,
                style: theme.textTheme.bodySmall?.copyWith(color: scheme.error),
              ),
            ],
            const SizedBox(height: HermesSpacing.md),
            Wrap(
              spacing: HermesSpacing.sm,
              runSpacing: HermesSpacing.sm,
              children: [
                for (final decision in req.allowedDecisions)
                  if (decision == 'deny')
                    OutlinedButton(
                      key: Key('scope-decision-btn-$decision'),
                      onPressed: _submitting
                          ? null
                          : () => _handleTap(decision),
                      child: Text(_decisionLabel(context, decision)),
                    )
                  else if (decision == 'bind' || decision == 'switch')
                    FilledButton(
                      key: Key('scope-decision-btn-$decision'),
                      onPressed: _submitting
                          ? null
                          : () => _handleTap(decision),
                      child: Text(_decisionLabel(context, decision)),
                    )
                  else
                    FilledButton.tonal(
                      key: Key('scope-decision-btn-$decision'),
                      onPressed: _submitting
                          ? null
                          : () => _handleTap(decision),
                      child: Text(_decisionLabel(context, decision)),
                    ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// The settled card: one outlined line, styled as an answered form's
  /// receipt (SurfaceCard's `_AnswerReceipt`).
  Widget _buildReceipt(BuildContext context, String decision) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final label = _receiptLabel(context, decision);
    final denied = decision == 'deny';
    return Semantics(
      container: true,
      label: '${_title(context)}: $label',
      child: ExcludeSemantics(
        child: Container(
          key: Key('scope-decision-receipt-${widget.request.requestId}'),
          padding: const EdgeInsets.symmetric(
            horizontal: HermesSpacing.md,
            vertical: HermesSpacing.sm,
          ),
          decoration: BoxDecoration(
            border: Border.all(color: scheme.outlineVariant),
            borderRadius: BorderRadius.circular(HermesRadius.md),
          ),
          child: Row(
            children: [
              // 18dp, as the answer receipt's icon (M3 icon beside one label
              // line); recorded there as a deviation.
              Icon(
                denied ? HermesIcons.block : HermesIcons.shield,
                size: 18,
                color: denied ? scheme.onSurfaceVariant : scheme.primary,
              ),
              const SizedBox(width: HermesSpacing.sm),
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text.rich(
        TextSpan(
          style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurface),
          children: [
            TextSpan(
              text: '$label: ',
              style: TextStyle(
                color: scheme.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
            TextSpan(text: value),
          ],
        ),
      ),
    );
  }
}
