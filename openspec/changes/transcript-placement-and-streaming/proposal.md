# Proposal

## Why

The chat list is where most visual replies are seen, and today it breaks
three placement rules that the Intelligent UI blueprint (bd-03) and
Report 3 §05 call out.

- Every final HTML `MEDIA:` card mounts a live `WebViewWidget` inline
  (`lib/core/widgets/html_artifact_preview.dart`), with no cap on how
  many. Each costs a renderer process share and tens of MB. The injected
  CSP still allows `https:` for script and connect, so model-written
  pages can load code and send data out.
- Surfaces grow while they stream. The app reserves only the last
  measured height of a card it has already drawn, and the chat is a
  forward `ListView.builder` (`chat_screen.dart:8442`). When a card above
  the reader grows, the line being read moves down.
- The inline Diagram pans (`InteractiveViewer`, `hermes_diagram.dart`),
  which fights the chat's vertical scroll. Workspace WebViews are not
  torn down on background or low memory, and no view state uses
  `RestorationScope`.

The fixes are rules about where things live, not new renderers.

## What Changes

- **Placement rules (new `surface-placement-rules`).** The gesture rules
  G1–G5 and WebView rules W1–W5 from Report 3 become requirements, with
  a state-ownership rule: the gateway owns documents, the Dart controller
  owns view state, a device store owns unsent local edits, and the
  WebView owns nothing.
- **HTML artifacts show a poster inline.** Each HTML artifact shows a
  static poster in the transcript, captured once by the app in an
  offscreen WebView and cached by content hash. It goes live only when
  expanded. At most one live HTML preview exists at a time. The CSP
  becomes `connect-src 'none'` with no `https:` script or style source,
  and the live view is destroyed on close, background and trim memory.
- **Height is reserved before data arrives.** The gateway sends a
  structural `size_hint` once a surface's components are complete. The
  app reserves that height on the first frame with a skeleton, clamps
  streamed row text to one line, applies arriving events once per frame,
  and keeps each surface under a stable key.
- **The reader's line stays put.** The chat sticks to the bottom only
  when the reader is already there. Otherwise arriving content never
  moves the line being read.
- **Nothing inline takes 2D drags.** The inline Diagram stops panning;
  pan and zoom live in the expanded view. One-axis controls stay inline.
- **The workspace survives posture changes and low memory.** The
  workspace host keeps one tree slot (or a `GlobalKey`) across the 840dp
  switch, so its platform view is reparented, not recreated. It is
  destroyed on background and trim memory and reloads from the gateway
  document and the controller's viewport. `RestorationScope` holds view
  state such as the scroll anchor, the expanded surface and the
  displayed revision.
- **androidx.webkit 1.17.x** with `WebViewCompat.startUpWebView`, started
  when a workspace-capable surface first becomes visible.
- **Carried tasks.** Tasks 6.2 (React Flow by touch on the Fold8) and
  11.7 (surface accessibility tests and reduced motion) move here from
  the archived `generative-ui-and-interactive-artifacts`.

No **BREAKING** changes. A gateway that sends no `size_hint` gets today's
behaviour. An app that ignores `size_hint` keeps working.

## Capabilities

### New Capabilities

- `surface-placement-rules`: gesture rules G1–G5, WebView rules W1–W5,
  and who owns which state.

### Modified Capabilities

- `ui-surfaces`: ADDED "Surfaces carry a structural size hint" and "A new
  revision updates its surface in place". The accepted text is unchanged.
- `native-surface-catalog`: ADDED "Inline surfaces take no two-axis
  gestures", "Streamed row text is clamped to one line inline", "Space for
  arriving parts is reserved and updates are coalesced", "Local edits are
  tied to the revision they were made on" and "View state is restored,
  documents are not".
- `canvas-artifacts`: ADDED "The workspace platform view is moved, not
  recreated" and "The workspace WebView is disposable".
- `chat-artifacts`: "HTML media refs render an inline sandboxed
  preview", "A strict CSP is injected into the served document",
  "Previews mount only for settled, size-capped files", "Preview
  lifecycle follows the ref", "In-bubble preview pane has a minimum
  height (supersedes the 16:10-only sizing)", "The preview offers a
  fullscreen canvas mode", "Opted-in previews follow effective app
  appearance" (poster inline, live only when expanded, closed network).
- `chat-transcript-presentation`: adds "Arriving content never moves the
  line being read".

## Material Expressive components and tokens

- Poster card: the existing chromeless surface, shape `extraLarge`
  (24dp), colour role `surfaceContainerHigh` behind the poster while it
  loads, one floating expand `IconButton.filledTonal` (48dp target).
- Skeletons: rectangles in `surfaceContainerHighest` with the shape of
  the component they stand for (`medium` 12dp for rows, `large` 16dp for
  charts); type scale `bodyMedium` line height sets row height.
- Motion: skeleton to content and poster to live use
  `HermesSprings.effect` (effects default spring); expand uses
  `HermesSprings.spatial`. Reduced motion swaps instantly.

## Impact

- **App** (`hermes-android`): `lib/core/widgets/html_artifact_preview.dart`,
  `lib/core/widgets/media_artifact_card.dart`,
  `lib/core/utils/html_artifact_preview.dart` (CSP), a new poster cache,
  `lib/core/screens/chat_screen.dart` (scroll anchoring, `RestorationScope`),
  `lib/core/surfaces/chat_surfaces_binding.dart` (reservation,
  coalescing, keys), `lib/core/surfaces/surface_wire.dart` (`size_hint`),
  `lib/core/surfaces/a2ui/hermes_diagram.dart` (no inline pan),
  `lib/core/surfaces/workspace/surface_workspace.dart`,
  `android/.../trustedhost/TrustedHostWebView.kt` and
  `MainActivity` (trim memory), `android/app/build.gradle.kts`
  (webkit 1.17.x), l10n catalogues, tests and goldens.
- **Gateway** (`hermes-agent`, cross-repo per genUI D1):
  `ui_surfaces/` (compute `size_hint`), the envelope, and
  `docs/ui-surfaces.md` §2 and §8.
- **Depends on** `surface-guardrails-and-baseline` Step 0 (S0b, the Fold
  WebView startup and memory baseline and the W6 budgets) and its
  `surface-trust-tiers` capability (tier names T1, T2, T3).
- **Coordinates with** bead `hmy-cf2g` (in progress: don't force the chat
  to the bottom, scroll-to-bottom button) and `hmy-lt7.20` (transcript
  drift after a card turn). See design.md.
- **Blueprint mapping:** bd-03.
