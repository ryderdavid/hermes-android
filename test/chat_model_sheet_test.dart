import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/expressive/menu.dart';
import 'package:flutter/foundation.dart';
import 'package:hermes_android/core/models/context_window.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/utils/model_picker_filter.dart';
import 'package:hermes_android/core/widgets/chat_model_sheet.dart';
import 'package:hermes_android/core/widgets/context_window_ring.dart';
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
  ValueListenable<ContextWindowView>? contextWindow,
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
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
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
                    profileDefaultModel: 'gpt-6.2-sol',
                    profileDefaultProvider: 'openai-codex',
                    contextWindow: contextWindow,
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

final _effortPill = find.byKey(ChatModelSheet.effortGroupKey);

/// The key rides on the entry's leading check slot (M3E entries take no
/// key); the entry is its M3EMenuItem.
Finder _effortItemFinder(String effort) =>
    find.byKey(ChatModelSheet.effortKey(effort));

M3EMenuItem _effortItem(WidgetTester tester, String effort) =>
    tester.widget<M3EMenuItem>(
      find.ancestor(
        of: _effortItemFinder(effort),
        matching: find.byType(M3EMenuItem),
      ),
    );

Future<void> _openEffortMenu(WidgetTester tester) async {
  await tester.tap(_effortPill);
  await tester.pumpAndSettle();
}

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
final _title = find.text('Model for this chat');

