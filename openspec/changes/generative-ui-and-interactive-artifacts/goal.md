# Goal: generative UI and interactive artifacts

Updated 2026-11-28 with the owner's decisions. Ready to run once the owner
says start.

This is the working goal for an autonomous build loop. It builds native
cards and the canvas in one run, so the owner can examine the whole
feature at once. MCP Apps is a separate change (`mcp-apps-host`) and is
not part of this goal.

Build order is **A, C, B, E** (design.md D19): the surface contract and
one card, then the canvas, then the full card catalog, then acceptance on
the device. The canvas goes second because it matters most and carries
the most risk. Each milestone must stand on its own: if a later one is
blocked, the earlier ones are still reported as done, with the blocked
scope stated exactly.

## Decisions

- **Canvas engine: React Flow** (`@xyflow/react`, MIT), behind the engine
  adapter (owner, 2026-11-28). Keep its attribution link. tldraw is **not**
  built or bundled under this goal. The adapter interface and the stored
  document must not assume React Flow, so a tldraw adapter can be added
  later if the owner obtains a Hobby licence. See design.md D14.
- **Scope: everything except MCP Apps, in one run** (owner, 2026-11-28).
- **Flutter: stay on 3.44.0** (recommended default; the owner has not
  ruled). Pin `a2ui_flutter` 0.4.0 and the matching `a2ui_core` 0.8.x
  exactly.

## Outcome

In a Hermes chat on the Fold 8, connected to a test gateway, the owner can
ask a question and get an answer that is a native card. The card can show
options side by side, a decision, a chart, a table or a small diagram. Its
controls work without a network call. A button on it can send a follow-up
or start a coordinator thread. A form can hold the turn until answered.
The card is still there, in the same state, after the chat is closed and
reopened.

The agent can also answer with a canvas: a shared workspace of live
cards,
nodes, edges, notes and images that opens full screen on the folded phone
and beside the conversation when unfolded. The owner edits it by touch,
the agent edits it with structured operations, and it is the same
document the next day. Cards on the canvas can be live: a running thread,
a bead or an artifact shows its real, current state. The owner can select
something on the canvas and tell the agent to look into it, or start a
thread from it. Moving or deleting a card never changes the real thing.

With the setting off, or on an old app or a stock gateway, everything is
plain text as before.

## Where the work happens

| | App | Gateway |
|---|---|---|
| Repo | `~/Code/hermes-android` | `~/Code/hermes-agent` |
| Base | `feat/generative-ui-and-interactive-artifacts` (already exists, includes `2.1.31-you.24`) | `main` at release `v0.23.0-you.1` |
| Branch | same | create `feat/generative-ui-and-interactive-artifacts` |
| Worktree | the main checkout | a new worktree; leave `~/Code/hermes-agent` as it is |
| Checks | `flutter analyze`, `flutter test`, `tools/check_no_hardcoded_colors.sh` | `ruff check ./`, `scripts/run_tests.sh` for touched areas, `scripts/gen_gateway_contracts.py --check` |

Requirements are in this change's `specs/`. Decisions are in `design.md`.
Read all three specs in full before starting.

## Steps

1. **Write `tasks.md`** for milestones A, C, B and E from design.md D2 to
   D19 (not D16), in the repo's format (see `coordinator-threads/tasks.md`).
   Every task states how it is verified. Run
   `openspec validate generative-ui-and-interactive-artifacts --strict`.
   Create Beads under epic `hmy-lt7`, re-pointing `.1`, `.2`, `.3` and
   `.5`, and adding children for the canvas and for acceptance. Gateway tasks get beads in the
   gateway repo's board.
2. **Record baselines.** Base SHAs and the current results of each
   repo's checks, in the epic's notes. Known gateway failures are in
   `hermes-agent-4jg`.
3. **Test gateway.** A second home at `~/.hermes-staging` with its own
   config, database, socket and ports, started by hand from the gateway
   worktree. Before first start, confirm from the code that the dashboard
   process matcher and the nightly update job key on the home path and
   will not act on it. The debug app (`com.ryderdavid.hermes_you.dev`)
   points at it.
