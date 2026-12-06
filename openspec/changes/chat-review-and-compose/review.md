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

## Integration results (hmy-ksqj.6)

Branch `integrate/chat-review-and-compose` from `1e536f5e`. Each branch tip
was merged with `--no-ff`, preserving its commits, in this order: approvals
`0ae94a42`, code `c0afc41b`, composers `29b31383`, thumbnails `5118e526`,
improvements `9f7f4d8e`; then integration commit `ff784479`.

Conflicts and resolutions:

- `threads_golden_test.dart` and the `approval_sheet_thread_*` goldens: the
  inline approval card supersedes the composer branch's legacy sheet golden
  (sheet PNGs removed; `threads/approval_card_thread_*` kept and asserted).
- `chat_display_items.dart`: approval cards and notices both stay unfolded;
  trailing pending cards are placed before slot-less notices.
- `chat_screen.dart` init: approval card load + answered-notification
  listener and notice load both kept.
- l10n: the ARB catalogues merged by key with no duplicate or missing key
  across all 11 locales; the improvements branch's reformatted generated
  files were discarded by regenerating with `flutter gen-l10n`.

Spec sync notes: `terminal-command-cards` gains *Truthful outcomes across
devices* and a body-tap-after-later-messages scenario; *Expired or withdrawn
requests* now says "not approved" only for reasons that prove no answer was
committed. `improvement-activity` gains *Review identity* (gateway `seq`).
Design D5/D6 amended in place. Archive order above is unchanged.

Automated gates on `ff784479` (clean tree; logs kept under the Hermes
scratch dir `crc-int/gates-ff784479/`):

| Gate | Exit | Result |
| --- | --- | --- |
| `flutter analyze` | 0 | No issues found! |
| `flutter test` | 0 | +3877, ~4 skipped, 0 failed |
| `flutter test test/goldens` | 0 | +529, 0 failed |
| `tools/check_no_hardcoded_colors.sh` | 0 | No hardcoded colors under lib |
| `openspec validate chat-review-and-compose --strict` | 0 | valid (INFO: agent-threads delta waits for coordinator-threads archive) |
| `openspec validate --specs` | 0 | 6 passed |

Expanded composer and thread-steering goldens passed without regeneration
on the combined head; only the approval card goldens (ApprovalCodeView now
in the card) and the thread approval golden (folded composer) were
regenerated and reviewed.

Local test build: `flutter build apk --debug` from `ff784479` →
`com.ryderdavid.hermes_you.dev` 2.1.31-you.52-dev (2215), Android debug
signer. Not transferred, installed or published; the signed/private
delivery build is a separate step.

Known limits (tracked in `hmy-ksqj.8`, not hidden):

- `review.summary` carries no event id. The app uses the frame's
  per-session `seq`; unstamped frames fall back to wording + position, so
  two identical unstamped reviews in one turn show once.
- The gateway `seq` restarts with the gateway process; a stored review and a
  new identical one with the same `seq` after a restart would merge.
- `request.cancel` `resolved` does not say which choice another device
  made, so the card reads "Answered elsewhere — choice not known here".

Open: manual Fold8 acceptance (task 5.4) has not been done.
