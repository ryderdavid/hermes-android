# Proposal

## Why

The Intelligent UI blueprint (Gemini synthesis of three reviews, December
2026; Report 3 is the repo-grounded one) asks for richer visuals in chat:
honest charts, stable diagrams, UI mocks, sandboxed simulations and MCP
App views. Before any of that is built, three things have to be true, and
today none of them is written down or enforced:

- **Every surface has a known trust level.** Who wrote the code that draws
  the pixels decides which bridge a surface may get. The current design
  has two WebView classes and a native renderer, but no rule that ties a
  new renderer to a bridge policy. Mocks, Vega-Lite, simulations and MCP
  Apps would each re-argue it.
- **Only cloud models draw.** Surface turns assume capable cloud models.
  The local models in the owner's stack (LM Studio and similar) are a
  fallback for simple tasks and should answer in plain text. Today the
  surface tools are offered whenever a viewer advertises surfaces, whatever
  model runs the turn.
- **Choices rest on numbers from this stack.** Google reports A2UI Express
  as up to 3× cheaper and faster than Direct JSON, on Gemini. Nobody has
  measured it on the frontier models Hermes routes to. Nobody has measured
  WebView open time and memory on the Fold8, which later changes budget
  against.

The reply-form rule (`visual-reply-selection`) also moves here from
`contextual-visual-replies`, which is narrowed to durable briefings and
decks. The reply-form rule now covers every form, including the new
escalation ladder and UI mocks, so it no longer belongs to one form.

## What Changes

- **Step 0 measurements (blueprint bd-01).** Gateway: A2UI Express against
  Direct JSON on each frontier provider that serves surface turns:
  validation failure rate, repair turns, time to first control. App:
  workspace open time (cold and warm) and renderer memory on the Fold8,
  against Report 3's W6 budgets (under 300 ms warm, under 800 ms cold).
  Results are recorded in design.md and decide the defaults below.
- **Trust tiers (new capability `surface-trust-tiers`).** T0 native, T1
  trusted bundled page, T2 model-written code, T3 third-party code. Each
  surface gets exactly one tier when it is rendered. A bridge never points
  at code the model or a third party wrote unless policy mediates it. The
  tier and the device posture decide where the surface appears.
- **Local-model guardrail (blueprint bd-02).** The gateway withholds
  `ui_render`, `ui_ask`, `canvas_edit`, `mock_render` and `mock_edit` when
  the agent is built for a local model. A surface write from a turn served
  by a local model (for example after a fallback) is refused, and that
  turn is marked text-only in the transcript.
- **Payload form per provider.** The gateway tells each provider to write
  A2UI as Express or as Direct JSON, from the Step 0 results. Until a
  provider is measured, it is told Direct JSON. Both forms stay accepted.
- **Escalation ladder and reply forms (`visual-reply-selection`, moved and
  extended).** Levels 0 to 5 (Report 1): answer in prose first, pick the
  lowest level that earns its space, update a card in place rather than
  draw a near-duplicate. Software UI mocks go to `mock-studio` when its
  tools are present. Durable briefings and decks stay with
  `design-artifacts`.
- **Guidance delta.** The escalation block from the blueprint's guidance
  delta is added to `ui_surfaces/guidance.py`, chosen from the tool list
  like the existing sections. The honesty, diagram, mock and MCP blocks
  are added by the changes that add those tools.

UI touched: none new. This change adds no screen, control or chrome. The
moved tasks (inline content with no tap, expanded native surfaces) use
existing components only: the A2UI card in the transcript, the workspace
host and the existing `ChatComposer`, with the app's colour roles, type
scale and shape scale as they are today. No new tokens, no new motion.

No **BREAKING** changes. A stock gateway, a client with surfaces off, or a
session on a cloud model sees no difference except clearer replies.

## Capabilities

### New Capabilities

- `surface-trust-tiers`: the four trust tiers, the bridge invariant,
  one tier per surface, and placement by tier and posture.
- `visual-reply-selection` (moved from `contextual-visual-replies`, still
  unarchived, so it stays an ADDED capability): reply forms, the text
  pairing rule, the escalation ladder, in-place updates, and the split
  between mocks, durable artifacts and native surfaces.

### Modified Capabilities

- `ui-surfaces`: three ADDED requirements, with the accepted text left
  unchanged: local models are not offered surface tools, surface writes
  from local-model turns are refused, and the payload form follows the
  provider benchmark.

## Impact

- **Gateway** (`hermes-agent`): `tui_gateway/methods_surfaces.py`
  (`_surface_session_toolsets`), `tui_gateway/agent_factory.py` (the
  resolved runtime provider and `fallback_model`), `providers/base.py`
  (a local-model classification on `ProviderProfile`),
  `ui_surfaces/service.py` and `ui_surfaces/canvas_service.py` (refuse
  writes from local-model turns), `ui_surfaces/guidance.py` (escalation
  block, payload-form line), `docs/ui-surfaces.md` (§1 gating table, a new
  trust-tier section), a benchmark script and fixtures under `evals/`.
- **App** (`hermes-android`): no new behaviour from the guardrail. The
  moved contextual-visual-replies tasks touch
  `lib/core/widgets/media_artifact_card.dart`,
  `lib/core/surfaces/a2ui/a2ui_surface_renderer.dart` and
  `lib/core/surfaces/workspace/surface_workspace.dart`. A transcript row
  shows the text-only mark from existing text styles. Step 0 adds a
  measurement harness under `integration_test/`.
- **Sources:** the blueprint
  (`hermes-intelligent-ui-master-guide.html`, decisions table row 1 and
  the guidance delta), Report 3 §03 (tiers), §06 (model assumption), §07
  step 0, §5.4 W6, and Report 1 (the 0–5 ladder).
- **Unblocks:** `transcript-placement-and-streaming` (needs S0b),
  `hermes-catalog-v1-1` and `mock-studio` (need the guardrail and the
  tiers).
