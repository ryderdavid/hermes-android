import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/utils/model_picker_filter.dart';
import 'package:hermes_android/core/widgets/chat_model_sheet.dart';

import 'golden_harness.dart';

const _efforts = [
  'none',
  'minimal',
  'low',
  'medium',
  'high',
  'xhigh',
  'max',
  'ultra',
];

const _opus = ModelChoice(
  provider: 'claude-subscription',
  model: 'claude-opus-5-5',
);
const _sol = ModelChoice(provider: 'openai-codex', model: 'gpt-6.2-sol');

const _choices = <ModelChoice>[
  _opus,
  ModelChoice(provider: 'claude-subscription', model: 'fable-5.2'),
  ModelChoice(provider: 'claude-subscription', model: 'claude-sonnet-5-5'),
  _sol,
  ModelChoice(provider: 'openai-codex', model: 'gpt-6.2'),
  ModelChoice(provider: 'openai-codex', model: 'gpt-6.2-mini'),
  ModelChoice(provider: 'openrouter', model: 'anthropic/claude-fable-5.1'),
  ModelChoice(provider: 'openrouter', model: 'anthropic/claude-opus-5.5'),
  ModelChoice(provider: 'openrouter', model: 'anthropic/claude-opus-5'),
  ModelChoice(provider: 'openrouter', model: 'anthropic/claude-opus-4.8-fast'),
  ModelChoice(provider: 'openrouter', model: 'google/gemini-3.5-pro'),
  ModelChoice(provider: 'openai-api', model: 'gpt-6.2'),
  ModelChoice(provider: 'local', model: 'qwen3.5-coder:32b'),
];

Widget _host() => Builder(
  builder: (context) => Scaffold(
    body: Center(
      child: TextButton(
        onPressed: () => ChatModelSheet.show(
          context,
          builder: (_) => const ChatModelSheet(
            choices: _choices,
            effortOptions: _efforts,
            initialEffort: 'high',
            initialChoice: _opus,
            defaultChoice: _sol,
            profileDefaultModel: 'gpt-6.2-sol',
            profileDefaultProvider: 'openai-codex',
          ),
        ),
        child: const Text('open'),
      ),
    ),
  ),
);

void main() {
  for (final variant in goldenMatrix) {
    testWidgets('model sheet ${variant.name}', (tester) async {
      tester.view.padding = const FakeViewPadding(top: 32, bottom: 24);
      tester.view.viewPadding = tester.view.padding;
      await pumpGolden(tester, _host(), variant: variant);
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await matchGolden(tester, 'model_sheet/sheet_${variant.name}.png');
    });

    testWidgets('model sheet searching ${variant.name}', (tester) async {
      tester.view.padding = const FakeViewPadding(top: 32, bottom: 24);
      tester.view.viewPadding = tester.view.padding;
      await pumpGolden(tester, _host(), variant: variant);
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      final search = find.descendant(
        of: find.byKey(ChatModelSheet.searchFieldKey),
        matching: find.byType(TextField),
      );
      await tester.tap(search);
      await tester.enterText(search, 'opus');
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(ChatModelSheet.chipKey('openrouter')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ChatModelSheet.chipKey('openrouter')));
      await tester.pumpAndSettle();
      await matchGolden(tester, 'model_sheet/search_${variant.name}.png');
    });
  }
}
