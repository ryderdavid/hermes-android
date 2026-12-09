# Proposal

## Why

The workspace navigation reads as plain Material 3, not Material 3
Expressive. On the Fold8 cover screen a full-width `NavigationBar` takes
88 dp with the gesture inset and the "New" button floats on its own above
it. On the unfolded screen the baseline `NavigationRail` has no expanded
state, and the "New" button sits in the far bottom corner of an 884 dp
screen, away from navigation.

Ryder compared the current navigation with three Expressive options in the
navigation mock (2026-12-08, https://claude.ai/artifact/6MKowB1GyBHELnCNcczpLE,
local copy `~/Code/handoffs/iui-build/nav-mock/`) and chose **option C**:
the expressive rail on the unfolded screen, with **option B** on the cover
screen.

## What Changes

- **Cover screen (narrower than 720 dp): floating navigation bar.** The
  full-width bar becomes a centred floating pill, 16 dp above the bottom
  system inset. Every destination shows its icon above its label (72 dp
  bar); the selected destination sits on a tonal `secondaryContainer` pill.
  Narrow windows (below about 390 dp) and labels that cannot fit switch to
  a compact icon-only bar (64 dp) with tooltips.
- **Docked "new chat" button.** The workspace's new-chat action moves from
  `Scaffold.floatingActionButton` into the dock beside the bar: a 56 dp
  `tertiaryContainer` button, icon-only with the tooltip "New chat", shown
  on every destination. It keeps `kWorkspaceNewChatButtonKey` and the
  existing action.
- **Unfolded screen (720 dp and wider): expressive navigation rail.** A
  menu button, a "New chat" extended button at the top, then the
  destinations as pills. Expanded (220 dp) shows labels beside icons;
  collapsed (96 dp) shows labels under the icons. It starts expanded and
  remembers the choice per device. The 1 dp divider goes.
- **Content clears the bar.** The bar floats over content (`extendBody`);
  the panes pad their lists by the bar's height so the last item is never
  covered. The bar hides while the keyboard is open.
- **Accessibility kept.** Each destination exposes its label, its selected
  state, "tab n of 5" and its badge count. Badges (Home attention, Activity
  blocked) keep working.
- **Motion on the app's springs.** Widths and positions move on
  `HermesSprings` spatial springs, colours on effects springs; reduced
  motion jumps.

## Capabilities

### New Capabilities

- `expressive-navigation`: the workspace's floating bar, docked new-chat
  button and expressive rail.

### Modified Capabilities

- `app-theming`: "Expressive navigation bar" now describes the floating
  bar instead of the 64 dp full-width bar for the workspace. The project
  screen's own bar is unchanged.

## Impact

- `lib/core/widgets/hermes_shell.dart` (layout, new-chat API, keyboard
  observer), a new `lib/core/widgets/hermes_navigation.dart` (bar, dock,
  rail), a small `nav_rail_preference.dart`, and `main.dart` (read the
  stored rail choice at start).
- `lib/core/screens/workspace_screen.dart`: passes the new-chat action to
  the shell instead of a FAB widget, on every destination.
- The five panes' main lists add `MediaQuery` bottom padding.
- New strings: "Collapse navigation", "Expand navigation" in every ARB.
- Tests and goldens that found `NavigationBar`/`NavigationRail` by type,
  and the shell and workspace goldens.
- No gateway change. No new dependency.
