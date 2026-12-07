# Spec Delta

## Purpose

How a background process that Hermes watched appears in a chat, in its
export and in the thread view once it has ended.

## ADDED Requirements

### Requirement: Background process completion rows
A stored user row that the gateway typed `process_complete` SHALL appear as
one muted activity row titled with the gateway's `display_text`, or a
generic title when there is none, and SHALL NOT appear as a message from the
user. The row SHALL open its own turn, whatever its text, including when the
text is empty or reads like tool output. The agent's reply that follows SHALL
stay visible in its place, in order.

#### Scenario: Reopening a chat with a finished process
- **WHEN** the history holds a `process_complete` row followed by the agent's reply
- **THEN** one activity row shows the gateway's title, no user bubble shows the report, and the reply is shown below it

#### Scenario: A failed process
- **WHEN** the row's title says the process failed
- **THEN** the row shows that title and the agent's reply stays visible

#### Scenario: An empty report after a prompt of the user's
- **WHEN** the user's prompt and its reply are followed by a `process_complete` row with no text and then the agent's reply
- **THEN** the row still appears once, and the agent's reply is not tied to the user's earlier prompt

#### Scenario: A report that reads like tool output
- **WHEN** the row's text looks like a stored tool result
- **THEN** the row still appears as a process completion and uses up no tool activity of the turn

### Requirement: No actions that resend the gateway's text
A process completion row SHALL offer no Edit. The reply to a turn the
gateway started SHALL offer no Regenerate; Regenerate SHALL be offered only
on a reply that has a non-empty prompt of the user's to resend.

#### Scenario: The reply to a completion
- **WHEN** the user opens the actions of the agent's reply to a process completion
- **THEN** there is no Regenerate action

#### Scenario: The reply to the user's own prompt
- **WHEN** the user opens the actions of a reply to a message they sent
- **THEN** Regenerate is offered and resends that message

### Requirement: Origin comes from the annotation
Only the gateway's `display_kind` SHALL make a row a process completion.
A user row without it SHALL stay a user message even when its text reads
like a process report.

#### Scenario: The user quotes a report
- **WHEN** the user sends a message that starts like a background process report
- **THEN** it is shown as their bubble, and the reply offers Regenerate of it

### Requirement: Report on request
Only an explicit tap on a process completion row SHALL show its report: the
activity detail sheet with the title and the row's text. Text stored as a
string SHALL be shown exactly as stored; structured content SHALL be shown
as its plain text. A row with no text SHALL say that no report text was
stored instead of showing an empty output block. The row itself and the
export SHALL show only the title.

#### Scenario: Opening the report
- **WHEN** the user taps the row
- **THEN** the sheet shows the title and the full report as stored, whitespace included

#### Scenario: Opening an empty report
- **WHEN** the user taps a row whose stored text is empty
- **THEN** the sheet shows the title and says no report text was stored

### Requirement: Export and thread view
The conversation export SHALL write a process completion as one quoted line
with its title (or the generic title), never as a "You" section and never
with the report, including when the report is empty. The thread view SHALL
draw a process completion row the same way and SHALL NOT take it for the
thread's task.

#### Scenario: Exporting a chat with a finished process
- **WHEN** the user exports a chat that holds a `process_complete` row
- **THEN** the export has a quoted line with the title in the row's place and no "You" section for it

#### Scenario: A finished process in a thread transcript
- **WHEN** a thread's stored transcript holds a `process_complete` row after its task
- **THEN** the thread view shows the task, the activity row and the reply, and no user bubble for the row

### Requirement: Live completion without reopening
When the gateway reports a finished process (`status.update` with
`kind: "process"`) and then runs a turn that did not start inside a turn of
the chat's own, the chat SHALL read its history once, debounced, after that
turn ends, whether or not the chat has threads. Terminal frames of the
chat's own turns, and terminal frames with no process report before them,
SHALL NOT cause this read.

#### Scenario: A chat with no threads
- **WHEN** the process status arrives, then the gateway's turn starts and ends while the chat is idle
- **THEN** the row and the reply each appear once, after one history read

#### Scenario: A process ends during the user's own turn
- **WHEN** the process status arrives while the user's own turn runs
- **THEN** the own turn finishes and refreshes as before, and the gateway's later turn is read once when it ends

### Requirement: A wake right after the user's own turn
A turn that starts after the own turn's terminal frame SHALL count as not
inside the own turn, even while the chat is still settling that turn. A
start that repeats the own turn's `turn_id` SHALL NOT; without `turn_id`s,
the order of the frames decides. A read that falls due while the own turn
is still settling SHALL happen once that turn has settled.

#### Scenario: The wake starts while the own turn is still settling
- **WHEN** the own turn's terminal frame arrives, and the gateway's turn starts and ends before the chat has settled its own turn
- **THEN** the history is read once, after the own turn has settled, and the row and the reply each appear once

#### Scenario: A copy of the own turn's frames
- **WHEN** a start with the own turn's `turn_id`, or a late terminal frame of the own turn, arrives after its terminal frame
- **THEN** no history read follows from it
