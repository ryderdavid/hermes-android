# Tasks

Bead: hmy-1309. Repo: hermes-material (beads prefix `hmy-`). Closing the
bead cites "spec: expressive-navigation".

## 1. Spec

- [ ] 1.1 Write this change and record the owner's choice (option C, cover
  B) and the default decisions EN3–EN8. Verify `openspec validate
  expressive-navigation --strict` passes.

## 2. Widgets

- [ ] 2.1 `HermesFloatingNavBar` and `HermesNavDock` (EN3–EN5, EN9,
  EN10). Verify with widget tests: selection, semantics ("Tab n of 5",
  selected, badge), labels shown at 412 dp, compact at 360 dp, no
  overflow at 360 dp and 320 dp with 200 % text.
- [ ] 2.2 `HermesExpressiveRail` (EN6, EN9, EN10) and
  `NavRailPreferences`. Verify with widget tests: starts expanded at
  220 dp, collapses to 96 dp, the choice is saved and read back, menu
  button labels.

## 3. Shell and workspace

- [ ] 3.1 Wire the dock and rail into `HermesShell`: `extendBody`, dock at
  `viewPadding.bottom + 16`, hidden while the keyboard is open (EN7, EN8),
  `onNewChat`/`newChatKey` instead of a FAB widget. Verify with widget
  tests: keyboard hides the bar; the pane's padding includes the bar.
- [ ] 3.2 `WorkspaceScreen` passes the new-chat action on every
  destination; panes pad their lists by `MediaQuery` padding; `main.dart`
  reads the rail choice. Verify the new-chat button is on every
  destination and still opens the new-chat sheet.
- [ ] 3.3 Add "Collapse navigation" and "Expand navigation" to every ARB
  and run `flutter gen-l10n`.

## 4. Tests and goldens

- [ ] 4.1 Update the tests that found `NavigationBar`/`NavigationRail` by
  type (`hermes_shell_test.dart`, `workspace_screen_test.dart`).
- [ ] 4.2 Regenerate the shell goldens (cover and unfolded, expanded and
  collapsed; light, dark, pure black) and the workspace screen goldens that
  show the bar. Verify by viewing them.
- [ ] 4.3 `flutter analyze` clean; full `flutter test` against the
  baseline; `tools/check_no_material_icons.sh` and
  `tools/check_no_hardcoded_colors.sh` clean.
