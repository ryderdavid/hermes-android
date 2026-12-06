# Proposal

## Why

The Hermes catalog v1 (genUI D11) draws charts and diagrams, but it cannot
say whether a number was measured, estimated or made up for illustration.
Units live in free-text axis labels. A chart that cannot be drawn falls back
to its summary sentence, not to the values. A diagram is laid out from
scratch on every build, so "add a cache node" can reshuffle every node the
owner was looking at. Time-ordered flows (handshakes, turn recovery,
request paths) have no picture of their own and get forced into a layered
graph. Graphs over 40 nodes and real statistical views have nowhere to go.

This change is part 3 of the Intelligent UI blueprint (beads bd-04, bd-05
and bd-06). It follows Report 3 §04: keep the bounded native renderers
(`fl_chart`, the 663-line layered layout), add honesty fields, layout
stability, frames and a Sequence component, and send anything bigger to a
trusted page instead of building a layout or charting engine in Dart.

## What Changes

- **Catalog v1.1, bumped once in both repos.** The gateway copy
  (`ui_surfaces/catalogs/hermes_v1.json`) and the app copy
  (`lib/core/surfaces/a2ui/hermes_v1.json`) stay byte-identical, with a new
  catalog id ending `hermes/v1.1/catalog.json`. The generated Dart copy is
  regenerated. v1.1 is additive: every v1 surface still renders.
- **Honest numbers.** `Chart`, `Metric` and `Sparkline` gain `provenance`
  (`measured` | `estimated` | `illustrative`), `unit` and `as_of`, and charts
  gain an optional per-point `interval`. The gateway refuses a new write
  that lacks them, the same way it refuses a missing `fallback_text`.
  Estimates and illustrations are drawn dashed and labelled; intervals are
  drawn as shaded bands; a footer chip shows the unit and time.
- **Fail closed to a table.** A chart whose data does not fit is drawn as a
  `Table` of the same values, with a note, instead of the summary alone.
- **Diagrams keep their layout.** On a new revision, existing nodes keep
  their layer and order. New nodes are placed by barycenter and only they
  are swept.
- **Frames.** `Diagram` and the new `Sequence` take
  `frames: [{highlight: [ids], note}]`, stepped in place with a caption.
  Under reduced motion the frames show as a numbered list.
- **Sequence component.** Actors as columns, messages as rows (sync, async,
  self), optional frames. No coordinates.
- **Spillover.** A diagram over 40 nodes shows a poster ("N nodes · Open in
  canvas") and converts into canvas elements laid out by bundled
  `@dagrejs/dagre`. A complex statistical view is a Vega-Lite spec drawn in
  the trusted page with bundled `vega`, `vega-lite` and `vega-interpreter`.
- **Tool-gated guidance.** The "Honest numbers" and "Diagrams, sequences and
  walkthroughs" blocks of the blueprint's guidance delta are added to the
  `ui_surfaces` prompt section, chosen from the tool list as today.
- Out of scope: the escalation ladder and local-model strip
  (`surface-guardrails-and-baseline`), inline placement rules, posters and
  height reservation (`transcript-placement-and-streaming`), mocks
  (`mock-studio`), a native grammar of graphics, Brandes–Köpf coordinates,
  orthogonal edge routing and nested groups.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `native-surface-catalog`: ADDED requirements only (the accepted text is
  unchanged): catalog version 1.1 is shared and additive, honesty fields,
  estimate drawing, table fail-closed, diagram stability, frames,
  Sequence, Vega-Lite and guidance.
- `ui-surfaces`: ADDED "Quantitative components without provenance are
  refused".
- `canvas-artifacts`: adds "An oversized diagram opens in the canvas".

## Material 3 Expressive components and tokens

- Footer chip: M3 `Chip` (assist, non-interactive) with `labelSmall`,
  `onSurfaceVariant` on `surfaceContainerHigh`, full shape from
  `HermesRadius`.
- Estimates: series colour from the existing chart palette (colour roles),
  dashed stroke; interval bands at the series colour with reduced opacity.
- Frame stepper: M3 `IconButton` (standard) pair plus `bodySmall` caption;
  highlight uses `primary` / `primaryContainer`, transition on
  `HermesSprings` effects springs; static under reduced motion.
- Sequence: lifelines `outlineVariant`, actor headers `titleSmall` on
  `surfaceContainer`, message labels `bodySmall`.
- Spillover poster: M3 `Card` (filled) with an M3 `FilledTonalButton`
  "Open in canvas".

## Impact

- **App** (`hermes-android`): `lib/core/surfaces/a2ui/hermes_v1.json`,
  generated `hermes_catalog_v1.g.dart`, `hermes_charts.dart`,
  `hermes_diagram.dart`, new `hermes_sequence.dart`,
  `hermes_data_components.dart`, `catalog_checks.dart`, `surface_wire.dart`
  (catalog id), `web/canvas/` (dagre, Vega bundles and conversion) and
  `assets/canvas/`, l10n in every `lib/l10n/app_*.arb`, goldens.
- **Gateway** (`hermes-agent`, cross-repo per genUI D1):
  `ui_surfaces/catalogs/hermes_v1.json`, `ui_surfaces/catalog_checks.py`,
  `ui_surfaces/guidance.py`, `docs/ui-surfaces.md` §10.
- **Depends on:** `surface-guardrails-and-baseline` (bd-02, guidance base)
  for bd-04 and bd-05; `transcript-placement-and-streaming` (bd-03, W1
  posters and the workspace-only pan rule) for bd-06.
- No **BREAKING** changes: v1 surfaces keep rendering; a v1-only viewer is
  still served v1 payloads by the gateway.
