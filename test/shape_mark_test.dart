import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/expressive/shapes.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';

import 'support/animation_settle.dart';

void main() {
  testWidgets('an override paints the fill and glyph colours', (tester) async {
    final theme = hermesTheme(Brightness.light);
    final scheme = theme.colorScheme;
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: ShapeMark(
          style: MarkStyle.unassigned,
          label: 'Hermes',
          colors: (scheme.error, scheme.onError),
        ),
      ),
    );

    final box = tester.widget<DecoratedBox>(find.byType(DecoratedBox));
    final decoration = box.decoration as ShapeDecoration;
    expect(decoration.color, scheme.error);
    expect(tester.widget<Text>(find.text('H')).style?.color, scheme.onError);
  });

  testWidgets('pulse fades the static shape without a morph painter', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: hermesTheme(Brightness.light),
        home: const ShapeMark(
          style: MarkStyle.unassigned,
          label: 'Hermes',
          motion: MarkMotion.pulse,
        ),
      ),
    );

    final fade = find.descendant(
      of: find.byType(ShapeMark),
      matching: find.byType(FadeTransition),
    );
    expect(fade, findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is CustomPaint && widget.painter is ExpressiveMorphPainter,
      ),
      findsNothing,
    );
    final first = tester.widget<FadeTransition>(fade).opacity.value;
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.widget<FadeTransition>(fade).opacity.value, lessThan(first));
    await settle(tester);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
