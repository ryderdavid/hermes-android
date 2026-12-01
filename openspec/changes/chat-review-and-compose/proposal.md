## Why

Reviewing a script should not interrupt reading the conversation. Today a
terminal command approval opens a blocking bottom sheet over the chat, shows
the command as one monospace block, and treats system Back as a denial.
While the user is only reading, the idle composer still takes two rows (the
field and the controls row), in the main chat and on a thread worker's page.
Several screenshots sent in one message stack vertically instead of using
the bubble's width.

## What Changes

Four user-approved directions:

1. **Terminal command approval inline.** Each live `approval.request`
   appears as a native card in the chat transcript, in chronological
   place, instead of the modal sheet. It shows the complete code with local
   syntax highlighting. The app offers a language-aware formatted view only
   when it can reflow the source safely (Python and R are the acceptance
   examples). Otherwise, and always on request, it shows the exact original
   at readable size, with horizontal scroll confined to the code block.
   **Copy original** always copies the exact command text received from
   Hermes. The card offers only the choices the gateway supplied. Once the
   gateway accepts a decision, a read-only outcome replaces the buttons in
   place. **No automatic approvals**: scrolling, navigation, Back,
   reconnect, replay, timeout and restored cards never send a choice.
2. **Folded single-row composer.** When the message field loses focus, the
   existing native composer folds into one row: attach, a "Tap to type"
   field, voice, and Stop/Send when they apply. Focusing the field restores
   the existing expanded composer exactly as it is today, including the
   model pill. The steering composer on the thread worker page behaves the
   same way: it folds to one row when idle, expands into that page's
   existing steering UI unchanged, and still sends only to that worker.
   Only the folded state of `compact-composer-v1` is approved; its expanded
   state is not.
3. **Sent thumbnail wrap.** Consecutive images in a sent user message flow
   left to right in rows beneath the caption, with slightly more space
   below the caption than between tiles.

4. **Self-improvement activity.** A one-line `Improvement:` bubble aligned with tool icons expands in place. It belongs to the transcript at the time of the review, never to the composer footer.

The approved references are in `assets/` (see `assets/README.md`).

## Capabilities

### New Capabilities
- `improvement-activity`: expandable chronological review records.
- `terminal-command-cards`: inline, chronological approval cards with safe
  code review, exact-source copy, scoped gateway decisions and safe history.
- `sent-image-flow`: wrapping thumbnail rows inside sent user messages.

### Modified Capabilities
- `chat-composer`: folded idle presentation; the model pill and controls
  row apply to the expanded state only.
- `agent-threads` (introduced by the unarchived `coordinator-threads`):
  thread approvals use the inline card in the parent chat instead of the
  sheet, and the thread worker page's steering composer gains the same
  folded idle state.

## Impact

- Code (apply phase):
  - `lib/core/screens/chat_screen.dart`: `_showGatewayApproval`,
    `_notifyApprovalRequest`, prompt-queue draining and transcript item
    assembly.
  - `lib/core/models/gateway_approval.dart`: request identity, the
    untrimmed command and `tool_name`.
  - `lib/core/widgets/gateway_approval_dialog.dart`: no longer used by chat.
  - A new card widget, record and store beside
    `connection_card_record.dart` and `connection_card_store.dart`.
  - `lib/core/utils/code_highlight.dart`: add the `r` grammar.
  - A new non-executing reflow utility.
  - `lib/core/widgets/chat_composer.dart` and `floating_composer.dart`.
  - `lib/core/widgets/thread_steer_bar.dart` (thread worker page).
  - `lib/core/widgets/chat_inline_image.dart` and user message rendering.
- l10n: new keys in every `lib/l10n/app_*.arb` for the card (view labels,
  Copy original/Copied, outcome labels, expired/withdrawn, formatted
  preview) and for the folded field hint.
- Tests: the approval, notification-approval and thread-approval routing
  tests and the approval goldens move to the inline card. New tests cover
  reflow, the card, history, the main composer fold, the thread worker
  steering fold and the thumbnails.
- Unchanged: gateway permission policy, approval timeouts, redaction, the
  `approval.respond` and server-request wire contract, sudo/secret/clarify
  prompts, model permissions, OS dialogs, draft attachments, assistant media
  and Open Design.
- Cross-change: this change modifies requirements owned by the unarchived
  `apply-chat-feedback-round` (`chat-composer` One controls row) and
  `coordinator-threads` (`agent-threads`). `review.md` gives the archive
  order.
- Related beads: `hmy-sjz.1` (thumbnail wrap bug, satisfied by section 4),
  `hmy-6qr.14` (queue a second approval) and `hmy-a06` (approval delivery).
