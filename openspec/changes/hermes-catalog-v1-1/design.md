# Design

D-numbers in this file are this change's own (C3-D1 …). Decisions from the
archived generative-UI change are written "genUI D11"; decisions from
`contextual-visual-replies` are written "cvr D2".

## Context

Facts read on 2026-12-06 from `spec-backfill` (app 2.1.31-you.94) and the
deployed gateway checkout:

- **Catalog.** `hermes_v1.json` is byte-identical in both repos, catalog id
  `https://github.com/ryderdavid/hermes-agent/a2ui/catalogs/hermes/v1/catalog.json`.
  Viewers advertise catalog ids; the gateway intersects them
  (`ui_surfaces/capabilities.py:86-96`). The app renderer rejects a payload
  whose catalog id is not its own (`a2ui_surface_renderer.dart:108,235`).
- **Charts.** The renderer file is `hermes_charts.dart` (598 lines,
  `fl_chart` 1.3.2): line, bar, scatter, pie. Chart props are `kind`,
  `series{name, points{x,y}}`, `summary`, `xLabel`, `yLabel`, `weight`. Units
  are free text in the axis labels ("with its unit"). `Metric` has a free
  `caption` ("as of 14:02"); `Sparkline` has `label` and `latest`. No
  provenance, unit, time or interval field exists anywhere. Invalid data or a
  draw error falls back to the summary sentence (`_SummaryOnly`,
  `hermes_charts.dart:152-167`), never to a table.
- **Honesty today is prompt-only.** The catalog `instructions` say "Never
  invent data" and "put the time of reading on live data";
  `catalog_checks.py` checks Diagram, OptionCompare, DecisionCard and Table
  references and list bounds, nothing about provenance.
- **Diagram.** `hermes_diagram.dart` is 663 lines: longest-path layers,
  ordered by predecessors, no coordinates in the payload. Caps: 40 nodes,
  80 edges, 10 groups (`hermes_data_components.dart:21`, `catalog_checks`).
  Layers and slots are recomputed from scratch on every build
  (`hermes_diagram.dart:69-127`). Node fields: id, label, tone, shape. No
  frames. Inline it pans with `InteractiveViewer(scaleEnabled: false)` when
  larger than its 420dp box (`:455-468`); `transcript-placement-and-streaming`
  moves all 2D gestures to the workspace (G1).
- **No Sequence component.** The 30 catalog components contain none; cvr D2
  says timelines are drawn with Table or Diagram.
- **Canvas page.** `web/canvas` bundles `@xyflow/react` 12.12.1 and React
  19.3.1 into `assets/canvas/canvas.js`. dagre, elkjs, vega and vega-lite are
  absent. The page CSP is `script-src 'self'`, `connect-src 'none'`, Trusted
  Types required (`TrustedHostWebView.kt:526`).
- **Updates.** `ui_render` updates a surface by `name`, not `surface_id`;
  `base_revision` is required only for delegated workers. Revisions are
  stored per surface (last 50). Layout stability therefore keys on
  "previous revision of the same surface", whatever the update key is.

## Goals / Non-Goals

**Goals:** honest quantitative visuals enforced by schema; a table when a
chart cannot carry the data; diagrams that do not reshuffle; walkthroughs
without extra cards; a Sequence picture for time-ordered flows; a place for
graphs over 40 nodes and for real statistical views.

**Non-goals:** a native grammar of graphics; network-simplex layering,
Brandes–Köpf coordinates, orthogonal routing or nested clusters in Dart;
model-written chart code; changing the escalation rules (C1) or inline
placement and posters (C2).

## Decisions

### C3-D1. One catalog bump, v1 → v1.1, additive

The new catalog id ends `hermes/v1.1/catalog.json`. Both JSON copies change
in one task pair and stay byte-identical (a test in each repo compares a
recorded hash). v1.1 adds fields and one component; it removes and renames
nothing.

