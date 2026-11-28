import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/utils/model_picker_filter.dart';

const _opusSub = ModelChoice(
  provider: 'claude-subscription',
  model: 'claude-opus-5-5',
  displayName: 'Claude Opus 5.5',
  providerLabel: 'Claude sub',
);
const _sonnetSub = ModelChoice(
  provider: 'claude-subscription',
  model: 'claude-sonnet-5-5',
  providerLabel: 'Claude sub',
);
const _sol = ModelChoice(provider: 'openai-codex', model: 'gpt-6.2-sol');
const _gptCodex = ModelChoice(provider: 'openai-codex', model: 'gpt-6.2');
const _gptOr = ModelChoice(provider: 'openrouter', model: 'openai/gpt-6.2');
const _opusOr = ModelChoice(
  provider: 'openrouter',
  model: 'anthropic/claude-opus-5.5',
);
const _qwen = ModelChoice(provider: 'local', model: 'qwen3.5-coder:32b');

const _all = [_opusSub, _sonnetSub, _sol, _gptCodex, _gptOr, _opusOr, _qwen];

List<String> _keys(ModelGroup group) =>
    group.items.map((c) => c.key).toList(growable: false);

void main() {
  group('modelChoiceMatches', () {
    test('matches id, display name and provider, case-insensitively', () {
      expect(modelChoiceMatches(_opusSub, 'OPUS'), isTrue);
      expect(modelChoiceMatches(_opusSub, 'claude opus 5.5'), isTrue);
      expect(modelChoiceMatches(_opusSub, 'Subscription'), isTrue);
      expect(modelChoiceMatches(_opusSub, 'claude sub'), isTrue);
      expect(modelChoiceMatches(_gptOr, 'openrouter gpt'), isTrue);
      expect(modelChoiceMatches(_gptOr, 'sonnet'), isFalse);
    });

    test('every token must match; blank query matches everything', () {
      expect(modelChoiceMatches(_opusOr, 'opus openrouter'), isTrue);
      expect(modelChoiceMatches(_opusSub, 'opus openrouter'), isFalse);
      expect(modelChoiceMatches(_qwen, '   '), isTrue);
    });
  });

  group('buildModelPickerView', () {
    test('no query: All plus each provider in data order, with counts', () {
      final view = buildModelPickerView(choices: _all);

      expect(view.filters.map((f) => f.provider), [
        null,
        'claude-subscription',
        'openai-codex',
        'openrouter',
        'local',
      ]);
      expect(view.filters.map((f) => f.label), [
        'All',
        'Claude sub',
        'openai-codex',
        'openrouter',
        'local',
      ]);
      expect(view.filters.map((f) => f.count), [7, 2, 2, 2, 1]);
      expect(view.matchCount, 7);
      expect(view.totalCount, 7);
      expect(view.groups.map((g) => g.id), [
        'claude-subscription',
        'openai-codex',
        'openrouter',
        'local',
      ]);
      expect(view.groups.every((g) => !g.pinned), isTrue);
    });

    test('chip counts follow the query, not the selected chip', () {
      final view = buildModelPickerView(
        choices: _all,
        query: 'gpt',
        provider: 'openrouter',
      );

      expect(view.filters.map((f) => f.count), [3, 0, 2, 1, 0]);
      expect(view.matchCount, 1);
      expect(view.groups, hasLength(1));
      expect(_keys(view.groups.single), ['openrouter|openai/gpt-6.2']);
    });

    test('zero-count providers stay in the chip list', () {
      final view = buildModelPickerView(choices: _all, query: 'qwen');

      expect(view.filters, hasLength(5));
      expect(view.filters.where((f) => f.count == 0).map((f) => f.provider), [
        'claude-subscription',
        'openai-codex',
        'openrouter',
      ]);
      expect(view.groups.map((g) => g.id), ['local']);
    });

    test('query groups results under their providers', () {
      final view = buildModelPickerView(choices: _all, query: 'opus');

      expect(view.groups.map((g) => g.id), [
        'claude-subscription',
        'openrouter',
      ]);
      expect(view.groups.first.title, 'Claude sub');
      expect(view.matchCount, 2);
    });

    test('no match yields an empty view with every chip at 0', () {
      final view = buildModelPickerView(choices: _all, query: 'zzz');

      expect(view.isEmpty, isTrue);
      expect(view.groups, isEmpty);
      expect(view.filters.every((f) => f.count == 0), isTrue);
    });

    test('an unknown provider filter is ignored', () {
      final view = buildModelPickerView(choices: _all, provider: 'gone');

      expect(view.matchCount, 7);
    });

    test('recents + default form a pinned group only when unfiltered', () {
      final view = buildModelPickerView(
        choices: _all,
        recents: const [_opusSub],
        defaultChoice: _sol,
      );

      expect(view.groups.first.pinned, isTrue);
      expect(view.groups.first.id, ModelGroup.pinnedGroupId);
      expect(view.groups.first.title, 'Recent & default');
      expect(_keys(view.groups.first), [
        'claude-subscription|claude-opus-5-5',
        'openai-codex|gpt-6.2-sol',
      ]);
      // Pinned rows leave their provider groups.
      final sub = view.groups.firstWhere((g) => g.id == 'claude-subscription');
      expect(_keys(sub), ['claude-subscription|claude-sonnet-5-5']);
      final codex = view.groups.firstWhere((g) => g.id == 'openai-codex');
      expect(_keys(codex), ['openai-codex|gpt-6.2']);

      final searching = buildModelPickerView(
        choices: _all,
        query: 'opus',
        recents: const [_opusSub],
        defaultChoice: _sol,
      );
      expect(searching.groups.any((g) => g.pinned), isFalse);

      final filtered = buildModelPickerView(
        choices: _all,
        provider: 'openai-codex',
        recents: const [_opusSub],
        defaultChoice: _sol,
      );
      expect(filtered.groups.any((g) => g.pinned), isFalse);
      expect(_keys(filtered.groups.single), [
        'openai-codex|gpt-6.2-sol',
        'openai-codex|gpt-6.2',
      ]);
    });

    test('a default without tracked recents is not pinned', () {
      final view = buildModelPickerView(choices: _all, defaultChoice: _sol);

      expect(view.groups.any((g) => g.pinned), isFalse);
      final codex = view.groups.firstWhere((g) => g.id == 'openai-codex');
      expect(codex.items, contains(_sol));
    });

    test('the same model id under two providers stays two rows', () {
      const alpha = ModelChoice(provider: 'alpha', model: 'shared');
      const beta = ModelChoice(provider: 'beta', model: 'shared');
      final view = buildModelPickerView(choices: const [alpha, beta]);

      expect(view.groups.map((g) => _keys(g)), [
        ['alpha|shared'],
        ['beta|shared'],
      ]);
      expect(alpha == beta, isFalse);
      expect(
        alpha.sameAs(const ModelChoice(provider: 'alpha', model: 'shared')),
        isTrue,
      );
    });
  });
}
