import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../models/gateway_insight.dart';
import '../theme/hermes_theme.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

/// A Hermes self-improvement review in the chat transcript (hmy-ksqj.7,
/// approved mock `improvement-row-v1`): one tinted line, `Improvement:` and
/// what the review changed, whose icon and text line up with the tool rows
/// around it. Tapping the line opens or closes the details in place.
///
/// Everything it says comes from the gateway's `review.summary` frame. A
/// gateway that describes the lesson sends a `headline` (the line) and an
/// `explanation` (one or two sentences in the details), grounded in the
/// applied change; the verified receipt then follows, secondary. Without
/// them the line is the receipt after the gateway's label, and the details
/// list each outcome the gateway joined with `" · "` and end with that
/// label. The gateway only reports successful memory and skill writes, so
/// the bubble adds no claims of its own. Opening it runs nothing.
///
/// The bubble keeps no state: the chat owns [expanded], so a bubble that
/// scrolls out of view and back keeps it.
class ImprovementBubble extends StatelessWidget {
  const ImprovementBubble({
    required this.notice,
    required this.expanded,
    required this.onToggle,
    super.key,
  });

  final GatewayNotice notice;
  final bool expanded;
  final VoidCallback onToggle;

  /// The leading glyph: Material's sparkles, the mock's improvement mark.
  static const IconData icon = HermesIcons.autoAwesome;

  /// The tappable line's minimum height (a full touch target).
  static const double lineMinHeight = 48;

  /// Inside padding before the icon. With [_outerInset] it puts the icon at
  /// the tool rows' 28dp inset.
  static const double _innerInset = 10;
  static const double _outerInset = 18;
  static const double _iconSize = 20;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = HermesTokens.of(context);
    // A gateway headline leads when there is one; otherwise the verified
    // receipt does, as on older gateways.
    final headline = notice.headline;
    final explanation = notice.explanation;
    final summary = (headline ?? notice.reviewSummary).replaceAll('\n', ' ');
    final label = notice.reviewLabel;
    final outcomes = notice.reviewOutcomes;
    // With a headline or explanation the receipt is secondary: the skill or
    // memory outcomes in small muted text under the explanation.
    final described = headline != null || explanation != null;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    final line = Semantics(
      container: true,
      button: true,
      expanded: expanded,
      excludeSemantics: true,
      label: '${l10n.improvement_label} $summary',
      onTapHint: expanded
          ? l10n.activity_hide_details
          : l10n.activity_show_details,
      onTap: onToggle,
      child: InkWell(
        onTap: onToggle,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: lineMinHeight),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: _innerInset),
            child: Row(
              mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
              children: [
                Icon(icon, size: _iconSize, color: scheme.primary),
                const SizedBox(width: HermesSpacing.md),
                Flexible(
                  fit: expanded ? FlexFit.tight : FlexFit.loose,
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: l10n.improvement_label,
                          style: TextStyle(
                            color: scheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        TextSpan(text: ' $summary'),
                      ],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurface,
                    ),
                  ),
                ),
                const SizedBox(width: HermesSpacing.sm),
                AnimatedRotation(
                  turns: expanded ? 0.5 : 0,
                  duration: reduceMotion
                      ? Duration.zero
                      : const Duration(milliseconds: 150),
                  child: Icon(
                    HermesIcons.expandMore,
                    size: 18,
                    color: tokens.muted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    final details = Padding(
      key: const ValueKey('improvement-details'),
      padding: const EdgeInsets.fromLTRB(
        _innerInset + _iconSize + HermesSpacing.md,
        0,
        HermesSpacing.lg,
        HermesSpacing.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (explanation != null)
            Padding(
              key: const ValueKey('improvement-explanation'),
              padding: const EdgeInsets.only(bottom: HermesSpacing.sm),
              child: Text(
                explanation,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurface,
                ),
              ),
            ),
          for (final outcome in outcomes)
            Padding(
              padding: EdgeInsets.only(
                bottom: described ? HermesSpacing.xs : HermesSpacing.sm,
              ),
              child: Text(
                outcome,
                style: described
                    ? theme.textTheme.bodySmall?.copyWith(color: tokens.muted)
                    : theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurface,
                      ),
              ),
            ),
          if (label != null)
            Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(color: tokens.muted),
            ),
        ],
      ),
    );

    final bubble = Material(
      color: scheme.surfaceContainerHigh,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(HermesRadius.lg),
      ),
      clipBehavior: Clip.antiAlias,
      child: expanded
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [line, details],
            )
          : line,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: _outerInset, vertical: 2),
      child: Align(alignment: AlignmentDirectional.centerStart, child: bubble),
    );
  }
}
