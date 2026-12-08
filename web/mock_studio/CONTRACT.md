# MockStudio page contract

The Studio page draws one mock (openspec `mock-studio`, design MS1, MS4,
MS5, MS7) from the gateway's sanitized node tree and rule list
(hermes-agent `docs/ui-surfaces.md`, "Mock", M2). It is built into
`assets/mock_studio/` by `./build.sh` and serves two hosts:

- **The app**: `TrustedHostView` loads `mock_studio/index.html` under the
  trusted host's response CSP, with the bridge object `hermesCanvasHost`.
- **The gateway's poster worker**: headless Chromium loads `poster.html`
  from a copy of the bundle at `ui_surfaces/mock_studio_bundle/`, with a
  `poster-data.js` beside it that sets `window.HERMES_MOCK_POSTER =
  {tree, rules, pack, state, width_class}` (optional `theme`, default
  light). The page sets `data-poster="ready"` on `<html>` when drawn, or
  `"error"`. `packs/manifest.json` gives each pack's `file`, `version`,
  `label` and `floor`.

## Drawing

The tree is built with element and SVG element APIs in a closed shadow
root; text with text nodes. Attributes and elements are checked again
against the gateway's allowlists (`src/tree.ts`). Rules go into one
constructed `CSSStyleSheet` adopted by the shadow root, selector by
`insertRule`, declarations by `style.setProperty`; where that is refused,
per-element `style.setProperty` (`src/rules.ts`). The pack is a
`<link rel="stylesheet">` inside the shadow root. Nothing reaches a markup
sink; `scripts/check-bundle.mjs` fails the build if one appears.

The screen element is `<mock-screen class="pk-root">` with `data-pack`,
`data-state`, `data-width-class` and `data-theme`. Packs scope every rule
under `:where(.pk-root[data-pack=...])`, so a standalone export
(`<body class="pk-root" data-pack=...>`) styles the same way. When the
mock declares no `data-state="loading"` content, Loading shows the
populated content as skeleton bars (`data-derived-loading`).

Width classes draw at 412, 720 and 1024 CSS px (the poster worker's
sizes), scaled down with `zoom` when the viewport is narrower.

## Artboard

With `artboard {on: true}` the page hides the single view and shows the
mock as frames (design MS8b, `src/artboard.ts`): one per state and pack,
states across, packs down, at most 16, each its own closed shadow root
built as above, at the width class's device size (412 x 892, 720 x 1024,
1024 x 768) and clipped there, captioned from the app's `labels`. The
board opens fitted and zooms from half the fit scale to 200% (pinch,
Ctrl+wheel, double-tap to 100% and back to fit) and pans (drag, wheel). A
drag or pinch never becomes a click. Only frames within the viewport and
half its size around it are built; a new revision empties every frame
and builds the visible ones again. Pins and the outline are drawn per
frame at a fixed screen size. A pin with a `frame` on the board draws
there if that frame shows its part; any other draws once in the first
frame that shows its part. In Comment mode a double-tap on a frame does
not zoom (its first tap picks).

## Bridge messages

Every message is a JSON object with `v: 1`, the page's `channel` and a
`type`; anything else is dropped. Messages about a mock carry its
`surface_id`; the page ignores one for another surface, and the app drops
one from the page for another surface.

App to page:

| type | fields |
|---|---|
| `render` | `surface_id`, `revision` (≥ 1), `tree`, `rules`, `view {pack, state, width_class, theme}`, optional `accent {primary, on_primary, board, on_surface_variant, outline_variant}` (`#rrggbb`), `reduced_motion` |
| `view` | `surface_id`, `pack`, `state`, `width_class`, `theme` |
| `comment_mode` | `surface_id`, `on` |
| `select` | `surface_id`, `mid` or `null` (outline a part chosen from the parts list), optional `frame {state, pack}` (that frame on the artboard) |
| `pins` | `surface_id`, `pins: [{n, mid, status: unsent/open/done, frame?: {state, pack}}]` (≤ 200; a pin with a bad `frame` refuses the message) |
| `artboard` | `surface_id`, `on`; with `on`: `packs` (≤ 4), `states`, `labels {states: {state: text}, packs: {pack: text}}` (each ≤ 64 characters) |

Page to app:

| type | fields |
|---|---|
| `ready` | `engine: "mock_studio"`, `engine_version` |
| `rendered` | `surface_id`, `revision`, `path` (`adopted` or `inline`), `parts: [{mid, label}]` (labelled parts shown in this state, ≤ 400) |
| `pick` | `surface_id`, `mid`, `label` (≤ 200 characters), `box {x, y, w, h}` (CSS px in the viewport), on the artboard `frame {state, pack}`; only in Comment mode |
| `error` | `message`: a short code (`bad_render`, `bad_view`, `tree_refused`, `render_failed`) |

Links and buttons in a mock never navigate or submit. The outline and pins
are drawn in the page's own document, outside the shadow root, in the
app's primary colour.

## Checks

`npx vitest run` (page unit tests), `npx playwright test` (32 page goldens:
both crafted fixtures in every pack at compact and expanded width, light
and dark; 3 artboard goldens, light, dark and black; live-page and
artboard checks under the header CSP, with the 16-frame cost), `node
scripts/check-bundle.mjs`. `node scripts/spike-desktop.mjs` repeats the
task 3.1 spike in desktop Chromium.