The app advertises both ids and renders v1 and v1.1 payloads with the same
v1.1 renderer (the renderer's catalog check accepts either id). The gateway
validates each write against the catalog both sides share; a viewer that
advertises v1.1 gets v1.1 validation. *Alternative rejected:* keeping the v1
id and changing its schema in place, which would make stored v1 surfaces
fail validation when re-read or repaired.

### C3-D2. Honesty fields, enforced on new writes only

- `provenance`: `measured` | `estimated` | `illustrative`. Required on
  `Chart`, `Metric`, `Sparkline` in v1.1.
- `unit`: short non-empty string (≤ 24 chars), required. Counts use
  `"count"`, ratios `"ratio"` or `"%"`, so there is one rule with no empty
  case.
- `as_of`: required. An ISO 8601 timestamp, or a short label for
  non-temporal data (`"model, 2026-12"`, ≤ 40 chars). The renderer formats a
  timestamp in the device's locale and time zone.
- `interval` (Chart only, optional): per point `{lo, hi}`; or per series
  `level` (e.g. `0.9`) with per-point bounds. Not allowed when
  `provenance` is `illustrative` (an illustration has no measured spread).
- Per series, `provenance` may be overridden, so one chart can show measured
  history and an estimated forecast.

The gateway refuses a v1.1 write without these fields and returns the
reason as the tool result, the same path as a missing `fallback_text`
(genUI D5). Stored surfaces written under v1 are never rejected: they render
as today, with the footer chip reading "Source not stated". *Rejected:*
back-filling provenance on stored surfaces (we cannot know it) and refusing
to render v1 charts (history would break).

### C3-D3. Drawing estimates

Measured series: solid stroke, as today. Estimated and illustrative series:
dashed stroke (on: 6dp, off: 4dp; deviation, see conformance), legend entry
suffixed "estimate" / "illustration". Intervals: a filled band between
`lo` and `hi` at the series colour, 20% opacity, drawn under the line
(its edges stroked and its bounds spoken since hmy-b9hc.3.9; see the
conformance check). A
footer chip under every quantitative component reads `unit · as_of` and, for
non-measured data, the provenance word. The screen-reader summary appends
"estimated" or "illustrative" and the interval level.

### C3-D4. Fail closed to a table

When a chart's data cannot be drawn by its `kind` (mixed x types on a line,
a pie with more than 12 slices, non-numeric y, more than the point cap) or
the draw throws, the renderer draws a `Table` built from the same series
(columns: x, then one per series; rows capped at the Table limit of 200)
with a one-line note "Shown as a table: <reason>". The summary sentence
stays the screen-reader text. If the data cannot form a table either, the
summary alone shows, as today. The gateway runs the same shape checks and
refuses obviously unfit charts at write time, so the client path is a
backstop.

### C3-D5. Diagram layout stability

`layoutHermesDiagram` takes an optional previous layout (layer and order per
node id) from the previous revision of the same surface, kept in the
surface controller beside the local state store. With a previous layout:

1. Existing nodes keep their layer and their relative order in that layer.
   A node whose new edges would force a lower layer keeps its layer if it
   can without a forward edge pointing upward; otherwise it moves and is
   counted as moved.
2. New nodes get a layer from longest path over the kept layers, and an
   order slot by barycenter of their neighbours.
3. Crossing-reduction sweeps run over new nodes only.
4. Removed nodes leave a gap that is closed by shifting, which does not
   count as reordering.

A full re-layout happens only when the owner asks ("tidy up") or when kept
positions would exceed the 40-node or layer bounds. The acceptance test:
adding one node to a 20-node graph moves zero existing nodes (no layer or
relative order change). Back-edges in cycles are drawn as return arcs and
are ignored for layering, as today.

### C3-D6. Frames

