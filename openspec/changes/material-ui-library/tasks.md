# Tasks

Repository: hermes-material, branch `feat/flutter-3-50-material-ui`. Bead: `hmy-3rfl`
(close it with "spec: material-ui-library").

## 1. Toolchain

- [x] 1.1 Flutter 3.50.2 private SDK; pubspec, release script, CI, CLAUDE.md pinned
  Verify: `flutter --version` in `.dart_tool/cpu4-sdk`; `flutter analyze`

## 2. Library swap

- [x] 2.1 Imports moved to material_ui; material_ui and material_3_expressive added
- [x] 2.2 LegacyMaterialBridge with generated bundled-Material theme; sync test
  Verify: `test/legacy_hermes_theme_sync_test.dart`, surface tests
- [x] 2.3 Scrim goldens regenerated (32%)

## 3. Components

- [x] 3.1 Springs, shapes, loading and progress from the libraries
- [x] 3.2 Buttons, button groups, split button, composer buttons; expressive variant in the theme
- [x] 3.3 Menus (server menu, overflow menus) and FABs
- [x] 3.4 Navigation bar and rail, large header, segmented lists
- [x] 3.5 Large headers become the M3E large flexible app bar
- [x] 3.6 Remaining custom widgets listed with reasons in design.md

## 4. Release

- [ ] 4.1 Goldens regenerated and reviewed; device-density renders shown to Ryder
- [ ] 4.2 Full checks; release 2.1.31-you.113; install on the Fold8
