// Goldens for the Gemini routes (openspec gemini-chat-routes tasks 6.2, 6.3,
// 6.4, 6.6): the Gemini page, the budget meter at 0%, 80% and 100%, the
// model sheet with rows that cannot be used yet, and the chat error row.
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/gemini_routes.dart';
import 'package:hermes_android/core/screens/gemini_settings_screen.dart';
import 'package:hermes_android/core/utils/model_picker_filter.dart';
import 'package:hermes_android/core/utils/model_routes.dart';
import 'package:hermes_android/core/widgets/chat_model_sheet.dart';
import 'package:hermes_android/core/widgets/route_error_row.dart';
import 'package:hermes_android/core/widgets/route_labels.dart';
import 'package:hermes_android/core/widgets/settings_group.dart';

import '../support/fake_gemini_routes.dart';
import 'golden_harness.dart';

/// Light, dark and pure black (blue seed).
final _lightDarkBlack = goldenMatrix
    .where((v) => v.name.endsWith('_blue'))
    .toList(growable: false);

GeminiBudget _budget(double spent) =>
    GeminiBudget.fromJson({'spent_usd': spent, 'monthly_usd': 40.0})!;

void main() {
  for (final variant in goldenMatrix) {
    testWidgets('gemini page ${variant.name}', (tester) async {
      await pumpGolden(
        tester,
        GeminiSettingsScreen(
          source: FakeGeminiRoutesSource(geminiRoutesJson(spent: 32)),
        ),
        variant: variant,
        size: const Size(412, 2300),
      );
      await matchGolden(tester, 'gemini/page_${variant.name}.png');
    });
  }

  for (final variant in _lightDarkBlack) {
    testWidgets('gemini page off ${variant.name}', (tester) async {
      await pumpGolden(
        tester,
        GeminiSettingsScreen(
          source: FakeGeminiRoutesSource(
            geminiRoutesJson(
              enabled: false,
              signedIn: false,
              withBudget: false,
            ),
          ),
        ),
        variant: variant,
        size: const Size(412, 1900),
      );
      await matchGolden(tester, 'gemini/page_off_${variant.name}.png');
    });

    testWidgets('budget meter 0/80/100 ${variant.name}', (tester) async {
      await pumpGolden(
        tester,
        Scaffold(
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              SettingsGroup(
                children: [
                  for (final spent in [0.0, 32.0, 40.0])
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: GeminiBudgetMeter(budget: _budget(spent)),
                    ),
                ],
              ),
            ],
          ),
        ),
        variant: variant,
        size: const Size(412, 420),
      );
      await matchGolden(tester, 'gemini/meter_${variant.name}.png');
    });

    testWidgets('model sheet unavailable rows ${variant.name}', (tester) async {
      tester.view.padding = const FakeViewPadding(top: 32, bottom: 24);
      tester.view.viewPadding = tester.view.padding;
      final options = geminiModelOptions(geminiOn: false);
      await pumpGolden(
        tester,
        Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => ChatModelSheet.show(
                  context,
                  builder: (_) => ChatModelSheet(
                    choices: parseModelChoices(options),
                    effortOptions: const ['low', 'high'],
                    initialEffort: 'high',
                    initialChoice: const ModelChoice(
                      provider: 'openai-codex',
                      model: 'gpt-6.2-sol',
                    ),
                    routes: parseModelRoutes(options),
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
        variant: variant,
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await matchGolden(tester, 'gemini/sheet_unavailable_${variant.name}.png');
    });

    testWidgets('model sheet budget line ${variant.name}', (tester) async {
      tester.view.padding = const FakeViewPadding(top: 32, bottom: 24);
      tester.view.viewPadding = tester.view.padding;
      final options = geminiModelOptions(
        spent: 12,
        notListed: ['gemini-4-carbon'],
      );
      await pumpGolden(
        tester,
        Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => ChatModelSheet.show(
                  context,
                  builder: (_) => ChatModelSheet(
                    choices: parseModelChoices(options),
                    effortOptions: const ['low', 'high'],
                    initialEffort: 'high',
                    initialChoice: const ModelChoice(
                      provider: 'gemini',
                      model: 'gemini-4-neon',
                    ),
                    routes: parseModelRoutes(options),
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
        variant: variant,
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await matchGolden(tester, 'gemini/sheet_budget_${variant.name}.png');
    });

    testWidgets('chat error row ${variant.name}', (tester) async {
      await pumpGolden(
        tester,
        Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: RouteErrorRow(
              error: RouteErrorSurface.tryParse({
                'code': 'antigravity_quota',
                'message':
                    "Antigravity's quota is used up for now; agy says it resets in 40 min.",
                'actions': ['retry', 'change_model'],
              })!,
              onRetry: () {},
              onChangeModel: () {},
            ),
          ),
        ),
        variant: variant,
        size: const Size(412, 200),
      );
      await matchGolden(tester, 'gemini/error_row_${variant.name}.png');
    });
  }
}
