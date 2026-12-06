# Spec Delta

## REMOVED Requirements

### Requirement: Line two shows thread-status counters
**Reason**: Thread counts crowded the header on the Fold8 cover screen; the composer pill now carries the chat's thread state.
**Migration**: thread-tray "Composer pill" and "Header without thread counts".

### Requirement: Queued and stopped threads have no counter
**Reason**: There are no header counters any more.
**Migration**: Queued and stopped threads are listed in the full Threads sheet (thread-tray "Full Threads sheet").

### Requirement: Working counter motion
**Reason**: There is no Working counter any more.
**Migration**: The running mark lives on the pill and tray rows (thread-tray "Composer pill", "Motion and accessibility for threads on the composer").

### Requirement: Counter glyph colours are constant
**Reason**: There are no counter glyphs any more.
**Migration**: None.

### Requirement: Line two gives way caret first, then project, then wraps
**Reason**: With no caret or counters, line two is the folder icon and project only.
**Migration**: "Line two names the project" now says the project name ellipsizes.

### Requirement: Title block opens the thread picker
**Reason**: The thread picker is gone; Threads opens from the overflow menu.
**Migration**: thread-tray "Header without thread counts" and "Full Threads sheet"; the title block has no tap action ("Title block has no tap action").

### Requirement: Thread picker lists the chat's threads
**Reason**: Replaced by the composer pill, the tray and the full Threads sheet.
**Migration**: thread-tray "Threads tray" and "Full Threads sheet".

### Requirement: Opening a thread from the picker
**Reason**: The picker is gone.
**Migration**: Threads open from their markers, the tray and the full Threads sheet (thread-tray).

### Requirement: Picker footer and Manage
**Reason**: The picker is gone; the slot line and the Pause and Stop all controls are in the full Threads sheet.
**Migration**: thread-tray "Full Threads sheet".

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

### Requirement: Title block accessibility
The title block SHALL expose one semantics node whose label includes the chat name, the connection state when degraded, and the project (or "Unassigned"). It SHALL NOT announce thread counts and SHALL NOT be announced as a button. Colour SHALL NOT be the only carrier of connection status.

#### Scenario: Screen reader with threads while reconnecting
- **WHEN** a screen reader focuses the title block of a chat with running threads while reconnecting
- **THEN** it announces the chat name, "Reconnecting" and the project, with no thread counts, and does not announce it as a button

#### Scenario: Screen reader without threads
- **WHEN** a screen reader focuses the title block of a chat with no threads while connected
- **THEN** it announces the chat name and project, and does not announce it as a button

## ADDED Requirements

### Requirement: Title block has no tap action
Tapping the title block SHALL do nothing, with or without threads. It SHALL NOT open a thread picker or the model sheet.

#### Scenario: Tap with threads
- **WHEN** the chat has running threads and the user taps the title block
- **THEN** nothing opens
