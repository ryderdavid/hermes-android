import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/expressive/expressive.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/utils/model_picker_filter.dart';
import 'package:hermes_android/core/widgets/chat_model_sheet.dart';
import 'package:hermes_android/l10n/app_localizations.dart';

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
const _sonnet = ModelChoice(
  provider: 'claude-subscription',
  model: 'claude-sonnet-5-5',
);
const _sol = ModelChoice(provider: 'openai-codex', model: 'gpt-6.2-sol');
const _orOpus = ModelChoice(
  provider: 'openrouter',
  model: 'anthropic/claude-opus-5.5',
);
const _orGpt = ModelChoice(provider: 'openrouter', model: 'openai/gpt-6.2');
const _choices = [_opus, _sonnet, _sol, _orOpus, _orGpt];

class _Result {
  ChatModelSelection? selection;
  bool closed = false;
}

Future<_Result> _open(
  WidgetTester tester, {
  ModelChoice? initial = _opus,
  String effort = 'medium',
  bool providerChoiceRequired = false,
  Size size = const Size(412, 892),
  List<ModelChoice> choices = _choices,
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final result = _Result();
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: hermesTheme(Brightness.light),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () async {
                result.selection = await ChatModelSheet.show(
                  context,
                  builder: (_) => ChatModelSheet(
                    choices: choices,
                    effortOptions: _efforts,
                    initialEffort: effort,
                    initialChoice: initial,
                    defaultChoice: _sol,
                    providerChoiceRequired: providerChoiceRequired,
                    profileDefaultText:
                        'Profile default: gpt-6.2-sol • openai-codex',
                  ),
                );
                result.closed = true;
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

ConnectedButtonView _effortButton(WidgetTester tester, String label) =>
    tester.widget<ConnectedButtonView>(
      find.widgetWithText(ConnectedButtonView, label),
    );

Finder get _search => find.descendant(
  of: find.byKey(ChatModelSheet.searchFieldKey),
  matching: find.byType(TextField),
);

Finder get _surface => find
    .descendant(of: find.byType(BottomSheet), matching: find.byType(Material))
    .first;

const _cancel = 'Cancel';
final _apply = find.byKey(ChatModelSheet.applyKey);
final _models = find.byType(CustomScrollView);

void main() {
  testWidgets('surface follows the live safe area; the scrim still dismisses', (
    tester,
  ) async {
    tester.view.padding = const FakeViewPadding(top: 32, bottom: 20);
    tester.view.viewPadding = tester.view.padding;
    tester.view.systemGestureInsets = const FakeViewPadding(bottom: 30);
    final result = await _open(tester);

    expect(tester.getRect(_surface), const Rect.fromLTRB(0, 48, 412, 892));
    for (final action in [_apply, find.text(_cancel)]) {
      expect(tester.getBottomRight(action).dy, lessThanOrEqualTo(892 - 30));
    }

    tester.view.padding = const FakeViewPadding(top: 58, left: 22, right: 10);
    tester.view.viewPadding = tester.view.padding;
    await tester.pumpAndSettle();
    expect(tester.getRect(_surface), const Rect.fromLTRB(22, 74, 402, 892));
    expect(
      tester.getSize(find.byType(AnimatedModalBarrier)),
      const Size(412, 892),
    );
    await tester.tapAt(const Offset(206, 66)); // Between the cutout and sheet.
    await tester.pumpAndSettle();
    expect(result.closed, isTrue);
    expect(result.selection, isNull);
  });

  testWidgets('a long list scrolls independently above the pinned actions', (
    tester,
  ) async {
    final choices = List.generate(
      50,
      (index) => ModelChoice(provider: 'openrouter', model: 'model-$index'),
    );
    final result = await _open(
      tester,
      choices: choices,
      initial: choices.first,
    );
    final searchBefore = tester.getRect(_search);
    final footerBefore = tester.getRect(_apply);
    final target = find.byKey(ChatModelSheet.rowKey(choices[25]));

    await tester.dragUntilVisible(target, _models, const Offset(0, -380));
    await tester.pumpAndSettle();
    expect(target.hitTestable(), findsOneWidget);
    expect(tester.getRect(_search), searchBefore);
    expect(tester.getRect(_apply), footerBefore);
    await tester.tap(target);
    await tester.tap(_apply);
    await tester.pumpAndSettle();
    expect(result.selection?.choice, choices[25]);
  });

  testWidgets('IME resize keeps search and pins actions on a short viewport', (
    tester,
  ) async {
    tester.view.viewPadding = const FakeViewPadding(top: 32, bottom: 24);
    tester.view.padding = tester.view.viewPadding;
    tester.view.systemGestureInsets = const FakeViewPadding(bottom: 24);
    final choices = [
      _sol,
      ...List.generate(
        20,
        (index) => ModelChoice(provider: 'openrouter', model: 'model-$index'),
      ),
    ];
    final result = await _open(
      tester,
      size: const Size(360, 655),
      choices: choices,
      initial: _sol,
    );
    final searchState = tester.state<EditableTextState>(
      find.byType(EditableText),
    );
    await tester.enterText(_search, 'model');
    await tester.pumpAndSettle();
    tester.view.padding = const FakeViewPadding(top: 32);
    tester.view.viewInsets = const FakeViewPadding(bottom: 315);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(tester.getRect(_surface), const Rect.fromLTRB(0, 48, 360, 340));
    expect(tester.state(find.byType(EditableText)), same(searchState));
    expect(tester.widget<TextField>(_search).focusNode?.hasFocus, isTrue);
    expect(tester.widget<TextField>(_search).controller?.text, 'model');
    final footer = tester.getRect(_apply);
    expect(footer.bottom, lessThanOrEqualTo(340));
    expect(
      tester.getBottomRight(find.text(_cancel)).dy,
      lessThanOrEqualTo(340),
    );
    expect(tester.getBottomRight(_models).dy, lessThan(footer.top));

    expect(_search.hitTestable(), findsOneWidget);
    final target = find.byKey(ChatModelSheet.rowKey(choices[8]));
    await tester.dragUntilVisible(target, _models, const Offset(0, -90));
    await tester.pumpAndSettle();
    expect(target.hitTestable(), findsOneWidget);
    expect(_search.hitTestable(), findsNothing);
    expect(tester.getRect(_apply), footer);
    await tester.tap(target);
    await tester.tap(_apply);
    await tester.pumpAndSettle();
    expect(result.selection?.choice, choices[8]);
  });

  testWidgets('short large-text layout keeps Cancel reachable', (tester) async {
    final result = await _open(
      tester,
      size: const Size(380, 340),
      textScale: 2,
      providerChoiceRequired: true,
      initial: null,
    );
    expect(tester.takeException(), isNull);
    await tester.tap(find.text(_cancel));
    await tester.pumpAndSettle();
    expect(result.closed, isTrue);
    expect(result.selection, isNull);
  });

  testWidgets('effort is a titled connected button group, not a dropdown', (
    tester,
  ) async {
    await _open(tester, effort: 'medium');

    expect(find.text('Thinking effort'), findsOneWidget);
    expect(find.byType(DropdownButton<String>), findsNothing);
    // The only field left is the search bar: no labelled effort field.
    expect(
      tester
          .widgetList<InputDecorator>(find.byType(InputDecorator))
          .where((d) => d.decoration.labelText != null),
      isEmpty,
    );
    final group = find.byKey(ChatModelSheet.effortGroupKey);
    expect(group, findsOneWidget);
    // The title sits above the group, outside any field.
    expect(
      tester.getRect(find.text('Thinking effort')).bottom,
      lessThanOrEqualTo(tester.getRect(group).top),
    );
    // Every level the app already supports, nothing invented.
    expect(
      find.descendant(of: group, matching: find.byType(ConnectedButtonView)),
      findsNWidgets(_efforts.length),
    );
    expect(_effortButton(tester, 'Medium').selected, isTrue);
    expect(_effortButton(tester, 'High').selected, isFalse);
  });

  testWidgets('tapping a segment selects it and Apply returns it', (
    tester,
  ) async {
    final result = await _open(tester, effort: 'medium');

    await tester.tap(find.widgetWithText(ConnectedButtonView, 'High'));
    await tester.pumpAndSettle();
    expect(_effortButton(tester, 'High').selected, isTrue);
    expect(_effortButton(tester, 'Medium').selected, isFalse);
    // The selected segment fills and shows a check.
    expect(
      find.descendant(
        of: find.widgetWithText(ConnectedButtonView, 'High'),
        matching: find.byIcon(Icons.check),
      ),
      findsOneWidget,
    );

    await tester.tap(find.byKey(ChatModelSheet.applyKey));
    await tester.pumpAndSettle();
    expect(result.selection?.reasoningEffort, 'high');
    expect(result.selection?.choice, _opus);
  });

  testWidgets('search filters by id and provider; chips count the query', (
    tester,
  ) async {
    await _open(tester);
    expect(find.text('Search 5 models'), findsOneWidget);
    expect(find.byKey(ChatModelSheet.rowKey(_sonnet)), findsOneWidget);

    await tester.tap(_search);
    await tester.enterText(_search, 'OPUS');
    await tester.pumpAndSettle();

    expect(find.byKey(ChatModelSheet.rowKey(_opus)), findsOneWidget);
    expect(find.byKey(ChatModelSheet.rowKey(_orOpus)), findsOneWidget);
    expect(find.byKey(ChatModelSheet.rowKey(_sonnet)), findsNothing);
    expect(find.byKey(ChatModelSheet.rowKey(_sol)), findsNothing);

    FilterChip chip(String? provider) =>
        tester.widget<FilterChip>(find.byKey(ChatModelSheet.chipKey(provider)));
    // Providers with no match stay visible but disabled.
    expect(chip('openai-codex').onSelected, isNull);
    expect(chip('openrouter').onSelected, isNotNull);
    expect(
      find.descendant(
        of: find.byKey(ChatModelSheet.chipKey(null)),
        matching: find.text('2'),
      ),
      findsOneWidget,
    );

    await tester.ensureVisible(
      find.byKey(ChatModelSheet.chipKey('openrouter')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(ChatModelSheet.chipKey('openrouter')));
    await tester.pumpAndSettle();
    expect(chip('openrouter').selected, isTrue);
    expect(find.byKey(ChatModelSheet.rowKey(_opus)), findsNothing);
    expect(find.byKey(ChatModelSheet.rowKey(_orOpus)), findsOneWidget);
    expect(find.byKey(ChatModelSheet.headerKey('openrouter')), findsOneWidget);
  });

  testWidgets('the effort group hides while the search field is focused', (
    tester,
  ) async {
    await _open(tester);
    expect(find.byKey(ChatModelSheet.effortGroupKey), findsOneWidget);

    await tester.tap(_search);
    await tester.pumpAndSettle();
    expect(find.byKey(ChatModelSheet.effortGroupKey), findsNothing);

    // Still hidden with a query and focus gone.
    await tester.enterText(_search, 'gpt');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    expect(find.byKey(ChatModelSheet.effortGroupKey), findsNothing);

    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    expect(find.byKey(ChatModelSheet.effortGroupKey), findsOneWidget);
  });

  testWidgets('no match shows an empty state whose action clears filters', (
    tester,
  ) async {
    await _open(tester);
    await tester.ensureVisible(
      find.byKey(ChatModelSheet.chipKey('openrouter')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(ChatModelSheet.chipKey('openrouter')));
    await tester.pumpAndSettle();
    await tester.tap(_search);
    await tester.enterText(_search, 'sonnet');
    await tester.pumpAndSettle();

    expect(find.text('No models match “sonnet”'), findsOneWidget);
    await tester.tap(find.byKey(ChatModelSheet.clearFiltersKey));
    await tester.pumpAndSettle();

    expect(find.byKey(ChatModelSheet.clearFiltersKey), findsNothing);
    expect(
      tester
          .widget<FilterChip>(find.byKey(ChatModelSheet.chipKey(null)))
          .selected,
      isTrue,
    );
    expect(find.byKey(ChatModelSheet.rowKey(_sonnet)), findsOneWidget);
  });

  testWidgets('selected row is tonal; the profile default is badged', (
    tester,
  ) async {
    await _open(tester);
    final scheme = Theme.of(
      tester.element(find.byKey(ChatModelSheet.rowKey(_opus))),
    ).colorScheme;
    Material row(ModelChoice choice) =>
        tester.widget<Material>(find.byKey(ChatModelSheet.rowKey(choice)));

    expect(row(_opus).color, scheme.primaryContainer);
    expect(row(_sonnet).color, isNot(scheme.primaryContainer));
    expect(
      find.descendant(
        of: find.byKey(ChatModelSheet.rowKey(_sol)),
        matching: find.text('Default'),
      ),
      findsOneWidget,
    );
    // No tracked recents: no pinned group, providers only.
    expect(
      find.byKey(ChatModelSheet.headerKey(ModelGroup.pinnedGroupId)),
      findsNothing,
    );

    await tester.tap(find.byKey(ChatModelSheet.rowKey(_sonnet)));
    await tester.pumpAndSettle();
    expect(row(_sonnet).color, scheme.primaryContainer);
    expect(row(_opus).color, isNot(scheme.primaryContainer));
  });

  testWidgets('an ambiguous provider keeps Apply disabled until a tap', (
    tester,
  ) async {
    final result = await _open(
      tester,
      initial: null,
      providerChoiceRequired: true,
    );
    final apply = find.byKey(ChatModelSheet.applyKey);
    expect(tester.widget<FilledButton>(apply).onPressed, isNull);

    await tester.tap(find.byKey(ChatModelSheet.rowKey(_sol)));
    await tester.pumpAndSettle();
    await tester.tap(apply);
    await tester.pumpAndSettle();
    expect(result.selection?.choice, _sol);
    expect(result.selection?.reasoningEffort, 'medium');
  });
}
