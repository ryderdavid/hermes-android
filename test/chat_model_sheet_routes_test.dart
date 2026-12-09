// Route labels, rows that cannot be used yet and the budget line in the
// chat model sheet (openspec gemini-chat-routes task 6.3, chat-model-sheet
// delta), and the inventory parsing behind them.
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/gemini_routes.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/utils/model_picker_filter.dart';
import 'package:hermes_android/core/utils/model_routes.dart';
import 'package:hermes_android/core/widgets/chat_model_sheet.dart';
import 'package:hermes_android/l10n/app_localizations.dart';

import 'support/fake_gemini_routes.dart';

import 'package:hermes_android/core/theme/hermes_icons.dart';

const _sol = ModelChoice(provider: 'openai-codex', model: 'gpt-6.2-sol');

class _Result {
  ChatModelSelection? selection;
}

Future<_Result> _open(WidgetTester tester, Map<String, dynamic> options) async {
  tester.view.physicalSize = const Size(412, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final result = _Result();
  final choices = parseModelChoices(options);
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: hermesTheme(Brightness.light),
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () async {
                result.selection = await ChatModelSheet.show(
                  context,
                  builder: (_) => ChatModelSheet(
                    choices: choices,
                    effortOptions: const ['low', 'high'],
                    initialEffort: 'high',
                    initialChoice: _sol,
                    routes: parseModelRoutes(options),
                  ),
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  return result;
}

Finder _header(String slug) => find.byKey(ChatModelSheet.headerKey(slug));

void main() {
  testWidgets('headers carry the route labels; chips keep provider names', (
    tester,
  ) async {
    await _open(tester, geminiModelOptions());
    expect(
      find.descendant(
        of: _header('antigravity'),
        matching: find.text('Subscription'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: _header('antigravity'),
        matching: find.text('Experimental'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: _header('gemini'), matching: find.text('Metered')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: _header('openai-codex'),
        matching: find.text('Metered'),
      ),
      findsNothing,
    );
    expect(
      find.descendant(
        of: find.byKey(ChatModelSheet.chipKey('gemini')),
        matching: find.text('Gemini API'),
      ),
      findsOneWidget,
    );
    // model_names gives the Antigravity row its display name.
    expect(find.text('Gemini 4 Neon'), findsOneWidget);
  });

  testWidgets('the metered group shows this month\'s spend', (tester) async {
    await _open(tester, geminiModelOptions(spent: 12, budget: 40));
    expect(
      tester
          .widget<Text>(find.byKey(ChatModelSheet.budgetLineKey('gemini')))
          .data,
      r'$12.00 of $40.00 this month',
    );
    expect(
      find.byKey(ChatModelSheet.budgetLineKey('antigravity')),
      findsNothing,
    );
  });

  testWidgets('a stopped route reads Budget reached', (tester) async {
    await _open(tester, geminiModelOptions(spent: 40, stopped: true));
    expect(
      tester
          .widget<Text>(find.byKey(ChatModelSheet.budgetLineKey('gemini')))
          .data,
      'Budget reached',
    );
  });

  testWidgets(
    'Gemini API off: rows disabled with the reason; taps do nothing',
    (tester) async {
      final result = await _open(tester, geminiModelOptions(geminiOn: false));
      const hydrogen = ModelChoice(
        provider: 'gemini',
        model: 'gemini-4-hydrogen',
      );
      final row = find.byKey(ChatModelSheet.rowKey(hydrogen));
      expect(row, findsOneWidget);
      expect(
        find.descendant(
          of: row,
          matching: find.text('Turn on the Gemini API in Settings'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: row, matching: find.byIcon(HermesIcons.block)),
        findsOne,
      );
      final ink = tester.widget<InkWell>(
        find.descendant(of: row, matching: find.byType(InkWell)),
      );
      expect(ink.onTap, isNull);
      await tester.tap(row);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ChatModelSheet.applyKey));
      await tester.pumpAndSettle();
      // Apply still returns the chat's own model, not the disabled row.
      expect(result.selection?.choice, _sol);
      expect(find.byKey(ChatModelSheet.budgetLineKey('gemini')), findsNothing);
    },
  );

  testWidgets('a model the API does not list is disabled alone', (
    tester,
  ) async {
    await _open(tester, geminiModelOptions(notListed: ['gemini-4-carbon']));
    const carbon = ModelChoice(provider: 'gemini', model: 'gemini-4-carbon');
    const neon = ModelChoice(provider: 'gemini', model: 'gemini-4-neon');
    expect(
      find.descendant(
        of: find.byKey(ChatModelSheet.rowKey(carbon)),
        matching: find.text('The Gemini API does not list this model'),
      ),
      findsOneWidget,
    );
    final neonInk = tester.widget<InkWell>(
      find.descendant(
        of: find.byKey(ChatModelSheet.rowKey(neon)),
        matching: find.byType(InkWell),
      ),
    );
    expect(neonInk.onTap, isNotNull);
  });

  group('parsing', () {
    test('Antigravity not signed in: every row carries the instruction', () {
      final options = geminiModelOptions(agySignedIn: false);
      (options['providers'] as List)[1]['models'] = ['gemini-4-neon'];
      final agy = parseModelChoices(options)
          .where((c) => c.provider == 'antigravity');
      expect(agy.single.unavailableReason, contains('Run `agy` once'));
    });

    test('a bare unavailable_models list (Nous free tier) changes nothing', () {
      final choices = parseModelChoices({
        'providers': [
          {
            'slug': 'nous',
            'models': ['paid-model'],
            'unavailable_models': ['paid-model'],
          },
        ],
      });
      expect(choices.single.available, isTrue);
    });

    test('route facts only for rows that report them', () {
      final routes = parseModelRoutes(geminiModelOptions());
      expect(routes.keys, unorderedEquals(['antigravity', 'gemini']));
      expect(routes['antigravity']!.labels, [
        RouteLabel.subscription,
        RouteLabel.experimental,
      ]);
      expect(routes['gemini']!.budget!.monthlyUsd, 40);
    });
  });
}
