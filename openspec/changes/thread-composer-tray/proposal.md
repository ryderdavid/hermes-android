# Proposal: thread markers in the timeline, live threads on the composer

## Why

A chat that starts background threads (delegated workers) shows them in a "Started N threads" card.
On 2026-12-04 Ryder found that card piled up under the newest message: one block holding every thread
the chat had started, from several earlier turns, which never folds (screenshot 15:36, bead
hmy-gz1l.13). The card was meant to sit where its threads started. The thread counts also crowd the
chat header on the Fold8 cover screen.

Two layouts were mocked (option A: cards in the timeline with the header menu as the roll-up; option B:
one-line markers in the timeline with a pill on the composer). Ryder chose **B** and asked for it
pushed to its end state ("What if we have eight workers going?").

## Design source of truth

Canvas: https://claude.ai/artifact/MmyTYaPPkpVZEJ9GCN7WR2 (light theme; layout and behaviour; colours
come from the app theme). The artboards this change builds:

| Artboard | Shows |
|---|---|
| [13 · Today](https://claude.ai/artifact/MmyTYaPPkpVZEJ9GCN7WR2#artboard-ThreadsToday) | The bug this change removes |
| [16 · One-line markers, a pill on the composer](https://claude.ai/artifact/MmyTYaPPkpVZEJ9GCN7WR2#artboard-ThreadsB1) | Base layout |
| [17 · The composer tray](https://claude.ai/artifact/MmyTYaPPkpVZEJ9GCN7WR2#artboard-ThreadsB2) | Tray, one running thread |
| [18 · The pill in each state](https://claude.ai/artifact/MmyTYaPPkpVZEJ9GCN7WR2#artboard-ThreadsBStates) | Running, needs you, failed, both, all finished |
| [19 · The tray with four threads](https://claude.ai/artifact/MmyTYaPPkpVZEJ9GCN7WR2#artboard-ThreadsBTray) | Mixed states, inline Answer and Retry |
| [20 · Timeline markers in each state](https://claude.ai/artifact/MmyTYaPPkpVZEJ9GCN7WR2#artboard-ThreadsBMarkers) | Needs you, failed, running, stopped |
| [21 · Eight: one grouped marker, one pill](https://claude.ai/artifact/MmyTYaPPkpVZEJ9GCN7WR2#artboard-ThreadsB8Pill) | Grouped marker, state bar, +N |
| [22 · Eight: the tray groups by state](https://claude.ai/artifact/MmyTYaPPkpVZEJ9GCN7WR2#artboard-ThreadsB8Tray) | Two-line rows, sections |
| [23 · Eight: drag up for the full view](https://claude.ai/artifact/MmyTYaPPkpVZEJ9GCN7WR2#artboard-ThreadsB8Full) | Full Threads sheet |
| [24 · Eight: the grouped marker unfolded](https://claude.ai/artifact/MmyTYaPPkpVZEJ9GCN7WR2#artboard-ThreadsB8Group) | Rows open in place |
| [25 · An approval card raised by a thread](https://claude.ai/artifact/MmyTYaPPkpVZEJ9GCN7WR2#artboard-ThreadsApproval) | Approval card in the B layout (unchanged card) |
| [26 · Thread report cards](https://claude.ai/artifact/MmyTYaPPkpVZEJ9GCN7WR2#artboard-ThreadsReport) | Done and failed reports in the B layout (unchanged cards) |
| [27 · Thread updates and questions](https://claude.ai/artifact/MmyTYaPPkpVZEJ9GCN7WR2#artboard-ThreadsMessages) | Update and question cards in the B layout (unchanged cards) |

Row content (title, live step, rail, result line, the thread's own mark) follows the already-built
started-thread row: [11](https://claude.ai/artifact/MmyTYaPPkpVZEJ9GCN7WR2#artboard-Started) and
[12](https://claude.ai/artifact/MmyTYaPPkpVZEJ9GCN7WR2#artboard-Marks). Option A
([14](https://claude.ai/artifact/MmyTYaPPkpVZEJ9GCN7WR2#artboard-ThreadsA1),
[15](https://claude.ai/artifact/MmyTYaPPkpVZEJ9GCN7WR2#artboard-ThreadsA2)) was not chosen.

Frozen copies of each artboard (HTML, a 2x PNG, and the scripts that generate them) are in
`mockups/`, named by artboard number; `10_Thread` (the thread page, from the earlier thread-page work)
is there too for the thread view golden. Artboards 25–27 were added after the build, at Ryder's request,
so the approval, report and message card goldens have a mockup to be compared with. If the canvas and a copy disagree, the canvas wins.

## What Changes

- **Markers where threads start.** The "Started N threads" card is replaced by a one-line marker
  placed right after the call that started the threads, in that turn, never under the newest message.
  Threads started by one call share one marker with a state bar; tapping it opens their rows in place.
  A thread whose starting turn is not loaded has no marker until that history loads.
- **A pill on the composer.** While any thread in the chat is running, needs the user, or has failed
  or finished unseen, a pill sits joined to the top of the composer. It takes the colour of the most
  urgent thread (needs you, then failed, then running, then all finished), shows up to three thread
  marks and +N, the state bar, and one line: the question, the error, or the newest step. A question
  can be answered from the pill.
- **The tray.** Tapping the pill raises a tray of the chat's threads grouped by state, with Answer
  (and the question's options as buttons) and Retry inline. Finished threads fold into one row.
- **The full sheet.** Dragging the tray up opens a full-height Threads sheet: filter chips, a full row
  per thread with its rail, the slot count, Stop all. It replaces today's threads sheet.
- **Header.** The chat header drops its thread counts and the thread-picker drop-down; Threads stays
  reachable from the overflow menu, which opens the full sheet.

Supersedes, from the unarchived change `coordinator-threads` (spec `agent-threads`): the roster in
the header ("Threads roster in the chat"), where the threads sheet opens from ("Threads sheet"), and
the started card ("Thread cards in the parent chat", its "Threads started" part). The change's
`chat-header` and `agent-threads` deltas remove the header counters, the thread picker and its
Manage footer, the old threads sheet and the started card, and point the linked-Kanban requirements
at the full Threads sheet, which is now the only place Kanban cards are listed (the pill and the tray
list delegated threads). Report cards continue under a new name, "Thread report cards in the parent
chat". Checked against the app on 2026-12-06: the chat screen passes the title block no counts and no
tap handler. Thread report
cards, the thread view, steering, approvals and notifications are unchanged.

## Capabilities

### New Capabilities

- `thread-tray`: where a chat shows its threads: markers at their start, the composer pill, the tray
  and the full Threads sheet.

## Impact

- App only. It reads what the gateway already sends: thread state, `title`, `step`,
  `running_purpose`, `result_line` (hermes-agent-1ag.15, live since 2026-12-04), `delegation_id`,
  question `options`, and `subagent.continue` for Retry. No gateway change is required.
- `lib/core/utils/chat_display_items.dart` (placement), `lib/core/widgets/thread_cards.dart`,
  the composer (`lib/core/widgets/chat_composer.dart`), the chat header and the threads sheet.
- Goldens for the threads matrix change.
