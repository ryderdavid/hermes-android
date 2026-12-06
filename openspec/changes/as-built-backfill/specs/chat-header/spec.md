## MODIFIED Requirements

### Requirement: Line two names the project
The title block SHALL always show a second line that starts with a folder icon followed by the project name, or by `Unassigned` when the chat has no project. Line two SHALL be the folder icon and project name alone, with no thread counters, no caret and no separator, whether or not the chat has threads. When it does not fit, the project name SHALL ellipsize and stay visible. When the chat's project assignment changes on the server while the chat is open, line two SHALL update in place, without leaving the chat. Sources for the in-place update: hmy-s90m.

#### Scenario: Unassigned chat
- **WHEN** a chat with no project is open
- **THEN** line two starts with the folder icon and "Unassigned" in the spot the project would take

#### Scenario: Chat without threads
- **WHEN** the chat has no threads, or the gateway cannot list threads
- **THEN** line two shows only the folder icon and the project name (or "Unassigned"), with no thread counters, no caret and no separator

#### Scenario: Assigned while open
- **WHEN** an unassigned chat is open and the agent assigns it to the project "Hermes Android" (the gateway's `session.info` for this session carries the new project, or a `projects.changed` event arrives)
- **THEN** line two changes from "Unassigned" to "Hermes Android" without reopening the chat, and a `session.info` for another session or one without a project changes nothing

#### Scenario: Missed update
- **WHEN** the assignment changed while the chat was disconnected
- **THEN** the reconnect reads the stored assignment and line two shows it

### Requirement: Line one never truncates the status word
When line one does not fit, the chat name SHALL ellipsize. The connection status word SHALL never truncate, and SHALL sit directly after the chat name, not pushed to the far edge. Sources for the placement: hmy-q5f.

#### Scenario: Narrow width while disconnected
- **WHEN** the title block is narrow and the connection is disconnected
- **THEN** "Disconnected" is shown in full and the chat name ellipsizes instead

#### Scenario: Short name while reconnecting
- **WHEN** a chat with a short name is reconnecting on a wide screen
- **THEN** "• Reconnecting" follows the name directly, with no gap stretching to the right edge
