# Design: as-built-backfill

## How the beads were found

`bd export` on 2026-12-06, filtered to: status closed, `closed_at` on or after 2026-11-01, type not
epic, and no "openspec" anywhere in the bead or in any parent epic (title, description, notes,
design, close reason, acceptance criteria, comments, spec id, external ref, labels). That gives
**97 beads: 54 bugs, 29 tasks, 14 features**. The coordinator counted 98 (55/28/15). The likely
cause is a bead that gained an OpenSpec mention, or was retyped, after that count (a guess, not
checked). Build and release beads are kept in the table as group (c), so every bead is listed.

## Groups

- **a · new behaviour**: written as a requirement or scenario.
- **b · restored behaviour**: a fix. Either a main spec already states the behaviour (named),
  or this change adds a scenario so the fix is protected (`as-built-backfill/...`).
- **c · process**: build, mock-up, research, docs or config. No spec.
- **d · open change**: an open OpenSpec change already describes it. Not duplicated.

Counts: a 16, b 53, c 19, d 9.

Two features of group (a) were already written into main specs by archived changes; for those
the landing names the existing requirement.

## Method

Bead text was a lead only. Five read-only code passes checked each behaviour against the code
and tests at c16610a2, and each scenario describes what the code does now. Where later beads
changed a behaviour, the latest is written. Examples: the 16-line report preview is now 5 lines
and starts folded (hmy-iid2.2); the review notice rows from hmy-lo7/hmy-xov/hmy-35j are now
improvement bubbles (open change chat-review-and-compose); the "Approval needed" snackbar from
hmy-rav is now the "Approval waiting" pill (hmy-jd3k); thread-row worms were removed (hmy-iid2.1)
and only the live step card's running segment carries a gentle worm (hmy-h1vj, not in this list).

`thread-tray` does not exist in the main specs yet; it is created by the open change
`thread-composer-tray`. This change only ADDs two requirements there with new names, so the two
changes archive cleanly in either order.

## Material Expressive conformance

No new UI is designed here. The deltas record shipped values with their sources: the androidx
loading indicator (650 ms morph, 7 shapes, spring 0.6/200, 4666 ms turn, 38 dp in 48 dp), 48 dp
targets, theme colour roles (surface band, tonal status chips, secondary-container navigation
pill) and HermesSprings motion. Known deviations from the Expressive spec stay recorded in the
open change `material-expressive-default`. Two values are not from the spec or kit: the
6-second thread-mark turn and the 32 dp band fade. Both come from the canvas artboards 28 and 31
that Ryder approved.

## Behaviour in code that contradicts a main spec

These may be bugs or stale specs. This change does not fix them, except where noted.

1. **chat-header: the thread counters, caret and thread picker are gone.** Line two shows no
   counters and tapping the title does nothing (`chat_screen.dart` passes `counts: null,
   onTap: null`; the picker was deleted in 31665f44). Stale requirements: Line two shows
   thread-status counters, Queued and stopped threads have no counter, Working counter motion,
   Counter glyph colours are constant, Line two gives way caret first…, Title block opens the
   thread picker, Title block accessibility, Thread picker lists the chat's threads, Opening a
   thread from the picker, Picker footer and Manage. The open change `thread-composer-tray` adds
   "Header without thread counts" but has no REMOVED deltas for these, so archiving it will
   leave them in place. The counter code is still in `chat_title_block.dart`, unused.
2. **agent-threads: header and picker wording.** "First card while the chat is open" (Working 1
   in the header, opens from the picker), the whole "Kanban cards in the header counters",
   "Threads sheet / Opened from the picker", and "Thread cards in the parent chat" (one card
   listing started threads; the code shows markers after the starting call instead). Same
   source as item 1.
3. **agent-threads: Approvals raised by threads** still says a sheet opens. The code shows an
   inline card. The open change `chat-review-and-compose` modifies this requirement, so it
   resolves on archive.
