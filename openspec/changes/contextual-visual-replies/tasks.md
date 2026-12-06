# Tasks

Apply started 2026-11-30 (client side, epic `hmy-c3c`). UI work
(groups 4, 5, 6) uses fixture revision files that follow design D4 and
does not wait for R1 or the Open Design proof (task 1.2) (owner decision
R13). Durable briefing delivery (tasks 3.3, 3.4 live runs, 7.1, 7.2)
waits on R1 and task 1.2 (gate G5). Still-open items (R1–R3, R5–R7, R9,
R14) are not approved; no task builds them until the owner decides. R3
and R7 keep their stated defaults (path + meta; superseded cards keep
their preview and gain a label).

**Delivery order (aligned 2026-11-30).** Automated checks (analyze, full
test suite, release identity, signer, version above the installed build,
ancestry) run *before* the APK is delivered to the Fold8. Every
"real phone", "device", "TalkBack pass", owner-review and G1–G5 check
below is manual acceptance done by the owner *after* delivery; an agent
does not tick those parts. Defects found become beads and are fixed in
a follow-up build. A task whose automated part is done but whose device
part is pending stays unchecked, with the split noted in the task log
(`docs/releases/` notes for the delivered build).

## 1. Review decisions and prerequisites

- [ ] 1.1 Get owner answers to the items still under "Open" in
  `review.md` (R1–R3, R5–R7, R9, R12, R14; R4, R8, R10, R11, R13 and the
  R12 device scenarios are settled) and record each with its date.
  Verify with `review.md` showing no item under "Open" without an answer
  or an explicit deferral, and the design, spec and tasks updated for
  each approved suggestion before it is built.
- [ ] 1.2 With the owner's chosen Open Design (R1) already set up by the
  owner, confirm read-only that its MCP can create a project, write a
  file, capture and list revisions, revise, and export standalone HTML
  (gate G5; does not block UI work). Also
  probe non-head revision (D10): with r1 and r2 present, can a revision
  be created from r1, and if not, can r1's content be captured as a new
  revision? Record what number Open Design's own list gives the result.
  Verify with a transcript of the tool list, one capture/list round trip
  and the non-head probe saved under `docs/mockups/visual-replies/`; if
  neither non-head path works, record that D10's "say so and offer the
  head" branch is the only one built.
- [ ] 1.3 Record the base SHAs of the app and gateway worktrees and their
  baseline checks. Verify with `flutter analyze && flutter test` output
  and the gateway's test command output noted in the task log.

## 2. Phone-width mocks and design review (gate G1)

- [ ] 2.1 Draw HTML mocks at 360dp and 412dp width, light and dark, of
  the acceptance flow: text reply, timeline surface, briefing r1 card,
  r2 card with r1 superseded, actions sheet with siblings, full view
  with the existing composer (idle and dictating), expanded native
  surface with the composer, an older revision in full view with the
  agent's question shown above the composer, full view after send with
  no reply yet (nothing above the composer) and with a full reply text,
  r1 swapped in place to r2 in full view, the transcript after Back at
  its earlier place with the draft kept, keyboard open in full view,
  and the largest font scale. Inline states show content with no tap.
  Use the app's real tokens and the existing card; artifacts are fixture
  files, no Open Design needed. The received Claude Design and ChatGPT
  mocks may be reused as inputs; their visual fidelity is not approved.
  Verify with files under `docs/mockups/visual-replies/` and screenshots
  of every state.
- [ ] 2.2 Owner review of the mocks, including R7, R9 and the size and
  styling of the full-view reply area. Verify with the approved version
  recorded in `review.md`.

## 3. Gateway reply-form and revision guidance (cross-repo)

- [x] 3.1 **Moved, not done here (2026-12-06):** carried into change
  `surface-guardrails-and-baseline`, which now owns `visual-reply-selection`.
  Original text: Extend the `ui_surfaces` prompt section with the text-first,
  surface-for-decisions and artifact-on-request rules. Verify with prompt
  fixture tests covering the slip, timeline, briefing and simple-fact
  cases.
