// The expanded Diagram and Sequence views (hmy-b9hc.3.10): they fade in and
// out on the default effects spring (material-expressive-design "Spring
// motion"), not the dialog route's fixed-duration ease, and open and close
// at once under reduced motion.
import 'package:material_ui/material_ui.dart';
import 'package:flutter/physics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/expressive/springs.dart';
import 'package:hermes_android/core/surfaces/surface_wire.dart';

import 'support/a2ui_harness.dart';
import 'support/catalog_payloads.dart';
import 'support/l10n_test_utils.dart';
import 'support/sequence_payloads.dart';

Future<void> _pump(
  WidgetTester tester,
  SurfaceEnvelope surface, {
  required bool reduced,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(412, 892);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    testAppWithL10n(
      Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
          child: Scaffold(body: ListView(children: [a2uiSurfaceCard(surface)])),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  expect(find.byKey(const Key('surface-card-fallback')), findsNothing);
}

double _opacity(WidgetTester tester) => tester
    .widget<FadeTransition>(find.byKey(const Key('spring-dialog-fade')))
    .opacity
    .value;

/// The effects spring from 0 to 1, [ms] milliseconds in.
double _spring(int ms) =>
    SpringSimulation(HermesSprings.effectsDefault, 0, 1, 0).x(ms / 1000);

void main() {
  final views = {
    'diagram': (
      surface: largeDiagramSurface,
      expand: 'surface-diagram-expand',
      expanded: 'surface-diagram-expanded',
    ),
    'sequence': (
      surface: wideSequenceSurface,
      expand: 'surface-sequence-expand',
      expanded: 'surface-sequence-expanded',
    ),
  };

  for (final MapEntry(key: name, value: view) in views.entries) {
    group('expanded $name', () {
      testWidgets('opens and closes on the effects spring', (tester) async {
        await _pump(tester, view.surface(), reduced: false);
        await tester.tap(find.byKey(Key(view.expand)));
        await tester.pump();
        expect(find.byKey(Key(view.expanded)), findsOneWidget);
        expect(_opacity(tester), 0);
        await tester.pump(const Duration(milliseconds: 40));
        // Where the spring is, not a fixed-duration ease.
        expect(_opacity(tester), closeTo(_spring(40), 0.02));
        expect(_opacity(tester), lessThan(1));
        expect(tester.binding.transientCallbackCount, greaterThan(0));
        await tester.pumpAndSettle();
        expect(_opacity(tester), 1);

        await tester.tap(find.byType(CloseButton));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 40));
        expect(_opacity(tester), closeTo(1 - _spring(40), 0.02));
        await tester.pumpAndSettle();
        expect(find.byKey(Key(view.expanded)), findsNothing);
      });

      testWidgets('closed while opening, it turns back from where it is', (
        tester,
      ) async {
        await _pump(tester, view.surface(), reduced: false);
        await tester.tap(find.byKey(Key(view.expand)));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 30));
        final midway = _opacity(tester);
        expect(midway, inExclusiveRange(0, 1));
        Navigator.of(tester.element(find.byKey(Key(view.expanded)))).pop();
        await tester.pump();
        // No jump: it carries on from its value.
        expect(_opacity(tester), closeTo(midway, 0.05));
        await tester.pumpAndSettle();
        expect(find.byKey(Key(view.expanded)), findsNothing);
      });

      testWidgets('under reduced motion it opens and closes at once', (
        tester,
      ) async {
        await _pump(tester, view.surface(), reduced: true);
        await tester.tap(find.byKey(Key(view.expand)));
        await tester.pump();
        expect(find.byKey(Key(view.expanded)), findsOneWidget);
        expect(_opacity(tester), 1);
        expect(tester.binding.transientCallbackCount, 0);
        await tester.pump();
        expect(tester.binding.hasScheduledFrame, isFalse);

        await tester.tap(find.byType(CloseButton));
        await tester.pump();
        expect(find.byKey(Key(view.expanded)), findsNothing);
        expect(tester.binding.transientCallbackCount, 0);
      });
    });
  }
}
