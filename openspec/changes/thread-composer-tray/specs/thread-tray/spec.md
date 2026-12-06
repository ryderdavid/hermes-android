# Spec Delta

## Purpose

Where a chat shows the threads (delegated workers) it started: a marker at the point each started,
and the live state of all of them in a pill on the composer, a tray, and a full Threads sheet.
Design: https://claude.ai/artifact/MmyTYaPPkpVZEJ9GCN7WR2, artboards 16–24.

## ADDED Requirements

### Requirement: Thread markers where threads start
A chat SHALL show each thread it started as a marker in the transcript, placed directly after the
call that started it, in that call's turn. Threads started by one call SHALL share one marker. A
thread SHALL NOT be placed in a later turn than the one it started in, and no thread marker SHALL be
placed under the newest message because its own turn is not loaded.

#### Scenario: One thread
- **WHEN** a turn's `delegate_task` call starts one thread
- **THEN** a one-line marker appears right after that call's row, showing the thread's mark, "Started a thread: <title>" and its state line, and tapping it opens the thread

#### Scenario: Several threads from one call
- **WHEN** one call starts eight threads
- **THEN** one marker shows "Started 8 threads", up to four marks and +4, and a state bar with one segment per thread in start order; tapping it opens eight two-line rows in place

#### Scenario: Threads from different turns
- **WHEN** threads were started in three different turns
- **THEN** each turn shows its own marker in its own place, and none appears under the newest message

#### Scenario: Starting turn not loaded
- **WHEN** a long chat has loaded only its recent history and a thread started in an earlier turn
- **THEN** that thread has no marker until the earlier history is loaded, and it still appears in the pill, the tray and the Threads sheet

#### Scenario: Marker states
- **WHEN** a marker's thread needs the user, has failed, is running, has finished or was stopped
- **THEN** its state line reads "Needs you: <question>" with an Answer button, "Failed: <error>" in the error colour, "Running · <step>", "Done · <duration>" or "Stopped by you · <duration>"

### Requirement: Composer pill
While the chat has a thread that is running, waiting, needs the user, or has failed or finished
without being seen, a pill SHALL sit joined to the top of the composer. Its colour SHALL be that of
the most urgent state present, in this order: needs you (warning), failed (error), running
(primary), then all ended (neutral). It SHALL show up to three thread marks and +N, a count line, and
one detail line: the most urgent thread's question, error, newest step, or newest result.

#### Scenario: All running
- **WHEN** three threads are running
- **THEN** the pill is the primary container colour, reads "3 threads running" and the newest step, and shows three turning marks

#### Scenario: Needs you outranks the rest
- **WHEN** one thread asks a question while two run
- **THEN** the pill turns to the warning container, reads "Needs you · 2 running" and the question, and shows an Answer button that answers that question

#### Scenario: A failure persists
- **WHEN** one thread fails and the others then finish
- **THEN** the pill stays in the error container with the error line until the user opens the failed thread, its marker or its tray row

#### Scenario: All finished
- **WHEN** every thread has ended and the user has not opened the tray
- **THEN** the pill turns neutral, reads "N threads done" and the newest result line, and hides once the user opens the tray or sends their next message

#### Scenario: Eight threads
- **WHEN** eight threads are active
- **THEN** the pill shows three marks, +5, the count line and a state bar with eight segments coloured by state

#### Scenario: No threads
- **WHEN** a chat has no threads, or all have ended and been seen
- **THEN** no pill is shown and the composer is unchanged

### Requirement: Threads tray
Tapping the pill SHALL raise a tray from the composer listing the chat's threads in sections by
urgency (needs you, failed, running, waiting), with finished threads folded into one row. A thread
that needs the user SHALL be answerable from its row, and a failed thread SHALL offer Retry where the
gateway can continue threads.

#### Scenario: Mixed states
- **WHEN** one thread needs the user, one failed and two run
- **THEN** the tray lists the question first with Answer, the failure next with its error and Retry, then the two running threads with their live step and rail, then "N finished · Show"

#### Scenario: Question options
- **WHEN** a thread's question carries options
- **THEN** each option is a button in its row, and tapping one sends that option as the reply, alongside Reply… for free text

#### Scenario: Retry
- **WHEN** the user taps Retry on a failed thread and the gateway advertises `threads.continue`
- **THEN** the app continues that thread with an instruction to try again from where it stopped, and the row moves to running when the gateway confirms

#### Scenario: Retry unavailable
- **WHEN** the gateway does not advertise `threads.continue`
- **THEN** failed rows show Open only

#### Scenario: Many threads
- **WHEN** the chat has more than four threads
- **THEN** rows are two lines each, the tray is at most about two-thirds of the screen and scrolls, and a handle at its foot opens the full sheet

#### Scenario: Typing closes it
- **WHEN** the user focuses the composer's field while the tray is open
- **THEN** the tray closes back to the pill before the keyboard rises

### Requirement: Full Threads sheet
Dragging the tray's handle up, or choosing Threads in the chat's overflow menu, SHALL open a
full-height Threads sheet with the state bar, the count and slot line, filter chips by state, one full
row per thread, and the existing stop one, Stop all and gateway-wide pause controls. It SHALL replace
the previous threads sheet.

#### Scenario: Filter
- **WHEN** the user taps the Failed chip
- **THEN** only failed threads are listed and the chip shows its count

#### Scenario: Slots
- **WHEN** eight threads run on a gateway that allows ten
- **THEN** the sheet reads "8 of 10 slots"

#### Scenario: Pause is gateway-wide
- **WHEN** the user chooses Pause new threads
- **THEN** the control states that it pauses new threads for every chat on this gateway, and the Threads sheet in every open chat shows that new threads are paused

#### Scenario: Stop all
- **WHEN** the user chooses Stop all and confirms
- **THEN** every running thread in this chat is interrupted, and each entry moves to a stopped or failed state once the gateway confirms it

### Requirement: Header without thread counts
The chat header SHALL NOT show thread counts or the thread-picker drop-down. Threads SHALL be
reachable from the chat's overflow menu.

#### Scenario: Chat with threads
- **WHEN** a chat has running threads
- **THEN** its header shows only the chat's mark, title and project, and the overflow menu offers Threads

### Requirement: Motion and accessibility for threads on the composer
The pill, tray and markers SHALL honour reduced motion, announce new questions and failures once, and
keep touch targets of at least 48 dp.

#### Scenario: Reduced motion
- **WHEN** the system disables animations
- **THEN** no mark turns, the pill and tray appear without spring motion, and all states still show

#### Scenario: Screen reader
- **WHEN** a thread starts needing the user
- **THEN** TalkBack announces it once, and the pill reads as one button with its two lines and "Opens the threads tray"
