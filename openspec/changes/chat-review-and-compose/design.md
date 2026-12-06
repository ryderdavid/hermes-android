## Context

The approved references are in `assets/`; `assets/README.md` lists which
mock states are approved and which details are superseded. Line numbers were
taken at `d0d29db8` (2.1.31-you.52) and will drift; the apply phase re-reads
the code.

Observed today:

- **Approval intake.** `chat_screen.dart` routes `approval.request` to
  `_showGatewayApproval` (~5612), which parses `GatewayApprovalRequest`
  (`gateway_approval.dart`). The parser **trims** `command` and
  `description`, keeps no request identity, and drops `tool_name`. The sheet
  opens only when `_ownsGatewayApproval(serverRequestId)` holds, the
  response generation is current, and the request was not cancelled.
- **Modal sheet.** `GatewayApprovalDialog` (`gateway_approval_dialog.dart`)
  cannot be swiped away. Its split Allow button puts the narrowest grant
  first, Always allow takes two taps, and Deny is outlined. After the sheet
  closes, `_showGatewayApproval` sends **deny** when no answer was delivered
  (system Back) and the request was not cancelled. `_approvalDialogOpen`
  also holds the clarify and sudo/secret prompt queues until it closes.
- **Transport.** `_respondToGatewayApproval` (~5092) tries the route-local
  turn session first, then `DesktopGatewayClient.respondToApproval`. That
  call answers the exact server request when a `server_request_id` exists.
  Otherwise it falls back to the legacy, session-keyed `approval.respond`
  (`ws_client.dart` ~1073), which resolves "the single in-flight approval".
  The desktop client queues further approvals per mobile session and
  promotes the next one when the active one settles (`_forgetServerRequest`).
- **Gateway contract.** `hermes-agent` `ApprovalRequestParams` carries
  `request_id`, `command`, `description`, `choices`, `allow_permanent`,
  `allow_session`, `smart_denied`, `tool_name`, `subagent_id` and `goal`.
  It has **no tool-call id** and no deadline. The gateway redacts `command`
  and `description` before sending (`_approval_request_payload`) and replays
  open requests on `session.resume` / `session.activate` /
  `session.events.since`. Expiry or withdrawal reaches the app as
  `request.cancel`.
- **Notifications.** `_notifyApprovalRequest` (~1975) posts a native
  notification only while the app is backgrounded and a server request id
  exists. Its body is the command cut to 140 characters, and it has
  **Approve** (maps to `once`) and **Deny** actions. Taps are queued in
  `pendingNotificationApprovals` (`turn_notification_service.dart` ~682) and
  answered by the owning chat (`_consumePendingNotificationApproval`).
- **Placement precedent.** Connection cards (`connection_card_record.dart`,
  `connection_card_store.dart`) are drawn inline at the position recorded
  on arrival. They persist display facts only, at most 24 per chat, in
  SharedPreferences, and a restored card has no controls.
- **Highlighting.** `code_highlight.dart` uses `highlight` 0.7.0 with a
  curated grammar set that includes `python` and `bash` but **not `r`**
  (the package ships `languages/r.dart`). Sources over 16,000 characters
  render plain. `MarkdownCodeBlock` offers a generic soft-wrap toggle.
- **Composer.** `ChatComposer` (`chat_composer.dart`) already switches to
  one row on short viewports (`ComposerFieldLayout(compact: true)` in
  `floating_composer.dart`) while keeping the same `ComposerTextField`.
  The model pill sits in the regular controls row. The main spec is
  `openspec/specs/chat-composer`; `apply-chat-feedback-round` (complete,
  unarchived) modifies its One controls row and compact-row requirements.
