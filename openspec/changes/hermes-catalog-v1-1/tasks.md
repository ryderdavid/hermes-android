# Tasks

Repos: **[app]** `hermes-android` (this repo), **[gateway]** `hermes-agent`
(cross-repo per genUI D1). Beads assigned 2026-12-06:
app tasks under `hmy-b9hc.3`, gateway tasks under `hermes-agent-dc5`;
cross-board blockers are gate beads (label `cross-board-gate`). Closing a bead cites `spec: hermes-catalog-v1-1`. Device-only checks
carry `needs-device-check`.

Order: groups 1–3 (bd-04) and 4–6 (bd-05) start after
`surface-guardrails-and-baseline` bd-02 lands. Group 7 (bd-06) also waits
for `transcript-placement-and-streaming` bd-03 (posters and workspace-only
pan).

## 1. Catalog v1.1 and honesty fields — gateway

Bead: hermes-agent-dc5.6.

- [x] 1.1 [gateway] Add `provenance`, `unit`, `as_of` (required) to `Chart`,
  `Metric`, `Sparkline`; per-series `provenance` and per-point `interval` to
  `Chart`; set the v1.1 catalog id in `ui_surfaces/catalogs/hermes_v1.json`.
  Verify with schema fixture tests: a v1.1 chart without each field is
  refused; a v1 fixture still validates under the v1 id.
- [x] 1.2 [gateway] In `ui_surfaces/catalog_checks.py`, refuse `interval` on
  illustrative data, bounds with `lo > hi`, and charts whose points do not
  fit their `kind` (mixed x types on line or scatter, more than 12 pie
  slices). Verify with unit tests returning readable sentences.
- [x] 1.3 [gateway] Validate against the catalog the viewers share
  (v1 for v1-only viewers, v1.1 otherwise). Verify with a two-viewer test
  in `tests/` and the "Viewer on version 1 only" scenario.
- [x] 1.4 [gateway] Update `docs/ui-surfaces.md` §10 (catalog list, new
  fields, catalog id) and add a Deviations entry if anything differs from
  this change. Verify the doc's fixtures section lists the new fixtures.

## 2. Honest numbers — app

Bead: hmy-b9hc.3.1.

- [x] 2.1 [app] Copy the gateway JSON byte-for-byte to
  `lib/core/surfaces/a2ui/hermes_v1.json`, regenerate
  `hermes_catalog_v1.g.dart`, advertise both catalog ids in
  `surface_wire.dart`, and accept either id in `a2ui_surface_renderer.dart`.
  Verify with a hash test that matches the gateway's recorded hash and with
  a v1 fixture that still renders.
- [x] 2.2 [app] `hermes_charts.dart`: dashed strokes and legend suffix for
  estimated and illustrative series; interval bands; footer chip with unit,
  time (locale and zone) and provenance word; "Source not stated" for v1.
  Verify with widget tests and goldens `chart_provenance_*` (light, dark,
  dynamic colour).
- [x] 2.3 [app] Footer chip on `Metric` and `Sparkline`. Verify with widget
  tests and goldens.
- [x] 2.4 [app] Screen-reader summary names estimated or illustrative series
  and the interval level. Verify with a semantics test.
- [x] 2.5 [app] Strings in every `lib/l10n/app_*.arb`; `flutter gen-l10n`.
  Verify `flutter analyze` and `tools/check_no_hardcoded_colors.sh`.

## 3. Fail closed to a table — app

Bead: hmy-b9hc.3.2.

- [x] 3.1 [app] Replace `_SummaryOnly` as the first fallback with a `Table`
  built from the series (x column plus one per series, 200-row cap) and a
  one-line reason; keep summary-only when no table can be formed. Verify
  with widget tests for a 20-slice pie, mixed x types and a renderer that
  throws.

## 4. Diagram layout stability — app

Bead: hmy-b9hc.3.3.

- [x] 4.1 [app] Give `layoutHermesDiagram` an optional previous layout
  (layer and order per node id) and keep it per surface beside the local
  state store; implement keep-existing, barycenter insertion and sweeps on
  new nodes only (design C3-D5). Verify with unit tests: adding one node to
  a 20-node graph moves 0 existing nodes; removing a node reorders none.
- [x] 4.2 [app] "Tidy up" path: a revision marked for full re-layout, and
  automatic re-layout only when kept positions break bounds. Verify with a
  unit test for each.

