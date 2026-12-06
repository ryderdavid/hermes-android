# agent-threads Specification

## Purpose
TBD - created by archiving change chat-kanban-threads. Update Purpose after archive.

## Requirements

### Requirement: Chat-launched Kanban cards in Threads
The chat's Threads surfaces SHALL list the Kanban cards that the chat's own agent created, and only those. A card is linked to a chat only by the durable origin the gateway recorded when the card was created; the app SHALL NOT infer a link from a title, project, task text or task id. Each card SHALL appear once however often the list is read, across retries, reconnects and reopening the chat. On a gateway that does not serve `kanban.threads`, no Kanban rows SHALL appear and nothing else changes.

#### Scenario: Row content
- **WHEN** the chat launched a Kanban card
- **THEN** the thread picker and the Threads sheet show a row with a small Kanban badge, the card title, its real status (Running, Queued, Blocked, In review or Done) and its latest update, or its block reason while blocked

#### Scenario: Older gateway
- **WHEN** the gateway answers `kanban.threads` with unknown-method
- **THEN** it is not asked again on that connection and no Kanban rows or counts appear

#### Scenario: Another chat's card
- **WHEN** another chat launched a card, or a card names this chat only in its title or board fields
- **THEN** this chat does not show it

#### Scenario: First card while the chat is open
- **WHEN** a chat opened with no linked cards and no delegated threads, and its own turn's `kanban_create` call completes successfully (`tool.complete` with `{"ok": true, "task_id": …}`, by its normalized tool name, from the turn's own stream or the session's async copy)
- **THEN** the chat reads its cards again at once, without a reopen, and a running card shows Working 1 in the same header and opens to its Kanban row from the picker
- **AND** a read already in flight when the call completed is followed by one more read instead of standing in for it, and both copies of one completion read once

#### Scenario: Create outcome not readable
- **WHEN** the own turn ends after a `kanban_create` whose completion was missing or unreadable, or after showing no tool frames at all (tool progress off)
- **THEN** the chat reads its cards once at the end of that turn

#### Scenario: Nothing was created
- **WHEN** the chat stays without cards, a `kanban_create` call fails, or another chat's session reports a create
- **THEN** the chat issues no card read for it, and a chat with no unfinished card is not polled

### Requirement: Kanban cards in the header counters
A running linked Kanban card SHALL count once in the existing Working counter, beside running delegated threads, with the same Expressive mark and accessible label; a lone running card shows Working 1. Queued, blocked and in-review cards SHALL count in no counter but keep the picker reachable. A blocked card SHALL NOT be counted as Needs you. No new header icon or counter is added.

#### Scenario: Only a running card
- **WHEN** the chat has no delegated threads and one running linked card
- **THEN** line two shows the Working counter with 1

#### Scenario: Queued and blocked cards
- **WHEN** the chat's only linked cards are queued or blocked
- **THEN** no counter shows them and tapping the title block still opens the picker listing them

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
- **THEN** its transcript is read again only when a new read of the chat's cards answers (the poll, a create, a picker or sheet open), not on unrelated delegate events, and a new run is read as soon as a card read shows it