`frames: [{highlight: [ids], note}]`, at most 12 frames, `note` ≤ 160 chars,
ids must exist (checked in `catalog_checks` on both sides). Highlight dims
non-highlighted nodes or messages and outlines the highlighted ones. A
stepper under the component shows "2 / 5", previous and next, and the note.
No autoplay. Under reduced motion, and for screen readers, the frames are
also available as a numbered list of notes. A frame is local view state
(genUI "Controls work locally"); stepping never sends a turn. Frames add
about 30–60 bytes per frame to an existing payload.

### C3-D7. Sequence

`Sequence`: `actors` (2–8, `{id, label}`), `messages` (1–40,
`{from, to, label, kind: sync|async|reply|self}`), optional `frames`,
required `summary`. Caps are proposed and may change after the first golden
review. Layout is a grid: actors as columns with lifelines, messages as rows
in order; `self` draws a loop on one lifeline; `async` uses an open
arrowhead, `reply` a dashed line. Message labels clamp to two lines inline,
full text in the expanded view. On a phone under 600dp with more than 4
actors, the inline card shows the first 4 columns and a "N more actors"
hint; the expanded view shows all columns with horizontal scroll (a 1-axis
gesture, allowed by G2).

### C3-D8. Spillover over 40 nodes

Native inline drawing keeps its 40-node budget. In v1.1 the Diagram schema
accepts up to 200 nodes, 400 edges and 10 groups; the payload shape does not
change. The app draws a Diagram of 40 nodes or fewer natively. Above 40 it
shows a poster card ("92 nodes · Open in canvas") with the summary, and
"Open in canvas" creates a canvas through `ui.canvas.create` (wire contract
C4a) with one element per node and edge, linked to the diagram's surface.
Opening it again reuses that canvas. The bundled
page lays them out with `@dagrejs/dagre` (MIT) the first time, then stores
the positions as canvas bounds; from then on they are ordinary canvas
elements the owner can move. elkjs (EPL-2.0) is added only if compound
graphs prove necessary, after a licence note in this file. The model never
sees or writes coordinates on either path.

*Canvas limits (hmy-b9hc.3.8).* A canvas holds 500 elements and 256 KiB
(`web/canvas/CONTRACT.md` section 1; the gateway's `CANVAS_MAX_ELEMENTS`
is one fixed limit for every canvas), but a diagram can need 610 (200
nodes, 10 groups, 400 edges). The cap is not raised for linked diagrams:
that would be a gateway change, and the page refuses an `init` over 500
elements anyway. The app keeps every group and node and adds edges in the
diagram's order while they fit under 500 elements and 16 KiB below the
byte limit (room for the layout's positions and the owner's first edits).
The poster says how many connections are left out ("101 connections don't
fit in the canvas and are left out."), before the owner opens the canvas.
*Rejected:* a note on the canvas, which takes an element slot and which
the owner can delete.

*Finishing an interrupted fill (hmy-b9hc.3.8).* A fill takes up to three
`ui.canvas.apply` batches of 200 operations; each is atomic, but the
sequence is not. When a fill takes more than one batch, its first element
carries `data.hermes_fill: "pending"` and the last batch removes it. On
the next open, a canvas that is empty, or holds that mark, is filled: a
batch with any of its elements present was applied and is skipped (so
what the owner deleted meanwhile is not put back), the others are sent,
without edges or parents that point at deleted elements. A canvas with
elements and no mark is the owner's and is left alone. Request ids carry
the base revision (`<link>_fill_<revision>`), so a resumed batch is a new
request and a retried one is answered once.

### C3-D9. Vega-Lite in the trusted page

A `vega_lite` spec (data inlined, no URLs; `provenance`, `unit`, `as_of`
required in a Hermes wrapper) is drawn by bundled `vega`, `vega-lite` and
`vega-interpreter` (BSD-3) in the trusted host page, so expressions run
without `eval` under `script-src 'self'`. It is a T1 surface: inline it is a
static preview (C2, W1), live with cross-filter and brushing only in the
workspace. The gateway checks the spec against the Vega-Lite JSON schema and
rejects `data.url`, `usermeta` scripts and `signals` with `on` handlers that
reach outside the view. *Rejected:* a native Vega-like grammar in Dart.

### C3-D9a. How a Vega-Lite view reaches the app (owner decision 2026-12-07)

The owner chose to ship Vega-Lite in 1.0. A Vega-Lite view is its own
surface renderer, `vega_lite`, at trust tier T1, delivered by the existing
`ui_render` tool (no new tool): the model passes the Hermes wrapper
`{provenance, unit, as_of, spec}` as a `vega_lite` payload, the gateway checks
it with `ui_surfaces/vega_lite.py`, stores it like any surface and sends the
envelope `{renderer: "vega_lite", payload: <wrapper>, title, fallback_text,
size_hint}`. The renderer is offered only to viewers that advertise
`vega_lite` (versions `["5"]`, the Vega-Lite major) and never on a local
model. The inline card is a static poster captured on the device by the
same off-screen T1 capture the HTML artifacts use (no gateway-side
browser); tapping it opens the live view in the workspace (C2, W1). A viewer
without `vega_lite` gets the fallback text, and a Chart the catalog can draw
remains the first choice for simple series (guidance, C3-D10).

### C3-D9b. The Hermes Vega-Lite theme (owner decision 2026-12-08)

By default a Vega-Lite view looks like a native catalog `Chart`. The app
builds a Vega-Lite `config` from its own theme
(`lib/core/surfaces/vega_lite/vega_lite_theme.dart`) and sends it with every
render, poster and live; the page compiles with it as the base config, so
the model's own `config` and explicit encoding colours merge on top (the
user asked for a specific look). What it maps:

