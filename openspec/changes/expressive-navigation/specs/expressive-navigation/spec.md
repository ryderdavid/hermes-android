# Spec Delta

## Purpose

Defines the workspace navigation: a floating navigation bar with a docked
new-chat button on narrow windows (the Fold8 cover screen), and an
expressive navigation rail on wide windows (the unfolded screen).

## ADDED Requirements

### Requirement: Floating navigation bar on narrow windows
Below 720 dp the workspace SHALL show its five destinations in a floating
stadium-shaped bar, centred, 16 dp above the bottom system inset, with
12 dp side margins, not a full-width bar. Each destination SHALL show its
icon above its label in a 72 dp bar, and the selected destination SHALL
sit on a `secondaryContainer` pill behind its icon and label.

#### Scenario: Cover screen
- **WHEN** the workspace shows in a 412 dp window
- **THEN** a floating bar shows all five destinations with their labels,
  and the selected one sits on a tonal pill

#### Scenario: Selecting a destination
- **WHEN** the user taps a destination in the bar
- **THEN** its pane shows, the pill moves to it, and tapping the current
  destination again changes nothing

### Requirement: Compact bar when labels do not fit
When the window is narrower than 390 dp, or a label cannot fit its item at
the clamped text scale, the bar SHALL show icons only (64 dp) with each
label in a tooltip, so the bar and the new-chat button fit inside the
margins.

#### Scenario: Narrow window with large text
- **WHEN** the workspace shows in a 360 dp window at 200 % text
- **THEN** the bar shows icons only, the bar and the new-chat button fit
  inside the margins, and nothing overflows

### Requirement: Docked new-chat button
Below 720 dp, when the workspace offers a new-chat action, a 56 dp
`tertiaryContainer` button with the tooltip "New chat" SHALL sit beside
the bar on every destination, keyed `kWorkspaceNewChatButtonKey`, and
SHALL start the existing new-chat flow.

#### Scenario: Every destination
- **WHEN** the user visits Home, Chats, Projects, Activity and More in turn
- **THEN** the new-chat button stays beside the bar on each

### Requirement: Content clears the floating bar
Content SHALL scroll under the floating bar, and each pane's list SHALL
end with enough padding that its last item clears the bar. The bar and
its button SHALL hide while the keyboard is open.

#### Scenario: End of a list
- **WHEN** a pane's list is scrolled to its end
- **THEN** the last item ends above the bar's top edge

#### Scenario: Keyboard open
- **WHEN** the keyboard opens, for example for Home's search field
- **THEN** the bar and the new-chat button are hidden until it closes

### Requirement: Expressive navigation rail on wide windows
At 720 dp and wider the workspace SHALL show a rail with a menu button, a
"New chat" button at the top (keyed `kWorkspaceNewChatButtonKey` when
offered) and the five destinations as pills. Expanded, the rail SHALL be
220 dp wide with labels beside the icons; collapsed, 96 dp wide with
labels under the icons.

#### Scenario: First open on the unfolded screen
- **WHEN** the workspace first shows at 884 dp
- **THEN** the rail is expanded, 220 dp wide, with "New chat" and every
  label visible

### Requirement: Rail collapse is remembered
The rail SHALL start expanded. The menu button SHALL toggle it and SHALL
be labelled "Collapse navigation" or "Expand navigation" for its current
state. The choice SHALL be remembered on the device.

#### Scenario: Collapse is remembered
- **WHEN** the user collapses the rail and the app starts again
- **THEN** the rail opens collapsed, 96 dp wide, with labels under icons

### Requirement: Navigation semantics and badges
Every destination in the bar and the rail SHALL expose one screen-reader
node with its label first, its selected state, its badge count when it
has one, and its position as "Tab n of 5". Badge counts above zero SHALL
show on Home and Activity in both postures, capped at "99+".

#### Scenario: TalkBack on a destination
- **WHEN** TalkBack focuses Activity while it has one blocked item
- **THEN** it reads "Activity", "1", "Tab 4 of 5" and whether it is selected

### Requirement: Navigation motion
Selection, the rail's width and its labels SHALL move on the app's
Expressive springs (spatial for size and position, effects for colour),
and SHALL jump without animation when the system asks for reduced motion.

#### Scenario: Reduced motion
- **WHEN** animations are disabled and the user collapses the rail
- **THEN** the rail is 96 dp wide on the next frame
