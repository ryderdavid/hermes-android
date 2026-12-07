# Proposal

## Why

When the owner brainstorms an app they plan to build, the mock has three
jobs. It has to look like the platform it targets, show every state the
real screen will hit, and survive twenty rounds of "make that tighter"
without rotting. Hermes has no tool for that today.

- A native A2UI card is drawn from the Hermes catalog. It cannot look like
  iOS, macOS or a web app, and it cannot express a custom layout such as an
  astrophotography sequencer HUD.
- A model-written HTML artifact (T2, `chat-artifacts`) has no bridge, so the
  owner cannot point at "this row". Every revision regenerates the whole
  page, which re-rolls parts nobody asked to change and costs a full file
  per revision.
- Open Design (`contextual-visual-replies`, `design-artifacts`) is the
  right tool for briefings and decks. It is the wrong source of truth for
  software the owner will implement.

The locked blueprint (`hermes-intelligent-ui-master-guide`, Coordinator
Override #1) settles the approach: the model writes small scriptless
HTML/CSS/SVG fragments, Hermes styles them with bundled OS token packs,
and edits are surgical patches keyed by `data-mid`. Report 3 supplies the
lint rules and the patch and persistence model.

## What Changes

- **Two new gateway tools.** `mock_render` creates a mock from one
  scriptless fragment (HTML plus a small stylesheet) and a target token
  pack. `mock_edit` changes a mock with `data-mid`-keyed operations and a
  `base_revision`, refused when stale. Both reuse the canvas store and its
  compare-and-set write. They are offered only to frontier-model turns
  whose viewer advertises `ui.mock` (local-model stripping is owned by
  `surface-guardrails-and-baseline`).
- **Scriptless by construction.** The gateway rejects any executable
  content (no `<script>`, no `on*` attribute, no `javascript:` or similar
  URL, no frames, no external fetch) and parses the fragment into a
  sanitized node tree. The Studio page builds that tree with element and
  CSSOM APIs. No model string ever reaches a markup sink, and the existing
  trusted-host CSP (`script-src 'self'`, `trusted-types 'none'`,
  `connect-src 'none'`) stays unchanged.
- **Four bundled OS token packs.** `android-m3e` (`m3e.css`), `ios-26`
  (`ios26.css`), `macos-26` (`macos26.css`) and `web-saas` (`websaas.css`).
  A pack owns tokens, icons, navigation placement and touch floors. The
  same fragment renders in every pack, at compact, medium or expanded width.
- **States in one fragment.** `[data-state]` marks content for `populated`,
  `loading`, `empty` and `error`. Loading may be derived as skeletons.
- **A 13-rule slop linter plus hard structural rejections.** SLOP-01..10
  and REQ-1..3 from Report 3, translated from its IR predicates to
  HTML/CSS predicates. Failures come back as the tool result, all at once,
  the way catalog validation errors do today.
- **Tap-to-comment.** A Comment mode in the Studio (Report 3 rule G5):
  tap a part, write a comment, and it becomes a numbered pin. A "Send now"
  checkbox sends it at once; otherwise comments wait in a tray and go as
  one message. The parts ride the existing C9b `surface_context` (at most
  20, with labels) and reach the model as untrusted input; the owner's
  words are the message.
- **Posters inline, live Studio on expand.** The transcript shows a static
  PNG state strip rendered headlessly on the Mac (rule W1/G1). Tapping it
  opens the live Studio in the workspace: full screen below 840dp, beside
  the chat at 840dp and wider.
- **Persistence.** The fragment and the patch that produced each revision
  are stored. Posters and the standalone HTML export are derived and can
  be rebuilt. Export happens only on request.
- **Guidance.** The guide's "Interface Prototyping" block is added to the
  surface guidance, shown only when the mock tools are offered.
- **Out of scope:** a semantic Mock IR (`hermes.mock.v1`) or role
  vocabulary, and Flutter, Compose or Angular scaffold generation (both
  rejected by Override #1); briefings and decks (they stay with
  `design-artifacts`); model-written script of any kind; MCP Apps.

No **BREAKING** changes. A client that does not advertise `ui.mock`
never sees the tools and gets text.

### Material Expressive components and tokens

The Studio chrome is native Flutter around the trusted-host view:
`ConnectedButtonGroup` (pack and width class), a second
`ConnectedButtonGroup` (state), a toggle `IconButton` (Comment), an assist
chip (revision and last patch size) and the existing workspace title bar.
Colour roles: `surfaceContainer`, `surfaceContainerHigh`,
`secondaryContainer`/`onSecondaryContainer` for selected segments,
`primary`/`onPrimary` for Comment on and pins, `error` for lint findings in the
inspector. Type scale: `labelLarge` for buttons, `labelMedium` for chips,
`bodyMedium` for the inspector. Shape: `HermesRadius.full` for buttons and
chips, `HermesRadius.lgPlus` for the poster card. Motion: `HermesSprings`
(`spatialFast` for the selection morph, `effectsFast` for chip and outline
fades).

## Capabilities

### New Capabilities

- `mock-studio`: the `mock_render` and `mock_edit` tools, the scriptless
  fragment rules, the token packs, states, `data-mid` patches and
  conflicts, the slop linter, Comment mode and pins, the T1 Studio
  host, posters and the live workspace, persistence and export, guidance,
  and the Studio's accessibility.

### Modified Capabilities

None. Negotiation uses a requirement inside `mock-studio` (`ui.mock`), so
`ui-surfaces` ("Surfaces are opt-in and negotiated", owned by
`surface-guardrails-and-baseline`) is not modified here. Selection reuses
the C9b wire without changing the `canvas-artifacts` requirement.

## Impact

- **Gateway** (`hermes-agent`, cross-repo): new `tools/mock_tools.py`
  (`mock_render`, `mock_edit`), new `ui_surfaces/mock.py` (fragment parser,
  sanitizer, node tree, patch applier), new `ui_surfaces/slop_linter.py`,
  a Mac poster worker driving headless Chromium, `ui_surfaces/selection.py`
  (accept a mock as well as a canvas), `ui_surfaces/capabilities.py`
  (`ui.mock`), `ui_surfaces/guidance.py`, and a new mock section in
  `docs/ui-surfaces.md`. Reuses `ui_surfaces/store.py` and the canvas
  compare-and-set path.
- **App** (`hermes-android`): new Studio page under `web/mock_studio/`
  built into `assets/mock_studio/` with the four packs, a `mock` renderer
  adapter under `lib/core/surfaces/mock/`, the poster card, Comment mode
  (comment box, pins, tray, drafts) sending `CanvasSelectionWire`-style
  context, workspace integration, l10n strings in every `app_*.arb`.
- **Depends on:** `surface-guardrails-and-baseline` (trust tiers, local
  stripping; blueprint bd-02) and `transcript-placement-and-streaming`
  (posters inline, `size_hint`, workspace slot; blueprint bd-03).
- **Beads:** blueprint bd-07 (gateway) and bd-08 (app and bundle), assigned
  after spec approval.
