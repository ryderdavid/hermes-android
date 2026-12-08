/// Route facts the model inventory (`model.options`) carries per provider
/// row, for the chat model sheet (openspec gemini-chat-routes,
/// `chat-model-sheet` delta): billing labels, rows that cannot be used yet
/// and their reasons, and a metered route's budget.
library;

import 'package:flutter/foundation.dart';

import '../models/gemini_routes.dart';
import 'model_picker_filter.dart';

/// One provider row's route facts. Rows without any report none.
@immutable
class ModelRouteInfo {
  const ModelRouteInfo({this.labels = const [], this.budget});

  final List<RouteLabel> labels;

  /// This month's estimate against the budget, for a metered route.
  final GeminiBudget? budget;

  bool get isEmpty => labels.isEmpty && budget == null;
}

/// Provider slug → its route facts, for the rows that report any.
Map<String, ModelRouteInfo> parseModelRoutes(Map<String, dynamic> options) {
  final providers = options['providers'];
  if (providers is! List) return const {};
  final routes = <String, ModelRouteInfo>{};
  for (final row in providers) {
    if (row is! Map) continue;
    final slug = (row['slug'] ?? row['id'])?.toString().trim() ?? '';
    if (slug.isEmpty) continue;
    final info = ModelRouteInfo(
      labels: RouteLabel.parseAll(row['route_labels']),
      budget: GeminiBudget.fromJson(row['budget']),
    );
    if (!info.isEmpty) routes[slug] = info;
  }
  return routes;
}

/// Why [model] under the provider [row] cannot be used yet, or null.
///
/// A row reported `available: false` makes every model unavailable with the
/// row's reason; otherwise a model with its own entry in
/// `unavailable_model_reasons` is. A bare `unavailable_models` list without
/// reasons (the Nous free tier's paid models) is not read here, so those
/// rows keep their present behaviour.
String? modelUnavailableReason(Map row, String model) {
  final reasons = row['unavailable_model_reasons'];
  if (reasons is Map) {
    final reason = reasons[model]?.toString().trim() ?? '';
    if (reason.isNotEmpty) return reason;
  }
  if (row['available'] == false) {
    final reason = row['unavailable_reason']?.toString().trim() ?? '';
    return reason.isEmpty ? '' : reason;
  }
  return null;
}

/// The display name the row ships for [model] in `model_names`, or null.
String? modelDisplayName(Map row, String model) {
  final names = row['model_names'];
  if (names is! Map) return null;
  final name = names[model]?.toString().trim() ?? '';
  return name.isEmpty || name == model ? null : name;
}

/// Every model the inventory lists, with the display names and the reasons
/// a model cannot be used yet that its provider row ships.
List<ModelChoice> parseModelChoices(Map<String, dynamic> options) {
  final providers = options['providers'];
  if (providers is! List) return const [];
  final choices = <ModelChoice>[];
  for (final rawProvider in providers) {
    if (rawProvider is! Map) continue;
    final provider =
        (rawProvider['slug'] ?? rawProvider['id'])?.toString().trim() ?? '';
    final models = rawProvider['models'];
    if (provider.isEmpty || models is! List) continue;
    final providerLabel = rawProvider['name']?.toString().trim();
    for (final rawModel in models) {
      final model = rawModel is String
          ? rawModel.trim()
          : rawModel is Map
          ? (rawModel['id'] ?? rawModel['model'] ?? rawModel['name'])
                    ?.toString()
                    .trim() ??
                ''
          : '';
      final displayName = rawModel is Map
          ? (rawModel['display_name'] ?? rawModel['label'])?.toString().trim()
          : modelDisplayName(rawProvider, model);
      if (model.isNotEmpty) {
        choices.add(
          ModelChoice(
            provider: provider,
            model: model,
            displayName: displayName == model ? null : displayName,
            providerLabel: providerLabel == provider ? null : providerLabel,
            unavailableReason: modelUnavailableReason(rawProvider, model),
          ),
        );
      }
    }
  }
  return choices;
}
