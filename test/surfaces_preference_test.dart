import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/surfaces_preference.dart';
import 'package:hermes_android/core/widgets/surfaces_setting_tile.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/l10n_test_utils.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    surfacesEnabled.value = false;
  });
  tearDown(() => surfacesEnabled.value = false);

  test('the setting is off until the owner turns it on', () async {
    final store = await SurfacesPreferenceStore.open();
    expect(store.read(), isFalse);
    expect(surfacesEnabled.value, isFalse);
  });

  test('the store round-trips the setting and broadcasts it', () async {
    final prefs = await SharedPreferences.getInstance();
    final store = SurfacesPreferenceStore(prefs);
    final seen = <bool>[];
    void listener() => seen.add(surfacesEnabled.value);
    surfacesEnabled.addListener(listener);
    addTearDown(() => surfacesEnabled.removeListener(listener));

    await store.save(true);
    expect(prefs.getBool(SurfacesPreferenceStore.preferenceKey), isTrue);
    expect(seen, [true]);

    // A second store over the same preferences reads what was saved.
    surfacesEnabled.value = false;
    expect(SurfacesPreferenceStore(prefs).read(), isTrue);
    expect(surfacesEnabled.value, isTrue);

    await store.save(false);
    expect(SurfacesPreferenceStore(prefs).read(), isFalse);
  });

  testWidgets('the Settings switch shows and changes the setting', (
    tester,
  ) async {
    await tester.pumpWidget(
      testAppWithL10n(const Scaffold(body: SurfacesSettingTile())),
    );
    await tester.pumpAndSettle();

    expect(find.text('Let Hermes show interactive cards'), findsOneWidget);
    expect(
      find.text(
        'Answers can arrive as cards with controls. '
        'Applies from the next connection.',
      ),
      findsOneWidget,
    );
    final tile = find.byKey(const Key('settings-ui-surfaces'));
    expect(tester.widget<SwitchListTile>(tile).value, isFalse);

    await tester.tap(tile);
    await tester.pumpAndSettle();

    expect(tester.widget<SwitchListTile>(tile).value, isTrue);
    expect(surfacesEnabled.value, isTrue);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(SurfacesPreferenceStore.preferenceKey), isTrue);

    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(surfacesEnabled.value, isFalse);
    expect(prefs.getBool(SurfacesPreferenceStore.preferenceKey), isFalse);
  });

  testWidgets('the switch reflects a stored on value', (tester) async {
    SharedPreferences.setMockInitialValues({
      SurfacesPreferenceStore.preferenceKey: true,
    });
    await tester.pumpWidget(
      testAppWithL10n(const Scaffold(body: SurfacesSettingTile())),
    );
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<SwitchListTile>(find.byKey(const Key('settings-ui-surfaces')))
          .value,
      isTrue,
    );
  });
}
