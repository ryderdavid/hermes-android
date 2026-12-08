/// Native Material 3 Expressive owner-only consent card for cross-project and
/// first-repository access decisions (`scope_decision`).
library;

import 'package:flutter/material.dart';

import '../models/session_scope.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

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

  String _currentScopeLabel() {
    final req = widget.request;
    if (req.currentMode == 'project') {
      return req.currentProjectName?.isNotEmpty == true
          ? req.currentProjectName!
          : (req.currentProjectId ?? 'Current project');
    }
    if (req.currentMode == 'quick_chat') return 'Quick Chat (unassigned)';
    return 'Unassigned';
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

  String _actorLabel() {
    final req = widget.request;
    if (req.isSubagent) {
      final id = req.subagentId?.isNotEmpty == true
          ? req.subagentId!
          : 'worker';
      return 'Worker ($id)';
    }
    return 'Main chat agent';
  }

  String _decisionLabel(String decision) => switch (decision) {
    'bind' => 'Bind project',
    'switch' => 'Switch project',
    'allow_once' => 'Allow once',
    'deny' => 'Deny',
    _ => decision,
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final req = widget.request;
    final settled = _effectiveDecision;

    return Card(
      key: Key('scope-decision-card-${req.requestId}'),
      elevation: 0,
      color: scheme.surfaceContainerHigh,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Icon(HermesIcons.shield, color: scheme.primary, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    req.currentMode == 'project'
                        ? 'Cross-project access request'
                        : 'Project access request',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: scheme.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _DetailRow(label: 'Current scope', value: _currentScopeLabel()),
            _DetailRow(label: 'Destination', value: _destinationLabel()),
            _DetailRow(label: 'Actor', value: _actorLabel()),
            if (req.isSubagent && (req.subagentGoal?.isNotEmpty ?? false))
              _DetailRow(label: 'Worker goal', value: req.subagentGoal!),
            _DetailRow(
              label: 'Operation',
              value: '${req.operation} (${req.accessMode})',
            ),
            if (req.targetPath.isNotEmpty)
              _DetailRow(label: 'Target', value: req.targetPath),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: theme.textTheme.bodySmall?.copyWith(color: scheme.error),
              ),
            ],
            const SizedBox(height: 14),
            if (settled != null)
              Chip(
                label: Text('Decision: ${_decisionLabel(settled)}'),
                backgroundColor: scheme.secondaryContainer,
                labelStyle: theme.textTheme.labelMedium?.copyWith(
                  color: scheme.onSecondaryContainer,
                ),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final decision in req.allowedDecisions)
                    if (decision == 'deny')
                      OutlinedButton(
                        key: Key('scope-decision-btn-$decision'),
                        onPressed: _submitting
                            ? null
                            : () => _handleTap(decision),
                        child: Text(_decisionLabel(decision)),
                      )
                    else if (decision == 'bind' || decision == 'switch')
                      FilledButton(
                        key: Key('scope-decision-btn-$decision'),
                        onPressed: _submitting
                            ? null
                            : () => _handleTap(decision),
                        child: Text(_decisionLabel(decision)),
                      )
                    else
                      FilledButton.tonal(
                        key: Key('scope-decision-btn-$decision'),
                        onPressed: _submitting
                            ? null
                            : () => _handleTap(decision),
                        child: Text(_decisionLabel(decision)),
                      ),
                ],
              ),
          ],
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
