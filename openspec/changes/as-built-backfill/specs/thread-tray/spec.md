## ADDED Requirements

### Requirement: The tray covers the current round
The threads tray SHALL head its list "This round · N threads", where this round means threads started since the latest user message's turn began, plus older threads that are still active and failed threads the user has not yet seen. All other finished threads SHALL fold into one "Earlier in this chat · N finished" row that the user can open and close. With no user message loaded, every thread SHALL count as this round. Sources: hmy-iid2.3 (artboard 29).

#### Scenario: A new round
- **WHEN** the chat has five finished threads from earlier turns, and the user sends a message that starts two new threads
- **THEN** the tray lists the two new threads under "This round · 2 threads" and folds the five into "Earlier in this chat · 5 finished"

#### Scenario: An older failure not yet seen
- **WHEN** a thread from an earlier turn failed and the user has not opened it
- **THEN** it stays in this round's failed section

### Requirement: Thread rows name the current action
A running thread's line (in markers, tray rows and the pill) SHALL show the step's sentence, and SHALL switch to the gateway's `running_purpose` once the step's start time (`step.at`) is more than 30 seconds old. A step without a start time SHALL keep its sentence. Result lines SHALL never show a line starting with `MEDIA:`. Sources: hmy-iid2.5.

#### Scenario: Long step
- **WHEN** a thread's current step began 45 seconds ago and the gateway gives a running purpose "Running the test suite"
- **THEN** the thread's row reads "Running the test suite"

#### Scenario: Result with a media path
- **WHEN** a thread's result line includes `MEDIA:/tmp/chart.png` on its own line
- **THEN** that line is left out of the row