- [ ] 3.2 Add guidance that `[viewing artifact]` and `[viewing surface]`
  context is a referent (D5): the agent first decides whether the
  message is a change request; only then is the displayed revision the
  target, with the only artifact used otherwise and a question when
  several exist; a change revises only what was asked. Verify with
  fixtures: displayed head → revision; "thanks" → no revision; question
  about the artifact → answer, no revision; unrelated question → no
  revision and no mention of the artifact; single artifact none
  displayed → revision; two artifacts none displayed → asks; a
  `[viewing surface]` referent with a briefing in the chat → no briefing
  revision.
- [ ] 3.3 Add the `design_artifact_export` tool (D9, proposed
  `tools/design_artifact_export.py`) and its durable storage root (D3),
  confirmed against the fork's `HERMES_HOME` layout and outside every
  pruned directory. Verify with helper tests: rejects CDN-linked,
  protocol-relative, CSS `@import`/`url()`, oversized (>5 MiB after
  injection) and bad-id exports with no file or manifest entry left;
  accepts a self-contained export and injects both meta tags; refuses to
  overwrite an existing revision path; next `N` is correct after a
  gateway restart (manifest reload); a prompt fixture shows the agent
  reports a rejection in text and announces no revision.
- [ ] 3.4 Add non-head guidance (D10). Verify with fixtures: viewing r1
  with r2 present → states r2 is latest and asks, creates nothing;
  "go back to r1 and…" → r3 with `parent_n=1` and reply says r2's changes
  are not included; "apply it to the latest" → revision of r2, no
  question; backend unable to branch → text explanation and offer to
  apply to r2.

## 4. App: artifact reference and revision card

- [x] 4.1 Parse artifact identity from the `MEDIA:` path (D4) and the
  `hermes-artifact` meta as plain text beside the colour-scheme opt-in.
  Verify with unit tests: path valid, non-matching and traversal
  attempts; meta valid, missing, malformed, oversized, markup-injected
  and disagreeing with the path (→ ordinary card).
- [x] 4.2 Show the revision number on the card and "Superseded" for every
  revision that is not the head (highest `N`) of the same artifact in the
  chat, derived from paths only. Verify with widget tests in
  `test/media_artifact_card_test.dart`, including an r3 with
  `parent_n=1` making r2 superseded.
- [ ] 4.3 List sibling revisions in the existing actions sheet; choosing
  one scrolls to its card. Verify with a widget test and no new widget in
  the app bar, header or composer (golden comparison of a chat with and
  without artifacts).
- [ ] 4.4 New strings in every `lib/l10n/app_*.arb`. Verify with
  `flutter gen-l10n`, `flutter analyze` and
  `tools/check_no_hardcoded_colors.sh`.
- [x] 4.5 **Moved, not done here (2026-12-06):** carried into change
  `surface-guardrails-and-baseline`, which now owns `visual-reply-selection`.
  Original text: Inline content with no tap (D12): native surfaces and the head
  artifact card show their content in the transcript without expand.
  Verify with widget tests that pump a comparison surface and a head
  revision card and find their content with no tap.

## 5. App: displayed revision and conversational revision

- [ ] 5.1 Track the visible subject (full view first, then most visible
  card or surface; covered content never counts) and snapshot it when a
  draft begins by typing or dictation (D5, R8). Verify with widget tests:
  scroll between two revisions; open full view; start dictation on r2
  then scroll to r1 → referent r2; a new revision arrives mid-draft →
  referent unchanged; native comparison expanded over a briefing →
  referent is the comparison, briefing not attached; draft cleared →
  next draft takes a new snapshot.
- [x] 5.2 Attach the labelled `[viewing artifact]` or `[viewing surface]`
  context (the snapshot) to the sent message, references only. Verify
  with a test on the submitted payload and that no artifact or surface
  content is included.
