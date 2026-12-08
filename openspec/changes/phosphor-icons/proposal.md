# Proposal: Phosphor icons app-wide

## Why

Ryder compared the bottom nav bar drawn in two icon sets, Phosphor and Material Symbols Rounded, and
picked Phosphor, with `chat-circle` (the round chat bubble) for Chats (owner decision, 2026-12-08,
bead `hmy-hbzn`). Today the app draws about 870 icons from the legacy Material Icons font
(`Icons.*`), spread over 107 files, with no single place to change them.

## What changes

- **New capability `app-iconography`.** Every icon comes from Phosphor, through one class,
  `HermesIcons` (`lib/core/theme/hermes_icons.dart`), that maps semantic names to glyphs. Swapping
  the set later is one file. The glyphs are the official fonts of `phosphor_flutter` 2.1.0 (MIT),
  bundled as app fonts: the package's Dart code does not compile on Flutter 3.44 (design D1).
- **Weights.** Regular normally; fill for a selected, on or active state; bold only where an icon must
  read below 18 dp.
- **Nav bar.** Home `house`, Chats `chat-circle`, Projects `folder`, Activity `lightning`, More
  `dots-three`. Regular when unselected, fill when selected; the glyph swaps with the bar's existing
  selection animation.
- **Mapping table.** design.md maps every `Icons.*` the app used to a `HermesIcons` name and a
  Phosphor glyph. Seven glyphs with no good Phosphor equivalent keep Material for now and are listed
  as exceptions.
- **Framework defaults.** The back, close and drawer buttons Flutter draws itself use Phosphor through
  the theme's `ActionIconThemeData`; overflow menus get the Phosphor `dots-three-vertical`.
- **A check.** `tools/check_no_material_icons.sh` and a unit test fail when `Icons.` appears in `lib/`
  outside `hermes_icons.dart`. CI runs the script beside the colour check.
- **Licence.** Phosphor's MIT licence is added to `NOTICE.md`. Flutter's licence page lists it too,
  from the package.
- **Deviation from Material 3.** M3 assumes Material Symbols. Using Phosphor is a deliberate owner
  deviation, recorded in design.md under "Material Expressive conformance".

## Components and tokens used

- No new components. Icons sit in the same M3 components as before (NavigationBar, NavigationRail,
  IconButton, ListTile, chips, FABs) at the same sizes.
- Colour: unchanged; icons take `IconTheme` colours from the theme's colour roles.
- Motion: the NavigationBar and NavigationRail selection animation, unchanged.

## Out of scope

- Custom-painted glyphs that are not icon-font icons: the Lucide Reply glyph
  (`reply_line_icon.dart`), the chat marks' shapes, MockStudio's token packs.
- Changing what any control does, its label or its size.

## Impact

- `pubspec.yaml`: three Phosphor font families from `assets/fonts/phosphor/` (tree-shaken in release
  builds) and their licence file.
- Every file in `lib/` that used `Icons.*`; tests that found widgets by icon.
- Goldens with icons in them are regenerated (listed in the bead's report).
