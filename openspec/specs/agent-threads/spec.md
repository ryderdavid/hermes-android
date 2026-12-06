# agent-threads Specification

## Purpose
How a chat shows, opens, follows, steers and stops the threads (delegated subagents) its gateway session started, and how their start, completion and approvals appear in the parent chat.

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

### Requirement: Threads sheet
From the thread picker's Manage action, the user SHALL be able to open a sheet
that lists every thread in the chat. The sheet shows active threads, the number
of background slots in use out of the gateway's limit, and earlier finished
threads. Its actions are: stop one thread, stop all threads, and pause new
threads. Pausing is gateway-wide, and the sheet SHALL say that it affects
every chat on that gateway.

#### Scenario: Slot usage is visible
- **WHEN** two threads are running and the gateway's background limit is three
- **THEN** the sheet states that 2 of 3 slots are in use

#### Scenario: Pause is gateway-wide
- **WHEN** the user chooses Pause new threads
- **THEN** the control states that it pauses new threads for every chat on this gateway, and the threads sheet in every open chat shows that new threads are paused

#### Scenario: Stop all
- **WHEN** the user chooses Stop all and confirms
- **THEN** every running thread in this chat is interrupted, and each entry moves to a stopped or failed state once the gateway confirms it

#### Scenario: Opened from the picker
- **WHEN** the thread picker is open and the user taps Manage
- **THEN** the picker closes and the threads sheet opens

### Requirement: Thread view
Tapping a thread SHALL open a thread view that shows:
- the task text the coordinator gave the thread;
- the thread's state, tool count, elapsed time and model;
- the thread's tool activity and text, in the same card styles the main
  chat uses.

While the thread runs, the view SHALL update live. After the thread
finishes, it SHALL show the stored transcript. Opening or closing the view
SHALL NOT change the parent chat's draft, scroll position or composer
state.

#### Scenario: Live thread
- **WHEN** the user opens a running thread
- **THEN** new tool calls and text from that thread appear in the view as they happen, with a live indicator

#### Scenario: Finished thread
- **WHEN** the user opens a thread that has finished
- **THEN** the view shows the stored transcript, marks the thread done or failed, and shows no live indicator

#### Scenario: History partly unavailable
- **WHEN** part of a finished thread's stored history cannot be loaded
- **THEN** the view shows what it could load and labels the missing part as unavailable instead of failing outright

#### Scenario: Parent state preserved
- **WHEN** the user has an unsent draft in the parent chat, opens a thread, and returns
- **THEN** the draft text and the parent scroll position are unchanged

### Requirement: Compact worker header
The thread view SHALL use a compact two-line header in the main chat
header's type hierarchy (approved mock
`mockups/thread-view-expressive-v2.html`, Proposed layout): the goal on line
one; on line two the parent chat's name behind a branch glyph, then the
thread's actual state word with its state mark (the Expressive loading mark
while running, a still shape under reduced motion). There SHALL be no
metadata strip under the header. The parent name SHALL ellipsize, then drop,
before the state word does.

#### Scenario: Running worker header
- **WHEN** the user opens a running thread
- **THEN** the header shows the goal, then the parent chat name and "Running" with the Expressive mark

#### Scenario: Narrow screen with large text
- **WHEN** a thread with a long goal and a long parent name is shown on a narrow screen with large text
- **THEN** the goal and parent ellipsize and the state word stays fully visible

#### Scenario: Transcript scrolled under the worker header
- **WHEN** the worker transcript is scrolled away from its start
- **THEN** a paint-only fade, the same 24dp ramp as the main chat header's, sits directly under the worker header and grows with the distance scrolled, and it is absent at the start of the transcript and for a transcript that does not scroll

### Requirement: Task from the coordinator disclosure
The task text and run details SHALL sit in one tonal "Task from the
coordinator" disclosure at the top of the transcript, collapsed by default.
Opened, it SHALL show the exact selectable task text, then tool count,
elapsed time and model, and Live only while the thread is live, without
repeating the state. It SHALL have its own accessible label and expanded
state, a target of at least 48dp, and keep its open state through live
updates. With run metadata but no task, it SHALL open to the details without
invented task text. With no task, no run details and no live run, it SHALL
not be shown.

#### Scenario: Closed by default
- **WHEN** the user opens a running thread
- **THEN** the task disclosure is closed

#### Scenario: Opening the task disclosure
- **WHEN** the user taps "Task from the coordinator" on a running thread
- **THEN** it shows the task text, "7 tools · 2m 0s · claude-sonnet-5-5" and Live, and stays open as new activity arrives

#### Scenario: Finished worker details
- **WHEN** the user reopens a finished thread and opens the disclosure
- **THEN** the header shows its final state and the disclosure shows the stored tool count, duration and model with no Live mark

#### Scenario: Metadata without a task
- **WHEN** the gateway reports a thread's tools, elapsed time and model but no task text
- **THEN** the disclosure still opens to those details and shows no task text

#### Scenario: Sparse queued worker
- **WHEN** the user opens a queued thread with no task text, tools, elapsed time, model or live run
- **THEN** no task disclosure is shown

### Requirement: Steer and stop a running thread
The thread view of a running thread SHALL offer a steer input and a Stop
control. Sent steer text SHALL be delivered to that thread only. The view
SHALL show whether the thread accepted the text or finished before it could
apply it. Stop SHALL interrupt that thread only.