- [ ] 5.3 Show the existing composer in artifact full view (D11, R4),
  replacing the composer-less fullscreen dialog behaviour; the host
  choice (dialog or `SurfaceWorkspaceHost`) follows R12. Sending does
  not close full view; the reply appears above the composer only once
  available (R11). Verify with widget tests: the composer in full view
  is the chat's composer (same controls, golden against the chat
  composer); a message sent there carries the full-view revision as the
  referent; full view stays open after send; before reply text arrives
  nothing is shown above the composer; the full reply text (not a
  teaser) is shown once it arrives; message and reply appear once each
  in the transcript, in order; a "thanks" or question sent there has the
  same payload shape as one sent from the transcript (referent only, no
  change-request marker) and leaves the document unchanged, so D5's
  negative fixtures still apply.
- [x] 5.4 **Moved, not done here (2026-12-06):** carried into change
  `surface-guardrails-and-baseline`, which now owns `visual-reply-selection`.
  Original text: Native A2UI surfaces open in the expanded view with the same
  composer and full-view behaviour (D13); the `canvas` renderer (React
  Flow) is unchanged. Verify with a widget test that expands an inline
  comparison, finds its content with no further tap and the composer,
  sends a question (view stays open, referent is the comparison, answer
  above the composer), and closes back to the transcript, and with the
  existing canvas tests passing unchanged.
- [ ] 5.5 In-place edit in full view (D14): a change request whose
  referent is the revision in full view swaps full view to the new
  revision when it arrives. Verify with widget tests on fixture
  revisions: r1 in full view + new r2 → r2 shown in place, r1 card
  unchanged and superseded after Back; question or thanks → no swap;
  owner closed full view before r2 arrived → no swap, r2 card in the
  transcript; r1 in full view with r2 present → the agent's question is
  shown and nothing swaps until a revision is created; r3 based on r1 →
  swaps in place.
- [ ] 5.6 Back restores the chat (D11, R10). Verify with widget tests:
  open full view from mid-transcript, press system Back and the close →
  same scroll position; draft and snapshot kept; composer keeps focus if
  it had it, otherwise accessibility focus returns to the opening card or
  surface.

## 6. Accessibility, motion, device conditions and stale state (gates G2, G3)

- [ ] 6.1 TalkBack labels for title, revision and superseded state;
  200% font scale without clipping; no animation under reduced motion;
  in full view, document, reply text, composer and close are each
  reachable and announced. Verify with additions to
  `test/accessibility_guidelines_test.dart` and
  `test/surface_reduced_motion_test.dart` passing, plus a TalkBack pass on
  a real phone (including full view with the composer) recorded in the
  task log.
- [ ] 6.2 Stale actions and history: a stale surface action shows a
  visible refusal; superseded cards stay correct after history reload,
  reconnect and app restart. Verify with widget tests (including restart
  with network off and the r1 file never downloaded: label, superseded
  state and siblings still correct; an unfetchable file shows the
  unavailable state with its own revision number) and a device check of
  the same offline restart.
- [ ] 6.3 Full-view device conditions on a real foldable phone with
  fixture revisions (no Open Design needed): fold and unfold with a
  draft in progress (same revision, draft and snapshot kept); keyboard
  open (composer visible, document and reply reachable by scrolling);
  TalkBack order across document, reply, composer and close; largest
  font scale with no clipping; Back restores the chat. Verify with
  widget tests for the keyboard inset and fold resize, plus screenshots
  and a TalkBack pass recorded in the task log.

## 7. Acceptance flow and release gates

- [ ] 7.1 Gate G5 (needs task 1.2 and 3.3). Run on a real phone against
  the staging gateway: project slip
  (text) → hypothetical timeline (surface) → one-page briefing (r1) →
  "soften the headline" spoken and typed (r2, r1 intact), once from the
  transcript and once from full view without closing it (r2 swaps in
  place, reply readable above the composer). Verify with a screen
  recording under `docs/mockups/visual-replies/`, Open Design's revision
  list showing r1 unchanged, and r2 differing from r1 only in the
  headline.
