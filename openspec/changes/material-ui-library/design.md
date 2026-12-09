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

- **Android build tools.** Flutter 3.50's Gradle plugin refuses Gradle
  below 9.3.1, the Android Gradle Plugin below 9.1.1 and Kotlin below
  2.4.10. The project moves to the 3.50.2 templates' versions: Gradle
  9.5.0, AGP 9.3.1, Kotlin 2.4.20.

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

Each stays because the libraries cannot cover it (material_ui 1.13,
material_3_expressive 1.2.4).

Motion, shapes, progress (`lib/core/expressive/`):

- `SpringCurve`: material_ui has spring tokens (`Springs.expressive*`, which
  `HermesSprings` now aliases) but no curve form, and implicit animations
  take only a curve.
- `SpringValueBuilder`, `SpringColorBuilder`, `SpringReveal`,
  `SpringSwitcher`: neither library has spring-driven builder widgets. They
  run on the library's spring tokens.
- `showSpringDialog` (a2ui sequence and diagram views): `M3EDialog` would add
  dialog insets around full-view content and has no reduced-motion path.
- `ExpressiveMorphPainter` / `LoadingClock`: a busy project mark needs the
  morph as a filled background under a glyph; material_ui keeps `Morph`
  private, so the painter draws the library's `MaterialShapeBorder`
  interpolation on androidx's loading timing.
- `ExpressiveShape` remains as a name for the marks; every value is a
  `MaterialShapes` shape. "soft" (the unassigned mark) is the rounded
  `square`, the nearest library shape.
- `ExpressiveLoadingIndicator`, `WavyProgressIndicator`: thin adapters over
  `M3ELoadingIndicator` and `M3EProgressIndicator.linearWavy`, kept for the
  20dp size (the library accepts 24–240dp only) and to stop the wave when
  progress is known or motion is reduced.

Navigation (`hermes_shell.dart`, `project_detail_screen.dart`):

- `HermesNavigationTheme` configures the M3E bar and rail for the accent
  selection (`nav-accent-selection`): the bar's selected colours are
  methods on its theme, so a small theme subclass overrides them.
- Bar label fitting along the font's width axis, 10/9sp labels and a 1.3×
  text-scale cap: the library's 12sp labels with no cap wrap in long
  locales.
- `autoLayout: false`: the library's side-by-side items from 600dp overflow
  five destinations below 720dp, where the rail takes over.
- Badges through `M3EBadge(maxCount: 99)` (the library caps at 999+), and
  spoken labels with "Tab n of 5" and the badge count, as before.
- Reduced motion: the library pops the selected icon regardless, so the
  theme swaps in an instant spring when animations are off.
- Project screen bottom inset: the M3E bar reads the raw view padding and
  ignores a `MediaQuery` override, so it sits in a padded backdrop.
- Extended FAB: wrapped in `Semantics(excludeSemantics)` (the library speaks
  only the label's first word) and capped at 1.5× text (its label does not
  shrink).

Lists (`segmented_list.dart`): `SegmentedListGroup`, `SegmentedTile` and
`TonalIcon` are adapters over `M3EList`, `M3EListItem`/`M3EListRowSurface`
and `M3EListAvatar`. The library item shows one title line and at most two
subtitle lines; `subtitleMaxLines` above 2 has no effect.

Buttons (`buttons.dart`, composer, theme):

- `hermesTheme` sets `StyleVariant.material3Expressive` on the filled,
  elevated, outlined and icon button themes and drops their own size,
  padding and shape, so the library's press morph applies. Text and
  segmented buttons have no expressive variant in material_ui. The
  bundled-Material copy has no `StyleVariant`; the generator strips it and
  those widgets keep M3 defaults.
- `ConnectedButtonGroup` lays out its own row of the library's connected
  `M3EButton`s instead of using `M3EButtonGroup`: the group fixes each
  segment's height, which makes a small segment's touch target 40dp, below
  the 48dp floor, and its connected type always stretches across the row.
  `ConnectedButtonView` stays as the 48dp, labelled wrapper. Icon-only
  segments use material_ui `Tooltip` (the library's `M3ETooltip` does not
  open on long-press).
- `SplitButton` is a thin adapter over `M3ESplitButton.filled` with
  `M3EMenuEntry` items; its height is capped because the library stretches
  in loose constraints. The approval dialog shows its sending indicator
  beside the button (the library button has no slot for it).
- Composer controls are material_ui `IconButton.filled`/`.filledTonal` on
  the expressive variant at the 44dp the chat-composer spec requires; Stop
  is the `square` shape variant (12dp corners, was 14).
- `ChatEndAffordanceMotion` (show and hide springs) and an `AnimatedSize`
  stay around `M3EExtendedFab`: the library has an appear morph but no hide
  or retargeting, and jumps to a new width when the label changes.
- Deviation: material_ui animates an icon button's shape change with its
  own short curve, not a spring, so Send→Stop no longer springs (no caller
  switches that button between the two today).

Menus and FABs (`menu.dart`, screens):

- `showExpressiveMenu`, `ExpressiveMenuAnchor` and `ExpressiveMenuButton`
  (in place of PopupMenuButton) are thin adapters over the library's
  `M3EMenuPopup`, the popup behind `M3EMenu`/`showM3EMenu`. They exist
  because `showM3EMenu` builds the popup under the root overlay's theme,
  where the app cannot apply its recorded selection colour
  (secondaryContainer, `real-menu-dock`); they also open without the spring
  under reduced motion, keep the menu's width on narrow screens (the
  library's placement throws below about 260dp), and tell screen readers
  which row is selected or checked (the library's row sets no such
  semantics).
- Entries pass Phosphor icons as their leading widget (the library's
  default check and box are Material glyphs); keys that tests use ride on
  that leading widget, since library entries take no key.
- Library rows are one line; long supporting text is cut off.
- `ExpressiveMenuSurface` and `ExpressiveMenuTransition` remain for the
  message copy pill, which is not a list menu and for which the library
  exposes no menu surface widget.
- The text-selection toolbar in `message_selection_area.dart` is the
  platform's adaptive selection toolbar, not a menu.
- FABs are `M3EFab` (56dp, primary container) wrapped in `MergeSemantics`:
  the library's tooltip adds an unlabelled long-press node.
- Known library issue: menu rows read their label twice (bead
  `hmy-3rfl.6`).

Large headers (settings, appearance, Gemini, MCP apps, keys, key detail):

- Each screen's app bar and in-content `LargeHeader` became one
  `M3EAppBar.top(variant: largeFlexible)` from `largeFlexibleAppBar()`
  (`large_app_bar.dart`), which collapses from 120dp to 64dp on scroll.
- The back button is the framework `BackButton`, shown when the route can
  be dismissed: the library's implied back button has no accessible label.
- The title is one line scaled down to fit: the library lets the large
  title wrap but keeps the bar height, so a second line overflowed.
- Key detail keeps its 56dp icon in the content: the bar has no slot for
  an icon beside the headline.

Not yet converted: the app's own rows inside segmented groups (settings
rows, home, project and activity cards, chat rows) still draw their own
containers; moving them to `M3EListItem` is a follow-up.

## Follow-ups

- `flutter_markdown` is discontinued: move to `flutter_markdown_plus`
  (material_ui-aware) and drop its bridge.
- `go_router` 18.x supports material_ui.
- `a2ui_flutter`: 0.6.0 is still on the bundled library; drop the bridge
  when it moves.
- `fl_chart`, `webview_flutter`: check each release for material_ui support.