- **Thread worker page.** `ThreadScreen` (`thread_screen.dart` ~225) floats
  `ThreadSteerBar` (`thread_steer_bar.dart`) over the worker transcript. It
  uses the same `FloatingComposerCard` / `ComposerFieldLayout` /
  `ComposerTextField` and already goes to one row on short viewports. It
  has no leading controls and no attachments, voice or model pill. On the
  trailing side it shows Stop (live thread with steering support) and Steer
  send (live) or Continue (finished thread that can be continued). A status
  line (live region) above the field reports steer, queue and error notices.
  Every action targets `widget.threadId` through `AgentThreadsController`.
  Its draft lives in a widget-local `TextEditingController`. Covered by
  `test/thread_composer_test.dart` and `test/thread_screen_test.dart`.
- **Sent images.** `chat_screen.dart` (~7460) draws each `ChatImagePiece`
  as its own `ChatInlineImageView`, one per line. User images become
  `UserImageThumbnail` squares 104–128 dp wide, with 4 dp vertical padding
  each. Gateway-path images use `MediaArtifactCard(userThumbnail: true)`.

## Goals / Non-Goals

Goals: one reviewable inline decision per approval request; exact-source
review and copy; no implicit decisions; more conversation visible while
reading in the main chat and on a thread worker page; less wasted space in
sent bubbles.

Non-goals:
- Redesigning the expanded composer, the expanded thread steering UI or
  the model sheet.
- Shrinking scripts to fit 80 columns.
- Changing attachment drafts, assistant media, sudo/secret/clarify
  prompts, gateway approval policy, timeouts or redaction.
- Adding a gateway field.
- Syncing approval history across devices.

## Decisions

**D1 — One card per approval request, placed chronologically.** The card
key is `(connection, session, request id)`, using `server_request_id`. On
the legacy session-keyed path, which has no id, it is a local id minted on
arrival. Because the gateway sends no tool-call id, the card is anchored like a
connection card: at the newest transcript item when the request arrived.
It is never inserted into earlier history. A replayed request with a known
id updates its existing card and never adds a second one. Thread-raised
requests (`subagent_id`/`goal`) get the same card in the parent chat, naming
the thread. Approvals for other tools use the same card, labelled with
`tool_name` when supplied.
*Rejected:* anchoring to a tool row by matching command text; it is fragile
and could attach a decision to the wrong call.

