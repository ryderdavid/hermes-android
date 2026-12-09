import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../l10n/l10n.dart';
import '../models/gemini_routes.dart';
import '../theme/hermes_theme.dart';

/// The label's text: it carries the meaning; colour is the second cue.
String routeLabelText(AppLocalizations l10n, RouteLabel label) =>
    switch (label) {
      RouteLabel.subscription => l10n.route_label_subscription,
      RouteLabel.metered => l10n.route_label_metered,
      RouteLabel.experimental => l10n.route_label_experimental,
    };

/// `(fill, ink, outline)` per label (gemini-chat-routes design,
/// "Material Expressive conformance"): Subscription on secondaryContainer,
/// Metered on tertiaryContainer, Experimental on surfaceContainerHigh with an
/// outline.
(Color, Color, Color?) routeLabelColors(ColorScheme scheme, RouteLabel label) =>
    switch (label) {
      RouteLabel.subscription => (
        scheme.secondaryContainer,
        scheme.onSecondaryContainer,
        null,
      ),
      RouteLabel.metered => (
        scheme.tertiaryContainer,
        scheme.onTertiaryContainer,
        null,
      ),
      RouteLabel.experimental => (
        scheme.surfaceContainerHigh,
        scheme.onSurfaceVariant,
        scheme.outline,
      ),
    };

/// A route's billing label: a non-interactive M3 chip on the Gemini page.
/// [dense] draws the same label as a small pill for the model sheet's sticky
/// provider header, which is 40 dp tall and has no room for a 32 dp chip
/// (a recorded deviation in the gemini-chat-routes design).
class RouteLabelChip extends StatelessWidget {
  const RouteLabelChip({required this.label, this.dense = false, super.key});

  final RouteLabel label;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (fill, ink, outline) = routeLabelColors(theme.colorScheme, label);
    final text = routeLabelText(context.l10n, label);
    if (dense) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(HermesRadius.sm),
          border: outline == null ? null : Border.all(color: outline),
        ),
        child: Text(
          text,
          style: theme.textTheme.labelSmall?.copyWith(
            color: ink,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
    }
    // Flutter's base Chip is the non-interactive one (no ink, no focus).
    return Chip(
      label: Text(text),
      labelStyle: theme.textTheme.labelLarge?.copyWith(color: ink),
      backgroundColor: fill,
      side: outline == null ? BorderSide.none : BorderSide(color: outline),
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
  }
}

/// A row of [labels], or nothing.
class RouteLabelRow extends StatelessWidget {
  const RouteLabelRow({required this.labels, this.dense = false, super.key});

  final List<RouteLabel> labels;
  final bool dense;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: dense ? 4 : HermesSpacing.sm,
    runSpacing: 4,
    children: [
      for (final label in labels) RouteLabelChip(label: label, dense: dense),
    ],
  );
}

/// Dollars in the reader's locale ("$32.00" in English).
String formatUsd(BuildContext context, double value) =>
    NumberFormat.simpleCurrency(
      locale: Localizations.localeOf(context).toString(),
      name: 'USD',
    ).format(value);

/// The gateway's reason a route or model cannot be used, in the reader's
/// language when it is one of the fixed reasons; any other text as sent.
String localizedRouteReason(AppLocalizations l10n, String reason) {
  final text = reason.trim();
  return switch (text) {
    'Turn on the Gemini API in Settings' => l10n.route_reason_turn_on_gemini,
    "Link the Gemini API key's 1Password reference in Settings" =>
      l10n.route_reason_link_key,
    'The Gemini API key from 1Password was refused' => l10n.gemini_key_refused,
    'Cannot reach 1Password Connect' => l10n.gemini_key_unreachable,
    'The Gemini API does not list this model' => l10n.route_reason_not_listed,
    'Install Antigravity CLI on the Mac' => l10n.gemini_install_instruction,
    'Antigravity is not signed in. Run `agy` once on the Mac to sign in.' =>
      l10n.route_reason_not_signed_in,
    _ => text,
  };
}

/// Which colour role the budget meter uses (GR15): primary, tertiary from
/// 80%, error once the month's budget is reached.
enum BudgetLevel { normal, warning, reached }

BudgetLevel budgetLevel(GeminiBudget budget) => budget.stopped
    ? BudgetLevel.reached
    : budget.warning
    ? BudgetLevel.warning
    : BudgetLevel.normal;

Color budgetIndicatorColor(ColorScheme scheme, BudgetLevel level) =>
    switch (level) {
      BudgetLevel.normal => HermesProgressRoles.linearIndicator(scheme),
      BudgetLevel.warning => scheme.tertiary,
      BudgetLevel.reached => scheme.error,
    };

/// This month's estimated Gemini API spend against the budget: an M3
/// Expressive determinate linear progress indicator with the numbers in text
/// beside it, so the colour change at 80% and 100% is never the only cue.
class GeminiBudgetMeter extends StatelessWidget {
  const GeminiBudgetMeter({required this.budget, super.key});

  final GeminiBudget budget;

  static const meterKey = Key('gemini-budget-meter');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final level = budgetLevel(budget);
    final spent = formatUsd(context, budget.spentUsd);
    final total = formatUsd(context, budget.monthlyUsd);
    final percent = (budget.fraction * 100).round();
    return Semantics(
      key: meterKey,
      container: true,
      label: l10n.gemini_budget_semantics(spent, total),
      value: '$percent%',
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Year-2024 geometry: 4 dp track, 4 dp gap, stop indicator
            // (MDC-Android Widget.Material3.LinearProgressIndicator
            // trackThickness, indicatorTrackGapSize); track colour from
            // LinearProgressIndicatorTokens.TrackColor.
            LinearProgressIndicator(
              value: budget.fraction,
              // ignore: deprecated_member_use
              year2023: false,
              color: budgetIndicatorColor(scheme, level),
              backgroundColor: HermesProgressRoles.linearTrack(scheme),
              stopIndicatorColor: budgetIndicatorColor(scheme, level),
            ),
            const SizedBox(height: HermesSpacing.sm),
            Text(
              l10n.gemini_budget_spent(spent, total),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurface,
              ),
            ),
            if (level == BudgetLevel.reached)
              Text(
                l10n.gemini_budget_reached,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: scheme.error,
                ),
              )
            else if (level == BudgetLevel.warning)
              Text(
                l10n.gemini_budget_warning(percent),
                style: theme.textTheme.labelLarge?.copyWith(
                  color: scheme.tertiary,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
