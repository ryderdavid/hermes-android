import 'package:material_ui/material_ui.dart';
import 'package:flutter/physics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_3_expressive/material_3_expressive.dart'
    show M3ETooltip;
import 'package:hermes_android/core/expressive/expressive.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';

Future<void> _pump(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: hermesTheme(Brightness.light),
      home: Scaffold(body: Center(child: child)),
    ),
  );
  await tester.pump();
}

void main() {
  group('ExpressiveShape', () {
    test('paths fit their rect and close', () {
      const rect = Rect.fromLTWH(0, 0, 100, 100);
      for (final shape in ExpressiveShape.marks) {
        final bounds = shape.path(rect).getBounds();
        expect(bounds.left, greaterThanOrEqualTo(-0.01), reason: '$shape');
        expect(bounds.right, lessThanOrEqualTo(100.01), reason: '$shape');
        expect(bounds.width, greaterThan(80), reason: '$shape');
      }
    });

    test('a project always gets the same mark', () {
      expect(
        MarkStyle.forKey('home-lab').shape,
        MarkStyle.forKey('home-lab').shape,
      );
      expect(
        MarkStyle.forKey('home-lab').tone,
        MarkStyle.forKey('home-lab').tone,
      );
      final shapes = {
        for (final key in ['a', 'garden', 'home-lab', 'notes', 'p-42', 'zz'])
          MarkStyle.forKey(key).shape,
      };
      expect(shapes.length, greaterThan(1));
    });
  });

  group('SpringCurve', () {
    test('starts at 0, lands at 1, and the spatial spring overshoots', () {
      const curve = SpringCurve(HermesSprings.spatialFast);
      expect(curve.transform(0), 0);
      expect(curve.transform(1), 1);
      final peak = [for (var t = 0.0; t <= 1; t += 0.01) curve.transform(t)]
          .reduce((a, b) => a > b ? a : b);
      expect(peak, greaterThan(1.0));
    });

    test('the effects spring never overshoots', () {
      const curve = SpringCurve(HermesSprings.effectsDefault);
      for (var t = 0.0; t <= 1; t += 0.01) {
        expect(curve.transform(t), lessThanOrEqualTo(1.0001));
      }
    });
  });

  group('Kit springs play in real time (hmy-3ylg)', () {
    void realTime(Curve curve, SpringDescription spring, Duration d) {
      final seconds = d.inMicroseconds / 1e6;
      final sim = SpringSimulation(spring, 0, 1, 0);
      for (var t = 0.05; t < 1; t += 0.05) {
        expect(curve.transform(t), closeTo(sim.x(t * seconds), 1e-9));
      }
      // Settled by the end, so pinning transform(1) to 1 is no jump.
      expect(sim.x(seconds), closeTo(1, 0.005));
    }

    test('shape is the fast spatial spring over 350 ms', () {
      realTime(
        HermesSprings.shape,
        HermesSprings.spatialFast,
        HermesSprings.shapeDuration,
      );
    });

    test('spatial is the default spatial spring over 500 ms', () {
      realTime(
        HermesSprings.spatial,
        HermesSprings.spatialDefault,
        HermesSprings.spatialDuration,
      );
    });

    test('effect is the default effects spring over 200 ms', () {
      realTime(
        HermesSprings.effect,
        HermesSprings.effectsDefault,
        HermesSprings.effectDuration,
      );
    });
  });

  group('Spring widgets retarget from value and velocity', () {
    testWidgets('SpringValueBuilder turns around without a jump', (
      tester,
    ) async {
      double? seen;
      Widget host(double v) => MaterialApp(
        home: SpringValueBuilder(
          value: v,
          builder: (context, value, _) {
            seen = value;
            return const SizedBox();
          },
        ),
      );
      await tester.pumpWidget(host(0));
      await tester.pumpWidget(host(1));
      await tester.pump(const Duration(milliseconds: 50));
      final midway = seen!;
      expect(midway, inExclusiveRange(0, 1));
      await tester.pumpWidget(host(0));
      await tester.pump(const Duration(milliseconds: 8));
      // Still moving up for a moment (velocity kept), not snapped or reset.
      expect(seen!, greaterThanOrEqualTo(midway - 0.02));
      await tester.pumpAndSettle();
      expect(seen, 0);
    });

    testWidgets('SpringColorBuilder lands on the new colour', (tester) async {
      Color? seen;
      Widget host(Color c) => MaterialApp(
        home: SpringColorBuilder(
          color: c,
          builder: (context, color, _) {
            seen = color;
            return const SizedBox();
          },
        ),
      );
      const a = Color(0xFF112233), b = Color(0xFFCCDDEE);
      await tester.pumpWidget(host(a));
      await tester.pumpWidget(host(b));
      await tester.pump(const Duration(milliseconds: 30));
      expect(seen, isNot(a));
      expect(seen, isNot(b));
      await tester.pumpAndSettle();
      expect(seen!.toARGB32(), b.toARGB32());
    });

    testWidgets('SpringReveal grows, shrinks, then builds nothing', (
      tester,
    ) async {
      const key = Key('revealed');
      Widget host(bool open) => MaterialApp(
        home: Align(
          alignment: Alignment.topCenter,
          child: SpringReveal(
            open: open,
            child: const SizedBox(key: key, height: 100, width: 100),
          ),
        ),
      );
      await tester.pumpWidget(host(false));
      expect(find.byKey(key), findsNothing);
      await tester.pumpWidget(host(true));
      await tester.pump(const Duration(milliseconds: 40));
      final h = tester.getSize(find.byType(SpringReveal)).height;
      expect(h, inExclusiveRange(0, 100));
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byType(SpringReveal)).height, 100);
      await tester.pumpWidget(host(false));
      await tester.pumpAndSettle();
      expect(find.byKey(key), findsNothing);
    });

    testWidgets('SpringSwitcher brings a leaving child back from where it is', (
      tester,
    ) async {
      final fades = <String, double>{};
      Widget host(String id) => MaterialApp(
        home: SpringSwitcher(
          transitionBuilder: (child, size, fade) => AnimatedBuilder(
            animation: fade,
            builder: (context, _) {
              fades[(child.key! as ValueKey<String>).value] = fade.value;
              return child;
            },
          ),
          child: SizedBox(key: ValueKey(id)),
        ),
      );
      await tester.pumpWidget(host('a'));
      await tester.pumpWidget(host('b'));
      await tester.pump(const Duration(milliseconds: 30));
      final leaving = fades['a']!;
      expect(leaving, inExclusiveRange(0, 1));
      await tester.pumpWidget(host('a'));
      await tester.pump(const Duration(milliseconds: 1));
      expect(fades['a']!, closeTo(leaving, 0.1));
      await tester.pumpAndSettle();
      expect(fades['a'], 1);
      expect(find.byKey(const ValueKey('b')), findsNothing);
    });
  });

  testWidgets('segmented groups give rows 24dp outer and 4dp inner corners', (
    tester,
  ) async {
    final seen = <SegmentPosition?>[];
    await _pump(
      tester,
      SegmentedListGroup(
        children: [
          for (var i = 0; i < 3; i++)
            Builder(
              builder: (context) {
                seen.add(SegmentScope.maybeOf(context));
                return const SizedBox(height: 10);
              },
            ),
        ],
      ),
    );
    expect(seen, [
      SegmentPosition.first,
      SegmentPosition.middle,
      SegmentPosition.last,
    ]);
    expect(
      SegmentPosition.first.radius(),
      const BorderRadius.vertical(
        top: Radius.circular(24),
        bottom: Radius.circular(4),
      ),
    );
    expect(SegmentPosition.only.radius(), BorderRadius.circular(24));
  });

  testWidgets('connected button group selects one value', (tester) async {
    var selected = 'all';
    await _pump(
      tester,
      StatefulBuilder(
        builder: (context, setState) => ConnectedButtonGroup<String>(
          buttons: const [
            ConnectedButton(value: 'all', label: 'All'),
            ConnectedButton(value: 'recent', label: 'Recent'),
            ConnectedButton(value: 'archived', label: 'Archived'),
          ],
          selected: selected,
          onSelected: (value) => setState(() => selected = value),
        ),
      ),
    );
    final handle = tester.ensureSemantics();
    expect(
      tester.getSemantics(find.bySemanticsLabel('All')),
      isSemantics(
        isButton: true,
        isSelected: true,
        hasSelectedState: true,
        isInMutuallyExclusiveGroup: true,
        hasTapAction: true,
      ),
    );
    await tester.tap(find.text('Recent'));
    await tester.pumpAndSettle();
    expect(selected, 'recent');
    expect(tester.getSize(find.bySemanticsLabel('Recent')).height, 48);
    handle.dispose();
  });

  testWidgets('split button runs its primary action and menu items', (
    tester,
  ) async {
    final pressed = <String>[];
    await _pump(
      tester,
      SplitButton(
        label: 'Allow once',
        menuTooltip: 'More options',
        onPressed: () => pressed.add('once'),
        items: [
          SplitButtonItem(
            label: 'Always allow',
            onPressed: () => pressed.add('always'),
          ),
        ],
      ),
    );
    await tester.tap(find.text('Allow once'));
    await tester.pumpAndSettle();
    await tester.tap(_m3eTooltip('More options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Always allow'));
    await tester.pumpAndSettle();
    expect(pressed, ['once', 'always']);
  });

  testWidgets('determinate wavy progress does not animate', (tester) async {
    await _pump(
      tester,
      const SizedBox(width: 200, child: WavyProgressIndicator(value: 0.4)),
    );
    await tester.pumpAndSettle();
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('shape marks show the label initial', (tester) async {
    await _pump(
      tester,
      ShapeMark(style: MarkStyle.forKey('garden'), label: 'garden'),
    );
    expect(find.text('G'), findsOneWidget);
  });
}

/// The split button's menu half, found by the library tooltip it carries.
Finder _m3eTooltip(String message) => find.byWidgetPredicate(
  (widget) => widget is M3ETooltip && widget.message == message,
);
