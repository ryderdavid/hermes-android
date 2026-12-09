// Goldens for the add/replace sheet (openspec keys-settings 3.3, artboard
// 3) over the Fastmail key page: entry with a pasted key, the biometric
// step, saved, and a rejected key with "Restore previous key"; light and
// dark.
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/models/key_slot.dart';
import 'package:hermes_android/core/screens/key_detail_screen.dart';
import 'package:hermes_android/core/services/key_restore_window.dart';
import 'package:hermes_android/core/widgets/key_sheet.dart';

import '../support/fake_keys_source.dart';
import 'golden_harness.dart';

final _lightDark = goldenMatrix
    .where((v) => v.name == 'light_blue' || v.name == 'dark_blue')
    .toList(growable: false);

KeySlot _fastmail() =>
    KeySlot.singleFromJson(keysGetFixture('MCP_FASTMAIL_API_KEY'))!;

/// The Fastmail page with the sheet open and a key typed in.
Future<void> _openSheet(
  WidgetTester tester,
  GoldenVariant variant, {
  FakeKeysSource? source,
  FakeKeyConfirmer? confirmer,
}) async {
  await pumpGolden(
    tester,
    KeyDetailScreen(
      source: source ?? FakeKeysSource(),
      slot: _fastmail(),
      confirmer: confirmer ?? FakeKeyConfirmer(),
      restoreWindows: KeyRestoreWindows(),
      now: () => keysFixtureNow,
    ),
    variant: variant,
  );
  await tester.tap(find.text('Replace key'));
  await tester.pumpAndSettle();
  await tester.enterText(
    find.byKey(KeySheet.fieldKey),
    'fmu1-0000000000000000-9c1e',
  );
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
}

void main() {
  for (final variant in _lightDark) {
    testWidgets('key sheet entry ${variant.name}', (tester) async {
      await _openSheet(tester, variant);
      await matchGolden(tester, 'keys/sheet_entry_${variant.name}.png');
    });

    testWidgets('key sheet confirm ${variant.name}', (tester) async {
      final confirmer = FakeKeyConfirmer()..gate = Completer<void>();
      await _openSheet(tester, variant, confirmer: confirmer);
      await tester.tap(find.byKey(KeySheet.saveKey));
      await tester.pumpAndSettle();
      await matchGolden(tester, 'keys/sheet_confirm_${variant.name}.png');
      confirmer.gate!.complete();
      await tester.pumpAndSettle();
    });

    testWidgets('key sheet saved ${variant.name}', (tester) async {
      await _openSheet(tester, variant);
      await tester.tap(find.byKey(KeySheet.saveKey));
      await tester.pumpAndSettle();
      await matchGolden(tester, 'keys/sheet_saved_${variant.name}.png');
    });

    testWidgets('key sheet rejected ${variant.name}', (tester) async {
      await _openSheet(
        tester,
        variant,
        source: FakeKeysSource(setOutcome: 'failing'),
      );
      await tester.tap(find.byKey(KeySheet.saveKey));
      await tester.pumpAndSettle();
      await matchGolden(tester, 'keys/sheet_rejected_${variant.name}.png');
    });
  }
}
