## MODIFIED Requirements

### Requirement: Shared main-tab header
Every main tab (Home, Chats, Projects, Activity, More) SHALL use one header: the tab title
left-aligned in the emphasized headline style, then that tab's actions, then the server avatar.
Main tabs SHALL NOT show a back arrow. The avatar SHALL open a menu listing the saved servers
(the current one marked) and Settings. The header SHALL match the page background at rest and
fill with surfaceContainer while content scrolls beneath it, with no divider line.

#### Scenario: Same header on two tabs
- **WHEN** the user switches from Home to More
- **THEN** both show their title on the left and the same server avatar on the right, and neither shows a back arrow

#### Scenario: Switch server
- **WHEN** the user taps the avatar and picks another server
- **THEN** the workspace for that server opens

#### Scenario: Scroll under the header
- **WHEN** the user scrolls Home so rows pass under the header
- **THEN** the header fills with surfaceContainer, and returns to the page colour at the top

## ADDED Requirements

### Requirement: Home dock edges
Home's dock SHALL use the chat composer's boundary and shadow, and SHALL sit on the same solid
band with the same fade above it as the chat composer. Home's list SHALL leave room for the dock
and fade so its last row and overflow note can scroll fully into view.

#### Scenario: End of the list
- **WHEN** the user scrolls Home to the end
- **THEN** the last row and the "and N more" note are fully visible above the dock
