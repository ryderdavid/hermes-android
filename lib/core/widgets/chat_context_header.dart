import 'package:flutter/material.dart';

import '../theme/hermes_theme.dart';

import 'package:hermes_android/core/l10n/l10n.dart';

/// Transport state shown in the sticky chat context header.
enum ChatConnectionStatus {
  connecting('connecting'),
  connected('connected'),
  reconnecting('reconnecting'),
  offline('offline');

  final String label;
  const ChatConnectionStatus(this.label);
}

/// Sticky context row under the chat title.
///
/// Keeps the four decisions that affect a turn visible while messages scroll:
/// Project, effective model, reasoning effort, and connection state. It is
/// deliberately horizontally scrollable instead of wrapping into the chat,
/// so large text and narrow phones never clip or grow the AppBar unpredictably.
class ChatContextHeader extends StatelessWidget {
  final String? projectName;
  final String model;
  final String reasoningEffort;
  final String connectionLabel;
  final ChatConnectionStatus connectionStatus;
  final Widget? threadsPill;

  const ChatContextHeader({
    required this.model,
    required this.reasoningEffort,
    required this.connectionLabel,
    required this.connectionStatus,
    this.projectName,
    this.threadsPill,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final project = projectName?.trim();

    // Same surface as the app bar so the strip reads as part of it; the pills
    // carry the tone.
    return Material(
      color: Theme.of(context).colorScheme.surface,
      child: SizedBox(
        height: 48,
        width: double.infinity,
        child: LayoutBuilder(
          builder: (context, constraints) => Row(
            children: [
              Expanded(child: _buildFacts(context, project)),
              if (threadsPill case final pill?)
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: constraints.maxWidth / 2,
                  ),
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(
                      end: HermesSpacing.md,
                    ),
                    child: pill,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFacts(BuildContext context, String? project) =>
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: HermesSpacing.md,
          vertical: HermesSpacing.xs,
        ),
        child: Row(
          children: [
            _ContextChip(
              icon: Icons.folder_outlined,
              label: project == null || project.isEmpty
                  ? context.l10n.unassigned
                  : project,
            ),
            const SizedBox(width: HermesSpacing.sm),
            _ContextChip(icon: Icons.smart_toy_outlined, label: model),
            const SizedBox(width: HermesSpacing.sm),
            _ContextChip(
              icon: Icons.psychology_outlined,
              label: _reasoningLabel(context, reasoningEffort),
            ),
            const SizedBox(width: HermesSpacing.sm),
            Semantics(
              label: context.l10n.connection_status_label(
                connectionLabel,
                connectionStatus.label,
              ),
              container: true,
              child: ExcludeSemantics(
                child: _ContextChip(
                  icon: Icons.circle,
                  iconColor: _connectionColor(context),
                  label: connectionLabel,
                ),
              ),
            ),
          ],
        ),
      );

  Color _connectionColor(BuildContext context) {
    final tokens = HermesTokens.of(context);
    return switch (connectionStatus) {
      ChatConnectionStatus.connected => tokens.success,
      ChatConnectionStatus.connecting ||
      ChatConnectionStatus.reconnecting => tokens.warning,
      ChatConnectionStatus.offline => tokens.danger,
    };
  }

  String _reasoningLabel(BuildContext context, String value) {
    final normalized = value.trim().toLowerCase();
    return switch (normalized) {
      '' || 'none' => context.l10n.reasoning_off,
      'minimal' => context.l10n.reasoning_minimal,
      'low' => context.l10n.reasoning_low,
      'medium' => context.l10n.reasoning_medium,
      'high' => context.l10n.reasoning_high,
      'xhigh' => context.l10n.extra_high,
      'max' => context.l10n.reasoning_max,
      'ultra' => context.l10n.reasoning_ultra,
      _ => value,
    };
  }
}

class _ContextChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? iconColor;

  const _ContextChip({required this.icon, required this.label, this.iconColor});

  @override
  Widget build(BuildContext context) {
    final tokens = HermesTokens.of(context);
    return Container(
      constraints: const BoxConstraints(maxWidth: 220),
      padding: const EdgeInsets.symmetric(
        horizontal: HermesSpacing.md,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(HermesRadius.xxl),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: iconColor ?? tokens.muted),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: tokens.typography.label.copyWith(color: tokens.onSurface),
            ),
          ),
        ],
      ),
    );
  }
}
