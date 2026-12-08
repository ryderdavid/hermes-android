/// Pure search, provider-filter and grouping logic for the chat model sheet.
///
/// Kept out of the widget so every rule (what a query matches, what a chip
/// counts, which rows a group holds) is unit-testable without a sheet.
library;

import 'package:flutter/foundation.dart';

/// One selectable model under one provider.
@immutable
class ModelChoice {
  const ModelChoice({
    required this.provider,
    required this.model,
    this.displayName,
    this.providerLabel,
    this.unavailableReason,
  });

  /// Provider slug, e.g. `openrouter`.
  final String provider;

  /// Model id as the gateway expects it, e.g. `anthropic/claude-opus-5.5`.
  final String model;

  /// Human name when the inventory ships one that differs from [model].
  final String? displayName;

  /// Human provider name when the inventory ships one.
  final String? providerLabel;

  /// Why the gateway says this model cannot be used yet (a route turned off,
  /// not signed in, not listed); null when it can. Such a row is shown
  /// disabled with the reason and cannot be chosen.
  final String? unavailableReason;

  bool get available => unavailableReason == null;

  /// What the row shows as its title.
  String get title {
    final name = displayName?.trim() ?? '';
    return name.isEmpty ? model : name;
  }

  /// What a provider header or chip shows.
  String get providerTitle {
    final label = providerLabel?.trim() ?? '';
    return label.isEmpty ? provider : label;
  }

  /// Identity of a row: the same model id can exist under several providers.
  String get key => '$provider|$model';

  bool sameAs(ModelChoice? other) =>
      other != null && other.provider == provider && other.model == model;

  @override
  bool operator ==(Object other) =>
      other is ModelChoice &&
      other.provider == provider &&
      other.model == model;

  @override
  int get hashCode => Object.hash(provider, model);

  @override
  String toString() => 'ModelChoice($provider, $model)';
}

/// A provider filter chip: [provider] null is "All".
@immutable
class ModelProviderFilter {
  const ModelProviderFilter({
    required this.provider,
    required this.label,
    required this.count,
  });

  final String? provider;
  final String label;

  /// Rows matching the current query under this provider.
  final int count;

  bool get isAll => provider == null;
}

/// One run of rows under a sticky header.
@immutable
class ModelGroup {
  const ModelGroup({
    required this.id,
    required this.title,
    required this.items,
    this.provider,
    this.pinned = false,
  });

  /// Stable id for keys: the provider slug, or [pinnedGroupId].
  final String id;
  final String title;

  /// Provider slug for provider groups; null for the pinned group.
  final String? provider;

  /// The "Recent & default" group at the top.
  final bool pinned;
  final List<ModelChoice> items;

  static const pinnedGroupId = '__recent_default__';
}

/// Everything the sheet draws for one query/filter state.
@immutable
class ModelPickerView {
  const ModelPickerView({
    required this.filters,
    required this.groups,
    required this.matchCount,
    required this.totalCount,
  });

  /// "All" first, then each provider present in the data, in data order.
  final List<ModelProviderFilter> filters;
  final List<ModelGroup> groups;

  /// Distinct rows matching the query and provider filter.
  final int matchCount;

  /// Every row in the inventory.
  final int totalCount;

  bool get isEmpty => matchCount == 0;
}

/// Whether [choice] matches every whitespace-separated token of [query],
/// case-insensitively, against its model id, display name and provider
/// (slug and label).
bool modelChoiceMatches(ModelChoice choice, String query) {
  final tokens = query
      .trim()
      .toLowerCase()
      .split(RegExp(r'\s+'))
      .where((token) => token.isNotEmpty);
  if (tokens.isEmpty) return true;
  final haystack = [
    choice.model,
    choice.displayName ?? '',
    choice.provider,
    choice.providerLabel ?? '',
  ].join('\n').toLowerCase();
  return tokens.every(haystack.contains);
}

/// Builds the sheet's chips and groups.
///
/// - Chips: "All" plus one per provider present in [choices]; counts reflect
///   [query] only (not the selected chip), so a chip shows what tapping it
///   would list. A chip with 0 stays in the list; the sheet disables it.
/// - Groups: one per provider with matches, in first-appearance order.
/// - With no query and no provider filter, rows in [recents] and the
///   [defaultChoice] form a pinned "Recent & default" group at the top and
///   leave their provider groups — but only when [recents] is non-empty: the
///   default alone is just badged in its provider group.
ModelPickerView buildModelPickerView({
  required List<ModelChoice> choices,
  String query = '',
  String? provider,
  ModelChoice? defaultChoice,
  List<ModelChoice> recents = const [],
  String allLabel = 'All',
  String pinnedLabel = 'Recent & default',
}) {
  final providerOrder = <String>[];
  final providerLabels = <String, String>{};
  for (final choice in choices) {
    if (!providerLabels.containsKey(choice.provider)) {
      providerOrder.add(choice.provider);
      providerLabels[choice.provider] = choice.providerTitle;
    }
  }

  final queryMatches = choices
      .where((choice) => modelChoiceMatches(choice, query))
      .toList(growable: false);
  final countByProvider = <String, int>{};
  for (final choice in queryMatches) {
    countByProvider.update(choice.provider, (n) => n + 1, ifAbsent: () => 1);
  }
  final filters = <ModelProviderFilter>[
    ModelProviderFilter(
      provider: null,
      label: allLabel,
      count: queryMatches.length,
    ),
    for (final slug in providerOrder)
      ModelProviderFilter(
        provider: slug,
        label: providerLabels[slug]!,
        count: countByProvider[slug] ?? 0,
      ),
  ];

  final activeProvider =
      provider != null && providerLabels.containsKey(provider)
      ? provider
      : null;
  final matches = activeProvider == null
      ? queryMatches
      : queryMatches
            .where((choice) => choice.provider == activeProvider)
            .toList(growable: false);

  final groups = <ModelGroup>[];
  final pinnedKeys = <String>{};
  final unfiltered = query.trim().isEmpty && activeProvider == null;
  if (unfiltered && recents.isNotEmpty) {
    final pinned = <ModelChoice>[];
    void pin(ModelChoice? wanted) {
      if (wanted == null) return;
      for (final choice in choices) {
        if (choice.sameAs(wanted) && pinnedKeys.add(choice.key)) {
          pinned.add(choice);
          return;
        }
      }
    }

    recents.forEach(pin);
    pin(defaultChoice);
    if (pinned.isNotEmpty) {
      groups.add(
        ModelGroup(
          id: ModelGroup.pinnedGroupId,
          title: pinnedLabel,
          items: List.unmodifiable(pinned),
          pinned: true,
        ),
      );
    }
  }

  for (final slug in providerOrder) {
    final items = matches
        .where(
          (choice) =>
              choice.provider == slug && !pinnedKeys.contains(choice.key),
        )
        .toList(growable: false);
    if (items.isEmpty) continue;
    groups.add(
      ModelGroup(
        id: slug,
        title: providerLabels[slug]!,
        provider: slug,
        items: items,
      ),
    );
  }

  return ModelPickerView(
    filters: List.unmodifiable(filters),
    groups: List.unmodifiable(groups),
    matchCount: matches.length,
    totalCount: choices.length,
  );
}
