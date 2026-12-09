import 'package:a2ui_core/a2ui_core.dart' show ComponentNode, NodeAction;
import 'package:a2ui_flutter/a2ui_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../../theme/hermes_theme.dart';
import 'hermes_data_components.dart' show HermesLimits;
import 'hermes_support.dart';
import 'hermes_surface_scope.dart';

/// The action closure of one list item, or `null` when it has none or the
/// card cannot send actions right now.
VoidCallback? _itemAction(BuildContext context, Object? action) {
  if (action is! NodeAction || !HermesSurfaceScope.actionsEnabledOf(context)) {
    return null;
  }
  return () => action();
}

class _RecommendedBadge extends StatelessWidget {
  const _RecommendedBadge();

  static const _padding = EdgeInsets.symmetric(horizontal: 8, vertical: 2);

  static TextStyle? _style(BuildContext context) {
    final theme = Theme.of(context);
    return theme.textTheme.labelSmall?.copyWith(
      color: theme.colorScheme.onPrimaryContainer,
      fontWeight: FontWeight.w600,
    );
  }

  /// The width the badge takes on one line, at the current text size.
  static double widthIn(BuildContext context) {
    final painter = TextPainter(
      text: TextSpan(
        text: context.l10n.surface_recommended,
        style: _style(context),
      ),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final width = painter.width + _padding.horizontal;
    painter.dispose();
    return width;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      key: const Key('surface-recommended'),
      padding: _padding,
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(context.l10n.surface_recommended, style: _style(context)),
    );
  }
}

// ── OptionCompare ───────────────────────────────────────────────────────

class _Option {
  _Option(Map<String, Object?> raw)
    : id = '${raw['id'] ?? ''}',
      title = '${raw['title'] ?? ''}',
      summary = hermesText(raw['summary']),
      recommended = raw['recommended'] == true,
      action = raw['action'],
      points = [
        for (final point in hermesObjects(
          raw['points'],
          limit: HermesLimits.comparePoints,
        ))
          (
            label: '${point['label'] ?? ''}',
            value: hermesText(point['value']) ?? '',
            tone: HermesTone.parse(point['tone']),
          ),
      ];

  final String id;
  final String title;
  final String? summary;
  final bool recommended;
  final Object? action;
  final List<({String label, String value, HermesTone tone})> points;
}

/// Two to four alternatives. Side by side when each gets at least 150dp, in
/// one grid so the same criterion sits on the same line in every option;
/// stacked, one panel per option, when the card is narrower.
Widget buildHermesOptionCompare(
  BuildContext context,
  ComponentNode<ComponentImplementation> node,
  ComponentProps props,
  ChildWidgetBuilder buildChild,
) {
  // The actions inside list items are closures, which hermesPlain keeps.
  final options = [
    for (final raw in hermesObjects(
      props['options'],
      limit: HermesLimits.compareOptions,
    ))
      _Option(raw),
  ];
  if (options.isEmpty) return const SizedBox.shrink();
  return LayoutBuilder(
    builder: (context, constraints) {
      final sideBySide =
          constraints.hasBoundedWidth &&
          constraints.maxWidth / options.length >= 150;
      return sideBySide
          ? _CompareGrid(options: options)
          : _CompareStack(options: options);
    },
  );
}

String _spokenOption(AppLocalizations l10n, _Option option) => [
  option.title,
  if (option.recommended) l10n.surface_recommended,
  ?option.summary,
  for (final point in option.points) '${point.label}: ${point.value}',
].join('. ');

class _OptionHeader extends StatelessWidget {
  const _OptionHeader(this.option);
  final _Option option;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          spacing: HermesSpacing.sm,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              option.title,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            if (option.recommended) const _RecommendedBadge(),
          ],
        ),
        if (option.summary case final summary?)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              summary,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
      ],
    );
  }
}

class _PointValue extends StatelessWidget {
  const _PointValue({
    required this.label,
    required this.value,
    required this.tone,
  });
  final String label;
  final String value;
  final HermesTone tone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (tone.icon case final icon?)
              Padding(
                padding: const EdgeInsets.only(right: 4),
                child: Icon(icon, size: 14, color: tone.accent(context)),
              ),
            Flexible(child: Text(value, style: theme.textTheme.bodyMedium)),
          ],
        ),
      ],
    );
  }
}

