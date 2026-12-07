# Design

## Context

This change applies blueprint bead bd-03 of the Intelligent UI master
guide, using the rule text of Report 3 §05 (G1–G5, streaming, state
ownership, W1–W6). Decision numbers in this file (P1, P2, …) are local to
this change. Decisions of the archived generative-UI change are cited as
"genUI D7" and so on.

What the code does today (`spec-backfill`, app 2.1.31-you.94):

- `HtmlArtifactPreview` (`lib/core/widgets/html_artifact_preview.dart:31`)
  returns a `WebViewWidget`. `MediaArtifactCard` mounts it inline, with no
  tap, once the message is final and the file is at most 5 MiB. There is
  no cap: one live WebView per built HTML card, bounded only by list
  recycling. The injected CSP (`lib/core/utils/html_artifact_preview.dart:45-54`)
  allows `https:` for script, style, images, fonts and connect.
- Canvases already show a native `CanvasPreview` in the transcript, with
  no WebView. The trusted host (`TrustedHostWebView.kt`) runs only in the
  workspace.
- The inline Diagram pans through `InteractiveViewer(scaleEnabled: false)`
  when it is larger than its 420dp box (`hermes_diagram.dart:455-468`).
- The app keeps a surface's last measured height as `minHeight` while it
  reloads (`chat_surfaces_binding.dart`). Nothing is reserved before the
  first render. The gateway sends no size information.
- The chat is a forward, non-reversed `ListView.builder`
  (`chat_screen.dart:8442`).
- The workspace host keeps a `contentKey` `GlobalKey`
  (`surface_workspace.dart:51-62`), so its content already survives the
  840dp switch. No `RestorationScope` or `restorationId` exists in `lib/`.
  Nothing handles `onTrimMemory`; on background the app only flushes
  surface state and the draft.
- `androidx.webkit:webkit:1.15.0` (`android/app/build.gradle.kts:115`).
  `startUpWebView` is not used.
- Local surface edits are already stored per surface
  (`surface_local_state_store.dart`).

## Goals / Non-Goals

Goals:

- Zero live WebViews in an idle chat list, and a closed network for model
  HTML.
- Zero reader displacement while a surface streams above the reader.
- No gesture trap in the chat list.
- The workspace survives fold, unfold, background and memory pressure,
  losing only time.

Non-goals:

- New renderers or catalog components (`hermes-catalog-v1-1`, `mock-studio`).
- Trust-tier definitions (`surface-guardrails-and-baseline`).
- The scroll-to-bottom button itself (bead `hmy-cf2g`).
- MCP App views (`mcp-apps-host`).

## Decisions

### P1. Posters are captured on the phone, once, offscreen

Report 3 W1 allows a poster "rendered on the Mac, or captured once on
first expand". `MEDIA:` HTML often never passes through a gateway step
that could render it, and the Mac poster worker belongs to `mock-studio`.
So the app captures the poster itself:

- One offscreen WebView, created only when a final, size-capped HTML card
  without a cached poster becomes visible.
- Same sandbox settings and CSP as the live view.
- Drawn at the inline poster size (9:8, the existing cap), after the page
  finishes loading plus two frames, with a 3 s timeout.
- The bitmap is saved as PNG in the app cache, keyed by
  `sha256(bytes) + width bucket + appearance`.
- The WebView is destroyed at once. Captures run one at a time from a
  queue.
- A failed or timed-out capture shows the plain file card. Expanding
  still opens the live view.

The poster is a derived cache. Clearing it costs only another capture.

### P2. One live HTML view, only when expanded

The existing fullscreen viewer becomes the only live host for an HTML
artifact. Opening a second closes the first. It is destroyed on close,
Back, background and trim memory.

### P3. A closed network for model HTML

The CSP drops every network scheme: `connect-src 'none'`, no `https:`
script, style, image or font source. Inline script stays allowed, because
T2 content is model-written HTML and simulations need it. Open Design
artifacts already have to be standalone (`design_artifact_export` refuses
external references), so this breaks nothing that is valid today. A
document-start script removes the WebRTC constructors, as the trusted host
does.

### P4. `size_hint` is structural, not pixels

Pixel heights from the gateway would be wrong at another width or text
scale. The gateway sends what it knows exactly, once the surface's
component message is complete (genUI D7 already applies whole messages
only):

```json
"size_hint": {
  "v": 1,
  "blocks": [
    {"kind": "text", "lines": 1},
    {"kind": "rows", "count": 5},
    {"kind": "chart", "aspect": 1.6}
  ]
}
```

Kinds are `text`, `rows`, `chart`, `diagram`, `table`, `control` and
`media`. The app turns blocks into a height with its own type scale and
the column width, and reserves that height with skeletons. An unknown
kind is ignored. A missing hint means today's behaviour. Computing the
hint lives in `ui_surfaces/` beside the envelope; the field is documented
in `docs/ui-surfaces.md` §2.

