# Vega-Lite page contract

The page that draws a `vega_lite` surface (openspec `hermes-catalog-v1-1`,
C3-D9, C3-D9a, C3-D9b). It is a T1 page: Hermes wrote and bundled it, and
the app hosts it in `TrustedHostWebView` from `assets/vega_lite/`.

## 1. Files and loading

- `index.html`, `vega_lite.css`, `vega_lite.js` (one classic script: the
  bridge, `vega` 5.33.1, `vega-lite` 5.23.0, `vega-interpreter` 1.2.1, all
  BSD-3-Clause, with their d3 dependencies, ISC), and
  `THIRD_PARTY_LICENSES.md`. Built by `./build.sh`; the output is committed.
- Vega is in no other page. This page is loaded only when a Vega-Lite
  surface opens: its live view in the workspace, or its poster capture.
  `scripts/check-bundle.mjs` holds the script to a 1,000,000-byte budget
  (about 810 KB today) and fails if the canvas or MockStudio bundle carries
  Vega.
- The page's meta CSP is the canvas page's; the host adds its response CSP
  (`script-src 'self'`, no `'unsafe-eval'`, `require-trusted-types-for
  'script'`, `trusted-types 'none'`, `connect-src 'none'`).

## 2. No eval, no network

- Expressions run in `vega-interpreter` (`View({expr:
  expressionInterpreter})`, parsed with `{ast: true}`), never through `eval`
  or `Function`. Vega's code still contains `Function(` (d3-dsv's row
  converter, vega-runtime's default code generator); the page never reaches
  the generator, and the policy refuses any call. `e2e/page.spec.ts` draws
  every gateway fixture with no policy violation.
- The view's loader refuses every load. The page refuses a spec with a
  `url` or `href` key outside the inline rows (`remote_data`), or a
  `usermeta` (`outside_view`), before Vega sees it; the gateway already
  refused those.

## 3. Bridge messages

Every message is a JSON string with `v: 1` and the page's `channel` (from
the URL). Anything else is dropped.

Page to app:

| type | fields |
|---|---|
| `ready` | `engine: "vega_lite"`, `engine_version` (the Vega-Lite version) |
| `rendered` | `surface_id`, `revision`, `width`, `height` (the drawn canvas, CSS px) |
| `error` | `message` (a code: `bad_render`, `bad_payload`, `bad_theme`, `missing_provenance`, `invalid_spec`, `remote_data`, `outside_view`, `render_failed`), `surface_id` when known |

App to page:

| type | fields |
|---|---|
| `render` | `surface_id`, `revision`, `mode` (`live` or `poster`), `payload` (the Hermes wrapper `{provenance, unit, as_of, spec}`), `theme` (section 4) |
| `clear` | none: drops the view |

A newer `render` replaces the view; a slower earlier one reports nothing.

## 4. Theme

`theme` is `{dark, config}`. `config` is the Hermes Vega-Lite theme, built
by the app from its theme (`lib/core/surfaces/vega_lite/vega_lite_theme.dart`):
the card's surface as background, the catalog chart's series palette in
order, `onSurfaceVariant` axis text, `outlineVariant` gridlines and domain,
the chart's label sizes. It is the base config of the compile; the spec's
own `config` and explicit colours win over it. `e2e/themes/*.json` are the
six variants as the app builds them (kept in step by
`test/vega_lite/vega_lite_theme_test.dart`).

## 5. Modes

- `poster`: the still the app captures off screen for the transcript. A
  single view (one mark or a layer) fills the viewport (`width` and
  `height` `"container"`, autosize `fit`) unless an axis is discrete; any
  other view keeps its size, is scaled down to fit and is centred. No
  pointer reaches it.
- `live`: the workspace view. A single view takes the page's width; hover,
  brushing and cross-filter work with a mouse or a finger (`touch-action:
  none` on the canvas; a finger's `pointerdown` is preceded by a
  `pointermove` at the same point so Vega knows the item under it).