class _ChooseButton extends StatelessWidget {
  const _ChooseButton(this.option);
  final _Option option;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final onPressed = _itemAction(context, option.action);
    final label = Text(l10n.surface_choose);
    return Semantics(
      label: l10n.surface_a11y_choose(option.title),
      button: true,
      excludeSemantics: true,
      enabled: onPressed != null,
      onTap: onPressed,
      child: option.recommended
          ? FilledButton(
              key: Key('surface-choose-${option.id}'),
              onPressed: onPressed,
              child: label,
            )
          : OutlinedButton(
              key: Key('surface-choose-${option.id}'),
              onPressed: onPressed,
              child: label,
            ),
    );
  }
}

class _CompareGrid extends StatelessWidget {
  const _CompareGrid({required this.options});
  final List<_Option> options;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    // The criteria, in the order first met.
    final labels = <String>[];
    for (final option in options) {
      for (final point in option.points) {
        if (!labels.contains(point.label)) labels.add(point.label);
      }
    }
    final anyAction = options.any((option) => option.action is NodeAction);
    Widget cell(Widget child, int column) => Padding(
      padding: EdgeInsets.only(
        left: column == 0 ? 0 : HermesSpacing.sm,
        right: column == options.length - 1 ? 0 : HermesSpacing.sm,
        top: HermesSpacing.sm,
        bottom: HermesSpacing.sm,
      ),
      child: child,
    );
    return Table(
      key: const Key('surface-compare-grid'),
      defaultVerticalAlignment: TableCellVerticalAlignment.top,
      border: TableBorder(
        horizontalInside: BorderSide(color: theme.colorScheme.outlineVariant),
        verticalInside: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      children: [
        TableRow(
          children: [
            for (final (column, option) in options.indexed)
              cell(
                Semantics(
                  container: true,
                  label: _spokenOption(l10n, option),
                  child: ExcludeSemantics(child: _OptionHeader(option)),
                ),
                column,
              ),
          ],
        ),
        for (final label in labels)
          TableRow(
            children: [
              for (final (column, option) in options.indexed)
                cell(
                  ExcludeSemantics(
                    child: switch (option.points
                        .where((point) => point.label == label)
                        .firstOrNull) {
                      final point? => _PointValue(
                        label: point.label,
                        value: point.value,
                        tone: point.tone,
                      ),
                      null => _PointValue(
                        label: label,
                        value: '—',
                        tone: HermesTone.neutral,
                      ),
                    },
                  ),
                  column,
                ),
            ],
          ),
        if (anyAction)
          TableRow(
            children: [
              for (final (column, option) in options.indexed)
                cell(
                  option.action is NodeAction
                      ? Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: _ChooseButton(option),
                        )
                      : const SizedBox.shrink(),
                  column,
                ),
            ],
          ),
      ],
    );
  }
}

