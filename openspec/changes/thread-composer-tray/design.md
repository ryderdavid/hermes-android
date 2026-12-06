# Design: thread markers in the timeline, live threads on the composer

Visual source of truth: https://claude.ai/artifact/MmyTYaPPkpVZEJ9GCN7WR2, artboards 16–24 (option B),
copies in `mockups/`. Colours come from the theme: "amber" is `HermesTokens.warning` and its
container, "red" is `colorScheme.error` and `errorContainer`, "blue" is `primary` and
`primaryContainer`, "grey" is `surfaceContainerHigh`.

## D1. A thread's state, as this change uses it

Five display states, from `AgentThread.state`:

| State | From | Mark | Colour |
|---|---|---|---|
| Needs you | `needsYou` | `?` badge, still | amber |
| Failed | `failed` | `!` badge | red |
| Running | `running` | turning shape (ChatMark busy) | blue |
| Waiting | `queued` | still shape, no badge | outline |
| Finished | `done`, `stopped` | check or stop badge | grey |

Urgency, highest first: Needs you, Failed, Running, Waiting, Finished. Everything below that orders or
colours threads uses this one order.

## D2. Where a marker goes (fixes hmy-gz1l.13)

Today `buildChatDisplayItems` gives each thread to the last turn that began at or before its
`spawnedAt`, falls back to the newest turn when none qualifies, and appends the card after that turn's
final answer. The fallback puts threads from unloaded history under the newest message.

New rule:

1. **Anchor to the starting call.** The `delegate_task` tool result carries the `delegation_id` (for
   example `{"status": "dispatched", "delegation_id": "deleg_3285b526", ...}`). A thread whose
   `delegationId` matches a loaded tool activity's result is placed directly after that activity's
   row in its turn: mid-turn, where the work was handed off.
2. **Else anchor to the turn.** A thread with no matching call (an older gateway, a call outside the
   loaded rows) goes after the last activity of the turn that began at or before `spawnedAt`, but
   only when that turn is loaded *and* the next loaded turn began after `spawnedAt`.
3. **Else no marker.** A thread whose turn is not loaded gets no timeline marker. It is still in the
   pill, the tray and the sheet. Loading older history places it.

Threads that share a `delegationId` (one call that started several) share one marker (D4).

## D3. The single marker

One line, as artboards 16 and 20: the thread's mark (28 dp), "Started a thread: <title>" (bold,
ellipsised), and a state line in the state's colour: "Needs you: <question>", "Failed: <error>",
"Running · <step or purpose>", "Done · <duration>", "Stopped by you · <duration>". A needs-you
marker ends with an Answer button. Tapping opens the thread. The title falls back to the goal until
the generated title arrives.

## D4. The grouped marker

A call that started two or more threads gets one marker (artboards 21, 24): a stack of up to four marks
(badges dropped at this size; the bar carries state), +N, "Started N threads", and the **state bar**.
Tapping it opens the threads' two-line rows in place, in start order. The fold choice is remembered
per marker id like turn folds.

**State bar.** One segment per thread, in start order, each coloured by D1. Segments are 6 dp tall,
round-ended, 3 dp apart, sharing the width equally. It has no text of its own. Its semantics label is
the count line ("2 need you, 1 failed, 4 running, 1 done").

## D5. The pill

Joined to the top of the composer (rounded top, square-ish bottom tucked under the composer card),
inset like the composer. It shows when the chat has at least one thread that is running, waiting,
needs you, failed-and-unseen, or finished-and-unseen (D7).

Content (artboards 16, 18, 21):

- Colour: the most urgent state present (D1): amber, red, blue, or grey when all have ended.
- Marks: up to three, most urgent first, then +N. No badges at this size.
- First line: the most urgent state's count and the total, for example "Needs you · 2 running",
  "1 failed · 1 running", "3 threads running", "3 threads done", "2 need you · 8 threads".
- Second line: the most urgent thread's question, error line, newest step (or running purpose), or,
  when all are finished, the newest result line.
- The state bar under both lines when there are more than three threads.
- Trailing: Answer (filled, amber) when the most urgent state is Needs you, else a chevron.

Answer on the pill answers the most urgent question (the oldest if several), as the tray's Answer does.

## D6. The tray

Tapping the pill raises the tray from the composer (artboards 17, 19, 22). Header: the count line and
the state bar. Then sections in urgency order: Needs you, Failed, Running, Waiting. Finished threads
fold into one row ("2 finished today · Show") that opens them in place.

- **Rows.** With four threads or fewer, rows are full (title, line, rail, meta), as the
  started-thread row is now. With more, they are two lines (title; question, error or step) with the
  action or elapsed time on the right.
- **Actions.** Needs you: Answer, plus one button per option when the question has options (an
  option sends that text as the reply), plus Reply… for free text. Failed: Retry (D8) and Open.
  Running and finished: the row opens the thread.
- **Height.** At most about two-thirds of the screen; it scrolls inside. A handle at the bottom.
- **Closing.** Tapping the pill header, the composer field, or outside closes it. Focusing the
  composer field closes the tray back to the pill before the keyboard rises, so the keyboard never
  covers an open tray.

## D7. Lifetimes

- A failed thread keeps the pill red until the user opens it (the thread, its marker, or its tray
  row), even after the others finish.
- When every thread has ended, the pill turns grey and stays until the user opens the tray or sends
  their next message, then hides.
- "Seen" is per thread and per chat, kept with the chat's fold choices, so it survives a reopen.

## D8. Retry

Retry continues the failed thread with a fixed instruction through `subagent.continue` (capability
`threads.continue`), for example "Your last attempt failed: <error line>. Try again from where you
stopped." It needs no new gateway call. When the gateway lacks `threads.continue`, Retry is not shown.

## D9. The full sheet

Dragging the tray's handle up (or Threads in the chat's overflow menu) opens the full-height Threads
sheet (artboard 23): title, Stop all, the state bar, the count line with the slot count ("8 of 10
slots", from `delegation.status`), filter chips (All, Needs you, Failed, Running, Done, each with its
count), and one full row per thread with its rail. It keeps today's sheet controls: stop one, stop
all (with confirmation), and the gateway-wide pause with its warning. It replaces today's threads
sheet.

## D10. Header

The chat header drops the thread counts and the thread-picker drop-down. The subtitle is the project
(or Unassigned) as in chats without threads. The overflow menu gets Threads, which opens the full
sheet. The compact worker header on the thread page is unchanged.

## D11. Motion and accessibility

- The pill enters by growing up from the composer on the spatial spring; colour changes cross-fade on
  the standard ease. The tray opens on the spatial spring. Running marks turn; nothing else loops.
- Reduced motion: no turning, no spring overshoot; appearances are fades.
- The pill is one button whose label reads its two lines and "Opens the threads tray". A thread
  entering Needs you or Failed announces once through a polite live region.
- Touch targets stay at least 48 dp; Answer and Retry at least 40 dp tall with 48 dp hit areas.

## D12. Cover and unfolded

Same layout on both. Unfolded, the pill and tray are as wide as the chat pane's composer, never across
the hinge. On the cover screen the tray's two-thirds cap still applies.

## Out of scope

- A thread's own page (thread view), steering, approvals and report cards: unchanged.
- Thread notifications: unchanged.
- A Waiting group only appears past the gateway's limit (`delegation.max_concurrent_children`, 10 on
  Ryder's gateway); it is specified, not mocked.
