/// The two Gemini routes as the gateway reports them (`gemini.routes.get`,
/// mirrored at `GET /api/gemini/routes`; openspec gemini-chat-routes GR19).
///
/// Route A is Antigravity on the owner's subscription; route B is the metered
/// Gemini API. No field here ever holds the Gemini API key: the gateway sends
/// only the 1Password reference (`op://…`).
library;

import 'package:flutter/foundation.dart';

/// A billing label on a route (design GR20): text first, colour second.
enum RouteLabel {
  subscription,
  metered,
  experimental;

  static RouteLabel? parse(Object? raw) => switch (raw?.toString().trim()) {
    'subscription' => RouteLabel.subscription,
    'metered' => RouteLabel.metered,
    'experimental' => RouteLabel.experimental,
    _ => null,
  };

  static List<RouteLabel> parseAll(Object? raw) => [
    if (raw is List)
      for (final item in raw) ?RouteLabel.parse(item),
  ];
}

/// What route B does when the month's estimate reaches the budget.
enum GeminiAtLimit { stop, fallback }

/// Whether the gateway could read the key through 1Password and Google took it.
enum GeminiKeyState {
  works,
  refused,
  unreachable,
  unknown;

  static GeminiKeyState parse(Object? raw) => switch (raw?.toString()) {
    'works' => GeminiKeyState.works,
    'refused' => GeminiKeyState.refused,
    'unreachable' => GeminiKeyState.unreachable,
    _ => GeminiKeyState.unknown,
  };
}

/// Where route B may run (GR13a). Defaults: chats on, delegated tasks and
/// background tasks off.
@immutable
class GeminiAllow {
  const GeminiAllow({
    this.chat = true,
    this.delegation = false,
    this.background = false,
  });

  final bool chat;
  final bool delegation;
  final bool background;

  factory GeminiAllow.fromJson(Object? raw) {
    final map = raw is Map ? raw : const {};
    return GeminiAllow(
      chat: map['chat'] is bool ? map['chat'] as bool : true,
      delegation: map['delegation'] == true,
      background: map['background'] == true,
    );
  }
}

/// This calendar month's estimated spend against the budget, as a picker row
/// or the Settings page reports it. Hermes' estimate, not Google's bill.
@immutable
class GeminiBudget {
  const GeminiBudget({
    required this.spentUsd,
    required this.monthlyUsd,
    this.stopped = false,
    this.warning = false,
    this.calls = 0,
    this.inputTokens = 0,
    this.cachedTokens = 0,
    this.outputTokens = 0,
    this.thinkingTokens = 0,
    this.atLimit = GeminiAtLimit.stop,
    this.fallbackProvider = '',
    this.fallbackModel = '',
  });

  final double spentUsd;
  final double monthlyUsd;
  final bool stopped;
  final bool warning;
  final int calls;
  final int inputTokens;
  final int cachedTokens;
  final int outputTokens;
  final int thinkingTokens;
  final GeminiAtLimit atLimit;
  final String fallbackProvider;
  final String fallbackModel;

  /// Spent over budget, clamped to 0–1 for the meter. A budget of 0 is full.
  double get fraction =>
      monthlyUsd <= 0 ? 1 : (spentUsd / monthlyUsd).clamp(0.0, 1.0);

  /// Tokens of every kind this month.
  int get totalTokens =>
      inputTokens + cachedTokens + outputTokens + thinkingTokens;

  static GeminiBudget? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final spent = _number(raw['spent_usd']);
    final monthly = _number(raw['monthly_usd']);
    if (spent == null || monthly == null) return null;
    final fraction = monthly <= 0 ? 1.0 : spent / monthly;
    return GeminiBudget(
      spentUsd: spent,
      monthlyUsd: monthly,
      // The gateway's own verdicts win; derived from the numbers otherwise.
      stopped: raw['stopped'] is bool
          ? raw['stopped'] as bool
          : spent >= monthly,
      warning: raw['warning'] is bool
          ? raw['warning'] as bool
          : fraction >= 0.8,
      calls: _int(raw['calls']),
      inputTokens: _int(raw['input_tokens']),
      cachedTokens: _int(raw['cached_tokens']),
      outputTokens: _int(raw['output_tokens']),
      thinkingTokens: _int(raw['thinking_tokens']),
      atLimit: raw['at_limit'] == 'fallback'
          ? GeminiAtLimit.fallback
          : GeminiAtLimit.stop,
      fallbackProvider: raw['fallback_provider']?.toString() ?? '',
      fallbackModel: raw['fallback_model']?.toString() ?? '',
    );
  }
}

/// Route A: Antigravity through the signed-in `agy` CLI.
@immutable
class AntigravityRoute {
  const AntigravityRoute({
    this.labels = const [RouteLabel.subscription, RouteLabel.experimental],
    this.found = false,
    this.version,
    this.error,
    this.signedIn,
    this.models = const [],
    this.defaultModel = '',
    this.idleTimeoutSeconds = 1800,
  });

