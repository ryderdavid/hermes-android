import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../theme/hermes_theme.dart';
import '../utils/thread_display_items.dart';
import 'thread_markdown.dart';

/// An update or question a worker sent its parent chat, in the worker
/// transcript: the worker's own words as prose, ahead of the compact tool
/// rows around it (hmy-al2t). The text is selectable in place; the info
/// button opens the call's details, as its tool row did.
class ThreadCheckpointCard extends StatelessWidget {
  const ThreadCheckpointCard({
    required this.item,
    required this.onShowDetails,
    super.key,
  });

  final ThreadCheckpointItem item;
  final VoidCallback onShowDetails;

  static const textKey = Key('thread-checkpoint-text');
  static const detailsKey = Key('thread-checkpoint-details');

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = HermesTokens.of(context);
    final label = item.question
        ? l10n.thread_checkpoint_question
        : l10n.thread_checkpoint_update;
    final text = item.truncated ? '${item.text}…' : item.text;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Material(
        color: scheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(HermesRadius.lg),
        ),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(12, 4, 4, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Icon(
                    item.question
                        ? Icons.help_outline_rounded
                        : Icons.campaign_outlined,
                    size: 20,
                    color: item.question ? tokens.warning : scheme.primary,
                  ),
                  const SizedBox(width: HermesSpacing.md),
                  Expanded(
                    child: Text(
                      label,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: scheme.onSurface,
                      ),
                    ),
                  ),
                  IconButton(
                    key: detailsKey,
                    tooltip: l10n.activity_show_details,
                    onPressed: onShowDetails,
                    icon: Icon(
                      Icons.info_outline_rounded,
                      size: 20,
                      color: tokens.muted,
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsetsDirectional.only(
                  start: 20 + HermesSpacing.md,
                  end: 12,
                ),
                child: SelectionArea(
                  child: KeyedSubtree(
                    key: textKey,
                    child: ThreadMarkdown(data: text, color: scheme.onSurface),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