### P5. Coalesce, clamp and key

- Surface events are queued and applied in one post-frame callback.
- Row text that arrives while streaming is clamped to one line inline.
- Each surface sits under `ValueKey(surface_id)`.

### P6. Anchor the reader

Stick to the bottom only when the reader is at the bottom. Otherwise
anchor on the item being read. The preferred mechanism is a
`CustomScrollView` whose `center` is the newest item, so growth above
extends upward. If that conflicts with existing list code, an equivalent
that keeps the first visible item's offset after layout is acceptable.
The requirement is the measured outcome (zero displacement), not the
widget.

### P7. Workspace: keep the slot, then make reload cheap

The existing `contentKey` stays. A test proves the platform view element
survives the 840dp switch. `MainActivity` forwards `onTrimMemory` at
`TRIM_MEMORY_UI_HIDDEN` and above, and the app destroys workspace
WebViews on that and on `AppLifecycleState.paused`. Reload takes the
document from the gateway and the viewport and selection from the
controller.

### P8. Restoration holds view state only

`RestorationScope` and `restorationId`s hold the scroll anchor, the
expanded surface id and the displayed revision referent (from
`contextual-visual-replies`). Documents never go into restoration data.

### P9. One warm T1 host, separate profiles

The T1 host page routes by renderer (canvas, mock, Vega-Lite). There is
no long-lived warm instance (owner decision 2026-12-07): when a T1
workspace closes, its host page stays alive for a 60-second grace, so
closing and reopening within a minute shows the page at once (about
0.7 s saved per reopen on the test tablet, for about 65 MB held during
the grace). After the grace it is destroyed. Backgrounding or trim memory
(W5) destroys it at once, grace or not. T2 previews use their own WebView. T3 always gets a
fresh instance. Where `WebViewFeature.MULTI_PROFILE` is supported, each
tier has its own profile. The delete-on-load-and-teardown step stays.

### P10. G3 is enforced in debug builds

`TrustedHostView` asserts in debug that no `Scrollable` is an ancestor.

## Material Expressive conformance

Source: `openspec/specs/material-expressive-design` (pending in
`material-expressive-default`), `lib/core/theme/hermes_theme.dart`,
`lib/core/expressive/`.

| Element | Component and tokens | Deviation |
|---|---|---|
| Poster card | Existing chromeless surface, shape `extraLarge` (24dp), `surfaceContainerHigh` while loading | None |
| Expand button | Existing floating `IconButton.filledTonal`, 48dp target | None |
| Skeletons | Shapes matching the component (`medium` 12dp rows, `large` 16dp charts), colour `surfaceContainerHighest`, no shimmer | M3 Expressive has no skeleton component; static placeholders are used so reduced motion needs no special case |
| Capture in progress | `lib/core/expressive/loading.dart` loading indicator, centred on the reserved poster space | None |
| Skeleton to content, poster to live | `HermesSprings.effect` (effects default spring) | None |
| Expand transition | `HermesSprings.spatial` | None |
| One-line clamp | `TextOverflow.ellipsis`, type scale unchanged | None |
| Reduced motion | All transitions instant | None |

## Risks / Trade-offs

- **Scroll work overlaps two open beads.** `hmy-cf2g` (in progress)
  changes when the chat jumps to the bottom and adds a scroll-to-bottom
  button. `hmy-lt7.20` reports the transcript drifting about 190px after a
  card turn. This change's anchoring requirement covers both behaviours.
  Its apply must start from `hmy-cf2g`'s merged result, keep its button,
  and add a regression test for `hmy-lt7.20` rather than replacing either.
- **Poster capture cost.** Each capture briefly creates a WebView. The
  queue keeps it to one at a time, only for visible cards, and only once
  per document, width bucket and appearance.
- **Posters can mislead for animated content.** A poster shows the first
  screen. The expand button stays visible, and posters carry no live
  claim.
- **Residual WebRTC and preconnect gap.** genUI D15 found that WebRTC from
  a fresh `about:blank` frame and `<link rel=preconnect>` still reach the
  network. The constructor shim and `frame-src 'none'` reduce, but may not
  close, this for T2. T2 content is the model's own output, so it holds
  nothing the model did not already have. The gap is recorded, not
  accepted silently, and the genUI D15 `knownOpenChannels` test should cover the
  T2 preview too.
- **`startUpWebView` is experimental** in androidx.webkit. The fallback
  is ordinary creation.
- **Gateway and app ship separately.** Both sides treat `size_hint` as
  optional, so either can ship first.

## Migration Plan

App and gateway parts are independent. The poster cache starts empty and
fills on first view. No stored data changes.

## Open Questions

- The exact trim-memory level that destroys workspace WebViews, to be set
  from the Step 0 S0b memory baseline (W6).