- Series: the catalog chart's palette in its order (`hermesSeriesColors`:
  primary, tertiary, success, warning, secondary, danger), then the same
  six mixed toward the surface, as a pie's slices: twelve category colours.
  Ramps go from `surfaceContainerHighest` to the first series colour.
- Text: axis labels and titles in `labelSmall` `onSurfaceVariant`, legend
  and facet labels in `labelMedium` `onSurface`, titles in `titleSmall`
  `onSurface`.
- Lines: gridlines and domain in `outlineVariant`, horizontal gridlines
  only, no ticks, no frame; 2dp lines, filled points, bars with 3dp top
  corners; the legend below in square swatches.
- Background: the card's surface (`surfaceContainerLow`).

Light, dark and pure black and every seed give their own config; a theme
change draws the live view again once the theme transition settles (300
ms), and the poster is captured again under the new theme's key.

*Deviations.* The page has no web fonts (its policy loads none), so text is
the platform's sans serif at the chart's sizes, not Google Sans Flex. A
line chart's legend swatch is Vega-Lite's stroked square, not the native
filled one, and a legend keeps its title. Vega-Lite starts a quantitative
line scale at zero where the native chart pads the data range. Category
colours seven to twelve are below 3:1 on the light card (recorded, not
held; a view with that many categories is read through its legend too).
Contrast is measured in `test/vega_lite/vega_lite_contrast_test.dart`
across the six variants: text 8.4:1 or more, series one to six 4.5:1 or
more on light and 9.8:1 or more on dark.

### C3-D10. Guidance

Two blocks are appended to the `ui_surfaces` prompt section, selected only
when `ui_render` is present (as today, by tool name): "Honest numbers" and
"Diagrams, sequences and walkthroughs", worded as in the blueprint's
guidance delta. Escalation (C1) and prototyping (C4) are not in this change.

## Payload and budget impact

- Honesty fields: about 60–120 bytes per quantitative component.
- Frames: about 30–60 bytes per frame; a 5-step walkthrough ≈ 250 bytes.
- Sequence with 6 actors and 20 messages: about 2 KB.
- Spillover diagrams up to 200 nodes: about 20 KB, under the 256 KiB cap
  (genUI D7).
