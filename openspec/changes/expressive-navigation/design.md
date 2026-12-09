# Design

Decision numbers here are `EN1`, `EN2`, … The visual reference is the
navigation mock (option C, cover from option B):
https://claude.ai/artifact/6MKowB1GyBHELnCNcczpLE, local copy
`~/Code/handoffs/iui-build/nav-mock/index.html` with `option-b*.png` and
`option-c.png`.

## Context

- `HermesShell` (`lib/core/widgets/hermes_shell.dart`) draws a Flutter
  `NavigationBar` below 720 dp and a `NavigationRail` plus a 1 dp divider
  at 720 dp and wider. It owns the workspace FAB so the FAB never covers
  the bar.
- `WorkspaceScreen` passes `FloatingActionButton.extended("New")` keyed
  `kWorkspaceNewChatButtonKey`, only on Home and Chats.
- The Expressive kit (`lib/core/expressive/`) has `HermesSprings`,
  `SpringValueBuilder` and `SpringColorBuilder`; the springs jump under
  reduced motion.
- The workspace Scaffold resizes for the keyboard, so the shell's own
  `MediaQuery` has no `viewInsets` while the keyboard is open.
- Preferences such as chat icons are read once at app start into a
  `ValueNotifier` (`ChatIconPreferences.read()` in `main.dart`).

## Goals / Non-Goals

**Goals**

- Match the mock's option C (unfolded) and option B (cover) in shape,
  colour roles and motion.
- Keep every navigation behaviour: lazy panes, kept-alive panes, badges,
  re-tap no-op, the new-chat action and its key.
- No overflow at 320–412 dp and up to 200 % text.

**Non-Goals**

- The project screen's own `NavigationBar` (`project_detail_screen.dart`).
- Moving the Projects pane's own "New project" FAB.
- Changing the 720 dp breakpoint.

## Decisions

### EN1. Option C with option B on the cover screen (owner, 2026-12-08)

Below 720 dp: floating bar plus docked new-chat button (option B). At
720 dp and wider: the expressive rail (option C). Ryder picked this from
the mock.

### EN2. Custom widgets, not Flutter navigation widgets

Flutter 3.44 has no floating toolbar, flexible navigation bar or expressive
rail. Stock `NavigationRail(extended:)` only puts the indicator behind the
icon and animates on a fixed curve. So `HermesFloatingNavBar`,
`HermesNavDock` and `HermesExpressiveRail` live in
`lib/core/widgets/hermes_navigation.dart`, built from `Material`,
`InkWell`, `Badge` and the kit's spring builders. They reproduce the stock
semantics themselves (EN9).

### EN3. Cover bar: labels shown, tonal pill (decision, owner may tune)

Every destination shows its icon above its label: a 72 dp bar (6 dp
padding, 60 dp items up to 64 dp wide, 20 dp item corners). The selected
destination sits on a `secondaryContainer` pill behind icon and label, its
icon and label in `onSecondaryContainer`; the others use
`onSurfaceVariant`. The bar is a stadium in `surfaceContainer` (light) or
`surfaceContainerHigh` (dark and pure black, so it stays visible on
black), elevation 3. Labels are 11 sp medium, text scale clamped at 1.3×
as `NavigationBar` does, narrowed on the font's `wdth` axis (down to 75)
before they would not fit.

The mock's "hidden labels" variant was not chosen: Material 3 says
navigation bars show labels.

### EN4. New-chat button: tertiaryContainer, every destination (decision)

A 56 dp `FloatingActionButton` in `tertiaryContainer` /
`onTertiaryContainer`, 16 dp corners, icon-only on the cover with the
tooltip "New chat", docked 12 dp to the end of the bar. It shows on
**every** destination, so the bar never re-centres and the mock's
hide/re-centre motion is not built. It keeps `kWorkspaceNewChatButtonKey`
and `WorkspaceScreen._startNewChat`. The shell takes `onNewChat` and
`newChatKey` instead of a FAB widget, because the button's form differs
between the dock and the rail. The rail's extended "New chat" button uses
the same role, so the action looks the same in both postures (the mock
drew it in `primaryContainer` on the rail).

### EN5. Narrow windows compact the bar (decision)

The dock keeps 12 dp side margins. The labelled bar is used when the
window is at least 390 dp wide and every label fits its item (measured
with the clamped text scale and `wdth` narrowing). Otherwise the bar is
compact: 64 dp, 48 dp icon-only items (narrower only below about 340 dp),
labels in tooltips and semantics. At 412 dp: 5 × 61.6 + 12 + 12 gap +
56 = 388 dp. At 360 dp compact: 5 × 48 + 16 + 12 + 56 = 324 dp.
Labelled items are 64 dp (61.6 dp at 412 dp); they widen past 64 dp only
when a label needs it and the window has room, so a long translation on a
wide split-screen window keeps its labels instead of compacting.

