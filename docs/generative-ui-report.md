# Generative UI and interactive artifacts: hand-back report

Written 2026-11-28, after one overnight build run. This covers the OpenSpec
change `generative-ui-and-interactive-artifacts` (goal in `goal.md`, tasks
in `tasks.md` beside it).

## In short

Hermes can now answer with native cards, hold a turn on a form, and share
an editable canvas with live cards, in a debug build of the app talking to
a test gateway. It was built, reviewed independently, fixed, and checked
by hand on a foldable emulator with a real model.

It is **not merged, not released, and not on production**. It is ready
for you to try. Four things need your decision before any release; they
are listed under "Decisions for you".

## Where the work is

| | App | Gateway |
|---|---|---|
| Repo | `ryderdavid/hermes-android` | `ryderdavid/hermes-agent` |
| Branch | `feat/generative-ui-and-interactive-artifacts` | same name |
| Base | `03af35b` (release `2.1.31-you.24`) | `beb4659993` (release `v0.23.0-you.1` plus docs) |
| Commits on the branch | about 90 | about 50 |
| Preview tags | `genui-preview-1`, `-2`, `-3` (the last is the final build) | `genui-preview-1`, `-2` (the last is the final code) |
| Checkout | `~/Code/hermes-android` | `~/Code/hermes-agent-genui` (a worktree) |

Both branches are pushed to your forks. The branch tips at the time of
writing are in `git log`; preview 3 is the build that was re-checked last.

Other pieces: the canvas page source is in `web/canvas/` and its built
bundle in `assets/canvas/`. MCP Apps was split into its own change,
`openspec/changes/mcp-apps-host/`, and is not built.

## How to try it

Full instructions: [generative-ui-dev.md](generative-ui-dev.md). Briefly:

1. The test gateway is running now on this Mac: dashboard on
   `100.110.97.44:9129`, API server on `100.110.97.44:8652`. If it is
   not, start `~/.hermes-staging/start.sh` and
   `~/.hermes-staging/start-gateway.sh`.
2. Build and install the debug app. It installs beside your release app
   as "Hermes Dev" and does not touch its data:
   `flutter build apk --debug` then `adb install -r` the APK.
3. Add a connection with the values in `generative-ui-dev.md`. The
   throwaway login is in `~/.hermes-staging/TEST-LOGIN.txt`; the test API
   key is `API_SERVER_KEY` in `~/.hermes-staging/.env`.
4. Settings, turn on "Let Hermes show interactive cards", then force-stop
   and reopen the app.

A suggested order to try things:

1. "Show me a card with three example metrics." Then go back and reopen
   the chat.
2. "Make a tip calculator card that computes locally." Edit it in
   airplane mode.
3. Turn on Coordinator mode, then ask a real brainstorming question, for
   example "Compare three ways to do X and let me pick one." Tap Choose.
4. "Ask me two things with a form before you continue."
5. "Make a canvas of the plan for X with five steps." Expand it. Unfold
   the phone. Move things. Select a node and tap Thread.
6. Chat menu, New canvas. Add a live card from the picker.

## What was checked, and how

- **Unit and widget tests.** App: `flutter analyze` clean, 2,995 tests
  pass (2,163 before this work). Gateway: 740 feature tests pass, and the
  repo's own 15-point `scripts/check` passes. Canvas page: 245 unit tests
  and 16 browser tests pass.
- **Live gateway test.** `tools/genui/ui_surfaces_live_smoke.py` runs ten
  checks against the test gateway with a real model. 10 of 10 pass on the
  final gateway code, including a local model through LM Studio.
- **Hostile-page test.** An Android instrumentation test loads a page
  that tries to escape the canvas WebView. 6 of 6 pass on the final code.
- **Two independent reviews**, one per repo, read-only. Every finding
  was fixed or answered, each with a regression test.
- **By hand on a foldable emulator** against the test gateway: a first
  pass of 26 checks, then a re-check of what failed. Screenshots and
  recordings are in `docs/mockups/genui/evidence/` (`A_`, `C_`, `F_`,
  `G_`, `R_` prefixes; `F_` is the full pass and `R_` the re-check).
