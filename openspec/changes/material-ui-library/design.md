# Design: Flutter 3.50.2 and material_ui

## Toolchain decision

- **Flutter 3.50.2** (rev 7ba05ddf9b7af365a5d690bd7c42718d74a17a75, Dart
  3.14.2), from the stable channel, installed once at
  `~/development/flutter-3.50.2`. The release script copies it (APFS clone)
  into the checkout's private SDK `.dart_tool/cpu4-sdk` and refuses any other
  version or revision. `pubspec.yaml`: `sdk: ^3.14.0`, `flutter: '>=3.50.2'`.
- **Why not stay on 3.44.0 (upstream's pin).** `material_ui` 1.12+ and
  `material_3_expressive` need Flutter 3.47+. The M3E components cannot be
  used on 3.44.
- **Why 3.50.2.** Ryder chose it (2026-12-09); it is the current stable
  release and meets both packages' minimums (material_ui 1.13 and
  material_3_expressive 1.2.4 need 3.47+).

## Syncing from upstream

Upstream (`rusty4444/hermes-android`) still tests on Flutter 3.44 with the
bundled Material library. Effects on `scripts/sync-upstream.sh`:

- **Imports.** Every upstream file that imports
  `package:flutter/material.dart` conflicts on that line or analyzes with a
  deprecation. After a sync, run
  `dart fix --apply --code=migrate_design_widgets` on the files the merge
  touched, then `flutter analyze`.
- **Order.** Merge upstream on its own terms first, then fix up on 3.50.2 in
  a separate commit, so upstream's history stays readable.
- **New upstream screens** that use bundled widgets the kit replaced
  (PopupMenuButton, NavigationBar, FloatingActionButton) still work, because
  material_ui keeps those widgets; convert them to the M3E components when
  convenient.
- **New upstream dependencies** on the bundled library go behind
  `LegacyMaterialBridge` until they move.
- **CI.** The fork's workflows pin 3.50.2; upstream's pin is not used.

## Legacy bridge

`lib/core/theme/legacy_material.dart`:

- `legacyThemeOf(theme)` builds a bundled-Material `ThemeData` from
  `lib/core/theme/legacy_hermes_theme.g.dart`, which
  `tools/gen_legacy_theme.dart` generates from `hermes_theme.dart`
  (`test/legacy_hermes_theme_sync_test.dart` fails if they drift). It carries
  the scheme, the type scale of the surrounding theme, and the surface card's
  reduced-motion settings.
- `LegacyMaterialBridge` supplies that theme and bundled-Material
  localizations. The app root wraps every route in it; the a2ui renderer and
  the a2ui `Text` builder wrap their subtrees too.

## Remaining custom widgets

(Filled in from the conversion; each with the reason the library cannot
cover it.)

## Follow-ups

- `flutter_markdown` is discontinued: move to `flutter_markdown_plus`
  (material_ui-aware) and drop its bridge.
- `go_router` 18.x supports material_ui.
- `a2ui_flutter`: 0.6.0 is still on the bundled library; drop the bridge
  when it moves.
- `fl_chart`, `webview_flutter`: check each release for material_ui support.