class _CompareStack extends StatelessWidget {
  const _CompareStack({required this.options});
  final List<_Option> options;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    return Column(
      key: const Key('surface-compare-stack'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (index, option) in options.indexed)
          Padding(
            padding: EdgeInsets.only(top: index == 0 ? 0 : HermesSpacing.sm),
            child: Container(
              padding: const EdgeInsets.all(HermesSpacing.md),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(HermesRadius.md),
                border: option.recommended
                    ? Border.all(color: theme.colorScheme.primary, width: 1.5)
                    : null,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Semantics(
                    container: true,
                    label: _spokenOption(l10n, option),
                    child: ExcludeSemantics(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _OptionHeader(option),
                          for (final point in option.points)
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    flex: 2,
                                    child: Text(
                                      point.label,
                                      style: theme.textTheme.bodyMedium
                                          ?.copyWith(
                                            color: theme
                                                .colorScheme
                                                .onSurfaceVariant,
                                          ),
                                    ),
                                  ),
                                  if (point.tone.icon case final icon?)
                                    Padding(
                                      padding: const EdgeInsets.only(
                                        right: 4,
                                        top: 2,
                                      ),
                                      child: Icon(
                                        icon,
                                        size: 14,
                                        color: point.tone.accent(context),
                                      ),
                                    ),
                                  Expanded(
                                    flex: 3,
                                    child: Text(
                                      point.value,
                                      style: theme.textTheme.bodyMedium,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  if (option.action is NodeAction)
                    Padding(
                      padding: const EdgeInsets.only(top: HermesSpacing.sm),
                      child: Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: _ChooseButton(option),
                      ),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

// ── DecisionCard ────────────────────────────────────────────────────────

/// One question with two to five answers as buttons. The recommended one is
/// the filled button and carries a badge; a `bad` choice is in the error
/// colours.
Widget buildHermesDecisionCard(
  BuildContext context,
  ComponentNode<ComponentImplementation> node,
  ComponentProps props,
  ChildWidgetBuilder buildChild,
) {
  final theme = Theme.of(context);
  final scheme = theme.colorScheme;
  final l10n = context.l10n;
  final question = props.string('question') ?? '';
  final background = hermesText(props['context']);
  final recommendation = props.string('recommendation');
  final choices = hermesObjects(
    props['choices'],
    limit: HermesLimits.decisionChoices,
  );
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: [
      Semantics(
        header: true,
        child: Text(
          question,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      if (background != null)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            background,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
      const SizedBox(height: HermesSpacing.sm),
      for (final choice in choices)
        Builder(
          builder: (context) {
            final id = '${choice['id'] ?? ''}';
            final label = '${choice['label'] ?? ''}';
            final detail = hermesText(choice['detail']);
            final tone = HermesTone.parse(choice['tone']);
            final recommended = id.isNotEmpty && id == recommendation;
            final onPressed = _itemAction(context, choice['action']);
            final bad = tone == HermesTone.bad;
            final content = Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  // The badge sits at the end of the row while it takes at
                  // most part of it; with large text it moves under the
                  // label, whole, instead of pushing past the button's edge
                  // or breaking its word.
                  final under =
                      recommended &&
                      constraints.maxWidth.isFinite &&
                      _RecommendedBadge.widthIn(context) >
                          constraints.maxWidth * 0.45;
                  return Row(
                    children: [
                      if (tone.icon case final icon? when !bad && !recommended)
                        Padding(
                          padding: const EdgeInsets.only(
                            right: HermesSpacing.sm,
                          ),
                          child: Icon(
                            icon,
                            size: 18,
                            color: tone.accent(context),
                          ),
                        ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(label, style: theme.textTheme.labelLarge),
                            if (detail != null)
                              Text(detail, style: theme.textTheme.bodySmall),
                            if (under)
                              const Padding(
                                padding: EdgeInsets.only(top: 4),
                                child: _RecommendedBadge(),
                              ),
                          ],
                        ),
                      ),
                      if (recommended && !under) ...[
                        const SizedBox(width: HermesSpacing.sm),
                        const _RecommendedBadge(),
                      ],
                    ],
                  );
                },
              ),
            );
            const shape = RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(HermesRadius.md)),
            );
            const padding = EdgeInsets.symmetric(
              horizontal: HermesSpacing.lg,
              vertical: 4,
            );
            final button = recommended
                ? FilledButton.tonal(
                    key: Key('surface-decision-$id'),
                    onPressed: onPressed,
                    style: FilledButton.styleFrom(
                      shape: shape,
                      padding: padding,
                      minimumSize: const Size.fromHeight(52),
                    ),
                    child: content,
                  )
                : OutlinedButton(
                    key: Key('surface-decision-$id'),
                    onPressed: onPressed,
                    style: OutlinedButton.styleFrom(
                      shape: shape,
                      padding: padding,
                      minimumSize: const Size.fromHeight(52),
                      foregroundColor: bad ? scheme.error : scheme.onSurface,
                      side: bad ? BorderSide(color: scheme.error) : null,
                    ),
                    child: content,
                  );
            return Padding(
              padding: const EdgeInsets.only(top: HermesSpacing.sm),
              child: Semantics(
                label: [
                  label,
                  if (recommended) l10n.surface_recommended,
                  ?detail,
                ].join(', '),
                button: true,
                enabled: onPressed != null,
                excludeSemantics: true,
                onTap: onPressed,
                child: button,
              ),
            );
          },
        ),
    ],
  );
}
