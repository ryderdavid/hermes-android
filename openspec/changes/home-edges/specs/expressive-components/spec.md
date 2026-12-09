## ADDED Requirements

### Requirement: Expressive grouped menu
Grouped menus SHALL use the shared Material 3 Expressive vertical menu (m3.material.io Menus,
"Menus - Common" tokens): each section is its own rounded segment on surfaceContainerLow (16dp
outer corners, 8dp corners facing a neighbour), sections separated by a 2dp gap rather than a
divider line, each segment at elevation 3, 44dp items with 16dp leading and trailing space and
20dp icons, item highlights with 4dp corners. A selected item SHALL be a filled tertiary-container
pill (12dp corners) with on-tertiary-container text at full strength, and SHALL stay enabled. A
menu opened from a trailing control SHALL anchor under it with its end edge aligned to the
control's end edge. The divider version (one container, divider between sections) is available
from the same style.

#### Scenario: Server menu
- **WHEN** the user opens the server menu from the header avatar
- **THEN** servers and Settings show as two rounded segments under the avatar, the current server as a filled pill
