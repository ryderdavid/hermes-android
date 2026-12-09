## ADDED Requirements

### Requirement: Expressive menu
Menus SHALL open as the app's Expressive menu: one surface (28dp corners, surfaceContainerHigh,
elevation 3) that fades in and unfolds from its trigger with emphasized easing, anchored under
the trigger with end edges aligned, or above it when there is no room below. Sections SHALL be
separated by plain surface, not a divider line. Items SHALL be 48dp, inset from the surface edge,
with highlights concentric with the surface's corners; a selected item SHALL be a filled
tertiary-container pill with on-tertiary-container text at full strength, and SHALL stay enabled.
Any touch outside the menu, Back or Esc SHALL close it.

#### Scenario: Server menu
- **WHEN** the user taps the header avatar
- **THEN** one menu surface unfolds under the avatar, its end edge on the avatar's, with the servers, then Settings, and the current server as a filled pill
