# app-theming Specification

## Purpose
How the app takes its colours, type and system chrome from Material 3 so it looks native on Android: wallpaper colours where available, user-chosen sources and theme modes, emphasized type, and no hard-coded colours.

## Requirements

### Requirement: Dynamic color by default
On Android 12 or later the app SHALL derive its light and dark color schemes from the system's wallpaper-based palette when the Color setting is *System*. *System* SHALL be the default for new installs.

#### Scenario: Pixel with wallpaper palette
- **WHEN** the app launches on Android 12+ with Color set to *System*
- **THEN** primary, secondary, tertiary, surface and container roles match the system dynamic palette

#### Scenario: Wallpaper changes while app is running
- **WHEN** the user changes wallpaper or system palette and returns to the app
- **THEN** the app's colors update without a restart

### Requirement: Seeded fallback below Android 12
When dynamic color is unavailable the app SHALL generate a full Material 3 tonal scheme from a seed color, and the Color setting SHALL hide or disable the *System* option.

#### Scenario: Android 11 device
- **WHEN** the app launches on Android 11 with no saved Color choice
- **THEN** the app uses the default seeded scheme and the Color setting shows *System* as unavailable

### Requirement: User-selectable color source
The Settings screen SHALL offer a Color choice of *System*, *Hermes gold*, and at least four preset seed colors. Selecting one SHALL apply immediately and persist across restarts and app backups.

#### Scenario: Choosing Hermes gold
- **WHEN** the user selects *Hermes gold*
- **THEN** the whole app re-themes to a tonal scheme seeded from `#D4AF37` with no restart, and the choice survives an app restart

### Requirement: Theme mode and pure black
The app SHALL honour Light, Dark and System theme modes. An optional *Pure black* toggle SHALL set dark-mode background and surface to `#000000` while keeping container roles tonal.

#### Scenario: Pure black in dark mode
- **WHEN** theme mode resolves to dark and *Pure black* is on
- **THEN** screen backgrounds are true black and cards, fields and sheets remain distinguishable surface containers

### Requirement: No hardcoded UI colors
Every color rendered by app widgets SHALL come from the active color scheme or a semantic color harmonized to it. Status meanings (success, warning, error, tool activity) SHALL remain distinguishable in every scheme.

#### Scenario: Gold no longer leaks into a dynamic theme
- **WHEN** Color is *System* and the wallpaper palette is blue
- **THEN** no screen, button, chip, badge or icon renders the upstream gold accent

#### Scenario: Error stays recognisable
- **WHEN** an error state renders under any color choice
- **THEN** it uses the scheme's error roles and meets 3:1 contrast for icons and 4.5:1 for text

### Requirement: Material 3 component sizing
Buttons SHALL use Material 3 sizes (40 dp default height, 48 dp minimum touch target) and the Filled / Tonal / Outlined / Text hierarchy, with at most one Filled button per view.

#### Scenario: Error state retry
- **WHEN** a screen fails to load
- **THEN** it shows an icon, title, supporting text and a single standard-height tonal or filled Retry button, not an oversized pill

### Requirement: System typography
Body and UI text SHALL use the Material 3 type scale in the bundled Google Sans Flex face—with the three body roles set app-wide to Body Large 16 logical px / 22 px nominal line height (height 22/16) / +0.25 letter spacing, Body Medium 14 logical px / 18 px nominal line height (height 18/14) / +0.125 letter spacing, and Body Small 12 logical px / 15 px nominal line height (height 15/12) / +0.20 letter spacing, while all other roles keep the M3 scale—fall back to the platform default sans-serif and then the system fallback fonts for glyphs it does not cover, honour the system font-size setting, keep the monospace family (13 px, 1.4 line height, +0.25 letter spacing) for code, paths and terminal output, and not use the Cinzel display face outside the app wordmark.

#### Scenario: Uncovered script
- **WHEN** a message contains Cyrillic, Greek, CJK or Arabic text
- **THEN** those glyphs render from the platform fallback fonts rather than as missing-glyph boxes, while Latin text stays in Google Sans Flex

#### Scenario: Large font setting
- **WHEN** the system font scale is 1.3
- **THEN** text scales accordingly and no list row, button or composer clips its label

#### Scenario: Chat message prose spacing
- **WHEN** a user or assistant message paragraph, including its bold and italic words, renders in a chat or thread view at the default font scale
- **THEN** it resolves to the app-wide Body Large role (Google Sans Flex 16 logical px, 22 px nominal line height / height 22/16, +0.25 letter spacing), activity rows and other body-medium text resolve to Body Medium (14/18, +0.125), supporting body-small text resolves to Body Small (12/15, +0.20), monospace keeps 13 px / 1.4 / +0.25, and headings and other non-body roles keep the M3 scale

### Requirement: Edge-to-edge system bars
The app SHALL draw edge-to-edge with transparent status and navigation bars whose icon contrast follows the active theme.

#### Scenario: Gesture navigation
- **WHEN** the device uses gesture navigation
- **THEN** content scrolls behind the gesture handle area and interactive controls are inset above it

### Requirement: Predictive back
The app SHALL opt in to Android predictive back so a back gesture previews the destination before committing, on every route that supports back.

#### Scenario: Back from a chat
- **WHEN** the user starts a back swipe inside a chat on Android 14+
- **THEN** the system shows the predictive back preview and releasing the swipe returns to the chat list

### Requirement: Emphasized typography
Screen titles and the single most important text on each screen SHALL use emphasized styles (heavier weight on the Material 3 type scale); body text SHALL keep regular weight and honour the system font size.

#### Scenario: Large header
- **WHEN** a destination such as Chats or Settings opens
- **THEN** its title renders as an emphasized 36sp headline at the top of the content, left-aligned

### Requirement: Expressive navigation bar
The bottom navigation bar SHALL be 64dp tall (plus system insets) with a secondary-container pill indicator and labels always shown.

#### Scenario: Phone width
- **WHEN** the workspace shows on a phone
- **THEN** the navigation bar is 64dp tall and every destination shows its label

#### Scenario: Project edge-to-edge navigation
- **WHEN** the project screen is visible with the keyboard closed
- **THEN** its navigation area and the space behind the system gesture indicator have an opaque themed background, and scrolling content stays above them

### Requirement: Transcript text roles
Message paragraphs (including bold and italic spans) SHALL use body-large in chats and threads at 16sp with a 22sp nominal line height and +0.25 letter spacing. Tool activity labels SHALL use body-medium. Headings, inline code, links and blockquotes SHALL keep their roles. Tool-call rows SHALL use compact density; other activity rows SHALL retain their 48dp minimum.

#### Scenario: Message paragraph size
- **WHEN** an assistant or user message paragraph renders at the default font scale
- **THEN** its text resolves to 16sp with a 22sp nominal line height (height 22/16) and +0.25 letter spacing

#### Scenario: Activity row size
- **WHEN** a tool activity row renders at the default font scale
- **THEN** its label resolves to 14sp with a 20sp line height and the row has a 40dp minimum height

#### Scenario: Thread view bubbles match
- **WHEN** a thread view shows the thread's messages
- **THEN** their paragraph text uses the same 16sp body-large role as the main chat

#### Scenario: Bold and italic follow the paragraph
- **WHEN** a message paragraph contains bold and italic words at the default font scale
- **THEN** the bold and italic words resolve to 16sp with the same 22sp line height and +0.25 letter spacing as the paragraph around them

#### Scenario: Headings and code unchanged
- **WHEN** a message contains a heading and inline code
- **THEN** the heading and the code render with the same styles as before this change