4. **chat-transcript-presentation: review notices.** "Compact tool activity rows" (review
   scenario) and "Native Hermes review icon" describe 40 dp fact-check rows with a detail
   sheet. The chat now draws reviews as the 48 dp "Improvement:" bubble that expands in place
   (hmy-ksqj.7, open change `chat-review-and-compose`, improvement-activity). That change does
   not modify chat-transcript-presentation, so these stay stale after it archives.
5. **chat-transcript-presentation: User photo rounded-square thumbnails** says long-press
   actions keep their behaviour. A long press on your own photo now opens the Copy pill
   (hmy-35tl); hmy-1ej had restored message actions there.
6. **chat-artifacts: In-bubble preview pane / fullscreen.** A content-height opt-in HTML report
   that fits inline has no expand button and is sized to its content (hmy-2wn). The open change
   `contextual-visual-replies` describes content-height briefings, but the main requirement
   still says every preview is 9:8 with an expand button.
7. **app-theming: Edge-to-edge system bars** says content scrolls behind the gesture area. The
   project screen and the main chat (band) both paint an opaque backdrop there on purpose.
8. **chat-composer: Transcript scrolls under the card** said no full-width fade above the card.
   The main chat paints a solid band and a 32 dp fade (hmy-iid2.4). **Fixed here** by a MODIFIED
   delta.
9. **agent-threads: 16-line report preview and Compact worker header.** Now 5 lines and the
   header leads with the thread's mark and generated title. **Fixed here** by MODIFIED deltas.

Smaller notes, not contradictions:
- hmy-35t (phone-local MCP OAuth callback) never reached this branch. Sign-in connection rows
  are decline-only.
- hmy-21f was closed as "Closed"; no fix specific to it was found beyond the stuck-inset clamp.
- In the open change `project-board-live-execution`, the Board is an app-bar icon shown only
  with an owned desktop gateway; the spec does not say where it lives.
- `store-agent-pseudo-password` task 1.3 names `agent_credential_audit.dart`, which does not
  exist; the audit entry lives in `agent_credential_service.dart`.

## Bead table

