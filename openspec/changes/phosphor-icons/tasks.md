# Tasks

Repository: hermes-material, branch `bead/hbzn-phosphor`. App only. Bead: `hmy-hbzn` (all tasks;
close it with "spec: phosphor-icons").

## 1. App

- [ ] 1.1 Bundle the Phosphor fonts of `phosphor_flutter` 2.1.0 (the package itself does not compile on Flutter 3.44); add the MIT licence to `NOTICE.md` and beside the fonts (D1)
  Verify: `flutter pub get`; `flutter analyze` reports "No issues found!"
- [ ] 1.2 `HermesIcons` in `lib/core/theme/hermes_icons.dart` with every name in the mapping table (D2, D3)
- [ ] 1.3 Phase a: nav bar and app shell (`hermes_shell.dart`, `main.dart`, theme and expressive kit), including `ActionIconThemeData` (D5, D6)
  Verify: `test/hermes_shell_test.dart` nav glyph test: regular glyphs unselected, fill on the selected destination, labels unchanged
- [ ] 1.4 Phase b: chat screen, composer, message actions, thread widgets and chat icons
- [ ] 1.5 Phase c: settings, projects and the other screens and widgets
- [ ] 1.6 Phase d: surfaces, canvas, MockStudio, catalog and preview widgets
- [ ] 1.7 `tools/check_no_material_icons.sh`, `test/tools/no_material_icons_test.dart`, CI step (D7)
  Verify: the test fails when an `Icons.` use is added to a file in `lib/`, and passes on the branch
- [ ] 1.8 Tests found by Material icon updated to `HermesIcons`; goldens with icons regenerated deliberately, light and dark, and listed in the report
  Verify: `flutter test` shows only the baseline failures, or none
- [ ] 1.9 Material Expressive conformance check against `material-expressive-design` (deviations in design.md)
- [ ] 1.10 Device build; check the nav bar, chat and settings on the Fold8, cover and unfolded, light and dark (needs-device-check)
