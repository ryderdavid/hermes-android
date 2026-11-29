# Spec Delta

## Purpose

The chat screen's app bar title block: a dense two-line header that names the chat on line one and its project on line two, surfaces a degraded gateway connection, summarises the chat's threads, and opens the thread picker, with no extra context or roster rows under the app bar.

## ADDED Requirements

### Requirement: Line one names the chat
The first line of the title block SHALL show the chat name alone. The project SHALL NOT appear on line one; it leads line two. An empty chat title SHALL show the untitled-chat label.

#### Scenario: Chat in a project
- **WHEN** the chat "Release 3.2 planning" in project "hermes-android" is open and the connection is healthy
- **THEN** line one reads "Release 3.2 planning" and line two starts with "hermes-android"

#### Scenario: Long chat name
- **WHEN** the chat name is longer than the title block
- **THEN** the chat name uses the whole first line before it ellipsizes, with nothing else competing on that line

### Requirement: Degraded connection shows a status word on line one
While the gateway connection is reconnecting or disconnected, line one SHALL show `Reconnecting` (the theme's warning colour) or `Disconnected` (the theme's danger/error colour) after the chat name and a `•` separator. The project SHALL stay on line two. When the connection becomes healthy again, the status word SHALL disappear. The initial connect when a chat opens SHALL NOT count as degraded: line one SHALL NOT show `Reconnecting`.

#### Scenario: Reconnecting
- **WHEN** the chat's gateway connection drops and the app is reconnecting
- **THEN** line one reads "<chat name> • Reconnecting" with "Reconnecting" in the warning colour, and line two still shows the project

#### Scenario: Disconnected
- **WHEN** the chat's gateway connection is lost and not reconnecting
- **THEN** line one reads "<chat name> • Disconnected" with "Disconnected" in the danger colour

#### Scenario: Connection restored
- **WHEN** the connection returns to connected
- **THEN** the status word and its separator disappear from line one

#### Scenario: First connect on chat open
- **WHEN** the user opens a chat in project "hermes-android" and the app is still making its first connection to the gateway
- **THEN** line one shows only the chat name, line two starts with "hermes-android", the app-bar mark has its normal colours, and "Reconnecting" is not shown at any point during that first connect

### Requirement: Line one never truncates the status word
When line one does not fit, the chat name SHALL ellipsize. The connection status word SHALL never truncate.

#### Scenario: Narrow width while disconnected
- **WHEN** the title block is narrow and the connection is disconnected
- **THEN** "Disconnected" is shown in full and the chat name ellipsizes instead

### Requirement: Line two names the project
The title block SHALL always show a second line that starts with a folder icon followed by the project name, or by `Unassigned` when the chat has no project. When the chat has no threads, line two SHALL be the folder icon and project name alone, with no threads icon, no caret and no separator.

#### Scenario: Unassigned chat
- **WHEN** a chat with no project is open
- **THEN** line two starts with the folder icon and "Unassigned" in the spot the project would take

#### Scenario: Chat without threads
- **WHEN** the chat has no threads, or the gateway cannot list threads
- **THEN** line two shows only the folder icon and the project name (or "Unassigned"), with no threads icon, no caret and no separator

### Requirement: Line two summarises the chat's threads
When the chat has at least one thread, the project on line two SHALL be followed, after a plain gap with no `•` separator, by a threads icon in the primary colour, `N threads`, then `M need you` (theme warning colour) and `O failed` (theme danger/error colour), joined by `•`, then a dropdown caret. `N threads` SHALL always show; the other two SHALL show only when their count is above zero.

#### Scenario: Threads needing attention and failed
- **WHEN** the chat in project "hermes-android" has four threads, one waiting for the user and one failed
- **THEN** line two reads "[folder] hermes-android [threads icon] 4 threads • 1 need you • 1 failed ▾", with no `•` between the project and the threads icon, "1 need you" in the warning colour and "1 failed" in the danger colour

#### Scenario: All threads fine
- **WHEN** the chat in project "hermes-android" has two threads, neither waiting nor failed
- **THEN** line two reads "[folder] hermes-android [threads icon] 2 threads ▾"

#### Scenario: Singular count
- **WHEN** the chat has exactly one thread
- **THEN** line two uses the singular form ("1 thread")

### Requirement: Threads icon colour is constant
The threads icon on line two SHALL use the primary colour in every connection state. It SHALL NOT carry the connection state.

#### Scenario: Reconnecting with threads
- **WHEN** the chat has threads and the connection is reconnecting
- **THEN** the threads icon keeps the primary colour

