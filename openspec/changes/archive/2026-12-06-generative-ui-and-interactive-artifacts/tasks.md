# Tasks

Build order is A, C, B, E (design.md D19). Groups 1 to 5 are milestone A,
6 to 9 are milestone C, 10 to 12 are milestone B, 13 is milestone E.
Design references (D1 to D19) are in design.md. The working goal and its
acceptance checks are in goal.md.

Gateway tasks (marked **GW**) run in a worktree of `~/Code/hermes-agent`
on branch `feat/generative-ui-and-interactive-artifacts`, using that
repo's own checks: `ruff check ./`, `scripts/run_tests.sh <paths>`, and
`scripts/gen_gateway_contracts.py --check` when contracts change. App
tasks run here: `flutter analyze`, `flutter test`,
`tools/check_no_hardcoded_colors.sh`.

Beads: epic `hmy-lt7`; group N is a child bead of it. Gateway groups also
have a bead on the gateway board.

## 1. Setup and baselines

- [x] 1.1 Create the gateway worktree and branch from `v0.23.0-you.1`,
  leaving `~/Code/hermes-agent` as it is. Verify with `git worktree list`
  and `git log -1` in the new worktree.
- [x] 1.2 Record base SHAs and baseline check results for both repos in
  the epic's notes. Verify the note names each command and its result.
- [x] 1.3 Confirm from the gateway code that the dashboard process
  matcher and the nightly update job key on the home path, then create
  the test home `~/.hermes-staging` with its own config, database, socket
  and ports, and a start script under the gateway worktree's `scripts/`.
  Verify the test gateway answers `/health` on its own port while
  production's PIDs and `/health` are unchanged.
- [x] 1.4 Document in `docs/generative-ui-dev.md` (this repo) how to start
  the test gateway and point the debug app at it. Verify the documented
  commands run as written.

## 2. Gateway: surface contract, store and tool (GW, D2 to D7)

- [x] 2.1 Prove whether annotating a tool-result row with
  `display_kind`/`display_metadata` changes what the model receives on
  later turns (D6). Write the finding and the chosen row design into
  design.md D6. Verify with a test that builds the next turn's messages
  from a session containing an annotated row.
- [x] 2.2 Add a `ui_surfaces` package: envelope model, limits, and the
  store with tables `ui_surfaces` and `ui_surface_revisions` (bounded
  history), behind a migration with a downgrade. Verify with unit tests
  for create, update, revision bump, history bound, get, list, remove,
  cross-session refusal, and a migration up/down test.
- [x] 2.3 Add a public setter for a message's display metadata and use
  it for the surface row. Verify with a test that REST history returns
  the row with `display_kind: "ui_surface"` and its metadata.
- [x] 2.4 Widen the `client.capabilities` contract to accept `surfaces`,
  store it per transport, and add a session-level query for "does any
  attached viewer support renderer X". Add `ui.surfaces` and `ui.a2ui`
  to `session.info.capabilities`. Regenerate the shared contract. Verify
  with contract tests and `gen_gateway_contracts.py --check`.
- [x] 2.5 Pin `a2ui-agent-sdk` exactly and add the validator: Express or
  JSON in, validated wire messages out, component types checked against
  the advertised catalogs, size limits, readable errors. Verify with unit
  tests over the shared fixtures (valid, unknown component, oversized,
  malformed, missing fallback).
- [x] 2.6 Add the `ui_surfaces` toolset with `ui_render`, folded in only
  for sessions with a capable viewer; at call time store the surface,
  annotate the row, emit `ui.surface.snapshot`, and tell the model when
  no viewer can draw it. Verify with tests for capable, incapable and
  mixed viewers, and that validation errors come back as the tool result.
- [x] 2.7 Add `methods_surfaces.py`: `ui.surface.get`, `ui.surface.list`,
  events `ui.surface.snapshot|patch|status|removed` kept out of
  `turn.reconcile`. Verify with gateway tests for each method, unknown
  params, cross-session refusal, and that a reconcile page never carries
  a surface event.
- [x] 2.8 Add `ui.surface.action` (D8): scope check, action-name check
  against the stored revision, size limit, idempotency by `request_id`,
  stale-revision refusal, and the follow-up path through the existing
  hidden `prompt.submit`. Verify with tests for each refusal, a retried
  request, and a follow-up that produces a hidden turn.
- [x] 2.9 Add diagnostics lines (negotiation, validation failure, gap
  repair, action outcome) that carry ids and reasons only. Verify with a
  test asserting no payload or form value appears in the log record.