#### Scenario: Steer accepted
- **WHEN** the user sends "Skip dev-only dependencies" to a running thread
- **THEN** the thread receives it at its next step, and the view records the steer as acknowledged

#### Scenario: Steer races with completion
- **WHEN** a thread finishes before steer text reaches it
- **THEN** the view states that the steer did not land, and keeps the text so the user can send it as a follow-up

#### Scenario: Steering unsupported
- **WHEN** the gateway reports that a thread does not accept steering
- **THEN** the steer input is disabled with an explanation, and Stop remains available

### Requirement: Thread cards in the parent chat
When the coordinator's turn starts threads, the parent chat SHALL show one
card listing those threads, with their live state, that opens each one.
When a thread finishes, its result SHALL appear as a report card with:
- the thread's goal and outcome;
- tool count and duration;
- the summary;
- actions to open the thread and to continue it.

The report card replaces the raw task-source text in the transcript.

#### Scenario: Threads started
- **WHEN** a single parent turn starts three threads
- **THEN** one card lists all three, and each row's state updates as the threads progress

#### Scenario: Thread report
- **WHEN** a background thread finishes and the gateway delivers its result as a new parent turn
- **THEN** that turn shows a report card instead of the raw result block, and the coordinator's reply that follows it shows as a normal message

#### Scenario: Old gateway
- **WHEN** the gateway does not advertise thread support
- **THEN** delegated work is still shown as a read-only list of tasks with their state, as before

### Requirement: Approvals raised by threads
An approval, secret or sudo request raised by a thread SHALL be presented in
the parent chat's screen and SHALL name the thread that raised it. Answering
it SHALL answer only that request.

#### Scenario: Thread asks for approval
- **WHEN** the "Check CI matrix" thread needs approval to run a command
- **THEN** the approval sheet opens over the parent chat, names "Check CI matrix", and Allow or Deny goes back to that thread's request

#### Scenario: Thread approval while the user is in another chat
- **WHEN** a thread raises an approval while its parent chat is not open
- **THEN** a notification names the chat and the thread, and opening it shows the approval in the parent chat

### Requirement: Thread notifications
When a thread finishes, fails, or asks the user a question while its
parent chat is not on screen, the app SHALL post a notification. Thread
notifications SHALL follow the same notification preferences and privacy
setting as turn-completion notifications.

#### Scenario: Thread finishes in the background
- **WHEN** a thread finishes while the app is in the background and turn notifications are on
- **THEN** a notification shows the thread's goal and outcome, and tapping it opens the parent chat at the report card

#### Scenario: Private notifications
- **WHEN** notification privacy hides message content
- **THEN** thread notifications show only that a thread finished or needs attention, without its goal or summary

### Requirement: Worker completion previews are native bounded Markdown cards
Worker completion reports SHALL keep native card styling, result and status metadata, and available Open/Continue actions. They SHALL render a bounded, selectable Markdown preview that does not fetch remote images or activate links. The full report SHALL remain available through its existing full-report or copy path, and inline in the card through a disclosure whenever the preview hides part of it.

#### Scenario: Worker completes with styled output
- **WHEN** a worker reports with emphasis, code, lists, and links
- **THEN** the summary is formatted in the card without raw Markdown delimiters, automatic resource loads, or active links

#### Scenario: Worker produces a long report
- **WHEN** a report exceeds the preview budget
- **THEN** Markdown work is bounded before parsing, truncation preserves a well-formed head and the 16-line fade, and the fade clips correctly even outside a selection surface

### Requirement: A clipped worker report expands in place
When a worker report preview hides content, whether cut before parsing or wrapped past 16 lines at the card's width, the card SHALL offer an accessible Show full report button with exposed expanded state and a 48dp target. Expanding SHALL render the whole report as selectable, inert Markdown in the transcript without fade or bound; Show less SHALL restore the preview. Reports with no thread ID SHALL be included.

#### Scenario: A long report without a thread ID
- **WHEN** a report over the preview budget arrives with no thread ID and the user taps Show full report
- **THEN** the whole report, including its last line, renders selectable in the card without a fade, links and images stay inert, and Show less restores the faded 16-line preview

#### Scenario: A report clipped only by width
- **WHEN** a report within the source budget wraps past 16 lines on a narrow screen but fits on a wide one
- **THEN** only the narrow layout fades and offers the disclosure

### Requirement: Report disclosure stays lazy and conditional
Short reports SHALL show neither fade nor disclosure. Collapsed reports SHALL keep bounded parsing, and only an expanded entry SHALL parse its whole report. Open, Continue and Select all SHALL keep their behavior.

#### Scenario: A short report
- **WHEN** a report fits the preview
- **THEN** the card shows neither a fade nor a disclosure

#### Scenario: Several reports in one card
- **WHEN** a multi-thread report has two long entries and the user expands the first
- **THEN** only that entry renders unbounded, the other stays a bounded preview, and Open and Continue still address the expanded entry

### Requirement: Running worker rows show an Expressive loading indicator
Running worker rows in the chat's started-workers card SHALL show a Material 3 Expressive morphing loading mark without changing row geometry. The Running label SHALL remain visible; the mark SHALL be static under reduced motion. Other worker statuses SHALL keep their icons.

#### Scenario: Running and completed workers
- **WHEN** a running row is shown next to a completed row, including with reduced motion enabled
- **THEN** only the running row has the new mark, the label and tap action remain, and the completed row does not animate