- **Full gateway suite**, feature branch against the released code on
  the same Mac: 84 failing files against a baseline of 85. The two
  failures this work had introduced are fixed. The rest fail on the
  released code too, for reasons to do with this machine (see "Known
  limits").

The running log of evidence is `~/.hermes-staging/EVIDENCE.md`.

## The goal's "Done when" lines

### Milestone A: contract and first card

| Line | Status | Evidence |
|---|---|---|
| A metric card streams in and is drawn natively | Done | Emulator K2, R1; live test S1 |
| Same card after force-stop and after a test-gateway restart | Done | Emulator K3, R1; live test S7 |
| Calculator works offline, no request | Done | Emulator K4, R8 in airplane mode; `surface_calculator_offline_test` asserts zero frames |
| Follow-up button gives a hidden turn and a reply | Done | Emulator K5, R8 (reply in about 3 s); live test S3 |
| Setting off gives text only | Done | Emulator K6, R0, R8; live test S8 |
| Old app against the test gateway; new app against production | **Not done** | Tests cover a stock gateway and a client without the feature. Neither real pairing was tried. I did not connect anything to production. |
| Duplicate, missing, out-of-order, oversized updates tested in both repos | Done | Shared fixtures, byte-identical with a hash check |
| Migration up and down | Done, with a caveat | Tested. The downgrade is undone by the next write, which migrates again. Documented. |

### Milestone C: canvas

| Line | Status | Evidence |
|---|---|---|
| Hostile page fails every escape attempt | **Partly** | Everything blocked except two channels. See Decision 1. |
| Preview, expand, human edit, agent edit, reopen: same document | Done, except images | Emulator C1 to C3. Placing and annotating an image was not tried on a device. |
| Split view unfolded; fold and unfold keep selection and viewport | Done | Emulator C1, C7; screenshots of both |
| Deleting a running thread's node leaves it running | Done | Emulator C5; gateway test |
| Stale agent edit refused, owner's edit survives | Done | Emulator C4; live test S5 |
| Selected node's id and label reach the agent | Done | Emulator C6, R4 |
| Live thread card goes running to done; missing object shows stale | Done | Emulator C5, R5; live test S6 |
| Start a thread from a selected node, and it appears as a live card | **Partly** | The thread starts at once (R4, two of two). It is not added to the canvas as a card automatically; you add it from the picker. |
| No React Flow fields in the stored document; second engine draws it | Done | Page tests `mapping.test.ts`, `engines.test.tsx` |
| Unknown element kind is preserved | Done | Page, app and gateway tests |

### Milestone B: card catalog

| Line | Status | Evidence |
|---|---|---|
| Chart redraws when a slider moves | Done | Emulator K7 |
| Option comparison and decision card; a button starts a thread | Done | Emulator K8 |
| Form holds the turn, survives reconnect, becomes a record; Stop closes it | Done | Emulator K9, R2; live test S4 |
| Unknown component shows fallback | Done by tests only | The gateway validates, so it cannot be sent live |
| Goldens for every component, six variants | Done | 385 goldens pass |
| Accessibility tests pass; TalkBack reads a chart | Done, lightly | Guideline tests pass. On the emulator the chart's values were read from the accessibility tree, not heard. |
| Rotation and fold keep local state | Done | Emulator K12, A6 |
| Two provider paths | Done | Live test S10: OpenRouter and a local model |
| Both repos' checks pass; review done and addressed | Done | See "What was checked" |

### Milestone E: acceptance

| Line | Status | Evidence |
|---|---|---|
| Recorded session on the Fold 8 | **Emulator only** | `F_E1.mp4` on the foldable emulator. Nothing was installed on your phone. |
| No regression with the setting off; full suites pass | Done for the app. Gateway: no new failures against baseline | See "Known limits" for the gateway baseline |
| Render time and memory against `you.24` | **Partly** | Measured on the new build only: card visible 4 to 7 s after send; plain chat 424 MB, card-heavy 429 MB, canvas open 476 MB. Not compared with a `you.24` build. |
| Views released when a conversation closes | **Partly** | The WebView is destroyed (device log). Android keeps the shared renderer process, about 180 MB, alive. |
| Production still runs `v0.23.0-you.1` | Done | Same process IDs all night; the nightly updater logged "code update SKIPPED [release @ 7b72b355b4]" |

## Decisions for you

All four were answered by the owner on 2026-11-28: (1) accepted;
(2) stay on Flutter 3.44, with the upgrade tracked separately as bead
`hmy-d5z`; (3) all three behaviour changes confirmed; (4) continue
without tldraw for now.

1. **The canvas WebView has two network channels it cannot close.** If
   the canvas page's own bundled script were ever compromised, it could
   send UDP through WebRTC from an empty inner frame, or open a bare TCP
   connection with a `preconnect` link. Neither is reachable today: the
   page loads only its own script under a strict policy and renders all
   document text as plain text. Trusted Types was added and Safe
   Browsing turned off for that view. An independent reviewer believes
   nothing inside the page or the WebView can close the WebRTC channel;
   a real fix would need a separate helper app. Details: design.md D15.
   **Decide: accept it, or hold the canvas back from release.**
2. **Flutter stays on 3.44** with `a2ui_flutter` 0.4.0 pinned. The
   current renderer needs Flutter 3.47 or later. This was my default;
   you have not ruled on it.
3. **Behaviour changes outside the feature**, made while fixing review
   findings. Check that each suits you:
   - Onboarding chats are no longer opted into the kanban workflow.
   - A session's title is made from your prompt alone, not from notes
     the gateway prepends.
   - Rows the gateway marks hidden never draw as bubbles, whether or not
     this feature is on. Before, the app drew them as your messages.
4. **tldraw.** The canvas ships on React Flow (MIT). It has no free
   drawing. A tldraw adapter can be added behind the same interface if
   you get a Hobby licence and still want it.

## Known limits

- **A card sent again under the same name updates in place.** If you ask
  for the same card or form twice in one chat, the model tends to reuse
  the surface's name, so the earlier card is updated where it sits and
  nothing new appears at the bottom. For a form this can leave the live
  form scrolled off-screen. Bead `hmy-lt7.19`.
- **Scroll fixes: confirmed on the emulator, with one loose end.** After
  the last fix round, chats with cards open at the end, the transcript
  stays at the bottom after a card action's reply (three of three), and
  the keyboard no longer knocks it off the bottom (four of four). Once
  in two tries the view drifted about 190 px roughly 14 s after a turn
  ended. Evidence `S_*`. Bead `hmy-lt7.20`.
- **A stopped form reads "Completed" after an app restart.** Live it
  reads "Stopped". History does not record that a tool call was
  interrupted; this is the same gap as bead `hmy-h2j.7`.
- **Turning the cards setting off clears typed card state.** This is
  deliberate: a reviewer asked that form contents not linger on disk.
- **Selection is stored with the message** and replayed to the model on
  later turns, not only the turn it was sent with. What you see in the
  transcript is exactly what you typed.
- **Images on the canvas were never tried on a device.** Upload, storage
  limits and type checks have unit tests only.
- **Reduced motion is partial.** A few stock Flutter animations follow
  the system setting and cannot be switched off from inside the app.
- **The gateway's own test suite does not pass cleanly on this Mac**,
  before or after this work: about 85 files fail on the released code.
  The visible causes are macOS path aliasing in assertions, tests that
  detect the running production gateway, and a guard against touching
  the real home. I did not compare against upstream's `main`. Bug
  `hermes-agent-4jg` in the gateway repo has the details; I could not
  update it because that repo's Beads store answers "store is
  read-only".
- **One gateway test cannot run on macOS at all**
  (`tests/ci/test_prompt_surface.py`), so whether the new prompt section
  changes its snapshot is unverified.
- **Translations** of the new strings are machine-written.
- **Rough edges** a designer would object to are listed at the end of
  `~/.hermes-staging/EVIDENCE.md` and in the re-check notes: small
  canvas labels, a clipped toolbar button, raw markdown in a live card,
  the "background recovery" banner overlapping the transcript.

## Things that went wrong overnight

- **A production config read.** One agent, and earlier I myself, ran a
  gateway script without pointing it at a scratch home. The repo's
  environment wrapper does not isolate the home, so those runs loaded
  the real `~/.hermes` config. Production's processes were unaffected.
  Every later run used a scratch home.
- **A hazard avoided.** A second gateway on this Mac shares a per-user
  host lock with production, and one code path can try to reclaim the
  host from a process started by launchd. The test gateway has its own
  lock directory. This is in `generative-ui-dev.md`.
- **A bug we introduced and then caught.** One line added during the
  work made every reopened chat stick on "connecting". The emulator run
  found it; it is fixed with a test that opens the real chat screen
  twice.
- **A review finding that tests had missed.** A card button's data went
  through the same text processing as a typed message, so `@url:` or
  `@file:` in it would have fetched a URL or read a file on one tap.
  Fixed; nine tests fail without the fix.

## Licences

All new dependencies are permissive and pinned exactly.

| Dependency | Version | Licence |
|---|---|---|
| `a2ui_core`, `a2ui_flutter` | 0.8.0, 0.4.0 | Apache-2.0 (and MIT) |
| `json_schema_builder` | 0.1.7 | BSD-3-Clause |
| `fl_chart` | 1.3.2 | MIT |
| `androidx.webkit:webkit` | 1.15.0 | Apache-2.0 (already shipped by `webview_flutter_android`) |
| `a2ui-agent-sdk` (gateway) | 0.12.1 | Apache-2.0 per its repository; PyPI states none |
| React, React Flow | 19.3.1, 12.12.1 | MIT |
| 14 transitive packages in the canvas bundle | see `web/canvas/THIRD_PARTY_LICENSES.md` | MIT, ISC, BSD-3-Clause |

React Flow's attribution link is kept. One transitive Dart package,
`html`, shows "unknown" on pub.dev; its licence file is MIT-style.

## Saved for you to check on the Fold 8

- Install the debug build and run the six steps under "How to try it".
- Pinch zoom on the canvas. The emulator tooling could not do two-finger
  gestures inside the WebView; it works in desktop browser tests.
- TalkBack reading a chart aloud.
- Fold and unfold with the canvas open.
- Placing and annotating an image on the canvas.
- The scroll behaviour in a chat with cards. It passed on the emulator.

## What remains before merging and releasing

1. Your decisions above.
2. The two real pairings not yet tried: the released app against the new
   gateway, and the new app against the released gateway.
3. Then, in order: merge both branches to `main` with merge commits;
   release the gateway and deploy it by moving production's `release`
   branch to the new tag; release the app; archive the OpenSpec change
   and sync specs.

Nothing in that list has been started.