- App bundle: dagre ≈ 40 KB minified; vega + vega-lite + vega-interpreter ≈
  900 KB minified. Vega is loaded only when a Vega-Lite surface opens.

## Migration

Stored v1 surfaces render unchanged plus the "Source not stated" chip.
Fixtures under `test/` and the gateway's fixtures gain v1.1 copies; v1
fixtures stay to prove old payloads still render. The gateway enforces the
new fields only for viewers that advertise v1.1.

## Risks / Trade-offs

- Models may fill `provenance: measured` by reflex. Mitigation: guidance
  says when each value applies; inspector shows it; it is still better than
  no field.
- Stability can leave a worse layout than a fresh one after many edits.
  Mitigation: "tidy up" re-layout on request, and a crossing count in
  debug builds.
- Vega bundle size. Mitigation: lazy load, measured in Step 0 budgets (W6).

## Material Expressive conformance

Components and tokens used (cited against
`openspec/specs/material-expressive-design` or, until archived,
`changes/material-expressive-default/specs/material-expressive-design`):

| Element | Component / token | Source |
|---|---|---|
| Footer chip | M3 assist `Chip`, non-interactive; `labelSmall`; `onSurfaceVariant` on `surfaceContainerHigh`; `HermesRadius` full | M3 Chips spec; Compose `AssistChip` |
| Estimate legend suffix | `labelSmall`, `onSurfaceVariant` | M3 type scale |
| Interval band | series colour role at 20% opacity | M3 colour roles (state layer opacities) |
| Frame stepper | standard `IconButton` ×2 (48dp targets), counter `labelMedium`, note `bodySmall` | M3 Icon buttons |
| Highlight | `primary` outline, `primaryContainer` fill; others at 38% opacity | M3 disabled-content opacity |
| Highlight change | `HermesSprings` effects spring (opacity, colour) | material-expressive-design "Spring motion" |
| Sequence | lifelines `outlineVariant`; actor header `titleSmall` on `surfaceContainer`; labels `bodySmall` | M3 type scale, colour roles |
| Spillover poster | filled `Card`, `FilledTonalButton` "Open in canvas" | M3 Cards, Buttons |
| Table fallback | existing catalog `Table` | genUI D11 |

Reduced motion: frame and highlight changes apply at once; frames are also a
numbered list. Accessibility floors: targets ≥ 48dp; chip text contrast
checked in light, dark and dynamic colour.

Deviations:

- **Dashed stroke 6dp on / 4dp off.** M3 has no dashed-line token. Chosen to
  stay legible at 2dp stroke on a 360dp-wide chart; recorded as a deviation.
- **20% band opacity.** No M3 token for chart bands; chosen near the
  hover/focus state-layer range so the line stays readable over it.

### Conformance check of the build (2026-12-07, hmy-b9hc.3.7)

Checked against `material-expressive-design` (in
`openspec/changes/material-expressive-default/specs/`) before any device
build: the source chip and the legend suffix, dashed estimates and interval
bands, the walkthrough stepper and its highlight, the Sequence, the Diagram
poster (with its "connections left out" line and "Open in canvas"), and the
fail-closed Table. Vega-Lite (task 7.4) is not built yet and is not
checked. Where the build differs from the planned table above, this table is
what ships. "Theme" is `hermesTheme`; spacing is `HermesSpacing` (4dp grid).

