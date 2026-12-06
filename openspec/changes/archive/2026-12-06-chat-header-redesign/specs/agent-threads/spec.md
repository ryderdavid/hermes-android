# Spec Delta

## REMOVED Requirements

### Requirement: Threads roster in the chat
**Reason**: The roster strip under the context header took about 48dp above the transcript. The approved chat header redesign (mock v6) puts the chat's thread counts on the app bar's second line, and the title block opens a thread picker that lists every thread.
**Migration**: See `chat-header`: "Line two summarises the chat's threads", "Title block opens the thread picker", "Thread picker lists the chat's threads" and "Picker footer and Manage". Needs-you-first ordering and the no-threads-no-chrome rule carry over to the picker and line two. Tests that found the strip (`threads-strip`, `ThreadsStrip`) move to the title block and picker keys.

## MODIFIED Requirements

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
