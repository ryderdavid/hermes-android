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
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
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
    expect(find.byType(CircularProgressIndicator), findsNothing);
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
}
