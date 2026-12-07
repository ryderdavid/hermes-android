# Proposal

## Why

When a background process Hermes is watching ends, the gateway wakes the
agent with a report (`[IMPORTANT: Background process … Command: … Output: …]`)
stored as a `user` row. The app drew that row as a right-aligned bubble
labelled "You", so the phone showed a command and its raw output as if the
user had typed them, and offered Edit on it and Retry on the reply below
(bead hmy-p9q, screenshot `scaled_8510.jpg`).

The gateway already types the row: `display_kind: "process_complete"` and a
compact title in `display_metadata.display_text`
(`tui_gateway/session_notifications.py` `_notif_dispatch_completions`,
`tools/process_registry_notifications.py`
`process_completion_display_text`). Both are stamped when the turn starts,
so the REST history read (`/api/sessions/{id}/messages`) and the gateway
`session.resume` projection carry them. The desktop client already draws
these rows as system notices.

Live, the gateway first sends a transient `status.update` with
`kind: "process"`, then runs the wake turn (`message.start` …
`message.complete`) that this chat did not submit. The app re-read the
history after such a turn only when the chat had threads, so in a chat with
none the row and reply appeared only after reopening.

## What Changes

- A stored `user` row typed `process_complete` is drawn as one muted
  activity row (terminal icon, the gateway's title, or "Background process
  finished" when there is none), never as a user bubble. It is classified
  before any text check, so an empty report or one that reads like tool
  output still opens its own turn; the agent's follow-up keeps its place
  and folds as before, and never inherits the earlier prompt's retry.
- `isToolResultMessage` never takes a `process_complete` row for a tool
  result, so it uses up no tool activity.
- Tapping the row opens the activity detail sheet with the title and the
  report: a string exactly as stored, structured content as its plain text.
  An empty report says "No report text was stored" instead of an empty
  block. The row and the export show only the title.
- Regenerate is offered only on a reply with a non-empty prompt of the
  user's; the reply to a gateway turn has none. There is no Edit on the row.
- Conversation export (`conversationExportText`) writes the row's title as
  a quoted line, not a "You" section, including for an empty report.
- The thread view draws the same row and never takes it for the task.
- Only the annotation decides. A message the user typed that quotes a
  process report stays their bubble and keeps Regenerate.
- The desktop gateway client passes `status.update` events with
  `kind: "process"` (only those) to the chat. After one, the next turn that
  starts outside a turn of the chat's own triggers the existing debounced
  history refresh when it ends, with or without threads. The chat's own
  turns and their async terminal copies do not.

## Capabilities

### New Capabilities

- `chat-background-processes`: background-process completion rows, their
  report, export, thread view and live refresh.

### Modified Capabilities

- None. No spec in `openspec/specs/` covers chat activity rows yet
  (`chat-tool-activity` is still an unarchived change).

## Impact

- `lib/core/utils/message_content.dart`: `ProcessDisplayKind`,
  `isProcessCompleteRow`; `isToolResultMessage` excludes the rows.
- `lib/core/utils/chat_display_items.dart`: `ChatProcessCompleteItem`,
  `processCompleteItemForUserRow`, `processCompleteTitle`,
  `conversationExportText`; used in `buildChatDisplayItems`.
- `lib/core/utils/thread_transcript.dart`: the task skips the rows.
- `lib/core/widgets/activity_detail_sheet.dart`: `ProcessCompleteRow`,
  `ActivityDetailSheet.process`, `showActivityDetailSheet(process:)`.
- `lib/core/screens/chat_screen.dart` (list item, item id, export,
  Regenerate gate, process wake refresh) and
  `lib/core/screens/thread_screen.dart` (list item).
- `lib/core/services/desktop_gateway_client.dart`:
  `isProcessStatusEvent` routes process status lines to the chat.
- l10n: `process_complete_kind`, `process_complete_fallback`,
  `process_complete_report`, `process_complete_report_empty` in every
  catalogue.
- No gateway change and no new RPC. The status line stays transient; the
  stored row is the only transcript entry.