- [x] 2.10 Write `docs/ui-surfaces.md` in the gateway repo: the wire
  contract for groups 2 and 7, in the style of `coordinator-threads.md`.
  Verify every method and event in code appears in the doc.

## 3. Shared fixtures

- [x] 3.1 Create golden fixtures (valid and invalid envelopes, update
  sequences with a duplicate, a gap and an out-of-order update, a
  fallback case, an action refusal, a persisted snapshot) in the gateway
  repo under `tests/fixtures/ui_surfaces/`, with a copy here under
  `test/fixtures/ui_surfaces/` and a hash manifest. Verify with a test in
  each repo that the manifest matches.

## 4. App: transport, model and transcript (D4, D6, D7)

- [x] 4.1 Add the surfaces preference (off by default) with its global
  notifier, add it to the config backup key list, and add the Settings
  switch with strings in every `app_*.arb`. Verify with a preference
  test, a backup round-trip test and a settings widget test.
- [x] 4.2 Send `surfaces` in `client.capabilities` when the preference
  is on, and read `ui.*` keys in `CapabilityRegistry`. Verify with tests
  against the fake socket: on, off, toggled then reconnect, stock gateway.
- [x] 4.3 Add `WsClient` wrappers for `ui.surface.get`, `ui.surface.list`
  and `ui.surface.action`, and route `ui.surface.*` through
  `_asyncEventTypes`. Verify with fake-socket tests for success, error
  and that a reconcile page is unaffected.
- [x] 4.4 Add the surface model and a per-chat `SurfaceStore`: apply in
  revision order, ignore duplicates, repair a gap or unknown event by
  `ui.surface.get`, reseed on reconnect and new replay epoch. Verify with
  unit tests over the shared fixtures.
- [x] 4.5 Add `ChatSurfaceItem` to `buildChatDisplayItems`: lift
  `display_kind: "ui_surface"` rows out of the activity fold into
  transcript order, live and from history, and handle the item in the
  chat list builder before the final map cast. Verify by extending
  `chat_display_items_test.dart` (live order, history order, folded turn,
  old row without metadata) and a widget test that an unknown item kind
  cannot throw.
- [x] 4.6 Add the renderer registry and `SurfaceCard` chrome: title,
  status line, fallback card for unsupported, failed or removed
  surfaces, error boundary. Verify with widget tests for each state and
  goldens `surface_card_*` across the matrix.

## 5. App: native renderer, first card and action (D8, D10, D12)

- [x] 5.1 Pin `a2ui_core` and `a2ui_flutter` exactly at the newest
  versions that resolve on Flutter 3.44.0, and record versions and
  licences in design.md D10. Verify `flutter pub get`, `flutter analyze`
  and the full test suite still pass.
- [x] 5.2 Add the A2UI adapter behind `SurfaceRenderer`: message
  processor per surface, the unknown-component guard, error capture into
  the fallback, no nested vertical scrolling. Verify with widget tests
  for a valid payload, an unknown component, a renderer error and a
  partial stream.
- [x] 5.3 Add the first Hermes catalog slice: restyled `Card` and `Text`,
  `Metric`, `StatusRow`, `Progress`, and the arithmetic functions (D11).
  Generate the Dart catalog from the gateway's catalog JSON and check
  hashes. Verify with unit tests for each function, goldens per
  component, and the hash test.
- [x] 5.4 Persist local surface state by surface id across rotation,
  fold, scroll-away and process recreation. Verify with widget tests
  that restore state after a simulated rebuild and restoration.
- [x] 5.5 Wire follow-up actions: button to `ui.surface.action` with a
  request id, retry-safe, with a refresh on stale-revision refusal.
  Verify with fake-socket tests for success, retry and stale.
- [x] 5.6 Links open only from a tap and only for web schemes. Verify
  with tests for a tap, a load-time attempt and an unsafe scheme.
- [x] 5.7 Milestone A check on the test gateway with a debug build:
  goal.md "Milestone A" lines, with evidence recorded in the epic. Tag
  the build `genui-preview-<n>` in both repos.

## 6. Canvas: bridge spike and workspace host (D12, D15)

- [x] 6.1 Bridge spike: build a hostile test page and try both options
  (custom Kotlin on the native WebView; `flutter_inappwebview`). Choose
  one, record why in design.md D15 with versions and licences. Verify
  with checked-in tests that the page cannot read files or content URIs,
  reach the network, navigate, download, message another document's
  channel, or use an untyped interface.