- [ ] 7.2 Gate G4, export: share r1 and r2 to Chrome and Files on the
  phone and open them offline. Verify with screenshots. Until done, the
  release notes state export is not proven on device.
- [ ] 7.3 Before delivering an APK: automated checks pass (analyze, full
  suite, identity, signer, version code, ancestry). After delivery: the
  owner runs G1–G3 on the Fold8, and G4–G5 in addition before durable
  briefing delivery is enabled. Verify with the automated output in the
  release notes and each manual gate's evidence linked in `review.md`
  by the owner.

## Workflow follow-up

- Archive `generative-ui-and-interactive-artifacts`,
  `inline-html-artifact-preview` and `fullscreen-artifact-canvas` before
  this change (design.md, Archive order).

## Task log — client apply 2026-11-30 (build 2.1.31-you.41, epic `hmy-c3c`)

Base: `release/2.1.31-you.40` (`0e925a66`, installed on the Fold8,
code 2203). All app tests use fixture revision files; none exercise Open
Design, the gateway helper or a live gateway.

- 1.2, 3.1–3.4, 7.1, 7.2: blocked. No Open Design backend on the Mac and
  no gateway `design_artifact_export` or referent guidance (`hmy-c3c.2`,
  needs owner approval). The real briefing flow and export cannot run.
- 1.3: base SHA above; baseline recorded by `you.40` notes (3484 passed).
- 4.1, 4.2, 5.2: done (`test/design_artifact_test.dart`,
  `test/design_artifact_card_test.dart`, `test/contextual_visual_chat_test.dart`).
- 4.3: sheet lists siblings and hands the choice to the chat, which
  scrolls to a built card or opens the revision in full view; no
  scroll or golden test yet (`hmy-c3c.3`).
- 4.4: strings added to `app_en.arb` only (repo convention: other
  locales fall back); not every arb (`hmy-c3c.3`).
- 4.5: head card preview inline with no tap is tested; A2UI inline is
  unchanged behaviour, not newly tested.
- 5.1: snapshot at first typed character or dictation start; cleared
  with the draft; unit-tested. Widget tests for scroll and expanded
  comparison pending (`hmy-c3c.3`).
- 5.3: built on `SurfaceWorkspaceHost` (R12 apply choice). Chat-level
  tests: composer in full view, same controls as the chat composer,
  send keeps it open, nothing above the composer before reply text,
  full reply text after, thanks leaves the document. Unchecked until the
  owner accepts it on the Fold8.
- 5.4: A2UI surfaces now open in the workspace with the composer; canvas
  unchanged and its tests pass. No new widget test (`hmy-c3c.3`).
- 5.5: in-place swap unit-tested for every listed case and widget-tested
  for r1 → r2.
- 5.6: draft kept across Back (tested); transcript stays mounted under
  full view so its place is kept; composer focus / accessibility focus
  restore implemented, not asserted (`hmy-c3c.3`).
- 6.1–6.3, 7.3 manual parts: owner acceptance on the Fold8 after
  delivery (`hmy-c3c.1`).

## Task log — client follow-up 2026-12-01 (branch `feat/gen60-view`)

Base: `v2.1.31-you.60` (`0739eda0`); the you.41 client code is in its
ancestry and kept unchanged apart from the fixes below. Fixture-only
again (`test/contextual_visual_flows_test.dart`): no live gateway, Open
Design or helper; nothing here counts toward G4/G5, and no device or
emulator was used.

- Fixed (D10): the referent's `head:` flag is re-read at send. A
  revision that arrived while a draft was in progress used to leave the
  snapshot saying `head: yes`, which would let a change silently
  displace the newer revision. The referent revision itself stays the
  snapshot (R8).
