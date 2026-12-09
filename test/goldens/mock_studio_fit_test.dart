import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/expressive/buttons.dart';

import '../mock_studio/fake_studio_page.dart';
import '../mock_studio/studio_harness.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

/// The Studio switchers drop their labels, then become menus, when their
/// row is too narrow (hmy-b9hc.4.9). Here, not in test/mock_studio, because
/// the fit is measured and only the real fonts this folder loads give the
/// widths a person sees.
void main() {
  const groups = [
    'mock-platform-group',
    'mock-width-group',
    'mock-state-group',
  ];
  const fourTargets = ['android-m3e', 'ios-26', 'macos-26', 'web-saas'];

  Future<StudioHarness> studio(
    WidgetTester tester, {
    required Size size,
    required double textScale,
    List<String> targets = fourTargets,
  }) async {
    final h = StudioHarness();
    h.envelope = mockEnvelope(
      payload: {...threadsPayload(), 'targets': targets},
    );
    await h.pump(tester, size: size, textScale: textScale);
    await h.ready(tester);
    await tester.pumpAndSettle();
    return h;
  }

  Iterable<ConnectedButtonView> segments(WidgetTester tester, String group) =>
      tester.widgetList<ConnectedButtonView>(
        find.descendant(
          of: find.byKey(Key(group)),
          matching: find.byType(ConnectedButtonView),
        ),
      );

  testWidgets('at 360dp with 200% text the switchers show icons only', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final h = await studio(tester, size: const Size(360, 800), textScale: 2);
    expect(tester.takeException(), isNull);
    for (final group in groups) {
      final views = segments(tester, group);
      expect(views, isNotEmpty, reason: group);
      expect(views.every((v) => v.iconOnly), isTrue, reason: group);
    }
    for (final element in find.byType(ConnectedButtonView).evaluate()) {
      final size = (element.renderObject! as RenderBox).size;
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
    }
    for (final label in ['Android', 'Compact', 'Medium', 'Loading']) {
      expect(find.text(label), findsNothing, reason: label);
    }
    // The text size is the user's, not shrunk to fit.
    final scaler = MediaQuery.textScalerOf(
      tester.element(find.byKey(const Key('mock-state-group'))),
    );
    expect(scaler.scale(10), 20);

    // TalkBack reads the full name.
    expect(
      tester.getSemantics(find.byKey(const Key('mock-state-loading'))),
      matchesSemantics(
        label: 'Loading',
        isButton: true,
        hasSelectedState: true,
        isInMutuallyExclusiveGroup: true,
        hasTapAction: true,
      ),
    );
    expect(
      tester.getSemantics(find.byKey(const Key('mock-platform-macos-26'))),
      matchesSemantics(
        label: 'macOS',
        isButton: true,
        hasSelectedState: true,
        isInMutuallyExclusiveGroup: true,
        hasTapAction: true,
      ),
    );

    // Long-press shows it.
    await tester.longPress(find.byKey(const Key('mock-width-medium')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Medium'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 2));

    // A tap still picks.
    await tester.tap(find.byKey(const Key('mock-state-error')));
    await tester.pump();
    expect(h.page.of('view').last['state'], 'error');
    semantics.dispose();
  });

  testWidgets('at 412dp with 100% text the switchers show labels', (
    tester,
  ) async {
    await studio(tester, size: const Size(412, 892), textScale: 1);
    for (final group in groups) {
      expect(segments(tester, group).any((v) => v.iconOnly), isFalse);
    }
    for (final label in [
      'Android',
      'iOS',
      'macOS',
      'Web',
      'Compact',
      'Medium',
      'Expanded',
      'Populated',
      'Loading',
      'Empty',
      'Error',
    ]) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
  });

  testWidgets('when even the icons do not fit a switcher becomes a menu', (
    tester,
  ) async {
    // 220dp leaves a 196dp row: four 48dp icons need 198dp, three 148dp.
    final h = await studio(tester, size: const Size(220, 800), textScale: 2);
    expect(find.byKey(const Key('mock-state-group')), findsNothing);
    expect(find.byKey(const Key('mock-platform-group')), findsNothing);
    expect(find.byKey(const Key('mock-state-group-menu')), findsOneWidget);
    expect(find.byKey(const Key('mock-platform-group-menu')), findsOneWidget);
    expect(
      segments(tester, 'mock-width-group').every((v) => v.iconOnly),
      isTrue,
    );
    // The menu button names the current choice, at least 48dp.
    final menu = find.byKey(const Key('mock-state-group-menu'));
    expect(
      find.descendant(of: menu, matching: find.text('Populated')),
      findsOneWidget,
    );
    expect(tester.getSize(menu).height, greaterThanOrEqualTo(48));

    await tester.tap(menu);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('mock-state-empty')));
    await tester.pumpAndSettle();
    expect(h.page.of('view').last['state'], 'empty');
    expect(
      find.descendant(of: menu, matching: find.text('Empty')),
      findsOneWidget,
    );
  });

  testWidgets('the single-target chip keeps its name at 360dp, 200%', (
    tester,
  ) async {
    await studio(
      tester,
      size: const Size(360, 800),
      textScale: 2,
      targets: const ['android-m3e'],
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('mock-platform-chip')),
        matching: find.text('Android'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('the single-target chip shows the icon when its name does '
      'not fit', (tester) async {
    final semantics = tester.ensureSemantics();
    final chip = find.byKey(const Key('mock-platform-chip'));
    await studio(
      tester,
      size: const Size(200, 800),
      textScale: 3,
      targets: const ['android-m3e'],
    );
    expect(find.text('Android'), findsNothing);
    expect(
      find.descendant(of: chip, matching: find.byIcon(HermesIcons.android)),
      findsOneWidget,
    );
    expect(tester.getSemantics(chip).label, contains('Android'));
    expect(tester.getSize(chip).height, greaterThanOrEqualTo(48));
    // It still opens the "More platforms" menu.
    await tester.tap(chip);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('mock-add-platform-ios-26')), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('the measured width is the laid-out width', (tester) async {
    for (final scale in [1.0, 2.0]) {
      for (final iconOnly in [false, true]) {
        final buttons = [
          for (final (label, icon) in [
            ('Populated', HermesIcons.viewAgenda),
            ('Loading', HermesIcons.hourglassEmpty),
            ('Empty', HermesIcons.inbox),
          ])
            ConnectedButton(
              value: label,
              label: label,
              icon: iconOnly ? icon : null,
            ),
        ];
        late double measured;
        await tester.pumpWidget(
          MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: Scaffold(
              body: Align(
                alignment: Alignment.topLeft,
                child: Builder(
                  builder: (context) {
                    measured = ConnectedButtonGroup.naturalWidth(
                      context,
                      buttons,
                      iconOnly: iconOnly,
                    );
                    return ConnectedButtonGroup<String>(
                      key: const Key('g'),
                      buttons: buttons,
                      iconOnly: iconOnly,
                      selected: 'Loading',
                      onSelected: (_) {},
                    );
                  },
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final actual = tester.getSize(find.byKey(const Key('g'))).width;
        final reason = 'scale $scale, iconOnly $iconOnly';
        // Never short (labels would be cut), at most 1dp a label over.
        expect(measured, greaterThanOrEqualTo(actual - 0.01), reason: reason);
        expect(measured - actual, lessThan(3.01), reason: reason);
      }
    }
  });
}
