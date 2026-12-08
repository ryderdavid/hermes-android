# Design

## Context

See `proposal.md` for the motivation. Sources: the Intelligent UI
blueprint (`hermes-intelligent-ui-master-guide.html`, the Gemini
synthesis; decisions table row 1 and the guidance delta are locked) and
Report 3 (§03 trust tiers, §06 model assumption, §07 step 0, §5.4 W6).

Two sets of design decision numbers already exist, and both are cited in
code. This document always qualifies them: **genUI Dn** is
`2026-12-06-generative-ui-and-interactive-artifacts` (archived; D1–D19),
**cvr Dn** is `contextual-visual-replies` (D1–D15). This change's own
decisions are **GB-D1** to **GB-D7**.

State of the code (gateway: live checkout `~/.hermes/hermes-agent` at
`57afbce0fe`; app: `spec-backfill` at `d76cdbc7`, version
`2.1.31-you.94`):

- **Tool gating is by viewer, not by model.** The surface toolset is
  folded into the agent's toolsets once, at agent build, by
  `_surface_session_toolsets` in `tui_gateway/methods_surfaces.py`. It
  checks only whether an attached viewer advertised surfaces
  (`ui_surfaces/capabilities.py`). The decision is fixed for the agent's
  life because the tool list is part of the cached prompt prefix.
- **There is no automatic local-or-frontier router.** The blueprint names
  `hermes-agent/core/tool_router.py`; that file does not exist. A route is
  chosen explicitly (`_resolve_agent_model_runtime` at
  `tui_gateway/agent_factory.py:651`, `hermes_cli/model_switch.py`,
  `gateway/session_local_route.py`), and `fallback_model` is passed to the
  agent (`agent_factory.py:686`). A fallback can move a running agent to
  another provider without rebuilding its tool list.
- **Provider profiles have capability flags** (`providers/base.py`,
  `ProviderProfile`: `supports_vision`, `supports_streaming` and others)
  but nothing that says "local". Local providers include `lmstudio` and a
  `custom` entry whose base URL is on the owner's machine or LAN.
- **A2UI Express is already accepted input.** `ui_surfaces/a2ui.py`
  compiles Express with the pinned SDK (genUI D5 accepts Express or JSON).
  There is no `express_adapter.py` and none is needed. What is missing is
  a measured choice of which form each provider is told to write.
- **No trust-tier vocabulary.** MCP servers have `trust: full | untrusted`
  (`tools/mcp_tool.py`). The app has two WebView classes (genUI D15: the
  trusted host for bundled pages; the bridgeless HTML preview) and the
  native A2UI renderer, but no rule ties a renderer to a bridge policy.
- **Reply-form guidance exists** (`ui_surfaces/guidance.py`
  `REPLY_FORM_GUIDANCE`, cvr D1): text, card, or durable document. There
  is no escalation ladder.
- **Updates are keyed on `name`.** `ui_render` updates a card when it is
  sent again under the same name; `base_revision` is required only for
  delegated workers. The blueprint's "surface_id + base_revision" wording
  maps to `name` for `ui_render` and to `base_revision` for `canvas_edit`.

## Goals / Non-Goals

**Goals**

- Measure Express against Direct JSON on the providers Hermes actually
  routes surface turns to, and measure WebView cost on the Fold8.
- Define T0–T3 once, so every later renderer inherits a bridge and
  placement policy instead of re-arguing it.
- Keep rich output off local models, in the gateway, not the prompt.
- Make the reply-form rule cover every form, including the new ladder.

**Non-Goals**

- No new renderer, component, screen or control. Later changes add them.
- No automatic router. The guardrail reads the provider that was chosen.
- No change to the WebView classes themselves (that is
  `transcript-placement-and-streaming`).
- No honesty, diagram, mock or MCP guidance blocks here; each is added by
  the change that adds its tool.

## Decisions

### GB-D1. Trust tiers are named by who wrote the drawing code

Report 3 §03 adopted verbatim:

| Tier | Data from | Code from | Bridge | Inline in chat |
|---|---|---|---|---|
| T0 native | agent or an MCP server | Hermes (Flutter) | actions only (genUI D8), local bindings | live |
| T1 trusted page | agent | Hermes (bundled JS) | typed, origin-scoped channel (genUI D15) | poster; live on expand |
| T2 model code | agent | the model | none; injected CSP | poster; live on expand |
| T3 third-party code | MCP server | MCP server | MCP Apps JSON-RPC, mediated | desktop; phone opt-in only |