**D2 — Authority stays with the gateway; no automatic approvals.** The card
renders exactly the gateway's choices after the existing defensive filter
(no `always` when it is not permitted or the request is smart-denied, and
Deny is always present). It keeps the narrowest-grant-first order and the
two-step Always confirmation. A choice is sent only from an explicit tap on
a **live** card. A card is live only while all of these hold:
`ownsApprovalRequest(session, requestId)` (or, on the legacy path, it is
the session's active approval in the current response generation); the
request has not been cancelled; and no answer for it is in flight or
acknowledged. The buttons disable while a send is in flight. Their slot
changes to the outcome only after the transport call returns without
error; a failure re-enables the buttons and shows the error inside the card.
Nothing else sends a choice: scrolling, leaving the chat, system Back,
backgrounding, reconnect, replay, `request.cancel` or restoring a card.
**This replaces the sheet's Back-means-deny behaviour.** A pending request
now stays pending until the user answers it or the gateway withdraws it.
That is safe because the gateway owns the timeout.
*Rejected:* keeping the sheet as a fallback. Two presentations of one
request invite double answers.

**D3 — Exact source, safe formatted view, readable original.** The card
keeps the command exactly as received, untrimmed. **Copy original** copies
that string. The app cannot prove it equals what will execute, because the
gateway redacts first. The label therefore says "original" (as sent by
Hermes), and the card never claims the text is unredacted.

Two views:
- **Formatted** is offered only when a supported reflower succeeds (D4).
- **Original** is always available: the exact text at the regular code size
  with no soft wrap, scrolling horizontally inside the code block only. The
  page and the card do not scroll sideways.

The view toggle follows the mock's position. Its labels are "*Language*
formatted" and "Original"; the mock's "80 columns" mode and font-fit are not
shipped. There is no generic soft-wrap toggle in this card: it would break
lines at arbitrary columns, which misrepresents Python indentation and
shell continuations.

Highlighting is local and display-only, through the existing
`code_highlight.dart`, with `r` added. Over the existing 16,000-character
limit the card shows plain text, still complete. The card always shows the
whole command; it never truncates.

**D4 — Reflow is token-preserving, verified and non-executing.** Reflow
runs only for a supported language (Python and R in this change) detected
from an unambiguous form:
- the whole command is the script (`tool_name` or the gateway's language
  hint, when present);
- a **quoted** heredoc (`<<'EOF'` / `<<"EOF"`) piped to
  `python`/`python3`/`Rscript`/`R`;
- a single-quoted `-c`/`-e` argument with no shell expansion.

The shell wrapper lines stay verbatim around the formatted body. The
reflower may only:
1. break a line at a legal implicit-continuation point inside open
   brackets (after commas or binary operators, and before a closing
   bracket), with indentation derived from the bracket depth;
2. rewrap a whole-line comment at word boundaries, repeating the same
   marker and indentation (as the approved Python mock does).

It never splits a string, a trailing comment, a decorator or directive
(`# type:`, `# noqa`, `#!`, encoding lines, R `#'` roxygen), or a line
continued with a backslash. It never changes indentation outside brackets.

Verification: tokenize the original and the result with the same
language tokenizer. The token kinds and texts must be identical, comments
compared after joining rewrapped comment lines, and the indentation of
every logical line unchanged. If verification fails, or the source is
mixed, unknown, an unquoted heredoc, contains tabs inside brackets, or
yields ambiguous tokens, only the Original view is offered. A line with no
legal break stays intact, and the formatted view scrolls sideways for it.
Code is never executed, imported or sent to a formatter service.
*Rejected:* a generic line-wrapper (unsafe); shelling out to
black/styler (not available on device, and executes tooling).

**D5 — Safe history.** Live state is in memory. On acknowledgement or
expiry the chat stores a device-local **outcome record** next to the
connection card store (same key scheme, bounded per chat). The record holds
the request key, arrival anchor, tool label, language label, line count,
description shown, thread name, offered choice ids, outcome
(`once`/`session`/`always`/`deny`/`expired`/`withdrawn`/`resolved`/`unknown`) and timestamp.
**It never holds the command text.** The transcript's own tool row (from
gateway history) remains the place where the command and its execution
result appear. On reopen the card is drawn read-only, without code and
without controls. Restored records never become live; a live frame with
the same id must arrive in that chat first. Another device shows no record;
the card does not imply sync.

Outcome wording separates **permission from execution**: "Approved once",
"Approved for this session", "Always allowed", "Denied", "Expired — not
approved", "Withdrawn — not approved". It never says "ran", "succeeded" or
"failed".

Integration amendment (truthful multi-device outcomes): "not approved" is
shown only when the gateway's `request.cancel` reason proves no answer was
committed (`timeout` → Expired; `interrupted`/`shutdown`/`session_closed` →
Withdrawn). `resolved` means another surface committed an answer this device
cannot see → "Answered elsewhere — choice not known here". If `resolved`
lands while this card's own send is in flight, the acknowledgement decides:
success shows the sent choice, failure shows "Ended — outcome unknown here".
Any other reason (tools may pass free wording) → "Ended — outcome unknown
here". A reasonless cancel (own transport dropped) stays inactive with no
outcome, as before.

Integration amendment (notification reveal): a notification tap posts an
`ApprovalRevealRequest` (connection, session, request id, gateway approval
id when known). The owning chat — already open or opened by the tap — waits
for the card (live replay or device record), then scrolls the lazy
transcript to it in bounded steps and keeps it in view through late layout
for a short settle window. A user drag cancels it. Revealing never sends a
choice, focuses a control or opens a prompt.

Live footprint: the decision slot is sized for the offered buttons, and the
outcome fills that same slot, as in the mock (`.slot` grid). The card's
height and position do not change on acknowledgement. There is no Dismiss.