- Fixed (D14, stale events): a second message sent from full view before
  the first reply arrived blocked the in-place swap the first asked for;
  and an earlier identical message's reply could show as the new reply
  before the new message landed.
- Fixed (D6, 4.3): choosing a sibling whose card is not built pages the
  lazy transcript towards it (lower N is further up) instead of opening
  full view; full view is only the fallback when it cannot be reached.
- Fixed (6.2): full view of an unfetchable revision shows the localized
  unavailable state with its own revision number, not the raw error.
- 4.4: the nine strings now exist in every `app_*.arb` (gen-l10n,
  analyze clean).
- New chat-level tests: question vs edit in full view (full answer, no
  swap, then swap; transcript order); r1 in full view with r2 present
  sends `head: no` and shows the question without swapping; mid-draft
  r2; visible-card precedence by scroll and dictation snapshot; inline
  A2UI comparison with no tap, expanded over a briefing as the referent,
  reply above the composer, system Back; Back from mid-transcript keeps
  offset, draft, selection and focus; dictation started in full view
  survives Back with its referent; sibling scroll; de locale; ordinary
  HTML and a gateway without `ui.surfaces` send no referent.
- Still unasserted: accessibility focus returning to the opening card
  (semantics event, not observable in widget tests); goldens for "no new
  chrome" (control parity is asserted instead). Device parts unchanged.

## Task log — integration fixes 2026-12-01 (branch `integrate/gen60-visuals`)

Closes acceptance §4.1–4.5 findings app-side; fixtures only, no device.

- Fixed (§4.1): a revision drawn at content height that fits inline (no
  maximize) offers Open in full view in its long-press sheet and as a
  TalkBack action; ordinary reports gain no entry and no button.
- Fixed (§4.2): full view's Download/Share buttons are gone; the same
  actions sheet opens from a long press on the full view title, and the
  title carries Download/Share screen-reader actions. Spec wording
  updated (owner ruling on the §4.2 trade-off still welcome).
- Fixed (§4.3): the referent block is stripped from the conversation
  export and from gateway chat-list previews (flattened, possibly cut at
  80 chars). The strip now requires the app's own field names, so
  authored `[viewing …]` text is kept. `_retry_prompt` still resends the
  block (intended: Regenerate replays the same agent input).
- Fixed (§4.4): full-view reply matching uses the message's own row (the
  first identical row after those present at send), and resending a
  rejected message is recorded once.
- Fixed (§4.5): an approval raised while full view covers the chat
  closes full view as Back does (draft kept) so the card is visible; the
  split layout keeps full view open. Folded composer and quote-reply in
  full view verified by test (quote, words, then referent on the wire).
  Compaction is a live status row, not a message, so reply collection is
  unaffected.
- Accessibility focus returning to the opening card is now asserted (the
  focus semantics event targets the card's node).
- Still open: gateway auto-titles derived from a prompt that carried a
  referent (gateway-side); device/owner gates G1–G5 unchanged.

## Task log — release candidate 2026-12-01 (branch `integrate/gen60-visuals`)

- Integrated `12a483e7` (reopening an older revision no longer replays an
  earlier full-view swap) and the visual-journey harness `be1886bb`,
  `c720dd11` by `cherry-pick -x`; clean, no conflicts.
- Fixed: an answerable connection request (new operation, or a restored
  card whose operation is live again) closes full view as Back does, with
  the draft kept, the same path as approvals; split layout keeps full
  view. Widget test in `contextual_visual_flows_test.dart` fails without
  the fix and passes with it.
- Offline cold start (6.2, G3): the app has no transcript or chat-list
  cache; history is read from the gateway. The "restart offline" scenario
  therefore holds with the transcript loaded and revision files
  unreachable (covered by the widget tests). A cold start with no route to
  the gateway opens no chat; adding transcript storage at rest (keyed per
  connection, never shared across accounts) would be a separate change
  and is not done here. The scenario text now states this precondition.
