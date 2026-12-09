import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/expressive/springs.dart';
import 'package:hermes_android/core/widgets/chat_end_affordance.dart';

// The end button's show and hide motion (hmy-7apd): Expressive springs, as
// Compose's Modifier.animateFloatingActionButton.
void main() {
  const childKey = Key('end-button');
  final motion = find.byType(ChatEndAffordanceMotion);

  Widget host(bool visible, {bool reduced = false}) => MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: reduced),
      child: Center(
        child: ChatEndAffordanceMotion(
          visible: visible,
          child: ElevatedButton(
            key: childKey,
            onPressed: () {},
            child: const Text('Latest'),
          ),
        ),
      ),
    ),
  );

  double opacity(WidgetTester tester) => tester
      .widget<FadeTransition>(
        find
            .descendant(of: motion, matching: find.byType(FadeTransition))
            .first,
      )
      .opacity
      .value;

  double scale(WidgetTester tester) => tester
      .widget<Transform>(
        find.descendant(of: motion, matching: find.byType(Transform)).first,
      )
      .transform
      .storage[0];

  test('uses the fast spatial and fast effects Expressive springs', () {
    expect(ChatEndAffordanceMotion.scaleSpring, HermesSprings.spatialFast);
    expect(ChatEndAffordanceMotion.fadeSpring, HermesSprings.effectsFast);
    expect(ChatEndAffordanceMotion.hiddenScale, 0.2);
  });

  testWidgets('hidden at start builds nothing', (tester) async {
    await tester.pumpWidget(host(false));
    expect(find.byKey(childKey), findsNothing);
  });

  testWidgets('scale overshoots on the way in; opacity never does', (
    tester,
  ) async {
    await tester.pumpWidget(host(false));
    await tester.pumpWidget(host(true));
    var maxScale = 0.0;
    var maxOpacity = 0.0;
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      maxScale = scale(tester) > maxScale ? scale(tester) : maxScale;
      maxOpacity = opacity(tester) > maxOpacity ? opacity(tester) : maxOpacity;
    }
    expect(maxScale, greaterThan(1.0));
    expect(maxOpacity, lessThanOrEqualTo(1.0));
    expect(scale(tester), closeTo(1, 1e-3));
    expect(opacity(tester), 1);
  });

  testWidgets('starts from the 0.2 scale, pivoting on its centre', (
    tester,
  ) async {
    await tester.pumpWidget(host(false));
    await tester.pumpWidget(host(true));
    await tester.pump();
    expect(scale(tester), closeTo(0.2, 0.05));
    final transform = tester.widget<Transform>(
      find.descendant(of: motion, matching: find.byType(Transform)).first,
    );
    expect(transform.alignment, Alignment.center);
  });

  testWidgets('hides: no taps while fading, then nothing built', (
    tester,
  ) async {
    await tester.pumpWidget(host(true));
    await tester.pumpWidget(host(false));
    await tester.pump(const Duration(milliseconds: 16));
    expect(find.byKey(childKey), findsOneWidget);
    final ignoring = tester.widget<IgnorePointer>(
      find
          .ancestor(
            of: find.byKey(childKey),
            matching: find.byType(IgnorePointer),
          )
          .first,
    );
    expect(ignoring.ignoring, isTrue);
    await tester.pumpAndSettle();
    expect(find.byKey(childKey), findsNothing);
  });

  testWidgets('interrupted mid-flight, it retargets instead of restarting', (
    tester,
  ) async {
    await tester.pumpWidget(host(false));
    await tester.pumpWidget(host(true));
    await tester.pump(const Duration(milliseconds: 40));
    final midway = opacity(tester);
    expect(midway, inExclusiveRange(0, 1));
    await tester.pumpWidget(host(false));
    await tester.pump(const Duration(milliseconds: 1));
    // Continues from where it was, not from fully shown or fully hidden.
    expect(opacity(tester), closeTo(midway, 0.15));
    await tester.pumpAndSettle();
    expect(find.byKey(childKey), findsNothing);
  });

  testWidgets('reduced motion swaps at once', (tester) async {
    await tester.pumpWidget(host(false, reduced: true));
    await tester.pumpWidget(host(true, reduced: true));
    await tester.pump();
    expect(opacity(tester), 1);
    expect(scale(tester), 1);
    await tester.pumpWidget(host(false, reduced: true));
    await tester.pump();
    expect(find.byKey(childKey), findsNothing);
  });
}