- [x] 6.2 **Moved, not done here (2026-12-06):** carried into change
  `transcript-placement-and-streaming` task 1.1 so this change can archive.
  Original text: Load a minimal React Flow page through the chosen bridge on
  the Fold 8 and confirm drag, connect, pinch zoom and pan by touch.
  Verify with a screen recording saved under `docs/mockups/genui/`.
  Emulator only so far (Nacre_Fold, real multi-pointer input through the
  emulator's gRPC `sendTouch`): drag, connect, one- and two-finger pan,
  pinch out and in all work through the bridge;
  `docs/mockups/genui/evidence/C_touch_6_2_emulator.mp4`. That run found
  that a pinch with a finger on any element did nothing (elements are
  `nopan`); fixed in the page with a Playwright test. Still to do on the
  Fold 8 itself.
- [x] 6.3 Add `TrustedHostView`: asset origin, typed message set with
  schema validation and size limits, per-document channel id, lifecycle
  teardown. Verify with unit tests for message validation and a widget
  test for teardown, using an injected controller.
- [x] 6.4 Add the workspace host: full-screen route below 840dp, split
  pane with a draggable divider at 840dp and above, controller held
  above the layout switch. Verify with widget tests at both widths, a
  width change that keeps controller state, and goldens
  `workspace_split_*`.

## 7. Gateway: canvas documents and live cards (GW, D13, D14)

- [x] 7.1 Add the canvas document model (engine-neutral element list,
  optional engine-tagged side field), limits, and storage on the surface
  store. Verify with unit tests for limits, unknown element kinds kept,
  and a round trip.
- [x] 7.2 Add operations (`create`, `update`, `delete`, `connect`,
  `select`, `set_viewport`) applied atomically with `base_revision`,
  refusing a stale base with a change summary. Verify with tests for each
  operation, an unknown id, a stale base, and atomic rollback.
- [x] 7.3 Add `canvas_edit` for the agent and `ui.canvas.apply` for the
  app, both through the same operation path; add `ui.canvas` to the
  capability keys. Verify with tests for agent and app edits interleaved
  and the conflict path.
- [x] 7.4 Add image storage for placed images: type and size limits,
  stored by id under the session, served through an authenticated,
  session-scoped read. Verify with tests for an oversize image, a wrong
  type and a cross-session read.
- [x] 7.5 Add live-card ref resolution for coordinator thread, bead,
  session and file artifact: current facts with a timestamp, stale when
  unresolvable, pushed to an open canvas on change. Verify with tests for
  each kind, a vanished object and a status change event.
- [x] 7.6 Extend `docs/ui-surfaces.md` with the canvas contract. Verify
  every canvas method and event in code appears in the doc.

## 8. App: canvas page and adapter (D13, D14)

- [x] 8.1 Add the canvas page sources (React, React Flow pinned,
  bundled with no network access) and a reproducible build into app
  assets, with licences recorded. Verify the build script runs clean and
  the bundle loads offline in a test page.
- [x] 8.2 Add the engine adapter interface and the React Flow adapter:
  custom node types for live card, note, image and group; edges; the
  attribution link kept. Verify with page-level unit tests that the
  adapter maps the element list to nodes and back without loss.
- [x] 8.3 Prove the boundary with a minimal second engine (a list
  renderer) loading the same document through the same adapter and
  bridge messages. Verify with a test; assert no React Flow field
  appears outside the engine side field.
- [x] 8.4 Human edits: add, move, resize, connect, label, delete, place
  an image, attach a note to an image; sent as debounced operations with
  optimistic apply and conflict handling; explicit edit and read-only
  modes. Verify with page tests for each gesture's operation and an app
  test for the conflict path.
- [x] 8.5 The canvas renderer adapter in the app: inline preview image,
  Expand into the workspace host, offline queue of edits, export through
  the share flow. Verify with widget tests (preview, expand, offline then
  reconnect) and goldens `canvas_preview_*`.
- [x] 8.6 Live cards in the app: draw resolved facts with their time,
  stale state, an open control that navigates to the thread, bead,
  session or artifact. Verify with widget and page tests for fresh,
  stale and open.
- [x] 8.7 Selection as follow-up context, and "start a thread from
  this" on a node, through `ui.surface.action`. Verify with a
  fake-socket test that the next message carries the selected ids and
  labels.

## 9. Canvas milestone check

- [x] 9.1 goal.md "Milestone C" lines on the Fold 8 against the test
  gateway, folded and unfolded, with screenshots and evidence recorded
  in the epic. Tag the build.
- [x] 9.2 Independent review of the canvas diff in both repos with a
  security focus on the bridge; fix material findings and rerun checks.
  Verify the review notes and fixes are linked from the epic.

## 10. Gateway: `ui_ask` and prompt guidance (GW, D5, D9)

- [x] 10.1 Add `ui_ask`: blocks on the answer, with timeout, turn
  interrupt and session teardown; open asks listed by `ui.surface.list`;
  status transitions to `answered` or `error`. Verify with tests for
  answer, timeout, interrupt, teardown and reconnect listing.
- [x] 10.2 Add the system prompt section: when to draw, text-first rule,
  catalog instructions, Express examples, canvas guidance. Verify with a
  prompt-surface test and that the section is absent for sessions
  without a capable viewer.
- [x] 10.3 Complete the catalog JSON for D11 (all components and
  functions) as the source of truth. Verify with schema tests and the
  hash manifest.

## 11. App: full catalog, forms and inspector (D9, D11)

- [x] 11.1 Add a maintained MIT chart package and the `Chart` component
  (line, bar, scatter, pie), `Sparkline`, `BarList` and `Table`, themed
  from the colour scheme, each with a text alternative. Verify with
  goldens across the matrix and semantics tests that read the values.
- [x] 11.2 Add `Diagram` (typed nodes, edges and groups within limits),
  `OptionCompare` and `DecisionCard`. Verify with goldens, a limit test
  and semantics tests.
- [x] 11.3 Add `Badge`, `CodeBlock`, `FileRef` and `Toggle`. Verify with
  goldens and tap-target tests.
- [x] 11.4 Forms: checks disable submit and show a reason; the waiting
  footer; the answered read-only record; reappearance after reconnect;
  closed when the turn stops. Verify with widget tests for each state
  and goldens `surface_form_*`.
- [x] 11.5 Streaming presentation: draw complete parts with a progress
  line. Verify with a widget test over a staged fixture.
- [x] 11.6 Developer setting and the surface inspector (id, renderer,
  revision, validation state, payload, fallback, copy). Verify with
  widget tests and a golden.
- [x] 11.7 **Moved, not done here (2026-12-06):** carried into change
  `transcript-placement-and-streaming` task 1.2 so this change can archive.
  Original text: Add surfaces to `test/accessibility_guidelines_test.dart` and
  honour reduced motion. Verify the guideline tests pass and a
  reduced-motion test shows no animation.
- [x] 11.8 All new strings in every `app_*.arb`; `flutter gen-l10n`.
  Verify `flutter analyze` and `tools/check_no_hardcoded_colors.sh`.

## 12. Card milestone check

- [x] 12.1 goal.md "Milestone B" lines on the Fold 8, including a
  TalkBack pass, rotation and fold, and two provider paths, with evidence
  recorded in the epic. Tag the build.
- [x] 12.2 Independent review of the card diff in both repos; fix
  material findings and rerun checks. Verify the review notes and fixes
  are linked from the epic.

## 13. Integrated acceptance

- [x] 13.1 goal.md "Milestone E" lines: a recorded session with a card,
  a form and a canvas through a reconnect and a test-gateway restart;
  both full test suites; measurements against `v2.1.31-you.24` with the
  method; view release on close; production unchanged.
- [x] 13.2 Write the hand-back report in
  `docs/generative-ui-report.md`: branch tips and tags, evidence per
  goal line, not run, blocked, limits, licences, install and start
  instructions, a suggested order for trying things, and what remains
  before merging and releasing. Verify every goal.md line is accounted
  for.

## Workflow follow-up

- After the owner has examined the result: merge both branches to
  `main` with merge commits, release the app and the gateway, deploy the
  gateway release, then archive this change and sync specs.
- `mcp-apps-host` starts after this change, reusing the surface contract
  and the bridge.
- A tldraw adapter is added only if the owner obtains a Hobby licence.

## Task log — integration fixes 2026-12-01 (branch `integrate/gen60-visuals`)

- Fixed: a form stopped with its turn read Completed after a restart.
  The stored `ui_ask` result records `{"answered": false, "reason":
  "interrupted"}`; the reopened tool row now reads Stopped. Other tools'
  stored results are unchanged (no per-call stop flag in history; bead
  `hmy-h2j.7` stays open for them).
- Fixed: `DateTimeInput` is announced as a button with its label and the
  date/time it shows, and its tap opens the picker; read-only (answered or
  closed form) it is text with no action.