  final List<RouteLabel> labels;
  final bool found;
  final String? version;
  final String? error;

  /// Null until the gateway has learned it from a start-up or a probe.
  final bool? signedIn;
  final List<String> models;

  /// Empty: Antigravity's own current model.
  final String defaultModel;
  final int idleTimeoutSeconds;

  factory AntigravityRoute.fromJson(Object? raw) {
    final map = raw is Map ? raw : const {};
    final labels = RouteLabel.parseAll(map['labels']);
    return AntigravityRoute(
      labels: labels.isEmpty
          ? const [RouteLabel.subscription, RouteLabel.experimental]
          : labels,
      found: map['found'] == true,
      version: map['version']?.toString(),
      error: map['error']?.toString(),
      signedIn: map['signed_in'] is bool ? map['signed_in'] as bool : null,
      models: _strings(map['models']),
      defaultModel: map['default_model']?.toString() ?? '',
      idleTimeoutSeconds: _int(map['idle_timeout_seconds'], 1800),
    );
  }
}

/// Route B: the metered Gemini API.
@immutable
class GeminiApiRoute {
  const GeminiApiRoute({
    this.labels = const [RouteLabel.metered],
    this.enabled = false,
    this.available = false,
    this.unavailableReason,
    this.keyRefSet = false,
    this.keyRef = '',
    this.keyState = GeminiKeyState.unknown,
    this.models = const [],
    this.listedModels,
    this.defaultModel = '',
    this.allow = const GeminiAllow(),
    this.budget,
  });

  final List<RouteLabel> labels;
  final bool enabled;
  final bool available;
  final String? unavailableReason;
  final bool keyRefSet;

  /// The 1Password reference (`op://vault/item/field`), never the key.
  final String keyRef;
  final GeminiKeyState keyState;
  final List<String> models;

  /// The route's ids the API listed at the last key test; null before one.
  final List<String>? listedModels;
  final String defaultModel;
  final GeminiAllow allow;
  final GeminiBudget? budget;

  factory GeminiApiRoute.fromJson(Object? raw) {
    final map = raw is Map ? raw : const {};
    final labels = RouteLabel.parseAll(map['labels']);
    return GeminiApiRoute(
      labels: labels.isEmpty ? const [RouteLabel.metered] : labels,
      enabled: map['enabled'] == true,
      available: map['available'] == true,
      unavailableReason: map['unavailable_reason']?.toString(),
      keyRefSet: map['key_ref_set'] == true,
      keyRef: map['key_ref']?.toString() ?? '',
      keyState: GeminiKeyState.parse(map['key_state']),
      models: _strings(map['models']),
      listedModels: map['listed_models'] is List
          ? _strings(map['listed_models'])
          : null,
      defaultModel: map['default_model']?.toString() ?? '',
      allow: GeminiAllow.fromJson(map['allow']),
      budget: GeminiBudget.fromJson(map['budget']),
    );
  }
}

/// `gemini.routes.get`: both routes.
@immutable
class GeminiRoutes {
  const GeminiRoutes({required this.antigravity, required this.geminiApi});

  final AntigravityRoute antigravity;
  final GeminiApiRoute geminiApi;

  factory GeminiRoutes.fromJson(Map<String, dynamic> json) => GeminiRoutes(
    antigravity: AntigravityRoute.fromJson(json['antigravity']),
    geminiApi: GeminiApiRoute.fromJson(json['gemini_api']),
  );
}

/// `gemini.key.test`: the verdict, never the key.
@immutable
class GeminiKeyTestResult {
  const GeminiKeyTestResult({
    required this.ok,
    required this.state,
    required this.message,
  });

  final bool ok;
  final GeminiKeyState state;
  final String message;

  factory GeminiKeyTestResult.fromJson(Map<String, dynamic> json) =>
      GeminiKeyTestResult(
        ok: json['ok'] == true,
        state: GeminiKeyState.parse(json['state']),
        message: json['message']?.toString() ?? '',
      );
}

/// Whether [value] is a 1Password reference the gateway will store.
bool isOnePasswordReference(String value) {
  final parts = value.trim().split('/');
  // op://vault/item/field (and op://vault/item/section/field).
  return value.trim().startsWith('op://') &&
      parts.length >= 5 &&
      parts.skip(2).every((part) => part.isNotEmpty);
}

double? _number(Object? raw) => raw is num ? raw.toDouble() : null;

int _int(Object? raw, [int fallback = 0]) =>
    raw is num ? raw.toInt() : fallback;

List<String> _strings(Object? raw) => [
  if (raw is List)
    for (final item in raw)
      if (item != null && item.toString().trim().isNotEmpty)
        item.toString().trim(),
];