4. **Milestone A, in this order:**
   1. Gateway: prove whether annotating a tool-result row with
      `display_kind` changes later model context (design.md D6). Choose
      the row design from the result and write it down.
   2. Gateway: capability contract, capability keys, surface store with a
      reversible migration, `ui_render`, validation, events,
      `ui.surface.get`, `ui.surface.list`, `ui.surface.action`.
   3. App: capability advert behind the Settings switch, surface model
      and store, new transcript item, event handling with gap repair,
      history reload, the native renderer adapter with the
      unknown-component guard, fallback card.
   4. Shared golden fixtures used by both repos' tests: valid and invalid
      envelopes, update order, fallback, action refusal, persistence.
5. **Milestone C, in this order:**
   1. Bridge spike (design.md D15): choose between custom Kotlin on the
      native WebView and `flutter_inappwebview`. Load a React Flow page in
      it on the Fold and confirm drag, connect, pinch zoom and pan work by
      touch. It passes only if a
      hostile test page cannot reach files, other documents, the network
      or an untyped channel. Write the result into design.md. If neither
      option passes, stop and ask.
   2. Workspace host: full screen below 840dp, split beside the
      transcript at 840dp and above, state kept across fold and rotation.
   3. Gateway: canvas document store, operations with revisions and
      conflict refusal, limits, image storage, `canvas_edit`.
   4. Gateway: resolve live-card refs (coordinator thread, bead, session,
      file artifact) to current facts with a timestamp, and push changes
      to an open canvas.
   5. App: the canvas page built into app assets with React Flow behind
      the engine adapter; custom node types for live cards, notes and
      images; human edits as debounced operations; preview image; export;
      and the selection as follow-up context.
   6. Prove the adapter boundary: a second, minimal test engine (a plain
      list renderer is enough) loads the same stored document through
      the same adapter interface and bridge messages, in a test.
6. **Milestone B:** the Hermes catalog (design.md D11) with arithmetic
   functions, charts, table, diagram, option comparison and decision
   card; `ui_ask`; the answered-form record; the inspector; the system
   prompt guidance on when to draw.
7. **Milestone E:** the whole feature on the Fold 8 against the test
   gateway: streaming, reconnect, gateway restart, phone and unfolded
   layouts, screenshots or recordings, two provider paths, and measured
   render time and memory against the `v2.1.31-you.24` baseline.
8. **Each task:** claim its bead, implement, add its tests, run the
   repo's checks, tick the task, close the bead, commit and push the
   branch. Small commits. No squashing.
9. **Review.** After C and after B, get an independent review of the
   diff in both repos, with a security focus for the canvas bridge. Fix
    what matters and rerun the checks.

## Rules

- Follow each repo's `CLAUDE.md`, including its Git authority section.
- **Production is off limits.** Do not touch `~/.hermes`, its config, its
  launchd jobs, or the `release` branch of `~/.hermes/hermes-agent`. Do
  not merge either feature branch into `main` and do not publish a
  release under this goal. This run is for the owner's examination;
  merging and releasing come after it.
- **Builds for the device** are debug builds
  (`com.ryderdavid.hermes_you.dev`), which install beside the release app
  and leave its data alone. Tag the commit of each build that goes onto
  the Fold (`genui-preview-<n>`), in both repos, so it can be rebuilt.
- A new dependency, direct or transitive, needs a licence check recorded
  in design.md. Permissive licences are fine: MIT, BSD, Apache-2.0, ISC,
  0BSD, Zlib, Unlicense, CC0, and MPL-2.0. Stop and ask for GPL, LGPL,
  AGPL, anything source-available, and anything that needs a key or
  payment.
- **Devices (owner, 2026-11-28).** Device checks may use an Android
  emulator or the connected Android tablet as well as the Fold 8. A
  device check that cannot be done is never a blocker: list it under
  "saved for the morning" in the report and keep building.
- **Test credentials.** The test gateway has its own throwaway login in
  `~/.hermes-staging/TEST-LOGIN.txt`, generated for this work. It may be
  typed into the debug app on an emulator or the tablet. Never use a
  production password for testing. The OpenRouter key in
  `~/.hermes-staging/.env` is the owner's, placed there from the
  HomeAgentic 1Password vault at the owner's direction; never print,
  log or commit it. Do not copy any other credential from production.
- **Overnight.** The owner expects this to run unattended. Prefer
  finishing a rough version of everything over stopping on one hard
  part; bugs are worked through afterwards.
- Never push to, or open anything on, the upstream repositories.
- No secrets in code, fixtures, prompts, logs or commits.
- Keep the gateway change to the touch points in design.md D2.
- Colours only from the theme. Strings in every `app_*.arb`.
- Do not upgrade Flutter or any unrelated dependency.
- No blanket JavaScript interface on any WebView. The HTML preview's
  no-bridge sandbox stays exactly as it is.
