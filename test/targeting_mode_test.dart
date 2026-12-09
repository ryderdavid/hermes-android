// Placement rule G5: targeting is a mode, not a tap.
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/widgets/targeting_mode.dart';

import 'support/l10n_test_utils.dart';

/// A stand-in for content with its own controls: a button that counts its
/// taps, inside a list that scrolls.
class _Content extends StatefulWidget {
  const _Content({required this.controller});
  final ScrollController controller;

  @override
  State<_Content> createState() => _ContentState();
}

class _ContentState extends State<_Content> {
  int taps = 0;

  @override
  Widget build(BuildContext context) => ListView(
    controller: widget.controller,
    children: [
      SizedBox(
        height: 100,
        child: Center(
          child: FilledButton(
            key: const Key('content-button'),
            onPressed: () => setState(() => taps++),
            child: Text('Buy ($taps)'),
          ),
        ),
      ),
      const SizedBox(height: 2000),
    ],
  );
}

void main() {
  late TargetingModeController mode;
  late ScrollController scroll;
  late List<Offset> picked;

  setUp(() {
    mode = TargetingModeController();
    scroll = ScrollController();
    picked = [];
  });
  tearDown(() {
    mode.dispose();
    scroll.dispose();
  });

  Future<void> pump(WidgetTester tester, {bool longPress = false}) =>
      tester.pumpWidget(
        testAppWithL10n(
          Scaffold(
            appBar: AppBar(
              actions: [TargetingModeToggle(mode: mode, tooltip: 'Target')],
            ),
            body: TargetingRegion(
              mode: mode,
              longPress: longPress,
              onTarget: picked.add,
              child: _Content(controller: scroll),
            ),
          ),
        ),
      );

  int taps(WidgetTester tester) =>
      tester.state<_ContentState>(find.byType(_Content)).taps;

  testWidgets('with the mode off a tap reaches the content', (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(const Key('content-button')));
    await tester.pump();
    expect(taps(tester), 1);
    expect(picked, isEmpty);
    expect(find.byKey(const Key('targeting-layer')), findsNothing);
  });

  testWidgets('with the mode on a tap picks the element instead', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.byKey(const Key('targeting-mode-toggle')));
    await tester.pump();
    expect(mode.isOn, isTrue);

    final button = find.byKey(const Key('content-button'));
    final region = tester.getTopLeft(find.byType(TargetingRegion));
    await tester.tap(button);
    await tester.pump();
    expect(taps(tester), 0);
    expect(picked, hasLength(1));
    expect(picked.single, tester.getCenter(button) - region);

    // Off again: the content's tap works as before, and its state was kept
    // across both changes.
    await tester.tap(find.byKey(const Key('targeting-mode-toggle')));
    await tester.pump();
    await tester.tap(button);
    await tester.pump();
    expect(taps(tester), 1);
    expect(picked, hasLength(1));
  });

  testWidgets('with the mode on a drag still scrolls the content', (
    tester,
  ) async {
    await pump(tester);
    mode.toggle();
    await tester.pump();
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(scroll.offset, greaterThan(200));
    expect(picked, isEmpty);
  });

  testWidgets('a long press picks while the mode is off, and a tap still '
      'reaches the content', (tester) async {
    await pump(tester, longPress: true);
    final button = find.byKey(const Key('content-button'));
    await tester.longPress(button);
    await tester.pump();
    expect(picked, hasLength(1));
    expect(taps(tester), 0);
    await tester.tap(button);
    await tester.pump();
    expect(taps(tester), 1);
    expect(picked, hasLength(1));
  });

  testWidgets('the toggle says whether the mode is on', (tester) async {
    final handle = tester.ensureSemantics();
    await pump(tester);
    final toggle = find.byKey(const Key('targeting-mode-toggle'));
    expect(
      tester.getSemantics(toggle),
      isSemantics(isSelected: false, hasSelectedState: true, tooltip: 'Target'),
    );
    await tester.tap(toggle);
    await tester.pump();
    expect(tester.widget<IconButton>(toggle).isSelected, isTrue);
    expect(
      tester.getSemantics(toggle),
      isSemantics(isSelected: true, hasSelectedState: true, tooltip: 'Target'),
    );
    handle.dispose();
  });
}
