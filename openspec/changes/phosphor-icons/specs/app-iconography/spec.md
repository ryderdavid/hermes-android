# Spec Delta

## Purpose

Which icon set the app draws, through which single place, at which weights, and how that stays true
as new UI is added. Owner decision 2026-12-08 (bead `hmy-hbzn`): Phosphor, not Material Symbols.

## ADDED Requirements

### Requirement: Phosphor icon set through one class
Every icon the app draws from an icon font SHALL come from the class `HermesIcons`
(`lib/core/theme/hermes_icons.dart`), which maps semantic names to Phosphor glyphs from a pinned
release of the official Phosphor fonts. App code outside that file SHALL NOT name a Material `Icons.*` glyph or a
Phosphor glyph directly. A glyph with no good Phosphor equivalent MAY stay Material, but only as a
`HermesIcons` name listed as an exception in the change that adds it.

#### Scenario: A new icon is needed
- **WHEN** a change adds a button that needs an icon not yet in `HermesIcons`
- **THEN** the change adds a semantic name to `HermesIcons` that maps to a Phosphor glyph, and the button uses that name

#### Scenario: Material icon used directly
- **WHEN** a Dart file under `lib/` other than `hermes_icons.dart` contains `Icons.`
- **THEN** `tools/check_no_material_icons.sh` and `flutter test` fail and name the file and line

#### Scenario: Swapping the set later
- **WHEN** a future change replaces Phosphor with another set
- **THEN** it edits `hermes_icons.dart` and no call site

### Requirement: Icon weights follow state
Icons SHALL use Phosphor's regular weight by default and its fill weight for a selected, on or active
state. Bold SHALL be used only where an icon must read below 18 dp. An icon's size SHALL NOT change
because of the swap.

#### Scenario: Selected destination
- **WHEN** a navigation destination or toggle is selected
- **THEN** its icon is the fill glyph, and the unselected icon is the regular glyph of the same shape

#### Scenario: Pinned chat
- **WHEN** a chat is pinned
- **THEN** its pin mark is the fill `push-pin` glyph, and the Pin action that is not yet applied shows the regular glyph

#### Scenario: Size kept
- **WHEN** an icon was drawn at 18 dp before the swap
- **THEN** it is drawn at 18 dp after it

### Requirement: Nav bar icons
The app's navigation bar and rail SHALL show Home as `house`, Chats as `chat-circle`, Projects as
`folder`, Activity as `lightning` and More as `dots-three`: regular when unselected and fill when
selected. The selected glyph SHALL swap from regular to fill with the bar's existing selection
animation, and each destination's accessibility label SHALL be unchanged.

#### Scenario: Opening Chats
- **WHEN** the user taps Chats in the bottom bar
- **THEN** the Chats icon changes from the regular `chat-circle` to the fill `chat-circle` as the selection indicator animates in, and Home changes back to the regular `house`

#### Scenario: TalkBack on the bar
- **WHEN** TalkBack focuses a destination
- **THEN** it reads the same label as before the swap (for example "Chats")

#### Scenario: Wide window
- **WHEN** the window is wide enough for the navigation rail
- **THEN** the rail shows the same glyphs and weights as the bottom bar

### Requirement: Framework-drawn buttons use the set
Back, close and drawer buttons that Flutter draws itself, and overflow menus that use the default
menu button, SHALL show the `HermesIcons` glyphs rather than Flutter's Material defaults.

#### Scenario: Back from a pushed screen
- **WHEN** a screen pushed on top of another shows an app bar back button
- **THEN** the button draws `HermesIcons.arrowBack` (Phosphor `arrow-left`)

### Requirement: Icon set is a recorded deviation from Material 3
Using Phosphor instead of Material Symbols SHALL be treated as a deliberate owner deviation from
Material 3 Expressive: it is recorded under "Material Expressive conformance" in the change that
made it, and the `HermesIcons` documentation names it. Colours, sizes, touch targets and contrast
floors of icons SHALL still follow `material-expressive-design`.

#### Scenario: Reviewing an icon against M3
- **WHEN** a UI review compares an icon with the M3 Expressive spec
- **THEN** the glyph's set is not a finding, while its colour role, size, target and contrast still are
