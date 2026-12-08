import 'package:hermes_android/core/models/gemini_routes.dart';
import 'package:hermes_android/core/services/gemini_routes_client.dart';

/// A `gemini.routes.get` payload as the gateway sends it (GR19), with only
/// the 1Password reference, never a key.
Map<String, dynamic> geminiRoutesJson({
  bool agyFound = true,
  bool? signedIn = true,
  String? agyError,
  bool enabled = true,
  String keyRef = 'op://HomeAgentic/gemini-item/credential',
  String keyState = 'works',
  double spent = 12,
  double budget = 40,
  bool? stopped,
  bool? warning,
  Map<String, bool> allow = const {
    'chat': true,
    'delegation': false,
    'background': false,
  },
  String atLimit = 'stop',
  bool withBudget = true,
}) => {
  'antigravity': {
    'labels': ['subscription', 'experimental'],
    'found': agyFound,
    'version': agyFound ? '1.5.21' : null,
    'error': agyError,
    'signed_in': signedIn,
    'models': agyFound ? ['gemini-4-neon', 'gemini-4-carbon'] : <String>[],
    'live_chat_sessions': 0,
    'default_model': '',
    'idle_timeout_seconds': 1800,
  },
  'gemini_api': {
    'labels': ['metered'],
    'enabled': enabled,
    'available': enabled && keyRef.isNotEmpty,
    'unavailable_reason': enabled ? null : 'Turn on the Gemini API in Settings',
    'key_ref_set': keyRef.isNotEmpty,
    'key_ref': keyRef,
    'key_state': keyState,
    'models': ['gemini-4-hydrogen', 'gemini-4-neon', 'gemini-4-carbon'],
    'listed_models': null,
    'default_model': 'gemini-4-neon',
    'paid_per_call': true,
    'allow': allow,
    'budget': withBudget
        ? {
            'month': '2026-12',
            'monthly_usd': budget,
            'spent_usd': spent,
            'fraction': budget > 0 ? spent / budget : 1.0,
            'warning': warning ?? (budget > 0 && spent / budget >= 0.8),
            'stopped': stopped ?? spent >= budget,
            'calls': 42,
            'input_tokens': 120000,
            'cached_tokens': 8000,
            'output_tokens': 30000,
            'thinking_tokens': 2000,
            'at_limit': atLimit,
            'fallback_provider': 'antigravity',
            'fallback_model': 'gemini-4-neon',
            'estimate': true,
            'note': 'From your stated Google developer credit; not checked',
          }
        : null,
  },
};

/// Records every call; answers from [routes], and applies `enabled`,
/// `key_ref` and `allow` changes to it so the page shows what it stored.
class FakeGeminiRoutesSource implements GeminiRoutesSource {
  FakeGeminiRoutesSource(this.routes, {this.test, this.refuseSet});

  Map<String, dynamic> routes;
  GeminiKeyTestResult? test;

  /// When set, every `setRoutes` throws this reason.
  String? refuseSet;
  final sets = <Map<String, dynamic>>[];
  int tests = 0;

  @override
  Future<GeminiRoutes> getRoutes() async => GeminiRoutes.fromJson(routes);

  @override
  Future<GeminiRoutes> setRoutes(Map<String, dynamic> changes) async {
    sets.add(changes);
    if (refuseSet != null) throw GeminiRoutesError(refuseSet!);
    final api = routes['gemini_api'] as Map<String, dynamic>;
    final change = changes['gemini_api'];
    if (change is Map) {
      for (final key in ['enabled', 'key_ref', 'default_model']) {
        if (change.containsKey(key)) api[key] = change[key];
      }
      if (change['allow'] is Map) {
        api['allow'] = {...(api['allow'] as Map), ...(change['allow'] as Map)};
      }
      if (change['at_limit'] != null && api['budget'] is Map) {
        (api['budget'] as Map)['at_limit'] = change['at_limit'];
      }
    }
    return GeminiRoutes.fromJson(routes);
  }

  @override
  Future<GeminiKeyTestResult> testKey() async {
    tests++;
    return test ??
        const GeminiKeyTestResult(
          ok: true,
          state: GeminiKeyState.works,
          message: 'Key works',
        );
  }
}

/// A `model.options` inventory with both Gemini route rows as the gateway
/// builds them (`agent/antigravity_route.py` inventory_row,
/// `agent/gemini_route.py` picker_row), plus an ordinary provider.
Map<String, dynamic> geminiModelOptions({
  bool geminiOn = true,
  bool agySignedIn = true,
  double spent = 12,
  double budget = 40,
  bool stopped = false,
  List<String> notListed = const [],
}) => {
  'providers': [
    {
      'slug': 'openai-codex',
      'name': 'OpenAI Codex',
      'models': ['gpt-6.2-sol'],
    },
    {
      'slug': 'antigravity',
      'name': 'Antigravity',
      'models': agySignedIn ? ['gemini-4-neon', 'gemini-4-carbon'] : <String>[],
      'route_labels': ['subscription', 'experimental'],
      'available': agySignedIn,
      'unavailable_reason': agySignedIn
          ? null
          : 'Antigravity is not signed in. Run `agy` once on the Mac to sign in.',
      'model_names': {'gemini-4-neon': 'Gemini 4 Neon'},
      'reasoning_efforts': ['low', 'high'],
      'default_model': 'gemini-4-neon',
    },
    {
      'slug': 'gemini',
      'name': 'Gemini API',
      'models': ['gemini-4-hydrogen', 'gemini-4-neon', 'gemini-4-carbon'],
      'route_labels': ['metered'],
      'available': geminiOn,
      'unavailable_reason': geminiOn
          ? null
          : 'Turn on the Gemini API in Settings',
      if (!geminiOn) ...{
        'unavailable_models': [
          'gemini-4-hydrogen',
          'gemini-4-neon',
          'gemini-4-carbon',
        ],
        'unavailable_model_reasons': {
          for (final m in [
            'gemini-4-hydrogen',
            'gemini-4-neon',
            'gemini-4-carbon',
          ])
            m: 'Turn on the Gemini API in Settings',
        },
      } else if (notListed.isNotEmpty) ...{
        'unavailable_models': notListed,
        'unavailable_model_reasons': {
          for (final m in notListed)
            m: 'The Gemini API does not list this model',
        },
      },
      if (geminiOn)
        'budget': {
          'spent_usd': spent,
          'monthly_usd': budget,
          'stopped': stopped,
          'warning': spent / budget >= 0.8,
          'estimate': true,
        },
      'default_model': 'gemini-4-neon',
    },
  ],
};