List<ModelChoice> _manyChoices([int count = 50]) => List.generate(
  count,
  (index) => ModelChoice(provider: 'openrouter', model: 'model-$index'),
);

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

  // Regression (hmy-d9wg): opening the sheet while the keyboard closes
  // grew the sheet, pinned the search header and rebuilt the list with its
  // controller attached twice; the error box flipped the pin back each frame.
  testWidgets('opening while the keyboard closes settles with a usable list', (
    tester,
  ) async {
    final choices = _manyChoices(30);
    tester.view.physicalSize = const Size(1248, 1972);
    tester.view.devicePixelRatio = 2.8125;
    tester.view.padding = const FakeViewPadding(top: 110, bottom: 60);
    tester.view.viewPadding = tester.view.padding;
    tester.view.viewInsets = const FakeViewPadding(bottom: 900);
    addTearDown(tester.view.reset);
    final result = _Result();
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
                      effortOptions: _efforts,
                      initialEffort: 'medium',
                      initialChoice: choices[21],
                      defaultChoice: choices.first,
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
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    for (final inset in [700.0, 450.0, 200.0, 0.0]) {
      tester.view.viewInsets = FakeViewPadding(bottom: inset);
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(find.byType(ErrorWidget), findsNothing);

    // The list is live: some row is on screen and a tap applies it.
    final visible = choices
        .where(
          (choice) => find
              .byKey(ChatModelSheet.rowKey(choice))
              .hitTestable()
              .evaluate()
              .isNotEmpty,
        )
        .toList();
    expect(visible, isNotEmpty);
    await tester.tap(find.byKey(ChatModelSheet.rowKey(visible.first)));
    await tester.tap(_apply);
    await tester.pumpAndSettle();
    expect(result.selection?.choice, visible.first);
  });

  testWidgets('dragging the list closes the keyboard while search is pinned', (
    tester,
  ) async {
    await _open(tester, choices: _manyChoices());
    await tester.tap(_search);
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(_search).focusNode?.hasFocus, isTrue);
    await tester.drag(_models, const Offset(0, -200));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(_search).focusNode?.hasFocus, isFalse);
  });

  testWidgets('the title scrolls away; search, chips and headers stay pinned', (
    tester,
  ) async {
    final choices = _manyChoices();
    final result = await _open(
      tester,
      choices: choices,
      initial: choices.first,
    );
    final footerBefore = tester.getRect(_apply);
    expect(_title.hitTestable(), findsOneWidget);
    final target = find.byKey(ChatModelSheet.rowKey(choices[25]));

    await tester.dragUntilVisible(target, _models, const Offset(0, -380));
    await tester.pumpAndSettle();
    expect(target.hitTestable(), findsOneWidget);
    // The title scrolled off; the search bar now sits at the top of the
    // scroll view with the chips and the provider header stacked under it.
    expect(_title.hitTestable(), findsNothing);
    final viewTop = tester.getRect(_models).top;
    final search = tester.getRect(find.byKey(ChatModelSheet.searchFieldKey));
    expect(search.top, moreOrLessEquals(viewTop + 4, epsilon: 0.5));
    expect(search.height, 48);
    final chips = tester.getRect(find.byKey(ChatModelSheet.chipKey(null)));
    expect(chips.top, greaterThanOrEqualTo(search.bottom));
    final header = find.byKey(ChatModelSheet.headerKey('openrouter'));
    expect(header.hitTestable(), findsOneWidget);
    expect(tester.getRect(header).top, greaterThanOrEqualTo(chips.bottom));
    expect(_search.hitTestable(), findsOneWidget);
    expect(tester.getRect(_apply), footerBefore);
    await tester.tap(target);
    await tester.tap(_apply);
    await tester.pumpAndSettle();
    expect(result.selection?.choice, choices[25]);
  });

  testWidgets('the model list gets most of an 800dp sheet', (tester) async {
    final choices = _manyChoices();
    await _open(
      tester,
      size: const Size(412, 800),
      choices: choices,
      initial: choices.first,
    );
    final sheet = tester.getRect(_surface).height;
    final listBottom = tester.getRect(_models).bottom;
    double listRoom() =>
        listBottom -
        tester.getRect(find.byKey(ChatModelSheet.headerKey('openrouter'))).top;
    // Title, search and chips together leave well over half the sheet to
    // the list on open (the old pinned controls left ~80dp)...
    expect(listRoom(), greaterThan(sheet * 0.55));
    expect(
      find.byKey(ChatModelSheet.rowKey(choices[5])).hitTestable(),
      findsOneWidget,
    );
    // ...and more once the title scrolls away.
    await tester.drag(_models, const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(listRoom(), greaterThan(sheet * 0.65));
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

  testWidgets('effort is a compact menu at the start of the action bar', (
    tester,
  ) async {
    // Wide enough for the label in the square test font.
    await _open(tester, effort: 'medium', size: const Size(600, 892));

    // No effort section in the body: one pill beside Cancel and Apply.
    expect(find.text('Thinking effort'), findsNothing);
    expect(find.byType(DropdownButton<String>), findsNothing);
    expect(
      find.descendant(of: _effortPill, matching: find.text('Thinking')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: _effortPill, matching: find.text('Medium')),
      findsOneWidget,
    );
    final pill = tester.getRect(_effortPill);
    final cancel = tester.getRect(find.text(_cancel));
    expect(pill.right, lessThan(cancel.left));
    expect(pill.center.dy, moreOrLessEquals(cancel.center.dy, epsilon: 1));
    expect(pill.left, lessThan(40));
    expect(tester.getSize(_effortPill).height, greaterThanOrEqualTo(48));
    final semantics = tester.ensureSemantics();
    expect(
      tester.getSemantics(_effortPill),
      matchesSemantics(
        label: 'Thinking effort: Medium',
        isButton: true,
        hasTapAction: true,
        isEnabled: true,
        hasEnabledState: true,
        isFocusable: true,
        hasExpandedState: true,
        hasFocusAction: true,
      ),
    );
    semantics.dispose();

    await _openEffortMenu(tester);
    expect(find.text('Thinking effort'), findsOneWidget);
    // Every level the app already supports, nothing invented.
    expect(find.byType(M3EMenuItem), findsNWidgets(_efforts.length));
    expect(_effortItem(tester, 'medium').selected, isTrue);
    // The menu opens above the pill, inside the sheet.
    expect(
      tester.getRect(_effortItemFinder('ultra')).bottom,
      lessThanOrEqualTo(pill.top),
    );
  });

  testWidgets('choosing a level in the menu and Apply returns it', (
    tester,
  ) async {
    final result = await _open(tester, effort: 'medium');

    await _openEffortMenu(tester);
    await tester.tap(_effortItemFinder('high'));
    await tester.pumpAndSettle();
    // The menu closes and the pill shows the new level.
    expect(find.byType(M3EMenuItem), findsNothing);
    expect(
      find.descendant(of: _effortPill, matching: find.text('High')),
      findsOneWidget,
    );
    await _openEffortMenu(tester);
    expect(_effortItem(tester, 'high').selected, isTrue);
    expect(_effortItem(tester, 'medium').selected, isFalse);
    await tester.tapAt(const Offset(206, 300)); // Dismiss over the list.
    await tester.pumpAndSettle();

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

  testWidgets('focusing search brings it to the top; effort stays put', (
    tester,
  ) async {
    await _open(tester);
    expect(_title.hitTestable(), findsOneWidget);

    await tester.tap(_search);
    await tester.pumpAndSettle();
    // Even with five models the title scrolls away under the search bar,
    // and a narrowing query does not pull it back.
    expect(_title.hitTestable(), findsNothing);
    final viewTop = tester.getRect(_models).top;
    expect(
      tester.getRect(find.byKey(ChatModelSheet.searchFieldKey)).top,
      moreOrLessEquals(viewTop + 4, epsilon: 0.5),
    );
    await tester.enterText(_search, 'gpt');
    await tester.pumpAndSettle();
    expect(_title.hitTestable(), findsNothing);
    expect(
      tester.getRect(find.byKey(ChatModelSheet.searchFieldKey)).top,
      moreOrLessEquals(viewTop + 4, epsilon: 0.5),
    );
    expect(_effortPill, findsOneWidget);
  });

  testWidgets('the default is one line; a tap shows its provider route', (
    tester,
  ) async {
    await _open(tester);
    final line = find.byKey(ChatModelSheet.profileDefaultKey);
    expect(
      find.descendant(
        of: line,
        matching: find.text('Default: gpt-6.2-sol', findRichText: true),
      ),
      findsOneWidget,
    );
    expect(
      find.textContaining('via openai-codex', findRichText: true),
      findsNothing,
    );
    expect(tester.getSize(line).height, greaterThanOrEqualTo(48));

    await tester.tap(line);
    await tester.pumpAndSettle();
    expect(
      find.text('Default: gpt-6.2-sol · via openai-codex', findRichText: true),
      findsOneWidget,
    );
    await tester.tap(line);
    await tester.pumpAndSettle();
    expect(
      find.textContaining('via openai-codex', findRichText: true),
      findsNothing,
    );
  });

  testWidgets('context is a title-row chip, hidden until reported', (
    tester,
  ) async {
    final context = ValueNotifier(ContextWindowView.unavailable);
    addTearDown(context.dispose);
    await _open(tester, contextWindow: context);
    final chip = find.byKey(ContextWindowChip.chipKey);
    expect(chip, findsNothing);
    expect(find.text('Not reported'), findsNothing);
    expect(find.text('Context'), findsNothing);

    context.value = const ContextWindowView(
      sample: ContextWindowSample(used: 38000, max: 100000),
    );
    await tester.pumpAndSettle();
    expect(chip, findsOneWidget);
    expect(
      find.descendant(of: chip, matching: find.text('62% left')),
      findsOneWidget,
    );
    expect(
      tester.getCenter(chip).dy,
      moreOrLessEquals(tester.getCenter(_title).dy, epsilon: 2),
    );
    expect(tester.getRect(chip).left, greaterThan(tester.getRect(_title).left));
    final semantics = tester.ensureSemantics();
    expect(
      tester.getSemantics(chip),
      matchesSemantics(label: 'Context: about 62% left'),
    );
    semantics.dispose();

    context.value = ContextWindowView.unavailable;
    await tester.pumpAndSettle();
    expect(chip, findsNothing);
  });

  testWidgets('2x text on a phone lays out without overflow', (tester) async {
    final choices = [_sol, ..._manyChoices(20)];
    final result = await _open(
      tester,
      size: const Size(412, 800),
      textScale: 2,
      choices: choices,
      initial: _sol,
    );
    expect(tester.takeException(), isNull);
    // Short on room, the pill keeps the level and drops its label.
    expect(
      find.descendant(of: _effortPill, matching: find.text('Medium')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: _effortPill, matching: find.text('Thinking')),
      findsNothing,
    );
    final target = find.byKey(ChatModelSheet.rowKey(choices[12]));
    await tester.dragUntilVisible(target, _models, const Offset(0, -200));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(target);
    await _openEffortMenu(tester);
    expect(tester.takeException(), isNull);
    await tester.tap(_effortItemFinder('low'));
    await tester.pumpAndSettle();
    await tester.tap(_apply);
    await tester.pumpAndSettle();
    expect(result.selection?.choice, choices[12]);
    expect(result.selection?.reasoningEffort, 'low');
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
