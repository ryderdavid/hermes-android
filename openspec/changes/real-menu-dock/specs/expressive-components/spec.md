## ADDED Requirements

### Requirement: Expressive menu
Menus SHALL open as the app's Expressive menu: one surface (28dp corners, surfaceContainerHigh,
elevation 3) sized to its widest item between 112dp and 280dp, unfolding from its trigger with
emphasized easing and anchored under it with end edges aligned (above it when there is no room
below). Sections SHALL be separated by plain surface, not a divider line.

#### Scenario: Server menu
- **WHEN** the user taps the header avatar
- **THEN** one menu surface unfolds under the avatar, its end edge on the avatar's, with the servers, then Settings

#### Scenario: Selected item
- **WHEN** a menu shows the current choice
- **THEN** it is a filled secondary-container pill, inset like the other items, at full-strength text, and stays enabled