The invariant: a bridge never points at code the model or a third party
wrote unless policy mediates every message. T2 gets no bridge. T3 gets one
only through the host. Current renderers map as: `a2ui` is T0; `canvas` is
T1; `MEDIA:` HTML previews (including Open Design artifacts) are T2. Later:
Vega-Lite and MockStudio are T1 (their input is data or scriptless markup),
`mcp_app` is T3. The tier is decided by the renderer at render time, never
by anything in the payload. *Alternative:* sort by engine (native vs web),
as Report 2 did. Rejected: it cannot tell a bundled page from a model page,
which is the distinction that decides the bridge.

The "T2 inline: poster" column states the target placement. Today the
inline HTML preview is a live WebView; `transcript-placement-and-streaming`
moves it to a poster. Until then the tier table is the rule and the
preview is a known deviation recorded there.

### GB-D2. Placement by tier and posture

From the blueprint's routing table, reduced to rules:

| Tier | Phone (< 600dp) | Fold unfolded (≥ 840dp) | Desktop |
|---|---|---|---|
| T0 | live card inline (one-axis controls only) | live card inline; Expand docks in the right pane | live card inline |
| T1 | poster inline; live full screen on Expand | poster inline; live in the right split pane | live in the workspace |
| T2 | poster inline; live full screen on Expand | poster inline; live in the right split pane | live in the workspace |
| T3 | text result plus "Open on the Mac" unless opted in | same as phone unless opted in | mediated host |

Medium widths (600–839dp) follow the phone column, as the workspace host
does today (split at 840dp, genUI D12).

### GB-D3. "Local model" is a property of the resolved provider