## 5. Frames — both

Bead: hermes-agent-dc5.7 (5.1, gateway) and hmy-b9hc.3.4 (5.2, app).

- [x] 5.1 [gateway] Add `frames` (≤ 12, note ≤ 160 chars) to `Diagram` and
  `Sequence` in the catalog and check frame ids exist in
  `catalog_checks.py`. Verify with fixtures.
- [x] 5.2 [app] Frame stepper (position, previous, next, note), highlight
  and dim, local only, no autoplay; numbered list for reduced motion and
  screen readers. Verify with widget tests (no turn sent on step;
  reduced-motion test shows no animation) and goldens.

## 6. Sequence component — both

Bead: hermes-agent-dc5.7 (6.1, gateway) and hmy-b9hc.3.5 (6.2, app).

- [x] 6.1 [gateway] Add `Sequence` (2–8 actors, 1–40 messages,
  `sync|async|reply|self`, frames, required summary) and its reference
  checks. Verify with fixtures.
- [x] 6.2 [app] New `lib/core/surfaces/a2ui/hermes_sequence.dart`: grid
  layout, lifelines, arrow styles, two-line label clamp inline, 4-column
  inline limit under 600dp with hint, all columns in the expanded view.
  Verify with widget tests and goldens `sequence_*` at 360dp, 412dp and
  884dp.

## 7. Spillover to canvas and Vega-Lite — app

Bead: hermes-agent-dc5.8 (7.1, 7.5, gateway) and hmy-b9hc.3.6 (7.2-7.4, app).

- [x] 7.1 [gateway] Raise the Diagram schema caps to 200 nodes and 400
  edges in v1.1. Verify with fixtures at 41 and 200 nodes.
- [x] 7.2 [app] Poster card above 40 nodes; "Open in canvas" creates or
  reuses a linked canvas through `ui.canvas.create`. Verify with widget
  tests (poster at 41 nodes, native at 40, reuse on reopen).
- [x] 7.3 [app] Bundle `@dagrejs/dagre` into `web/canvas`, lay out converted
  diagrams once, store positions as bounds; rebuild `assets/canvas/`.
  Verify with `npx vitest run`, a Playwright test that lays out a 60-node
  graph under 250 ms, and the bundle check.
- [ ] 7.5 [gateway] Deliver Vega-Lite views (C3-D9a): `ui_render` accepts a
  `vega_lite` payload, checks it, stores and sends a `vega_lite` envelope
  (T1) to viewers that advertise it; guidance offers it for complex
  statistical views; never on a local model. Verify with gateway tests and
  a fixture shared with the app.
- [ ] 7.4 [app] Bundle `vega`, `vega-lite`, `vega-interpreter` (lazy loaded)
  in the trusted page; render a Hermes-wrapped spec with no `eval`; static
  preview inline, live view in the workspace. Verify with a Playwright test
  under the page CSP and a widget test for the inline preview.
- [x] 7.5 [gateway] Accept Vega-Lite specs with inlined data only; refuse
  `data.url` and handlers reaching outside the view. Verify with fixtures.

## 8. Guidance — gateway

Bead: hermes-agent-dc5.9.

- [x] 8.1 [gateway] Append "Honest numbers" and "Diagrams, sequences and
  walkthroughs" to `ui_surfaces/guidance.py`, selected when `ui_render` is
  present. Verify with prompt tests for both scenarios and the existing
  guidance tests.

## 9. Checks

Bead: hmy-b9hc.3.7 (app); gateway checks close with hermes-agent-dc5.6.

- [x] 9.1 [app] Material Expressive conformance check of the chip, dashed
  series, bands, stepper, Sequence and poster against
  `material-expressive-design`, before any device build; record deviations
  in design.md.
- [x] 9.2 [app] `flutter analyze` (no issues) and the full `flutter test`,
  with any pre-existing failure recorded by exact name.
- [ ] 9.3 [gateway] Gateway test suite for `ui_surfaces/` and `tests/`
  surface tests.
- [ ] 9.4 `needs-device-check`: on the Fold8, a chart with an estimate band,
  a Sequence at cover and unfolded widths, frames with TalkBack, and a
  92-node diagram opened in the canvas.
- [x] 9.5 Run `openspec validate hermes-catalog-v1-1 --strict`.