- Record what was verified, what was not run, and what is blocked, as
  three separate lists. Never write a result that was not observed.

## Done when

Each line needs evidence: a test name, a command and its output, or a
screenshot from the device. Leave a line open if the evidence is missing.

**Milestone A (contract and first card)**

- [ ] A status or metric card built from real, timestamped data streams
      into a chat and is drawn natively.
- [ ] The same card is there after force-stopping the app and after
      restarting the test gateway.
- [ ] A local calculator card updates its result with the device offline,
      and a network capture shows no request.
- [ ] A follow-up button produces a hidden turn and a reply.
- [ ] With the Settings switch off, the same prompt gives text only.
- [ ] An app build from `v2.1.31-you.24` against the test gateway, and
      the new app against production's `v0.23.0-you.1`, both behave as
      they do today.
- [ ] Duplicate, missing, out-of-order and oversized updates are covered
      by tests in both repos, using the shared fixtures.
- [ ] The migration upgrades and downgrades cleanly in a test.

**Milestone C (canvas)**

- [ ] The bridge spike's hostile page fails every escape attempt, with
      the test checked in.
- [ ] Inline preview, expand, human edit (add, move, connect, annotate an
      image), agent structured edit, close the app, reopen: the same
      document.
- [ ] Unfolded, the conversation and canvas sit side by side. Folding
      and unfolding keep the selection and viewport. Screenshots of both.
- [ ] Deleting a node that represents a running thread leaves the thread
      running.
- [ ] An agent edit against a stale revision is refused and the owner's
      edit survives.
- [ ] A selected node's id and label reach the agent with the next
      message.
- [ ] A live card for a real coordinator thread changes from running to
      finished on an open canvas with nobody editing it. A card whose
      object is gone shows as stale.
- [ ] The owner starts a thread from a selected node, and the new thread
      appears as a live card.
- [ ] The stored canvas document contains no React Flow-specific fields
      outside the engine-tagged side field, and the minimal test engine
      renders the same document. Both shown by tests.
- [ ] An element kind the engine cannot draw is kept in the document
      across a load, an edit and a save.

**Milestone B (card catalog)**

- [ ] A chart redraws when a slider on the same card moves.
- [ ] An option-comparison card and a decision card are drawn from a real
      brainstorming prompt, with a button that starts a coordinator
      thread, and the thread appears in the roster.
- [ ] A form holds the turn, survives a reconnect, and becomes a
      read-only record once answered. Stopping the turn closes it.
- [ ] A surface with an unknown component shows its fallback text.
- [ ] Goldens for every catalog component across the six-variant matrix.
- [ ] The accessibility guideline tests pass for surfaces, and a
      TalkBack pass on the device reads a chart's values.
- [ ] Rotation and fold or unfold keep a card's local state.
- [ ] The same surface prompt works through two provider paths, or the
      unavailable one is named.
- [ ] Both repos' checks pass. Independent review done and findings
      addressed.

**Milestone E (acceptance)**

- [ ] A recorded end-to-end session on the Fold 8: a card, a form and a
      canvas in one conversation, through a reconnect and
      a test-gateway restart.
- [ ] Plain text chat with the setting off shows no regression: the full
      existing test suites pass in both repos.
- [ ] Measured cold render time and memory for a card and a canvas, beside the same chat on `v2.1.31-you.24`. Numbers as
      measured, with the method.
- [ ] Views are released when a conversation closes, shown by a memory
      or process check.
- [ ] Production still runs `v0.23.0-you.1`, unchanged.

## Stop and ask the owner when

- A step would touch production, an upstream repository, or credentials.
- The row-annotation test (step 4.1) fails both designs.
- The pinned A2UI packages cannot do something the specs require.
- The bridge spike fails both options.
- React Flow cannot be made usable by touch in the WebView on the Fold.
- A licence question comes up.
- The same task has failed three attempts. Overnight, do not wait: mark
  the task blocked with what was tried, and move to the next task that
  does not depend on it.

Otherwise make ordinary technical choices, note them in the bead, and
keep going.

## Hand back

A short report: branch tips, preview tags and SHAs in both repos; what
each "Done when" line's evidence is; what was not run and why; known
limits and licence obligations; how to install the debug build and start
the test gateway; a suggested order for the owner to try things on the
phone; and what remains before merging and releasing.