| Bead | Title | Group | Where it landed |
|---|---|---|---|
| hmy-h9r | Implement store-agent-pseudo-password: Keystore-backed SUDO password store + per-connection auto-answer of gateway sudo requests, then release new app version | d · open change | store-agent-pseudo-password |
| hmy-siw | Tool activity cards: show semantic summary next to tool name | d · open change | tool-activity-rows (One-line activity rows) and semantic-tool-activity (purpose labels) |
| hmy-lo7 | Chat: Hermes review/background notice blobs become single-line rows, tap opens bottom drawer, placed chronologically in the message list | d · open change | chat-review-and-compose (improvement-activity: Chronological improvement bubble); background notice rows: chat-transcript-presentation/Compact tool activity rows |
| hmy-5kk | Composer: remove the pop-up turn-status bar; running work shown via activity rows + app-bar spinner only | b · restored behaviour | chat-composer/No turn-status bar above the composer |
| hmy-4lu | Main chat: steer/queue instead of Stop-only while a turn runs | b · restored behaviour | chat-composer/Steer-send while a turn runs |
| hmy-rav | Bug: permission/approval requests only surface after navigating back to the owning chat — easy to miss | a · new behaviour | as-built-backfill/gateway-requests/Waiting approvals are visible from other screens |
| hmy-3q8 | Bug: send/steer key greyed out while streaming (sendBlocked included _sending, which stays true during streaming) | b · restored behaviour | chat-composer/Steer-send while a turn runs |
| hmy-8km | Research A2UI 1.0 and mock generative-UI features for Hermes | c · process | none - research and mock-ups (docs/mockups/a2ui) |
| hmy-1q3 | Bug: stored tool rows in chat show bare tool name (e.g. just 'Terminal') — no purpose summary beside them | d · open change | tool-activity-rows (One-line activity rows; stored rows join args) |
| hmy-a7h | Bug: reasoning/thinking is not visible in the app during tool-call cascades — user can't see the agent's reasoning | d · open change | tool-activity-rows (Reasoning as a row) |
| hmy-fie | Bug: self-improvement review notices stick to the bottom of chat instead of interleaving chronologically where they happened | d · open change | chat-review-and-compose (improvement-activity: Chronological improvement bubble) |
| hmy-2p3 | Bug: raw [OUT-OF-BAND USER MESSAGE …] harness wrapper renders verbatim in chat bubbles | b · restored behaviour | as-built-backfill/chat-transcript-presentation/Harness wrappers are not shown as message text |
| hmy-v3n | App: answer gateway server->client approval requests on watched sessions (fix -32601 no handler) | b · restored behaviour | as-built-backfill/gateway-requests/Gateway requests wait for a chat that can show them |
| hmy-43m | Keyboard area bug: composer floats mid-screen with empty gap below when keyboard is closed | b · restored behaviour | as-built-backfill/chat-composer/Composer behaviour parity |
| hmy-21f | Bug: with keyboard down, the chat sometimes does not adjust back (composer not lifted / obscured by IME) | b · restored behaviour | as-built-backfill/chat-composer/Composer behaviour parity |
| hmy-nwx | Restyle project detail Chats tab to the M3E workspace style (ChatMark rows, StatusChip+time, filter segment, date groups, expressive FAB, app-bar mark) | a · new behaviour | as-built-backfill/project-workspace/Project chats in the workspace style |
| hmy-41x | Bug: 'Send failed: JsonRpcError(prompt.submit): Timeout' snackbar while a turn is running — 30s client ack timer too short | b · restored behaviour | as-built-backfill/gateway-requests/Slow send acknowledgement is not a failure |
| hmy-15m | Bug: keyboard bug persists on you.21 — IME dismissed via system back keeps field focus, so KeyboardInsetGuard never clamps the stale inset (composer floats mid-screen) | b · restored behaviour | as-built-backfill/chat-composer/Composer behaviour parity |
| hmy-13e | Bug: approval card vanishes right after opening the app from an approval notification; only returns via top-left back button | b · restored behaviour | as-built-backfill/gateway-requests/Opening from a notification does not stack screens |
| hmy-y3a | MediaArtifactCard: images auto-download and render inline on final messages (no tap) | b · restored behaviour | chat-artifacts/Raster image refs render as a chromeless inline image |
| hmy-z0m | Set default profile model to Meta Muse Spark 1.3 | c · process | none - gateway profile config, no app behaviour |
| hmy-fgc | Profile model picker list cannot scroll | b · restored behaviour | as-built-backfill/app-settings/Profile default model picker |
| hmy-djg | New project: use an existing folder on the server | a · new behaviour | as-built-backfill/project-workspace/New project can use an existing server folder |
| hmy-3b9 | Floating composer card + model sheet effort group, search and provider filter | b · restored behaviour | chat-composer/Floating composer card; chat-model-sheet (Thinking effort menu, Search, Provider filter chips) |
| hmy-30n | Inline HTML mockup hides picker controls in compact chat preview | c · process | none - fix to an HTML mock-up artifact, no app change |
| hmy-35t | Phone-local MCP OAuth callback using paired gateway | c · process | none - never landed on this branch (isolated uncommitted worktree); sign-in rows are decline-only, see as-built-backfill/gateway-requests/MCP connection requests get an explicit card |
| hmy-q5f | Chat title block pushes connection status to the right edge | b · restored behaviour | as-built-backfill/chat-header/Line one never truncates the status word |
| hmy-0kg | chat header v7: project moves to line two | b · restored behaviour | chat-header/Line one names the chat; chat-header/Line two names the project |
| hmy-aa5 | Chat header: folder icon before project, drop project/threads separator (you.34) | b · restored behaviour | chat-header/Line two names the project |
| hmy-j89 | Keyboard flashes open then dismisses when tapping the composer with the transcript scrolled up | b · restored behaviour | chat-composer/Composer behaviour parity (Keyboard opens short of the transcript end) |
| hmy-dfi | Composer reserves keyboard-height space on first open with no keyboard visible | b · restored behaviour | chat-composer/Composer behaviour parity (Returning to the app with the field focused) |
| hmy-km0 | Chat mark animates while any thread is running, even when the main chat is idle | b · restored behaviour | chat-icons/Busy marks animate their background only (A thread runs while the chat is idle) |
| hmy-ecb | Mock up tighter chat tool-call rows | c · process | none - mock-up only |
| hmy-3hi | Reuse the floating chat composer in worker threads | a · new behaviour | as-built-backfill/agent-threads/Thread composer uses the floating card |
| hmy-9j3 | Simplify chat code blocks and highlight syntax | a · new behaviour | as-built-backfill/chat-transcript-presentation/Low-chrome code blocks with highlighting |
| hmy-u47 | Select transcript text directly in Android chat | a · new behaviour | as-built-backfill/chat-transcript-presentation/Message prose is selectable in place |
| hmy-1ej | Preserve message actions on long press of a captioned image | b · restored behaviour | chat-transcript-presentation/User photo rounded-square thumbnails (long press now opens the Copy pill: see contradictions) |
| hmy-7f7 | Clear inline selection after a double tap while typing | b · restored behaviour | as-built-backfill/chat-transcript-presentation/Message prose is selectable in place |
| hmy-9l9 | Keep code copy confirmation accessible | b · restored behaviour | as-built-backfill/chat-transcript-presentation/Low-chrome code blocks with highlighting |
| hmy-o8v | Project Back is intercepted by a hidden Chats search | b · restored behaviour | as-built-backfill/project-workspace/Project chat search and filter on demand |
| hmy-47u | Empty project chat filter is shown as an empty search query | b · restored behaviour | as-built-backfill/project-workspace/Project empty states say what is empty |
| hmy-0lb | Project Files leaves show a blank body | b · restored behaviour | as-built-backfill/project-workspace/Project empty states say what is empty |
| hmy-rgi | Do not suggest Show all when project Chats is already on All | b · restored behaviour | as-built-backfill/project-workspace/Project empty states say what is empty |
| hmy-1qr.1 | Make atomic local commits the Beads round default | c · process | none - Beads process policy |
| hmy-1qr.2 | Apply atomic local commits as the global Beads default | c · process | none - Beads process policy |
| hmy-ne7 | Verify and send the combined project navigation and chat UX APK | c · process | none - device build (you.36) |
| hmy-1um | Implement approved five-destination project navigation redesign | a · new behaviour | as-built-backfill/project-workspace/Project screen has five bottom destinations |
| hmy-00h | Preview cropped squircle thumbnails for images sent in chat | c · process | none - mock-up only (built under chat-transcript-presentation/User photo rounded-square thumbnails) |
| hmy-17p | Mock up a separate Stop control beside a fixed Send button | c · process | none - mock-up only (built under chat-composer/One controls row) |
| hmy-pzr | Mock up the Expressive loading indicator in worker rows | c · process | none - mock-up only |
| hmy-6ta | Recognize only real HTML opt-ins for adaptive preview themes | b · restored behaviour | chat-artifacts/Opted-in previews follow effective app appearance (False or missing opt-in) |
| hmy-9jx | Follow Android light and dark appearance in live mocks | b · restored behaviour | chat-artifacts/Opted-in previews follow effective app appearance |
| hmy-35j | Use native Material iconography for Hermes review notices | b · restored behaviour | chat-transcript-presentation/Native Hermes review icon (superseded in code by chat-review-and-compose improvement bubble: see contradictions) |
| hmy-f8g | Mock up taller inline HTML previews and readable fullscreen chrome | c · process | none - mock-up only |
| hmy-zk0 | Show process wake in live chat when status notification is suppressed | b · restored behaviour | as-built-backfill/chat-transcript-presentation/Machine process completions are not user messages |
| hmy-0qc | Resolve reference-style links in bounded worker report previews | b · restored behaviour | as-built-backfill/agent-threads/Worker completion previews are native bounded Markdown cards |
| hmy-cwm | Prevent reply branching from creating a stray legacy parent | b · restored behaviour | as-built-backfill/assistant-reply-actions/Branch from a specific reply |
| hmy-410 | Preserve reply branch retry keys on uncertain transport outcomes | b · restored behaviour | as-built-backfill/assistant-reply-actions/Branch from a specific reply |
| hmy-5f5 | Add a compact action bar and timestamp below assistant replies | a · new behaviour | assistant-reply-actions/Subtle actions and timestamp below completed replies (already in main spec; Search the web was replaced by Reply) |
| hmy-apy | Build and deliver Android chat feedback device update | c · process | none - device build (you.37) |
| hmy-pke | Align reply action icons with assistant text | b · restored behaviour | assistant-reply-actions/Subtle actions and timestamp below completed replies (Footer aligns with reply prose) |
| hmy-3op | Remove model-setting success toast over chat composer | b · restored behaviour | chat-model-sheet/Non-obstructing feedback after Apply |
| hmy-5k0 | Deploy reply footer and model feedback fixes to Fold8 | c · process | none - device build (you.38) |
| hmy-kpp | Keep agent reply actions visually attached to the reply | b · restored behaviour | assistant-reply-actions/Subtle actions and timestamp below completed replies (Footer stays attached to its reply) |
| hmy-ion | Move conversation sheet cannot scroll long destination lists | b · restored behaviour | as-built-backfill/project-workspace/Moving a chat to another project |
| hmy-bm3 | Keep project navigation above the system gesture area | b · restored behaviour | app-theming/Expressive navigation bar (Project edge-to-edge navigation) |
| hmy-b64 | Use smaller rounded-square chat photo thumbnails | b · restored behaviour | chat-transcript-presentation/User photo rounded-square thumbnails |
| hmy-7c1 | Make project bottom navigation background opaque | b · restored behaviour | app-theming/Expressive navigation bar (Project edge-to-edge navigation) |
| hmy-dc2 | Deliver project navigation and thumbnail fixes to Fold8 | c · process | none - device build (you.42) |
| hmy-0f3 | Fade the tool icon while its activity is running | d · open change | tool-activity-rows (One-line activity rows: running call fades its icon) |
| hmy-1k2 | Build and deliver fading tool icons to Fold8 | c · process | none - device build (you.43) |
| hmy-bvh | Android drops connection.request/update (MCP install approval): manage_connections times out at 600s | a · new behaviour | as-built-backfill/gateway-requests/MCP connection requests get an explicit card |
| hmy-2wn | Render opt-in changelog HTML at natural inline height | d · open change | contextual-visual-replies (Full view stays reachable for every revision: content-height briefing / ordinary report) |
| hmy-34k | Build you.45 and require APK after implementation push | c · process | none - device build (you.45) and build policy |
| hmy-t0l | Chat header Working thread count uses legacy progress arc | d · open change | thread-composer-tray (Header without thread counts): the header Working counter it fixed is no longer shown |
| hmy-rbw | Mock up a compact Expressive sub-thread view | c · process | none - mock-up only (built under agent-threads/Compact worker header) |
| hmy-f7t | Android system navigation and taskbar overlap chat composer controls | b · restored behaviour | chat-composer/Floating composer card (System navigation or taskbar) |
| hmy-qwu | Chat transcript shows through system navigation below composer | b · restored behaviour | chat-composer/Transcript scrolls under the card (Navigation backdrop) |
| hmy-7ps | Connection approval card: inline chronological, in-place inert outcome after ack (no Dismiss) | b · restored behaviour | as-built-backfill/gateway-requests/Connection card sits in the transcript and records its outcome in place |
| hmy-2pi | Preserve typed text that resembles an empty reply quote | b · restored behaviour | assistant-reply-actions/Reply to a specific reply (Look-alike text) |
| hmy-sjz.3 | Mirror the transcript edge fade under the chat header | b · restored behaviour | chat-composer/Transcript scrolls under the card (Header boundary) |
| hmy-942 | First chat-launched Kanban job does not show up while the chat is open | b · restored behaviour | agent-threads/Chat-launched Kanban cards in Threads (First card while the chat is open) |
| hmy-qo5 | Kanban detail rereads a running transcript on unrelated chat events | b · restored behaviour | agent-threads/Read-only Kanban card view (Running transcript refresh) |
| hmy-ceq | Kanban run history labels completed failure states as Interrupted | b · restored behaviour | agent-threads/Read-only Kanban card view (Run history outcomes) |
| hmy-n9h | Show automatic context compaction visibly in Android chat | b · restored behaviour | as-built-backfill/chat-transcript-presentation/Conversation summarizing is visible |
| hmy-xov | Match Hermes review notices to compact tool-row spacing | b · restored behaviour | chat-transcript-presentation/Compact tool activity rows (Review notices among tool rows; superseded in code by the improvement bubble: see contradictions) |
| hmy-0zx | Match the Reply arrow stroke to Copy and Branch | b · restored behaviour | assistant-reply-actions/Subtle actions and timestamp below completed replies (Reply glyph matches Copy and Branch) |
| hmy-l80i | Use blue-on-blue Hermes Android launcher icon | a · new behaviour | as-built-backfill/fork-distribution/Themed launcher icon |
| hmy-7djd | List history-only workers and recover their transcript on reopen | b · restored behaviour | as-built-backfill/agent-threads/Threads that finished elsewhere are listed |
| hmy-s90m | Refresh the open Android chat when its project assignment changes | b · restored behaviour | as-built-backfill/chat-header/Line two names the project |
| hmy-gz1l.14 | Thread page header: the thread's own mark and generated title (artboard 10) | a · new behaviour | as-built-backfill/agent-threads/Compact worker header |
| hmy-iid2.1 | Motion: no worms or squiggles; segment colours; M3 Expressive loading indicator to spec; slow turn on running thread marks; stop controllers when folded (artboard 28) | a · new behaviour | as-built-backfill/agent-threads/Running worker rows show an Expressive loading indicator; as-built-backfill/expressive-components/Expressive loading and progress |
| hmy-iid2.2 | Job reports start folded: batch line with state bar, list, 5-line summary; fold state survives scrolling (artboard 30) | a · new behaviour | as-built-backfill/agent-threads/Thread reports start folded; Worker completion previews are native bounded Markdown cards; A clipped worker report expands in place |
| hmy-iid2.3 | Tray covers the current round only; older finished threads fold into 'Earlier in this chat' (artboard 29) | a · new behaviour | as-built-backfill/thread-tray/The tray covers the current round |
| hmy-iid2.4 | Layering: solid band under pill/tray and composer, fade above, list padding = band height, Latest above band, wide tables scroll sideways (artboard 31) | a · new behaviour | as-built-backfill/chat-composer/Transcript scrolls under the card; as-built-backfill/chat-transcript-presentation/Wide tables scroll sideways |
| hmy-iid2.5 | Thread rows name the current action: running_purpose after 30 s (step.at), strip MEDIA: from result lines | a · new behaviour | as-built-backfill/thread-tray/Thread rows name the current action |
| hmy-iid2.6 | Signed Fold8 build v2.1.31-you.89 (zip, not installed) | c · process | none - device build (you.89) |
