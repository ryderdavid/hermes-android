# Tasks

Beads assigned 2026-12-06: app epic hmy-b9hc, gateway epic hermes-agent-dc5. Cross-board blockers are gate beads (label cross-board-gate).
Tags: [app] is `hermes-android` (beads prefix `hmy-`), [gateway] is
`hermes-agent` (beads prefix `hermes-agent-`). Closing a bead cites
"spec: surface-guardrails-and-baseline". Device-only checks carry `needs-device-check`.

## 0. Step 0: measure before building

Bead: hermes-agent-dc5.1 (S0a, gateway) and hmy-b9hc.1.1 (S0b, app).

Step 0 is lightweight and non-blocking (owner decision 2026-12-06):
nothing waits for S0a, and every provider ships on Direct JSON. S0b runs
before the WebView changes in `transcript-placement-and-streaming`
because it is their "before" number.

- [x] 0.1 [gateway] Owner named the providers, in test order (2026-12-06,
  revised the same day): 1. Claude (`claude-subscription-directsdk-
  experimental`: Opus 5.5, Sonnet 5.5); 2. Codex (`openai-codex`:
  gpt-6.2-sol). Antigravity/Gemini (`antigravity-acp`: gemini-4-neon)
  cannot draw cards until `surface-mcp-bridge` gives its chat sessions the
  surface tools, so it is run there (that change's task 2.1). Recorded in
  design.md, Step 0 results.
- [x] 0.2 [gateway] S0a: a small harness under `evals/` with 8 to 10
  fixture cards (at least comparison, decision, status, timeline,
  calculator, form, chart, diagram) run once per card per form (Direct
  JSON, A2UI Express) against the staging gateway (genUI D18), providers
  in the order above. Record Pass@1 validation accuracy (valid on the
  first try), repair turns until valid, and time to first control.
  Verify by checking the harness into `evals/` and filling each
  provider's rows in design.md. Apply GB-D5's clear-win rule; otherwise
  the provider stays on Direct JSON.
- [ ] 0.3 [app] S0b `needs-device-check`: add an integration test that
  opens a canvas workspace cold (after process start) and warm (second
  open), five runs each, on the Fold8, and samples renderer memory with
  `dumpsys meminfo`; also count live WebViews with the chat idle. Record
  results against Report 3 W6 (300 ms warm, 800 ms cold, 0 idle live
  WebViews) in design.md. Verify the table has measured values, not
  estimates.

## 1. Local-model guardrail (gateway)

Bead: hermes-agent-dc5.2.

- [x] 1.1 [gateway] Add `local` to `ProviderProfile` (`providers/base.py`),
  set it for `lmstudio` and local Ollama, and add the base-URL test for
  `custom` providers (loopback, link-local, RFC 1918, `100.64.0.0/10`)
  with a config override (GB-D3). Verify with unit tests for each class,
  including an override that marks a private-address provider not local.
- [x] 1.2 [gateway] Pass the resolved runtime into
  `_surface_session_toolsets` (`tui_gateway/methods_surfaces.py`) and
  leave out the surface and canvas toolsets for a local provider (GB-D4).
  Verify with tests: a viewer that advertised surfaces plus an LM Studio
  runtime gives no surface tools and no surface guidance in the prompt;
  the same viewer with a cloud runtime gives them as before.
- [x] 1.3 [gateway] Refuse surface and canvas writes from a turn served by
  a local provider (`ui_surfaces/service.py`,
  `ui_surfaces/canvas_service.py`), return the refusal as the tool
  result, and store the turn with a `text_only` mark. Verify with a test
  that builds an agent on a cloud provider, switches it to a local
  fallback, calls `ui_render`, and finds no surface, a refusal result and
  the mark.
- [x] 1.4 [gateway] Document the rule in `docs/ui-surfaces.md` §1 ("When
  the agent gets the tools") and the `text_only` field in §6 History.
  Verify the gating table names local providers.

## 2. Trust tiers and text-only mark

Bead: hermes-agent-dc5.3 (2.1, gateway) and hmy-b9hc.1.2 (2.2-2.4, app).

- [x] 2.1 [gateway] Add a "Trust tiers" section to `docs/ui-surfaces.md`
  with the GB-D1 table, the bridge invariant, the GB-D2 placement table,
  and every current renderer with its tier (`a2ui` T0, `canvas` T1,
  `MEDIA:` HTML T2). Verify each renderer in the contract is listed once.
- [ ] 2.2 [app] Map renderer to tier in one place
  (`lib/core/surfaces/surface_renderers.dart`); a renderer without a tier
  shows its fallback text. Verify with a unit test for each renderer and
  one for an unknown renderer.
- [ ] 2.3 [app] Show the text-only mark on a turn stored with `text_only`
  (one line, `bodySmall`, `onSurfaceVariant`), with the string in every
  `lib/l10n/app_*.arb` and `flutter gen-l10n`. Verify with a widget test
  and `flutter analyze`.
- [ ] 2.4 [app] Material Expressive conformance check of 2.3 against
  `openspec/specs/material-expressive-design` before any device build.
  Verify the result is recorded in design.md, Material Expressive
  conformance.

## 3. Guidance delta and reply forms (gateway)

Bead: hermes-agent-dc5.4.

- [x] 3.1 [gateway] Moved from `contextual-visual-replies` 3.1: extend
  the `ui_surfaces` prompt section with the text-first,
  surface-for-decisions and artifact-on-request rules. Verify with prompt
  fixture tests covering the slip, timeline, briefing and simple-fact
  cases.
- [x] 3.2 [gateway] Add the escalation block from the blueprint's
  guidance delta to `ui_surfaces/guidance.py` (answer first, levels 0–5,
  update in place under the same `name`) and the mock-versus-artifact
  split, chosen from the tool list like the existing sections. Verify
  with fixtures: a direct question gives no surface; a what-if gives text
  first, then a card; a request to fix one value updates the existing
  card; a UI mock request without mock tools gives text.
- [x] 3.3 [gateway] Add the per-provider payload-form table to gateway
  config, default Direct JSON, and the matching line in the guidance
  (GB-D5). Ships with every provider on Direct JSON; does not wait for
  0.2. Verify with tests: an unmeasured provider is asked
  for Direct JSON; a provider set to Express is asked for Express; an
  Express payload from a Direct JSON provider is still accepted.

## 4. Moved app tasks from contextual-visual-replies

Bead: hmy-b9hc.1.3.

- [x] 4.1 [app] Moved from `contextual-visual-replies` 4.5: inline
  content with no tap (cvr D12): native surfaces and the head artifact
  card show their content in the transcript without expand. Verify with
  widget tests that pump a comparison surface and a head revision card
  and find their content with no tap. (After
  `transcript-placement-and-streaming`, the head card's content is its
  poster.)
- [x] 4.2 [app] Moved from `contextual-visual-replies` 5.4, needs cvr 5.3
  (composer in artifact full view): native A2UI surfaces open in the
  expanded view with the same composer and full-view behaviour (cvr D13);
  the `canvas` renderer (React Flow) is unchanged. Verify with a widget
  test that expands an inline comparison, finds its content with no
  further tap and the composer, sends a question (view stays open,
  referent is the comparison, answer above the composer), and closes back
  to the transcript, and with the existing canvas tests passing
  unchanged.
- [x] 4.3 [app] Material Expressive conformance check of 4.1 and 4.2
  before any device build.

## 5. Gates

Bead: closes with epic hmy-b9hc.1 / hermes-agent-dc5.

- [ ] 5.1 [gateway] Gateway test suite passes for the touched modules.
- [ ] 5.2 [app] `flutter analyze` (no issues) and full `flutter test`,
  recording any pre-existing failure separately with its exact name.
- [ ] 5.3 `openspec validate surface-guardrails-and-baseline --strict`
  passes.

## Workflow follow-up

- Archive after `contextual-visual-replies` no longer lists
  `visual-reply-selection` (done 2026-12-06) and after the moved tasks
  are complete.
- `transcript-placement-and-streaming` waits for 0.3;
  `hermes-catalog-v1-1` and `mock-studio` wait for groups 1–3.
