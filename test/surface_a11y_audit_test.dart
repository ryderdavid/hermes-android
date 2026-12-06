// Audit of the native A2UI catalog against the accessibility and theming
// requirements of the generative-ui spec (native-surface-catalog): the
// components the guideline matrix did not yet reach (diagram, bar and
// scatter charts, sparkline, bar list and the basic-catalog inputs), large
// text, focus order and a live theme switch.
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/l10n/app_localizations.dart';

import 'support/a2ui_harness.dart';
import 'support/a2ui_payloads.dart';
import 'support/catalog_payloads.dart';

final _schemes = <String, ThemeData>{
  for (final brightness in Brightness.values)
    for (final (name, seed) in [
      ('blue', HermesSeeds.fallback),
      ('gold', HermesSeeds.hermesGold),
    ])
      '${brightness.name} $name': hermesTheme(
        brightness,
        colorScheme: hermesColorScheme(brightness, seed: seed),
      ),
};

final _audited = <String, SurfaceEnvelope Function()>{
  'diagram': diagramSurface,
  'bar chart': barChartSurface,
  'scatter chart': scatterChartSurface,
  'sparkline': sparklineSurface,
  'bar list': barListSurface,
  'inputs': inputsSurface,
  'tabs': tabsSurface,
};

Future<void> _pump(
  WidgetTester tester,
  ThemeData theme,
  SurfaceEnvelope envelope, {
  double textScale = 1,
  double width = 412,
}) async {
  tester.view.physicalSize = Size(width * 3, 2400 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: theme,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: Scaffold(
        body: ListView(
          children: [a2uiSurfaceCard(envelope, probe: A2uiProbe())],
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  for (final MapEntry(key: scheme, value: theme) in _schemes.entries) {
    for (final MapEntry(key: name, value: build) in _audited.entries) {
      testWidgets('$name meets Android guidelines ($scheme)', (tester) async {
        final handle = tester.ensureSemantics();
        await _pump(tester, theme, build());
        expect(find.byKey(const Key('surface-card-fallback')), findsNothing);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        handle.dispose();
      });
    }
  }

  final everything = <String, SurfaceEnvelope Function()>{
    ..._audited,
    'line chart': lineChartSurface,
    'pie chart': pieChartSurface,
    'table': tableSurface,
    'option comparison': optionCompareSurface,
    'decision card': decisionCardSurface,
    'content and toggle': contentSurface,
    'metrics': () => a2uiEnvelope(a2uiMetricsCard(), title: 'Homelab'),
    'form': () => a2uiEnvelope(
      a2uiForm(),
      title: 'Nightly vault backup',
      actions: const ['not_now', 'submit_backup'],
      status: SurfaceStatus.waiting,
    ),
  };
  for (final MapEntry(key: name, value: build) in everything.entries) {
    testWidgets('$name lays out at 200% text on a 360dp phone', (tester) async {
      await _pump(
        tester,
        _schemes.values.first,
        build(),
        textScale: 2,
        width: 360,
      );
      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('surface-card-fallback')), findsNothing);
    });
  }

  for (final (scale, under) in [(1.0, false), (2.0, true)]) {
    testWidgets('the recommended badge is ${under ? 'under' : 'beside'} '
        'its choice at ${(scale * 100).round()}% text', (tester) async {
      await _pump(
        tester,
        _schemes.values.first,
        decisionCardSurface(),
        textScale: scale,
        // The test font's square glyphs are far wider than Roboto's, so
        // the unchanged phone goldens prove the 412dp case; here the
        // column is wide enough for the badge in that font.
        width: under ? 360 : 600,
      );
      final badge = tester.getRect(
        find.byKey(const Key('surface-recommended')),
      );
      final label = tester.getRect(find.text('Ship'));
      final button = tester.getRect(
        find.byKey(const Key('surface-decision-ship')),
      );
      if (under) {
        expect(badge.top, greaterThanOrEqualTo(label.bottom));
      } else {
        expect(badge.left, greaterThan(label.right));
      }
      expect(badge.right, lessThanOrEqualTo(button.right));
      // One line: the word is never broken.
      expect(
        tester
            .renderObject<RenderParagraph>(
              find.descendant(
                of: find.byKey(const Key('surface-recommended')),
                matching: find.byType(RichText),
              ),
            )
            .size
            .height,
        lessThan(badge.height),
      );
    });
  }

  testWidgets('a diagram reads its summary, nodes and links', (tester) async {
    final handle = tester.ensureSemantics();
    await _pump(tester, _schemes.values.first, diagramSurface());
    final labels = <String>[];
    void walk(SemanticsNode node) {
      if (node.label.isNotEmpty) labels.add(node.label);
      node.visitChildren((child) {
        walk(child);
        return true;
      });
    }

    walk(
      tester
          .binding
          .renderViews
          .first
          .owner!
          .semanticsOwner!
          .rootSemanticsNode!,
    );
    final all = labels.join(' | ');
    for (final text in [
      'A merge is built and tested',
      'Merge',
      'Tests pass?',
      'Ship',
      'yes',
      'no',
      'CI',
    ]) {
      expect(all, contains(text), reason: all);
    }
    handle.dispose();
  });

  testWidgets('a form is read top to bottom, in the order it is drawn', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _pump(tester, _schemes.values.first, inputsSurface());
    final order = <String>[];
    void walk(SemanticsNode node) {
      final children = <SemanticsNode>[];
      node.visitChildren((child) {
        children.add(child);
        return true;
      });
      // debugListChildrenInOrder gives the traversal order TalkBack uses.
      for (final child in node.debugListChildrenInOrder(
        DebugSemanticsDumpOrder.traversalOrder,
      )) {
        final label = child.label;
        for (final want in [
          'Job name',
          'Days to keep',
          'Destination',
          'Include',
          'Start',
          'Only tell me on failure',
        ]) {
          if (label.contains(want) && !order.contains(want)) order.add(want);
        }
        walk(child);
      }
    }

    walk(
      tester
          .binding
          .renderViews
          .first
          .owner!
          .semanticsOwner!
          .rootSemanticsNode!,
    );
    expect(order, [
      'Job name',
      'Days to keep',
      'Destination',
      'Include',
      'Start',
      'Only tell me on failure',
    ]);
    handle.dispose();
  });

  testWidgets('a slider is named by its label and reads the value it shows', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _pump(tester, _schemes.values.first, inputsSurface());
    // What TalkBack is given: the merged node, label and slider together.
    final node = tester.getSemantics(find.byKey(const Key('surface-slider')));
    final slider = node.getSemanticsData();
    expect(slider.label, 'Days to keep');
    expect(slider.value, '7');
    expect(slider.increasedValue, '8');
    expect(slider.decreasedValue, '6');
    expect(slider.hasAction(SemanticsAction.increase), isTrue);
    // A screen reader's increase moves it one step, through the data model.
    tester.binding.renderViews.first.owner!.semanticsOwner!.performAction(
      node.id,
      SemanticsAction.increase,
    );
    await tester.pumpAndSettle();
    expect(
      tester
          .getSemantics(find.byKey(const Key('surface-slider')))
          .getSemanticsData()
          .value,
      '8',
    );
    expect(find.text('8'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('a date input is one button: its label, the date and time '
      'it shows, and a tap that opens the picker', (tester) async {
    final handle = tester.ensureSemantics();
    await _pump(tester, _schemes.values.first, inputsSurface());
    final field = find.ancestor(
      of: find.text('Start'),
      matching: find.byType(InkWell),
    );
    final data = tester.getSemantics(field.first).getSemanticsData();
    expect(data.label, contains('Start'));
    expect(data.label, contains('2026'));
    expect(data.flagsCollection.isButton, isTrue);
    expect(data.hasAction(SemanticsAction.tap), isTrue);
    tester.binding.renderViews.first.owner!.semanticsOwner!.performAction(
      tester.getSemantics(field.first).id,
      SemanticsAction.tap,
    );
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsOneWidget);
    handle.dispose();
  });

  testWidgets('an answered form\'s date input is text with no action', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _pump(
      tester,
      _schemes.values.first,
      inputsSurface().copyWith(status: SurfaceStatus.answered),
    );
    final field = find.ancestor(
      of: find.text('Start'),
      matching: find.byType(InkWell),
    );
    final data = tester.getSemantics(field.first).getSemanticsData();
    expect(data.label, contains('2026'));
    expect(data.flagsCollection.isButton, isFalse);
    expect(data.hasAction(SemanticsAction.tap), isFalse);
    handle.dispose();
  });

  testWidgets('a choice picker is a group named by its label', (tester) async {
    final handle = tester.ensureSemantics();
    await _pump(tester, _schemes.values.first, inputsSurface());
    for (final (group, option) in [
      ('Destination', 'NAS'),
      ('Include', 'Photos'),
    ]) {
      final node = tester.getSemantics(find.text(option));
      SemanticsNode? up = node.parent;
      while (up != null && up.label != group) {
        up = up.parent;
      }
      expect(up, isNotNull, reason: '$option is not inside the $group group');
    }
    handle.dispose();
  });

  for (final reduced in [true, false]) {
    testWidgets(
      'tabs switch ${reduced ? 'at once under reduced motion' : 'with the '
                'indicator sliding'}',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: _schemes.values.first,
            home: MediaQuery(
              data: MediaQueryData(disableAnimations: reduced),
              child: Scaffold(
                body: ListView(children: [a2uiSurfaceCard(tabsSurface())]),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('All green.'), findsOneWidget);
        await tester.tap(find.text('Details'));
        await tester.pump();
        await tester.pump();
        expect(find.text('Three suites ran.'), findsOneWidget);
        expect(
          tester.binding.transientCallbackCount,
          reduced ? 0 : greaterThan(0),
        );
        await tester.pumpAndSettle();
      },
    );
  }

  testWidgets('an open surface redraws in a new theme and keeps its state', (
    tester,
  ) async {
    final theme = ValueNotifier(_schemes['light blue']!);
    addTearDown(theme.dispose);
    await tester.pumpWidget(
      ValueListenableBuilder<ThemeData>(
        valueListenable: theme,
        builder: (context, value, _) => MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: value,
          home: Scaffold(
            body: ListView(children: [a2uiSurfaceCard(inputsSurface())]),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Weekly');
    await tester.pumpAndSettle();

    Color sliderColor() =>
        SliderTheme.of(tester.element(find.byType(Slider))).activeTrackColor ??
        Theme.of(tester.element(find.byType(Slider))).colorScheme.primary;
    final before = sliderColor();

    theme.value = _schemes['dark gold']!;
    await tester.pumpAndSettle();
    expect(sliderColor(), isNot(before));
    expect(
      sliderColor(),
      anyOf(
        _schemes['dark gold']!.colorScheme.primary,
        _schemes['dark gold']!.sliderTheme.activeTrackColor,
      ),
    );
    expect(find.text('Weekly'), findsOneWidget);
  });
}
