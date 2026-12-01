# Planning review note

## Archive order

This change modifies requirements that exist only in unarchived changes.
Archive must follow this order:

1. `coordinator-threads` (introduces `agent-threads`; this change modifies
   "Approvals raised by threads" and adds the steering-fold requirements),
   after its own prerequisites (`inline-html-artifact-preview`,
   `fullscreen-artifact-canvas`).
2. `chat-header-redesign` (its `chat-composer` "Model pill" text is the
   base of this change's MODIFIED Model pill).
3. `apply-chat-feedback-round` (its `chat-composer` "One controls row" text
   is the base of this change's MODIFIED One controls row).
4. This change, `chat-review-and-compose`.

Until step 1 archives, `openspec validate chat-review-and-compose` passes
but archive would refuse the `agent-threads` delta, because that spec does
not exist yet. Do not fold these deltas into the earlier changes. If any
earlier change edits Model pill or One controls row again before
archiving, re-base the MODIFIED text here first.

## Review findings applied to the draft

- The gateway sends no tool-call id with an approval (`ApprovalRequestParams`
  in hermes-agent), so cards are anchored at arrival (D1), not "at the
  originating command".
- The gateway redacts `command` before sending, so "Copy original" means the
  exact text received, untrimmed. The app parser currently trims; task 1.1
  fixes this.
- Today system Back on the sheet sends **deny**. The inline card removes
  that implicit decision, as the "no automatic approvals" direction requires
  (D2).
- The notification Approve/Deny actions are kept as explicit taps and
  routed through the same guard (D6). Whether to drop Approve for
  multi-line scripts is open question 1.
- `highlight` grammars lack R; task 2.1 adds it.
- The main `chat-composer` spec said the idle composer shows the model pill
  and controls row. Those requirements are now modified to apply to the
  expanded state only.
- Thread approvals used the sheet per `coordinator-threads`. That
  requirement is now modified to use the inline card.
- Scope added at Ryder's direction: the thread worker page steering
  composer (`ThreadSteerBar`) folds the same way, expands into its existing
  UI unchanged, and keeps its actions, availability and target thread (D8).
  It has dedicated coverage (tasks 3b.*).

## Beads

Epic `hmy-ksqj`. Children: `.1` approval intake/decisions/history (section
1), `.2` code review and reflow (2), `.3` main composer fold (3a), `.4`
thread worker steering fold (3b), `.5` thumbnails (4; related to
`hmy-sjz.1`), `.6` integration (5; blocked by `.1`–`.5`). Children `.1`–`.5`
can be worked in parallel.

## Planning validation

- `openspec validate chat-review-and-compose --strict`: see the commit that
  checkpoints this packet.
- No application code was changed. Nothing was built or installed.
