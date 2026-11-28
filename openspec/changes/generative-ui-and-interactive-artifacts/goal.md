# Goal: native generative UI cards, milestones A and B

Draft, 2026-11-28. Not yet approved by the owner.

This is the working goal for an autonomous build loop. It covers
milestones A and B of design.md D19: native cards end to end. Canvas
artifacts (C), MCP Apps (D) and integrated acceptance (E) are later goals.

## Assumed decisions

The owner has not yet answered the three open questions in design.md. This
goal assumes the recommended answers. If the owner chooses otherwise,
change this section first.

- **O1 canvas engine:** not needed for A and B. Left open.
- **O2 Flutter:** stay on 3.44.0. Pin `a2ui_flutter` 0.4.0 and the
  matching `a2ui_core` 0.8.x exactly.
- **O3 first loop:** A and B.

## Outcome

In a Hermes chat on the Fold 8, connected to a test gateway, the owner can
ask a question and get an answer that is a native card. The card can show
options side by side, a decision, a chart, a table or a small diagram. Its
controls work without a network call. A button on it can send a follow-up
or start a coordinator thread. A form can hold the turn until answered.
The card is still there, in the same state, after the chat is closed and
reopened. With the setting off, or on an old app or a stock gateway,
everything is plain text as before.

## Where the work happens

| | App | Gateway |
|---|---|---|
| Repo | `~/Code/hermes-android` | `~/Code/hermes-agent` |
| Base | `feat/generative-ui-and-interactive-artifacts` (already exists, includes `2.1.31-you.24`) | `main` at release `v0.23.0-you.1` |
| Branch | same | create `feat/generative-ui-and-interactive-artifacts` |
| Worktree | the main checkout | a new worktree; leave `~/Code/hermes-agent` as it is |
| Checks | `flutter analyze`, `flutter test`, `tools/check_no_hardcoded_colors.sh` | `ruff check ./`, `scripts/run_tests.sh` for touched areas, `scripts/gen_gateway_contracts.py --check` |

Requirements are in this change's `specs/`. Decisions are in `design.md`.
Read `ui-surfaces` and `native-surface-catalog` in full before starting.
`canvas-artifacts` and `mcp-apps-host` are out of scope for this goal.

## Steps

1. **Write `tasks.md`** for milestones A and B from design.md D2 to D11
   and D17 to D19, in the repo's format (see `coordinator-threads/tasks.md`).
   Every task states how it is verified. Run
   `openspec validate generative-ui-and-interactive-artifacts --strict`.
   Create Beads under epic `hmy-lt7`, re-pointing `.1`, `.2`, `.3` and the
   inspector and settings parts of `.5`. Gateway tasks get beads in the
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
5. **Milestone B:** the Hermes catalog (design.md D11) with arithmetic
   functions, charts, table, diagram, option comparison and decision
   card; `ui_ask`; the answered-form record; the inspector; the system
   prompt guidance on when to draw.
6. **Each task:** claim its bead, implement, add its tests, run the
   repo's checks, tick the task, close the bead, commit and push the
   branch. Small commits. No squashing.
7. **Review.** When A is done, and again when B is done, get an
   independent review of the diff in both repos, fix what matters, and
   rerun the checks.

## Rules

- Follow each repo's `CLAUDE.md`, including its Git authority section.
- **Production is off limits.** Do not touch `~/.hermes`, its config, its
  launchd jobs, or the `release` branch of `~/.hermes/hermes-agent`. Do
  not merge either feature branch into `main` and do not publish a
  release under this goal. Those come after the owner has tried the
  result.
- Never push to, or open anything on, the upstream repositories.
- No secrets in code, fixtures, prompts, logs or commits.
- Keep the gateway change to the touch points in design.md D2.
- Colours only from the theme. Strings in every `app_*.arb`.
- Do not upgrade Flutter or any unrelated dependency.
- Record what was verified, what was not run, and what is blocked, as
  three separate lists. Never write a result that was not observed.

## Done when

Each line needs evidence: a test name, a command and its output, or a
screenshot from the device. Leave a line open if the evidence is missing.

**Milestone A**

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

**Milestone B**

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

## Stop and ask the owner when

- A step would touch production, an upstream repository, or credentials.
- The row-annotation test (step 4.1) fails both designs.
- The pinned A2UI packages cannot do something the specs require.
- A licence question comes up.
- The same task has failed three attempts.

Otherwise make ordinary technical choices, note them in the bead, and
keep going.

## Hand back

A short report: branch tips and SHAs in both repos; what each "Done when"
line's evidence is; what was not run and why; known limits; how to
install the debug build and start the test gateway; and the proposed
next goal (milestone C).
