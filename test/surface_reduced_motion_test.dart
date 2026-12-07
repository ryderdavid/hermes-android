// Reduced motion (MediaQuery.disableAnimations): surfaces appear and update
// without animation. Nothing in a card keeps a ticker running, and a value
// that changes is drawn in its new state on the next frame.
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';

import 'support/a2ui_harness.dart';
import 'support/a2ui_payloads.dart';
import 'support/catalog_payloads.dart';
import 'support/l10n_test_utils.dart';
import 'package:hermes_android/core/expressive/loading.dart';

Future<A2uiProbe> _pump(
  WidgetTester tester,
  SurfaceEnvelope surface, {
  required bool reduced,
}) async {
  final probe = A2uiProbe();
  await tester.pumpWidget(
    testAppWithL10n(
      Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
          child: Scaffold(
            body: ListView(children: [a2uiSurfaceCard(surface, probe: probe)]),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
  return probe;
}

/// A surface with everything that moves by default: it is still streaming
/// (the progress line), has a running status row and a progress bar with no
/// known amount.
SurfaceEnvelope _busy() => catalogSurface('s_busy', 'Deploy', [
  a2uiCard('root', 'col'),
  a2uiColumn('col', ['run', 'bar']),
  {
    'id': 'run',
    'component': 'StatusRow',
    'label': 'Build image',
    'status': 'running',
  },
  {'id': 'bar', 'component': 'Progress', 'label': 'Uploading'},
], status: SurfaceStatus.streaming);

void main() {
  testWidgets('without the setting the same card does animate', (tester) async {
    final probe = await _pump(tester, _busy(), reduced: false);
    expect(probe.failures, isEmpty);
    expect(tester.binding.transientCallbackCount, greaterThan(0));
    expect(find.byType(ExpressiveLoadingIndicator), findsOneWidget);
  });

  testWidgets('with reduced motion a streaming, running card holds still', (
    tester,
  ) async {
    final probe = await _pump(tester, _busy(), reduced: true);
    expect(probe.failures, isEmpty);
    // No ticker is running and no frame is waiting.
    expect(tester.binding.transientCallbackCount, 0);
    expect(tester.binding.hasScheduledFrame, isFalse);
    // The spinner is a still mark; the bars are drawn at a fixed value.
    expect(find.byType(ExpressiveLoadingIndicator), findsNothing);
    for (final bar in tester.widgetList<LinearProgressIndicator>(
      find.byType(LinearProgressIndicator),
    )) {
      expect(bar.value, isNotNull);
    }
    // What it is doing is still said in words.
    expect(find.text('Hermes is drawing this card…'), findsOneWidget);
    expect(find.text('Build image'), findsOneWidget);
    // Settles at once: there is nothing to wait for.
    expect(await tester.pumpAndSettle(), 1);
  });

  testWidgets('a chart that follows a slider redraws without a transition', (
    tester,
  ) async {
    final probe = await _pump(
      tester,
      gatewayRender('valid_chart_follows_slider'),
      reduced: true,
    );
    expect(probe.failures, isEmpty);
    double lastBar() => tester
        .widget<BarChart>(find.byType(BarChart))
        .data
        .barGroups
        .last
        .barRods
        .single
        .toY;
    expect(lastBar(), 1040);
    expect(
      tester.widget<BarChart>(find.byType(BarChart)).duration,
      Duration.zero,
    );

    tester.widget<Slider>(find.byType(Slider)).onChanged!(8);
    await tester.pump();
    // The new value is drawn on the very next frame, not eased toward.
    expect(lastBar(), 1080);
  });

  testWidgets('a toggle changes state at once, with no slide or ripple', (
    tester,
  ) async {
    final probe = await _pump(tester, contentSurface(), reduced: true);
    expect(probe.failures, isEmpty);
    final toggle = find.byKey(const Key('surface-toggle'));
    expect(tester.widget<SwitchListTile>(toggle).value, isTrue);

    await tester.tap(toggle);
    await tester.pump();
    expect(tester.widget<SwitchListTile>(toggle).value, isFalse);
    // One more frame at most, and nothing is still moving.
    await tester.pump();
    expect(tester.binding.transientCallbackCount, 0);
    expect(
      Theme.of(tester.element(toggle)).splashFactory,
      NoSplash.splashFactory,
    );
  });

  testWidgets('the other catalog components are still when drawn', (
    tester,
  ) async {
    for (final surface in [
      a2uiEnvelope(a2uiMetricsCard()),
      a2uiEnvelope(a2uiForm(name: 'x'), status: SurfaceStatus.waiting),
      lineChartSurface(),
      pieChartSurface(),
      optionCompareSurface(),
      decisionCardSurface(),
      diagramSurface(),
      tableSurface(),
      barListSurface(),
      sparklineSurface(),
    ]) {
      final probe = await _pump(tester, surface, reduced: true);
      expect(probe.failures, isEmpty, reason: surface.title);
      expect(
        tester.binding.transientCallbackCount,
        0,
        reason: '${surface.surfaceId} keeps animating',
      );
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  // Task 11.7 leftover: the controls inside a surface.
  group('controls under reduced motion', () {
    SurfaceEnvelope controls() => a2uiEnvelope(
      a2uiMessages(
        [
          a2uiCard('root', 'col'),
          a2uiColumn('col', ['slider', 'check', 'go']),
          {
            'id': 'slider',
            'component': 'Slider',
            'label': 'Rate',
            'min': 0,
            'max': 10,
            'value': a2uiPath('/rate'),
          },
          {
            'id': 'check',
            'component': 'CheckBox',
            'label': 'Quiet',
            'value': a2uiPath('/quiet'),
          },
          a2uiButton('go', 'go_label', {
            'event': {'name': 'go', 'context': <String, dynamic>{}},
          }),
          a2uiText('go_label', 'Go'),
        ],
        data: {'rate': 4, 'quiet': false},
      ),
      actions: const ['go'],
    );

    testWidgets('the surface\'s theme switches off what a theme can', (
      tester,
    ) async {
      await _pump(tester, controls(), reduced: true);
      final slider = tester.element(find.byType(Slider));
      final theme = Theme.of(slider);
      expect(theme.splashFactory, NoSplash.splashFactory);
      expect(theme.sliderTheme.overlayShape, SliderComponentShape.noOverlay);
      expect(theme.sliderTheme.showValueIndicator, ShowValueIndicator.never);
      expect(theme.checkboxTheme.splashRadius, 0);
      expect(theme.switchTheme.splashRadius, 0);
      for (final style in [
        theme.filledButtonTheme.style,
        theme.outlinedButtonTheme.style,
        theme.textButtonTheme.style,
        theme.elevatedButtonTheme.style,
        theme.iconButtonTheme.style,
      ]) {
        expect(style!.animationDuration, Duration.zero);
      }
    });

    testWidgets('a continuous slider is at its new value on the next frame, '
        'with nothing left running', (tester) async {
      await _pump(tester, controls(), reduced: true);
      final slider = find.byType(Slider);
      expect(tester.widget<Slider>(slider).value, 4);
      final box = tester.getRect(slider);
      await tester.tapAt(Offset(box.left + box.width * 0.9, box.center.dy));
      await tester.pump();
      expect(tester.widget<Slider>(slider).value, greaterThan(7));
      // No splash, no overlay: the press leaves no ink behind.
      await tester.tap(find.text('Go'));
      await tester.pump();
      expect(find.byType(InkSplash), findsNothing);
      await tester.pump(const Duration(milliseconds: 600));
      expect(tester.binding.transientCallbackCount, 0);
    });

    testWidgets('without the setting the theme is the app\'s own', (
      tester,
    ) async {
      await _pump(tester, controls(), reduced: false);
      final theme = Theme.of(tester.element(find.byType(Slider)));
      expect(theme.splashFactory, isNot(NoSplash.splashFactory));
      expect(
        theme.sliderTheme.overlayShape,
        isNot(SliderComponentShape.noOverlay),
      );
    });
  });

  testWidgets('an expanded diagram opens and closes without a transition', (
    tester,
  ) async {
    final probe = await _pump(tester, largeDiagramSurface(), reduced: true);
    expect(probe.failures, isEmpty);
    await tester.tap(find.byKey(const Key('surface-diagram-expand')));
    await tester.pump();
    // Open on the first frame, with no fade running, and at rest after it.
    expect(find.byKey(const Key('surface-diagram-expanded')), findsOneWidget);
    expect(tester.binding.transientCallbackCount, 0);
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, isFalse);

    await tester.tap(find.byType(CloseButton));
    await tester.pump();
    expect(find.byKey(const Key('surface-diagram-expanded')), findsNothing);
    expect(tester.binding.transientCallbackCount, 0);
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  // The phone's own setting (Settings > Accessibility > Remove animations),
  // not only a MediaQuery override. With it Flutter also shortens the
  // animation controllers inside framework controls (radio, check box, chip,
  // slider thumb, text field label) to a twentieth, which a theme cannot
  // reach. Every control a surface draws then shows its new state within
  // two frames (about 33ms) and leaves nothing running.
  group('with the system setting to remove animations', () {
    /// Frames of 16ms until nothing is animating, after an input.
    Future<int> framesUntilStill(WidgetTester tester) async {
      var frames = 0;
      do {
        await tester.pump(const Duration(milliseconds: 16));
        frames++;
      } while ((tester.binding.transientCallbackCount > 0 ||
              tester.binding.hasScheduledFrame) &&
          frames < 60);
      return frames;
    }

    void systemSetting(WidgetTester tester, {required bool on}) {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          FakeAccessibilityFeatures(disableAnimations: on);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      tester.view.physicalSize = const Size(412 * 3, 2400 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
    }

    /// Taps each input of the inputs surface, then a tab and a toggle, and
    /// returns how many frames each took to come to rest.
    Future<Map<String, int>> walk(WidgetTester tester, bool on) async {
      final frames = <String, int>{};
      await _pump(tester, inputsSurface(), reduced: on);
      await tester.pumpAndSettle();
      Future<void> input(String name, Finder target) async {
        await tester.tap(target);
        frames[name] = await framesUntilStill(tester);
      }

      await input('radio', find.text('NAS'));
      await input('chip', find.text('Photos'));
      await input('check box', find.text('Only tell me on failure'));
      await input('text field focus', find.byType(TextField).first);
      final slider = tester.getRect(find.byType(Slider));
      await tester.tapAt(
        Offset(slider.left + slider.width * 0.9, slider.center.dy),
      );
      frames['slider with steps'] = await framesUntilStill(tester);

      await _pump(tester, tabsSurface(), reduced: on);
      await tester.pumpAndSettle();
      await input('tab', find.byType(Tab).last);

      await _pump(tester, contentSurface(), reduced: on);
      await tester.pumpAndSettle();
      await input('toggle', find.byKey(const Key('surface-toggle')));
      return frames;
    }

    testWidgets('every control is at rest within two frames', (tester) async {
      systemSetting(tester, on: true);
      final frames = await walk(tester, true);
      for (final MapEntry(key: name, value: count) in frames.entries) {
        expect(count, lessThanOrEqualTo(2), reason: '$name took $count');
      }
      // The inputs took: the new values are drawn.
      expect(
        tester.widget<SwitchListTile>(find.byKey(const Key('surface-toggle'))),
        isA<SwitchListTile>().having((t) => t.value, 'value', isFalse),
      );
    });

    testWidgets('without it the same taps animate', (tester) async {
      systemSetting(tester, on: false);
      final frames = await walk(tester, false);
      for (final name in ['radio', 'chip', 'check box', 'text field focus']) {
        expect(frames[name], greaterThan(2), reason: name);
      }
    });

    testWidgets('the date picker of a date input opens within three frames', (
      tester,
    ) async {
      // The picker is the framework's dialog, opened by the basic catalog;
      // its route and calendar run on shortened controllers.
      systemSetting(tester, on: true);
      await _pump(tester, inputsSurface(), reduced: true);
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('2026'));
      expect(await framesUntilStill(tester), lessThanOrEqualTo(3));
      expect(find.byType(DatePickerDialog), findsOneWidget);
    });

    testWidgets('an expanded diagram opens within two frames', (tester) async {
      systemSetting(tester, on: true);
      await _pump(tester, largeDiagramSurface(), reduced: true);
      await tester.tap(find.byKey(const Key('surface-diagram-expand')));
      expect(await framesUntilStill(tester), lessThanOrEqualTo(2));
      expect(find.byKey(const Key('surface-diagram-expanded')), findsOneWidget);
    });
  });
}