**D6 — Notifications and other prompts.** Background notifications keep
their current trigger, title, privacy behaviour and Approve/Deny actions;
those are explicit user taps, not automatic approvals. A notification
answer goes through the same live-card guard and moves the card to its
outcome once acknowledged. Tapping the notification body opens that chat
scrolled to the card. It never opens a second prompt. A pending inline card
no longer blocks the clarify and sudo/secret queues; those prompts keep
their current presentation.

**D7 — Main composer: folded idle state.** The composer is folded when the
message field does not have focus. It expands when the field gains focus.
A pause in typing does not fold it, and neither does hiding the keyboard
while the field keeps focus. The folded row reuses
`ComposerFieldLayout(compact: true)` inside the regular floating card
margins: attach, the same `ComposerTextField` (one line, ellipsized draft or
the "Tap to type…" hint), and then the existing trailing controls (Stop
when a turn runs, voice, Send/Steer with unchanged eligibility). The model
pill is hidden only while folded.

Expanded is today's native widget **unchanged**: no new inner outline, and
the same keys, sizes, row, pill and goldens. The same TextField instance
survives both transitions, keeping draft, cursor and selection.

The composer stays expanded while unfocused if attachment drafts, a reply
quote, active dictation or the compaction notice are present, so nothing in
progress is hidden. Its height change keeps the transcript at its end when
it was at the end. The existing short-viewport compact row still wins when
the field is focused and space is short.

**D8 — Thread worker page: folded idle steering composer.** `ThreadSteerBar`
gets the same fold rule as D7: it folds when its field (`thread-steer-field`)
loses focus and expands on focus. A typing pause or hiding the keyboard
with focus kept does not fold it. The folded row is the existing
`ComposerFieldLayout(compact: true)` inside the regular card margins: the
same `ComposerTextField` (one line, ellipsized draft or the page's existing
steer/follow-up hint), followed by the controls the bar shows today for the
thread's current state:
- live: Stop (when steering is supported) and Steer send;
- finished and continuable: Continue;
- otherwise: none.

Folding never adds attach, voice or a model pill, and never re-enables a
control the bar disables (for example steering unsupported or a send in
flight).

Expanded is the page's existing steering UI unchanged: same keys
(`thread-steer-bar`, `thread-steer-card`, `thread-steer-field`,
`thread-stop`, `thread-steer-send`, `thread-continue-send`), the same layout
and goldens. The same `_text` controller and field instance survive
transitions, so the draft, cursor and selection persist. That includes a
steer that did not land coming back into the field.

The status line stays visible above the folded row, because it reports
steer outcomes and errors. When the bar shows only a status (no field), its
current behaviour is unchanged.

Every action still calls `AgentThreadsController` with the page's
`threadId`. Folding adds no route to the parent chat's composer or to any
other thread. The parent chat's composer state and drafts are not touched.
*Rejected:* reusing `ChatComposer` on the thread page. It would add
attachments, voice and the model pill, which the spec excludes, and risks
routing to the parent chat.

**D9 — Sent images flow in rows.** Only images in a **sent user** message
are grouped, and only contiguous runs of image pieces (text between
images splits the run). Each run is laid out with a `Wrap` at the bubble's
content width, in attachment order, with an 8 dp gap between tiles and
between rows. It sits 12 dp below a preceding caption or text piece (the
approved proposed defaults; they replace each tile's own 4 dp vertical
padding inside a run). Tiles keep `userImageThumbnailSide`, the crop, the
anchor and the radius. A single image looks as it does today. Both raster
`UserImageThumbnail` and gateway-path `MediaArtifactCard(userThumbnail)`
participate. Tap still opens that image's uncropped original; long press
still opens the message actions; semantics stay one button per image.
Assistant media and draft attachments are unchanged.

## Architecture

