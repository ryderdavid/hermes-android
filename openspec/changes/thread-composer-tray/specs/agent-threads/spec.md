# Spec Delta

## REMOVED Requirements

### Requirement: Kanban cards in the header counters
**Reason**: The header no longer shows thread counters (chat-header).
**Migration**: Linked Kanban cards are listed in the full Threads sheet ("Chat-launched Kanban cards in Threads").

### Requirement: Threads sheet
**Reason**: Replaced by the full-height Threads sheet, opened from the tray or the overflow menu instead of the picker's Manage.
**Migration**: thread-tray "Full Threads sheet", which carries the slot line, stop one, Stop all and the gateway-wide pause.

### Requirement: Thread cards in the parent chat
**Reason**: The "Started N threads" card piled up under the newest message (hmy-gz1l.13) and is replaced by one-line markers where threads start; the report cards are unchanged.
**Migration**: thread-tray "Thread markers where threads start"; report cards continue as "Thread report cards in the parent chat".

## MODIFIED Requirements

### Requirement: Chat-launched Kanban cards in Threads
The chat's full Threads sheet SHALL list the Kanban cards that the chat's own agent created, and only those. A card is linked to a chat only by the durable origin the gateway recorded when the card was created; the app SHALL NOT infer a link from a title, project, task text or task id. Each card SHALL appear once however often the list is read, across retries, reconnects and reopening the chat. On a gateway that does not serve `kanban.threads`, no Kanban rows SHALL appear and nothing else changes.

#### Scenario: Row content
- **WHEN** the chat launched a Kanban card
- **THEN** the full Threads sheet shows a row with a small Kanban badge, the card title, its real status (Running, Queued, Blocked, In review or Done) and its latest update, or its block reason while blocked

#### Scenario: Older gateway
- **WHEN** the gateway answers `kanban.threads` with unknown-method
- **THEN** it is not asked again on that connection and no Kanban rows appear

#### Scenario: Another chat's card
- **WHEN** another chat launched a card, or a card names this chat only in its title or board fields
- **THEN** this chat does not show it

#### Scenario: First card while the chat is open
- **WHEN** a chat opened with no linked cards and no delegated threads, and its own turn's `kanban_create` call completes successfully (`tool.complete` with `{"ok": true, "task_id": …}`, by its normalized tool name, from the turn's own stream or the session's async copy)
- **THEN** the chat reads its cards again at once, without a reopen, and the full Threads sheet lists the card and opens its read-only view
- **AND** a read already in flight when the call completed is followed by one more read instead of standing in for it, and both copies of one completion read once

#### Scenario: Create outcome not readable
- **WHEN** the own turn ends after a `kanban_create` whose completion was missing or unreadable, or after showing no tool frames at all (tool progress off)
- **THEN** the chat reads its cards once at the end of that turn

#### Scenario: Nothing was created
- **WHEN** the chat stays without cards, a `kanban_create` call fails, or another chat's session reports a create
- **THEN** the chat issues no card read for it, and a chat with no unfinished card is not polled

### Requirement: Read-only Kanban card view
Opening a linked card SHALL show a read-only view: its status with the Kanban badge, a note that it is read-only here, the latest update or why it is blocked, the worker's transcript for its newest readable run when the gateway has one, and its runs in a collapsed history. The view SHALL have no composer, Steer or Stop, and the Threads sheet's Stop, Stop all and Pause SHALL never act on a Kanban card.

#### Scenario: Queued card
- **WHEN** a queued card with no run is opened
- **THEN** the view says no run has started yet and shows no transcript

#### Scenario: Stop all
- **WHEN** the user confirms Stop all while a delegated thread and a linked card are running
- **THEN** only the delegated thread is interrupted

#### Scenario: Run history outcomes
- **WHEN** the run history lists runs that crashed, failed, timed out, or were released back to the queue
- **THEN** each says so (Interrupted, Failed, Timed out, Returned to queue), and a run status this build does not know says Status unknown

#### Scenario: Running transcript refresh
- **WHEN** the view of a running card is open
- **THEN** its transcript is read again only when a new read of the chat's cards answers (the poll, a create, a Threads sheet open), not on unrelated delegate events, and a new run is read as soon as a card read shows it

## ADDED Requirements

### Requirement: Thread report cards in the parent chat
When a thread finishes, its result SHALL appear in the parent chat as a report card with:
- the thread's goal and outcome;
- tool count and duration;
- the summary;
- actions to open the thread and to continue it.

The report card replaces the raw task-source text in the transcript.

#### Scenario: Thread report
- **WHEN** a background thread finishes and the gateway delivers its result as a new parent turn
- **THEN** that turn shows a report card instead of the raw result block, and the coordinator's reply that follows it shows as a normal message

#### Scenario: Old gateway
- **WHEN** the gateway does not advertise thread support
- **THEN** delegated work is still shown as a read-only list of tasks with their state, as before