### Requirement: Line two gives way caret first, then project, then wraps
When line two does not fit on one line, the caret SHALL be dropped first. If it still does not fit, the project name SHALL ellipsize, and SHALL be hidden together with its folder icon once too little of it would remain readable. If the thread summary still does not fit, the line SHALL wrap between segments. A separator SHALL NOT be left visible at the start or end of a wrapped line. Thread counts SHALL NOT be truncated or dropped. Without threads, the project name SHALL ellipsize and stay visible.

#### Scenario: Slightly narrow
- **WHEN** line two overflows by less than the caret's width
- **THEN** the caret is hidden and the project and all segments stay on one line

#### Scenario: Narrow
- **WHEN** line two does not fit even without the caret
- **THEN** the project name ellipsizes or is hidden with its folder icon, and every thread count stays visible

#### Scenario: Very narrow
- **WHEN** the thread summary does not fit even without the project
- **THEN** it wraps between segments onto a further line, and no `•` dangles at a line break

### Requirement: Title block opens the thread picker
The whole title block SHALL be a single tap target at least 48dp tall. When the chat has threads, tapping it SHALL open the thread picker. When the chat has no threads, the title block SHALL show no caret and tapping it SHALL do nothing. Tapping it SHALL NOT open the model sheet.

#### Scenario: Tap with threads
- **WHEN** the chat has threads and the user taps anywhere on the title block
- **THEN** the thread picker opens below the app bar

#### Scenario: Tap without threads
- **WHEN** the chat has no threads and the user taps the title block
- **THEN** nothing opens

#### Scenario: Model sheet no longer opens from the title
- **WHEN** the user taps the title block
- **THEN** the model and effort sheet does not open

### Requirement: Title block accessibility
The title block SHALL expose one semantics node whose label includes the chat name, the connection state when degraded, the project (or "Unassigned"), and when threads exist, the thread counts. With threads, it SHALL be announced as a button that shows threads. Colour SHALL NOT be the only carrier of connection or thread status.

#### Scenario: Screen reader with threads while reconnecting
- **WHEN** a screen reader focuses the title block of a chat with 4 threads, 1 needing the user, while reconnecting
- **THEN** it announces the chat name, "Reconnecting", the project, "4 threads, 1 need you", and that activating it shows threads

#### Scenario: Screen reader without threads
- **WHEN** a screen reader focuses the title block of a chat with no threads while connected
- **THEN** it announces the chat name and project, and does not announce it as a button

### Requirement: Thread picker lists the chat's threads
The thread picker SHALL be a menu surface with 28dp corners, anchored directly below the app bar over a scrim. It SHALL list the chat's threads in roster order (needs-you first). Each row SHALL show a state icon, the thread's goal, and `<state> · <N> tools · <elapsed>`, plus a chevron. A running thread's spinner SHALL be paired with its text state.

#### Scenario: Picker contents
- **WHEN** the picker opens for a chat with a waiting, a running, a failed and a finished thread
- **THEN** it lists four rows, the waiting one first, each showing its state word ("Needs you", "Running", "Failed", "Done"), tool count and elapsed time

#### Scenario: Dismiss
- **WHEN** the picker is open and the user taps the scrim or presses back
- **THEN** the picker closes and the chat is unchanged

### Requirement: Opening a thread from the picker
Tapping a thread row SHALL close the picker and open that thread's view, exactly as opening it from a thread card does.

#### Scenario: Open a thread
- **WHEN** the user taps the "Check CI matrix" row in the picker
- **THEN** the picker closes and the thread view for "Check CI matrix" opens

### Requirement: Picker footer and Manage
The picker SHALL end with a footer reading `<used> of <limit> slots · <connection label>` (omitting the slot part when the gateway has not reported slots) and a `Manage` text button. `Manage` SHALL close the picker and open the full threads sheet, where Pause new threads and Stop all live. Whether new threads are paused SHALL be shown only in the threads sheet, not in the picker footer or the title block.

#### Scenario: Footer slots
- **WHEN** two background slots of three are in use on the connection "Home"
- **THEN** the footer reads "2 of 3 slots · Home"

#### Scenario: Manage
- **WHEN** the user taps Manage
- **THEN** the picker closes and the threads sheet opens with its Pause new threads and Stop all controls

#### Scenario: Paused new threads
- **WHEN** new threads are paused on the gateway and the chat has threads
- **THEN** the title block and the picker footer show no paused indicator, and the threads sheet opened from Manage shows that new threads are paused

### Requirement: No context or roster rows under the app bar
The chat screen SHALL NOT show a context row of project, model, effort or connection pills under the app bar. It SHALL NOT show a thread roster strip above the transcript. The app bar SHALL NOT show the model or its scope.

#### Scenario: Chat with threads
- **WHEN** a chat with threads is open
- **THEN** the transcript starts directly below the app bar, with no pill row and no thread chips in between

#### Scenario: Model not in the app bar
- **WHEN** any chat is open
- **THEN** the model name and "profile default"/"this chat" scope do not appear in the app bar