```
approval.request ─┐                         ┌─ tap (live card only) ──► _respondToGatewayApproval
 (live or replay) │   ApprovalCardController│                           (turn session → desktop
                  ├──► key=(conn,sess,req) ──┤                            server request → legacy)
request.cancel ───┘   state: live/sending/   └─ ack ──► outcome slot + OutcomeRecord (no command)
notification tap ──► same guard ─────────────────────────────┘
                         │
                         ▼
          TerminalApprovalCard (transcript item at arrival anchor)
           ├─ header: tool/thread, description
           ├─ CodeReview: detect(lang) → reflow → verify(tokens) ─ ok ─► Formatted | Original
           │                                        └─ fail ─► Original only (h-scroll)
           └─ decision slot (fixed footprint)

ChatComposer:     focus? ─ no ─► folded row (attach | field | Stop? mic Send)   [no model pill]
                         └ yes ─► existing expanded card (unchanged)
ThreadSteerBar:   focus? ─ no ─► folded row (field | Stop? Steer/Continue) + status line
                         └ yes ─► existing steering UI (unchanged) ─► controller(threadId)
```

## Security considerations

- Only explicit taps on a live card or on a notification action send a
  choice. Every implicit path (Back, navigation, timeout, replay, reconnect,
  restore) is covered by a regression test.
- Request identity is checked before sending. A stale or replayed card
  cannot answer a newer request in the same session, including on the
  legacy session-keyed path.
- What is displayed and what is authorized never diverge: the formatted
  view is display-only and verified, and copy and authorization refer to
  the request, not the formatted text.
- No code is executed, imported or sent anywhere to be formatted or
  highlighted.
- Persisted records hold no command text, secrets or redaction-bypass
  data. Notification bodies are unchanged.
- Thread steering keeps its target: the folded state cannot send to the
  parent chat or another thread.

## Testing

- Unit: request parsing (untrimmed command, `tool_name`, identity), choice
  filtering, the live-card guard, the outcome record codec (no command
  field), language detection, reflow and token verification (Python/R
  corpora: strings, f-strings, raw and triple-quoted strings, comments,
  directives, decorators, backslash continuations, tabs, mixed and unknown
  languages, long unbreakable lines).
- Widget: card chronology, replay dedupe, approve/deny/always-confirm,
  send failure, expiry/withdrawal, Back/navigation sending nothing,
  notification answer and body tap, thread attribution, view toggle, copy,
  horizontal scroll confinement, unchanged footprint, reopen read-only.
- Main composer fold: focus transitions, a typing pause, keyboard hidden
  while focused, active turn, attachments/quote/voice/compaction keeping it
  expanded, accessibility, narrow and wide widths, short viewports, and
  unchanged expanded goldens.
- Thread worker steering fold (dedicated tests in `thread_composer_test.dart`
  / `thread_screen_test.dart`, not inferred from main-chat tests): live,
  finished-continuable, steering-unsupported and status-only states;
  draft/selection/didNotLand text kept; actions reach only the page's
  thread; unchanged expanded goldens.
- Thumbnails: one, two and overflowing rows at narrow and wide widths;
  runs split by text; order; gestures; restored history; both image kinds.
- `flutter analyze`, the full `flutter test`, goldens and
  `tools/check_no_hardcoded_colors.sh` on the combined source. Device
  acceptance is reported separately.

## Risks / Trade-offs

- Pending requests now persist until answered or withdrawn, because Back no
  longer denies. The gateway timeout bounds this, and the card and
  notification keep the request visible.
- A formatter mismatch is caught by token verification. Falling back to
  the Original view is preferred to ambiguous formatting.
- IME focus churn could make a composer fold unexpectedly. Folding follows
  focus only, and tests cover a pause, hidden keyboard, app resume (the
  existing unfocus) and the go-to-end button.
- On the legacy path there is no request id, so the guard relies on the
  active approval and the response generation. It is covered explicitly.
- Device-only history must not look like cross-device sync.

## Open questions

Proposed defaults are recorded here and do not block apply:
1. The notification Approve action stays (an explicit tap). Should
   multi-line scripts drop it so approval requires reading the card?
   Proposed: keep it for now and revisit after device use.
2. The main composer stays expanded while attachments, a quote, dictation
   or compaction are present. Proposed as the default; the mock does not
   cover these states.
3. Caption-to-grid spacing is 12 dp and tile/row spacing 8 dp, taken from
   the approved mock. These can be tuned on device.