### EN6. Rail: expanded 220 dp / collapsed 96 dp, remembered per device (decision)

20 dp padding; a 48 dp menu button; 8 dp; the 56 dp "New chat" button;
28 dp; then destinations. Expanded: 56 dp tall pills hugging icon and
label (16 dp before the icon, 12 dp gap, 20 dp after the label, 28 dp
corners). Collapsed: a 56 × 32 dp indicator with the label 4 dp below it,
64 dp per item. The labels stay visible in both states. The rail starts
expanded; the choice is stored in `SharedPreferences` key
`nav_rail_expanded` (`NavRailPreferences`), read at app start into
`navRailExpanded`. The menu button's tooltip and semantics label are
"Collapse navigation" / "Expand navigation". The column scrolls if the
window is too short. The divider goes; the rail sits on `surface`.

### EN7. The bar floats over content; lists pad themselves (decision)

The shell's Scaffold uses `extendBody: true` with the dock as
`bottomNavigationBar`, so panes see the dock's height in
`MediaQuery.padding.bottom`. The five panes' main lists add that padding to
their own bottom padding. The dock sits at `viewPadding.bottom + 16`, so
3-button navigation lifts it with the inset.

### EN8. The bar hides while the keyboard is open (decision)

The workspace Scaffold strips `viewInsets` from its body, so the shell
observes window metrics (`WidgetsBindingObserver.didChangeMetrics`) and
reads `View.viewInsets.bottom`. While it is above zero the dock is not
built, and the content padding drops with it.

### EN9. Semantics like the stock widgets (decision)

Each destination is one semantics node: button, `selected` state, label
"<name>\n<badge count, if any>\nTab n of 5" (the localized
`MaterialLocalizations.tabLabel`, as `NavigationBar` uses), and a tap
action. The name comes first so TalkBack reads it first. Compact items
and the collapsed rail's "New chat" also get tooltips.

### EN10. Motion (decision)

- Selection pill: width factor 0.6 → 1 on `spatialDefault`; fill and
  icon/label colour on `effectsDefault` (`SpringColorBuilder`).
- Rail: width, pill height, item height and label reveal on one
  `spatialDefault` value; label opacity follows it, clamped to 0–1. The
  rail's width may overshoot when expanding and never goes below 96 dp.
- Reduced motion: the kit's builders jump to the target.

## Material 3 Expressive conformance

Followed:

- Floating, stadium-shaped bar inset from the edges; tonal selected pill;
  56 dp FAB beside the bar (the reference's "docked toolbar with FAB").
- Expressive rail with menu toggle, extended FAB at the top, collapsed
  96 dp and expanded 220 dp widths, labels visible in both.
- Spatial springs for size and position, effects springs for colour.
- 48 dp minimum touch targets (except the compact bar below about 340 dp,
  below).

Deviations:

- **Custom widgets** (EN2): Flutter 3.44 ships no M3E navigation widgets,
  so the components are Hermes widgets and must keep their own semantics
  and tests. When Flutter ships them, replace these.
- **Labels in the floating bar**: M3E's floating toolbar is often
  icon-only; Hermes keeps labels (72 dp bar) for recognisability and drops
  them only in the compact bar (EN5).
- **Compact items below ~340 dp** are narrower than 48 dp (42 dp at
  320 dp) so bar and button still fit.
- **New-chat button on every destination** (EN4), where M3 suggests a FAB
  only where its action applies; it always starts a chat, so it applies
  everywhere.
- **tertiaryContainer FAB** in both postures (EN4) instead of the default
  `primaryContainer`, to stay distinct from the tonal selection pill.
- **No hide-on-scroll** for the floating bar; it hides only for the
  keyboard (EN8).
- **The rail starts below the workspace app bar.** The mock aligns the
  menu button with the page title; in the app the workspace `AppBar`
  (search on Home, title elsewhere) spans the full width above the shell,
  so the rail begins under it. Moving the app bar into the pane is a larger
  workspace change, left out of this one.

## Risks / Trade-offs

- A Fold8 in split screen can cross 720 dp while the user works; the shell
  switches layouts and keeps panes alive, as today.
- On Projects, the pane's own "New project" FAB now sits above the dock's
  new-chat button: two creation buttons on one screen.
- Lists with explicit padding must add `MediaQuery` padding themselves; a
  new pane that forgets will be covered by the dock at its end.
