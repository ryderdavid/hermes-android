import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/expressive/expressive.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('menu rows tell a screen reader which is selected and checked', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: ExpressiveMenuButton<String>(
              icon: const Icon(HermesIcons.check),
              selectedValue: 'b',
              entries: (_) => [
                M3EMenuSelectable(
                  label: 'Alpha',
                  value: 'a',
                  leading: ExpressiveMenu.check(selected: false),
                ),
                M3EMenuSelectable(
                  label: 'Beta',
                  value: 'b',
                  leading: ExpressiveMenu.check(selected: true),
                ),
                M3EMenuToggleable(
                  label: 'Spoken replies',
                  checked: true,
                  leading: ExpressiveMenu.checkbox(checked: true),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(ExpressiveMenuButton<String>));
    await tester.pumpAndSettle();

    expect(
      tester.getSemantics(find.text('Beta')),
      // The library's row also repeats its label (row label plus the
      // merged text); only the state is checked here.
      containsSemantics(
        isSelected: true,
        hasSelectedState: true,
        isInMutuallyExclusiveGroup: true,
        isButton: true,
      ),
    );
    expect(
      tester.getSemantics(find.text('Alpha')),
      containsSemantics(isSelected: false, hasSelectedState: true),
    );
    expect(
      tester.getSemantics(find.text('Spoken replies')),
      containsSemantics(isChecked: true, hasCheckedState: true),
    );
    handle.dispose();
  });
}