A turn runs on a local model when its resolved provider is classed local:
the `lmstudio` provider, a local Ollama, or a `custom` provider whose base
URL resolves to a loopback, link-local or private (RFC 1918, Tailscale
CGNAT `100.64.0.0/10`, or a tailnet host name) address. A new
`ProviderProfile.local` flag carries the class for named providers; the
base-URL test covers `custom`. **Owner decision 2026-12-06:** "local"
means the owner's virtual local network, so Tailscale addresses count.
What is classed is where inference runs, not where the harness runs:
Claude, Codex and Antigravity turns orchestrated on the Mac Studio are
cloud models. Ollama cloud models (served through the local Ollama but
run in Ollama's cloud) are the one ambiguous case; the per-provider
config override marks them not local if the owner wants cards there.
*Alternative:* a list of model names. Rejected: names change weekly; where
the model is served does not.

### GB-D4. Withhold at build, refuse at write

The toolset is fixed at agent build, so `_surface_session_toolsets` also
takes the resolved runtime and leaves out the surface and canvas toolsets
(and later `mock_render`, `mock_edit`) when the provider is local. Because
the guidance sections are chosen from the tool list, they drop out too.
A fallback can switch a running agent to a local provider without a
rebuild, so the surface services also refuse any write whose turn is being
served by a local provider, returning the refusal as the tool result. The
turn is stored with a `text_only` mark, and the app shows one line of
secondary text ("Answered by a local model, text only") so a missing card
does not read as a bug. *Alternative:* a prompt rule only. Rejected:
Report 3 §06 — enforce in the gateway, not the prompt.

### GB-D5. Payload form follows measurement, default Direct JSON

The guidance tells each provider which form to write. The default is
Direct JSON, the form every provider handles today, for every provider
including Gemini (owner decision 2026-12-06). A provider moves to Express
only on a clear win on the Step 0 harness: Pass@1 validation accuracy no
lower than Direct JSON, and either fewer repair turns or a median time to
first control at least 20% faster (the 20% is proposed). A mixed result
stays on Direct JSON. Correction 2026-12-06: the SDK already streams
both forms; Hermes compiled the whole tool argument instead. Change
`surface-streaming` adds streaming for both forms, and the harness runs
again with streaming on when it ships (its task 4.1); the clear-win rule
then applies to those numbers. The table lives in gateway
config, keyed by provider, so a re-run changes it without code. Both forms
stay accepted on input. *Alternative:* "Express first" from Google's
numbers. Rejected: those are Gemini numbers; an independent reading found
Express medians slower (Report 3 §01).

### GB-D6. The escalation ladder extends the reply-form rule

Report 1's levels: 0 conversation, 1 visual augmentation, 2 inline
interaction, 3 composable mini-app, 4 persistent artifact, 5 dedicated
workspace. The rule is to answer in prose first and pick the lowest level
that earns its space. It is a prompt rule (cvr D1 still holds: no app
switch). The ladder maps onto forms: L0 text; L1–L3 native surfaces; L4
canvas, mock or durable artifact; L5 the expanded workspace. UI mocks are
a separate form owned by `mock-studio`; durable briefings and decks stay
with `design-artifacts` (cvr scope, narrowed).

### GB-D7. Step 0 runs on fixtures, not on the owner's chats

S0a uses a fixed prompt set (comparison, decision, status, timeline,
calculator, form) run N = 20 times per provider and form against the
staging gateway (genUI D18). S0b uses an integration test on the Fold8
that opens a canvas workspace cold (after process start) and warm (second
open), five runs each, and samples renderer memory with `dumpsys meminfo`.
Results go in the table below. No owner data leaves the Mac.

## Step 0 results

To be filled by tasks 0.2–0.3. Leave a row blank rather than estimate.
Harness: 8 to 10 fixture cards, one run per card per form. Providers in
the owner's order.

| Provider / model | Form | Pass@1 validation | Repair turns (mean) | Time to first control (median) | Decision |
|---|---|---|---|---|---|
| 1. Claude Opus 5.5 / Sonnet 5.5 | Direct JSON | 16/20 (80%) | 0.25 | 6.9 s | default (stays) |
| 1. Claude Opus 5.5 / Sonnet 5.5 | Express | 14/20 (70%) | 0.40 | 6.1 s | no clear win: lower Pass@1 |
| 2. Codex gpt-6.2-sol | Direct JSON | 7/10 (70%) | 0.30 | 12.8 s | default (stays until the owner sets the threshold) |
| 2. Codex gpt-6.2-sol | Express | 9/10 (90%) | 0.10 | 10.0 s | 22% faster: a clear win only if the proposed 20% line is adopted; not applied |
| 3. Antigravity gemini-4-neon (after `surface-mcp-bridge`) | Direct JSON | | | | not measured (owner decision 2026-12-07, below) |
| 3. Antigravity gemini-4-neon (after `surface-mcp-bridge`) | Express | | | | default by owner decision 2026-12-07, not by measurement |

Measured 2026-12-07 (hermes-agent-dc5.1): harness `evals/surface_payload_form/`
in hermes-agent, 10 cards, one run per card per form, streaming off, gateway
validation in-process (the practice staging service cannot serve surface turns),
short prompt with only `ui_render`. Runs and ids: `evals/surface_payload_form/RESULTS.md`.
Opus alone would pass the rule (34% faster, same Pass@1); Sonnet would not.
Most refusals in both forms were catalog facts missing from `A2UI_GUIDE`, not
the form. Express payloads were 25–45% smaller.

With streaming on (hermes-agent-dc5.21, 2026-12-07; same 10 cards, one run
per card per form; Direct JSON arm in the streamable order; guide now carries
the catalog facts behind most earlier refusals):

| Provider / model | Form | Pass@1 | Repair turns (mean) | First lasting control (median) | First streamed part (median) | Accepted surface (median) | Decision |
|---|---|---|---|---|---|---|---|
| 1. Claude Opus 5.5 / Sonnet 5.5 | Direct JSON | 17/20 (85%) | 0.25 | 4.6 s | 4.3 s | 7.9 s | default (stays until the owner decides) |
| 1. Claude Opus 5.5 / Sonnet 5.5 | Express | 18/20 (90%) | 0.10 | 3.8 s | 3.5 s | 5.4 s | wins on fewer repairs under either 20% reading; margin thin |
| 2. Codex gpt-6.2-sol | Direct JSON | 9/10 (90%) | 0.10 | 4.7 s | 4.6 s | 10.0 s | default (stays until the owner decides) |
| 2. Codex gpt-6.2-sol | Express | 10/10 (100%) | 0.00 | 4.3 s | 4.3 s | 7.8 s | wins on fewer repairs (one card) under either reading; margin thin |

Streaming roughly halves time to first control in both forms. Per-model
results reversed from the streaming-off run, so a second pass is advised
before changing `ui_surfaces.payload_forms`. Runs: hermes-agent
`evals/surface_payload_form/RESULTS-streaming.md`.

Second streaming pass and pooled result (hermes-agent-dc5.30, 2026-12-07):
pass 2 Claude DJ 18/20, 0.10 repairs, 3.4 s first lasting control vs Express
19/20, 0.05, 3.8 s; Codex DJ 9/10, 0.10, 4.2 s vs Express 10/10, 0.00, 4.1 s.
Pooled: Claude DJ 35/40, 0.17, 4.2 s (accepted 7.5 s) vs Express 37/40, 0.07,
3.8 s (5.4 s); Codex DJ 18/20, 0.10, 4.5 s (10.0 s) vs Express 20/20, 0.00,
4.2 s (8.1 s). GB-D5 picks Express for both providers in each pass and pooled,
under either 20% reading (fewer repairs; never 20% faster). Not statistically
significant (Fisher p = 0.71 Claude, 0.49 Codex); the guide fixes between
passes explain some of the gain. The switch waits on the owner.

Owner decision (2026-12-07, hermes-agent-dc5.37): Express is the default
payload form for every cloud model: Claude, Codex, Antigravity and any other
provider that is not local. A local model keeps Direct JSON, and normally
gets no surface tools at all (the local-model guardrail). An entry in
`ui_surfaces.payload_forms` still wins per provider. The default lives in
gateway code (`ui_surfaces/payload_form.py`), not the live config; the owner
will change it if a provider feels slow. For Antigravity this replaces the
measurement: the Antigravity Step 0 (hermes-agent-dc5.23) was not run. Only
a smoke of one card (`savings_calc`, one run per form, agy 1.5.25 on
gemini-4-neon through the surfaces MCP bridge) was taken while the route was
built: both valid on the first call, 18.6 s Direct JSON vs 20.1 s Express to
the accepted card; in the Direct JSON arm agy wrote Express anyway, so the
form named in the bridge's MCP instructions may not reach the model. Too
small to apply GB-D5. Route and runs: hermes-agent
`evals/surface_payload_form/acp_bridge.py`, `runs/antigravity/smoke/`.

| Fold8 measure | Budget (Report 3 W6) | Cold | Warm | Notes |
|---|---|---|---|---|
| Tap to first workspace frame | 300 ms warm, 800 ms cold | | | |
| Renderer memory, one live workspace | record | | | |
| Live WebViews with the chat idle | 0 | | | |

## Material Expressive conformance

This change adds no component, token or motion. The only visible addition
is the text-only mark on a transcript row:

- Component: existing transcript row text; no chip, no icon button.
- Colour role: `onSurfaceVariant`. Type: `bodySmall`. No new shape.
- Motion: none.
- Deviations: none.

The moved tasks (cvr 4.5, 5.4) keep the components and tokens recorded in
`contextual-visual-replies` design.md; this change does not alter them.

Conformance check of task 4.1–4.2 (2026-12-07, hmy-b9hc.1.3): no new UI; the
inline surface, expand `TextButton.icon`, full view (`Scaffold`, `AppBar`, close
`IconButton`) and the reused chat composer use roles only, meet 48dp and labels
(guideline-tested), and appear without animation. Gaps in existing UI, filed as
hmy-b9hc.1.4: `FullViewReply` padding and height cap, and the expand icon size, have no
cited source; text contrast under `hermesTheme` not yet measured.

Resolution of hmy-b9hc.1.4 (2026-12-07):

- Expand icon size 18 (`surface_card.dart`): cited and moved off the call
  site. The icon now takes its size from `TextButton`, whose M3 default is
  18dp (Flutter's generated `_TextButtonDefaultsM3.iconSize`, from the M3
  token `TextButtonTokens.IconSize`); `hermesTheme` does not override it.
  Same pixels; `test/surface_workspace_test.dart` checks 18 × 18 under
  `hermesTheme` light and dark.
- `FullViewReply` side padding 16 (`artifact_full_view.dart`): cited, the M3
  compact window margin (16dp, layout / window size classes), written as
  `HermesSpacing.lg`.
- Deviation: `FullViewReply` top padding 12 and bottom 8 (`HermesSpacing.md`,
  `.sm`). M3 has no component for a reply strip above a composer, so no
  value applies. Reason: carried over from `contextual-visual-replies`,
  where it was hand-tuned; the smaller bottom keeps the reply close to the
  composer it sits on. Its size and styling are due for review at G1 (R11).
- Deviation: `FullViewReply` height cap of 0.3 × screen height. No M3
  source. Reason: R11 says the reply must not hide the composer or the
  whole document; 0.3 is a hand-chosen bound that leaves the document
  visible with the composer below, and the reply scrolls inside it. Also
  due for review at G1.
- Text contrast of `FullViewReply` (`test/full_view_reply_contrast_test.dart`,
  the golden matrix: light, dark and pure black; blue seed and Hermes gold).
  Background `surfaceContainerLow`. Measured first with
  `MarkdownStyleSheet.fromTheme` (hmy-b9hc.1.4): links (`Colors.blue`)
  2.83:1 in light and block quotes (`onSurface` on `Colors.blue.shade100`)
  1.08:1 in dark failed the floor.

Resolution of hmy-b9hc.17 (2026-12-07):

- `FullViewReply` now uses `fullViewReplyStyleSheet`: `fromTheme` for type
  and spacing, every colour from a scheme role, following
  `threadMarkdownStyleSheet`. Links `primary`; inline code and code blocks
  on `surfaceContainerHighest` (as chat messages); block quotes unfilled,
  marked by a 3dp `primary` rule with a 12dp inset; table border and
  horizontal rule `outlineVariant`, the rule at the M3 divider's 1dp
  (was flutter_markdown's 5dp); checkbox `primary`. Links and quotes are
  measured as rendered, against what they sit on (flutter_markdown paints
  a quote's text in its paragraph style, so it is `onSurface`).

  | Text | Light (blue / gold) | Dark and black (blue / gold) | Floor 4.5:1 |
  |---|---|---|---|
  | Prose (`bodyMedium`, `onSurface`) | 15.56 / 15.56 | 13.33 / 13.25 | meets |
  | Headings | 15.56 / 15.56 | 13.33 / 13.25 | meets |
  | Inline code (`onSurface` on `surfaceContainerHighest`) | 13.33 / 13.25 | 9.52 / 9.57 | meets |
  | Links (`primary`) | 5.84 / 5.86 | 10.07 / 10.09 | meets |
  | Block quote (`onSurface`, no fill) | 15.56 / 15.56 | 13.33 / 13.25 | meets |

- Deviation: answer receipt icon (`Icons.touch_app_outlined`, 18dp,
  `surface_card.dart`). M3 has no component for a static answer receipt,
  so no value applies directly. Reason: 18dp is the M3 size for an icon
  beside a single label line (button and chip icons, `ButtonTokens` /
  `AssistChipTokens` icon size 18dp), which is what the receipt row is;
  unchanged.

## Risks / Trade-offs

- **A custom provider on a LAN host that is really a cloud proxy** would
  be classed local and lose surfaces → the `local` flag can be set false
  explicitly in config for that entry.
- **Fallback mid-turn** leaves the tools in the list while writes are
  refused → the model may try once and get a refusal; the guidance's
  reply-form section already says to answer in text when a tool fails.
- **Step 0 cost** on paid providers → 20 runs × 6 prompts × 2 forms per
  provider, on the cheapest model that serves surfaces in each family.
- **Tier table drift** as renderers are added → each later change states
  its renderer's tier in its design, and this spec is the only source.

## Migration Plan

Gateway first (guardrail and refusal are inert for cloud providers), then
docs, then guidance. The app change is one string and one mark. Rollback:
revert the gateway commit; no data migration (the `text_only` mark is an
optional field).

## Open Questions

- ~~Which providers S0a covers.~~ Decided 2026-12-06: Claude, then
  Codex; Antigravity once `surface-mcp-bridge` lets it draw cards
  (tasks 0.1). A direct Gemini API route would let Gemini be measured
  without ACP; that is an open option in `surface-mcp-bridge`.
