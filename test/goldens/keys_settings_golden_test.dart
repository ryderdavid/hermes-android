// Goldens for Settings › Keys (openspec keys-settings 3.1, 3.2): the list
// (artboard 1) and the slot detail (artboard 2), light and dark, from the
// keys.list / keys.get fixture.
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/key_slot.dart';
import 'package:hermes_android/core/screens/key_detail_screen.dart';
import 'package:hermes_android/core/screens/keys_settings_screen.dart';
import 'package:hermes_android/core/services/key_restore_window.dart';

import '../support/fake_keys_source.dart';
import 'golden_harness.dart';

final _lightDark = goldenMatrix
    .where((v) => v.name == 'light_blue' || v.name == 'dark_blue')
    .toList(growable: false);

KeySlot _slot(String id) =>
    KeySlot.listFromJson(keysListFixture()).slots.firstWhere((s) => s.id == id);

void main() {
  for (final variant in _lightDark) {
    testWidgets('keys list ${variant.name}', (tester) async {
      await pumpGolden(
        tester,
        KeysSettingsScreen(source: FakeKeysSource(), now: () => keysFixtureNow),
        variant: variant,
      );
      await matchGolden(tester, 'keys/list_${variant.name}.png');
    });

    testWidgets('key detail ${variant.name}', (tester) async {
      await pumpGolden(
        tester,
        KeyDetailScreen(
          source: FakeKeysSource(),
          slot: _slot('MCP_FASTMAIL_API_KEY'),
          now: () => keysFixtureNow,
        ),
        variant: variant,
      );
      await matchGolden(tester, 'keys/detail_${variant.name}.png');
    });

    testWidgets('key detail failing ${variant.name}', (tester) async {
      await pumpGolden(
        tester,
        KeyDetailScreen(
          source: FakeKeysSource(),
          slot: _slot('YNAB_API_KEY'),
          now: () => keysFixtureNow,
        ),
        variant: variant,
      );
      await matchGolden(tester, 'keys/detail_failing_${variant.name}.png');
    });

    // keys-settings 3.6: a replacement failed its test minutes ago.
    testWidgets('key detail restore ${variant.name}', (tester) async {
      await pumpGolden(
        tester,
        KeyDetailScreen(
          source: FakeKeysSource(),
          slot: _slot('YNAB_API_KEY'),
          restoreWindows: KeyRestoreWindows(clock: () => keysFixtureNow)
            ..open('YNAB_API_KEY'),
          now: () => keysFixtureNow,
        ),
        variant: variant,
      );
      await matchGolden(tester, 'keys/detail_restore_${variant.name}.png');
    });
  }
}
