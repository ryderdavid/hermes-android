// Placement rule G4: horizontal drag targets inside surfaces stay clear of
// the system back gesture.
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/widgets/back_gesture_inset.dart';

import 'support/a2ui_harness.dart';
import 'support/catalog_payloads.dart';

/// Sets a 1x view of [size] whose left and right system gesture insets are
/// [left] and [right].
void _view(
  WidgetTester tester, {
  required double left,
  double right = 0,
  Size size = const Size(412, 892),
}) {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = size;
  tester.view.systemGestureInsets = FakeViewPadding(left: left, right: right);
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('a swipe in from the left edge over a surface slider leaves it '
      'alone; a drag that starts inside the edge moves it', (tester) async {
    _view(tester, left: 0);
    await pumpA2ui(tester, gatewayRender('valid_chart_follows_slider'));
    final slider = find.byKey(const Key('surface-slider'));
    final rect = tester.getRect(slider);
    double value() => tester.widget<Slider>(slider).value;
    final start = value();

    // The edge zone reaches past the slider's start edge, as a slider that
    // reaches the screen edge would.
    _view(tester, left: rect.left + 40);
    await tester.pump();

    await tester.dragFrom(
      Offset(rect.left + 20, rect.center.dy),
      const Offset(200, 0),
    );
    await tester.pumpAndSettle();
    expect(value(), start);

    await tester.dragFrom(rect.center, const Offset(-120, 0));
    await tester.pumpAndSettle();
    expect(value(), isNot(start));
  });

  testWidgets('a sideways scroller at either screen edge is not dragged from '
      'inside the edge zone', (tester) async {
    _view(tester, left: 24, right: 24, size: const Size(400, 300));
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: BackGestureInset(
          child: SingleChildScrollView(
            controller: controller,
            scrollDirection: Axis.horizontal,
            child: const SizedBox(width: 2000, height: 300),
          ),
        ),
      ),
    );

    await tester.dragFrom(const Offset(10, 150), const Offset(-150, 0));
    await tester.pumpAndSettle();
    expect(controller.offset, 0);

    await tester.dragFrom(const Offset(390, 150), const Offset(-150, 0));
    await tester.pumpAndSettle();
    expect(controller.offset, 0);

    await tester.dragFrom(const Offset(200, 150), const Offset(-150, 0));
    await tester.pumpAndSettle();
    expect(controller.offset, greaterThan(100));
  });

  testWidgets('with no gesture insets the whole target answers', (
    tester,
  ) async {
    _view(tester, left: 0, size: const Size(400, 300));
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: BackGestureInset(
          child: SingleChildScrollView(
            controller: controller,
            scrollDirection: Axis.horizontal,
            child: const SizedBox(width: 2000, height: 300),
          ),
        ),
      ),
    );
    await tester.dragFrom(const Offset(4, 150), const Offset(-150, 0));
    await tester.pumpAndSettle();
    expect(controller.offset, greaterThan(100));
  });
}