| Element | As built | Source or deviation |
|---|---|---|
| Source chip (Chart, Metric, Sparkline) | decorated box, `surfaceContainerHigh` fill, fully rounded (`HermesRadius.xxl`), 12dp sides, 6dp top and bottom (28dp tall at 100% text), `labelSmall` in `onSurfaceVariant`; wraps in a narrow tile; out of semantics (the component's label reads it); 8dp above it | Colour, type and corner as planned. **Deviation**: it is not the M3 assist chip (32dp, 8dp corners, `labelLarge`, 1dp outline). Reason: a status label that does nothing when tapped; the full corner and smaller type keep it from reading as one of the app's tappable chips (theme `chipTheme`, 8dp), and a `Chip` cuts its text off in a narrow Metric tile. The 6dp has no M3 source. On a Metric tile (`surfaceContainerHighest`) the chip's fill barely shows; its text is measured below. |
| Legend estimate suffix | name `labelMedium`, then " estimate" / " illustration" in `labelSmall`, `onSurfaceVariant` | M3 type scale, as planned. The swatch (10dp, 3dp corners) is catalog v1's, unchanged. |
| Estimated series, line | series colour, 2dp stroke (catalog v1's), dashed 6dp on / 4dp off | **Deviation** (planned): M3 has no dashed-line token. Series colours are scheme roles and `HermesTokens` (`hermesSeriesColors`). |
| Estimated series, scatter | a ring: 3.25dp radius, 1.5dp stroke in the series colour, no fill (a measured dot is 4dp, filled) | **Deviation**: no M3 source; the scatter form of a dashed line, the same outer size as a dot. |
| Estimated series, bar | the series colour at 20% with a 1.5dp dashed outline (6/4) in the series colour | **Deviation**: no M3 source; the outline carries the bar's extent (measured below). |
| Interval band | series colour at 20% over the card, under the line; its low and high edges stroked 1dp in the series colour; each point's bounds spoken ("4 55 (interval 51 to 59)") | **Deviation** (planned): no M3 token for the fill or the 1dp edge. The fill alone measured 1.29–1.60:1, under the 3:1 floor for a needed graphic; the edges now carry the extent at 4.54:1 or more. **Changed by hmy-b9hc.3.9, for owner review** (see below). |
| Walkthrough stepper | two standard `IconButton`s (48dp target, 24dp chevrons, theme colours; disabled at the ends), position `labelMedium` in `onSurface` (live region: position and note), note `bodySmall` in `onSurfaceVariant` inset 12dp so it lines up with the chevron glyph ((48 − 24) / 2); 8dp above; arrow keys step | M3 standard icon button defaults, M3 type scale; as planned. Its height is the tallest note's, so a step does not move the card. |
| Numbered list (reduced motion, screen reader) | header `labelMedium` `onSurfaceVariant` (semantic header); items `bodySmall`, the shown one `onSurface` w600 and selected, the others `onSurfaceVariant`; padding 12/8/12/4dp | M3 type scale, colour roles. **Deviation**: 2dp between items, no M3 source (keeps 12 notes short). |
| Highlight | `primaryContainer` fill, `onPrimaryContainer` text, `primary` outline (Diagram node border 1.5dp grows to 2dp; Sequence 1.5dp drawn over the part), highlighted arrows and edges `primary`; the rest at 38% opacity | Roles as planned; 38% is M3's disabled-content opacity. **Deviation**: outline widths have no M3 source (the lifeline and arrow stroke). **Deviation**: dimmed text measures 2.19–2.99:1, under 4.5:1, on purpose: the frame's point is what is highlighted; each dimmed part is at full contrast in the frames that show it, in the expanded view, in the numbered list and in the screen-reader summary. |
| Highlight change | effects spring `HermesSprings.effectsDefault` on the highlight amount; at once under reduced motion; no autoplay | material-expressive-design "Spring motion" and "Motion can be interrupted and reduced" (it turns from its current value). |
| Sequence headers | `surfaceContainer` boxes, 8dp corners (`HermesRadius.sm`, M3 small), `titleSmall` in `onSurface`, two lines inline, wrapping only between words; a heading with a word wider than its column is one ellipsized line ("Paymen…" at 412dp), the full name in the actors' semantics, and the expand control shows | As planned. **Fixed by hmy-b9hc.3.11**: "Payments" broke mid-word to "Payment / s" at 412dp. |
| Sequence messages | labels `bodySmall` in `onSurface` on the card's colour (so a lifeline does not cross the text), two lines inline, all in the expanded view; arrows 1.5dp in `onSurfaceVariant`, `sync` filled head, `async` open head, `reply` dashed 6/4, `self` a loop; lifelines 1.5dp in `outlineVariant` | Roles and type as planned. Lifelines are structure (M3: `outlineVariant` for decorative lines); arrows carry the meaning and meet 3:1. **Deviation**: row geometry (40dp one-line row, sized to the gateway's table-row `size_hint`; 10dp/4dp header padding; 2dp insets; 28dp hidden-actor gutter; 120dp expanded column; 16dp loop; 8dp arrowhead; 1.5dp strokes) has no M3 source; marked in `hermes_sequence.dart`. |
| Sequence inline limit and expand | "N more actors" `bodySmall` `onSurfaceVariant`; `IconButton.filledTonal` (48dp) opens `Dialog.fullscreen` with `AppBar` and `CloseButton`, 16dp margins, scroll one axis at a time | M3 filled tonal icon button; 16dp: M3 compact window margin. **Fixed by hmy-b9hc.3.10**: the dialog opened with Flutter's default route fade (fixed duration); it now fades in and out on the effects spring `HermesSprings.effectsDefault` (`showSpringDialog`, `lib/core/expressive/spring_route.dart`), turning back from its current value and velocity if closed while opening, and opens and closes at once under reduced motion (`reducedMotionRouteStyle`). The Diagram's expanded view (catalog v1) uses the same route. Opacity only, so no spatial spring. |
| Diagram poster | `Card.filled` in `surfaceContainerHighest`, 20dp corners (theme, `HermesRadius.card`), 16dp padding; 24dp `account_tree_outlined` in `onSurfaceVariant`, 8dp gap, "92 nodes" `titleMedium`; summary `bodyMedium`, 3 lines inline; 8dp gaps | M3 filled card (`FilledCardTokens.ContainerColor`); 16dp: M3 card padding; 20dp: M3 Expressive large-increased (cards). **Fixed**: the card took the theme's card colour (`surfaceContainerLow`), the same as the surface card around it, so it had no visible edge; it now sets the filled card's own colour. |
| Connections left out | "101 connections don't fit in the canvas and are left out." `bodySmall` in `onSurfaceVariant`, 8dp above | M3 type scale, colour roles. |
| Open in canvas | `FilledButton.tonalIcon` with `open_in_new`, 16dp above; theme button (40dp tall, 24dp sides, stadium, 48dp target); disabled while opening and in an inert card; where canvases are not served, disabled with the reason in `bodySmall` `onSurfaceVariant` 4dp below; a failure is an app notice | M3 filled tonal button, as planned. |
| Fail-closed Table | the catalog `Table` (genUI D11) with its caption "Shown as a table: …" in `labelMedium` `onSurfaceVariant`, 6dp above (the Table's own caption, unchanged); then the source chip; the summary alone (`bodyMedium`) when no table forms | Existing component, as planned. |

**Fixed in this check:** the poster's card colour (above); the Sequence's
highlight corner used a spacing token as a radius (`HermesSpacing.xs`) and
now uses `HermesRadius.xs`, the M3 extra-small corner (4dp, same pixels);
the poster's literal gaps are now `HermesSpacing` tokens (same pixels);
deviation comments added where missing (chip, band, dimmed opacity,
highlight outlines).

Text and graphics contrast (`test/catalog_v1_1_contrast_test.dart`, the
golden matrix): every text and icon in each part, measured as rendered
against what is painted under it, through every fill and Opacity. Disabled
buttons are exempt. Lowest ratio per part:

| Part | Light (blue / gold) | Dark and black (blue / gold) | Floor |
|---|---|---|---|
| Source chip (chart, Metric, Sparkline, "Source not stated") | 7.56 / 7.63 | 8.43 / 8.46 | 4.5 meets |
| Chart text (axes, legend, estimate suffix) | 8.41 / 8.50 | 10.10 / 10.12 | 4.5 meets |
| Table fallback (cells, caption) | 8.41 / 8.50 | 10.10 / 10.12 | 4.5 meets |
| Stepper (position, note) | 8.41 / 8.50 | 10.10 / 10.12 | 4.5 meets |
| Stepper chevrons | 8.41 / 8.50 | 10.10 / 10.12 | 3 meets |
| Numbered list | 8.41 / 8.50 | 10.10 / 10.12 | 4.5 meets |
| Highlighted parts (Diagram nodes, Sequence) | 7.22 / 7.21 | 7.22 / 7.21 | 4.5 meets |
| Dimmed parts, Diagram / Sequence | 2.20 / 2.19 · 2.28 / 2.28 | 2.71 / 2.71 · 2.99 / 2.98 | 4.5 deviation |
| Sequence text (headers, labels, hint) | 8.41 / 8.50 | 10.10 / 10.12 | 4.5 meets |
| Sequence expand icon | 7.20 / 7.21 | 7.20 / 7.21 | 3 meets |
| Poster text (title, summary, left-out line, button, reason) | 7.20 / 7.21 | 7.20 / 7.21 | 4.5 meets |
| Poster icons | 7.20 / 7.21 | 7.20 / 7.21 | 3 meets |
| Series strokes (all six colours; dashes, rings, outlines) | 4.54 / 4.56 | 9.82 / 9.83 | 3 meets |
| Interval band edges (series colour, as drawn) | 4.54 / 4.57 | 9.82 / 9.83 | 3 meets |
| Interval band, estimated bar fill (20%) | 1.31 / 1.29 | 1.53 / 1.57 | 3 not needed (edges and outline carry it) |
| Sequence arrows / highlight outline | 8.41 / 8.50 · 5.84 / 5.86 | 10.10 / 10.12 · 10.07 / 10.09 | 3 meets |
| Dimmed arrows | 1.92 / 1.93 | 2.58 / 2.58 | 3 deviation |
| Lifelines (`outlineVariant`) | 1.54 / 1.54 | 1.85 / 1.83 | decorative |
| Poster card edge (`surfaceContainerHighest` on the card) | 1.17 / 1.17 | 1.40 / 1.38 | none (a container) |

The estimated bar's outline is its series stroke (meets); its 20% fill is
not needed to read it.

**Diagram expand control (hmy-b9hc.3.11).** The scaled-to-fit Diagram's
`IconButton.filledTonal` floated over the drawing's top end corner (as the
media card's does over a preview) and covered the walkthrough's "Model"
node at 412dp. It now has its own row under the drawing, at the end, 8dp
below it, as the Sequence's expand control does; the drawing keeps the
card's full width and scale.

**Interval band decision (hmy-b9hc.3.9, 2026-12-07). For owner review.**
The orchestrator chose both remedies the conformance check offered, so
the owner can confirm or narrow it:

- The band keeps its 20% translucent fill and gains a 1dp stroke along its
  low and high edges in the series colour (`_HermesChart.bandEdgeWidth`).
  The series colours are the ones the series lines use, which meet 3:1
  against the card in light, dark and black with the blue seed and Hermes
  gold (lowest 4.54:1, light; 9.82:1, dark and black). The edge is thinner
  than the series' own 2dp line so the line still reads first. The fill is
  now a tint between two needed edges, not the only mark of the extent.
- The screen-reader summary speaks each point's bounds after its value:
  "Forecast (estimated, 90% interval): 3 51, 4 55 (interval 51 to 59), …".
  A zero-width interval (low equals high) adds nothing to the value and is
  not read. New string `surface_a11y_interval_bounds` in every catalogue.
- Checked by `test/catalog_v1_1_contrast_test.dart` (every series colour
  as an edge, and the edges as the chart draws them, across the matrix)
  and `test/surface_provenance_test.dart` (the edges and the spoken
  bounds). Goldens `chart_provenance_forecast_*` updated to show the
  edges.
