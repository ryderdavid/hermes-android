# Tasks

Blueprint bead: bd-03. Depends on `surface-guardrails-and-baseline` Step 0
(S0b: Fold WebView startup and memory baseline, W6 budgets) and its
`surface-trust-tiers` capability. Tags: [app] is `hermes-android`,
[gateway] is `hermes-agent`. Device-only checks carry `needs-device-check`
and stay open until proven on the Fold8.

## 1. Carried from generative-ui-and-interactive-artifacts

Bead: hmy-b9hc.2.1.

- [ ] 1.1 [app] (was genUI 6.2) Load a minimal React Flow page through the
  trusted-host bridge on the Fold8 and confirm drag, connect, pinch zoom
  and pan by touch. Verify with a screen recording saved under
  `docs/mockups/genui/`. Emulator evidence already exists at
  `docs/mockups/genui/evidence/C_touch_6_2_emulator.mp4`.
  `needs-device-check`.
- [x] 1.2 [app] (was genUI 11.7) Add surfaces to
  `test/accessibility_guidelines_test.dart` and honour reduced motion.
  Verify the guideline tests pass and a reduced-motion test shows no
  animation.

## 2. Baseline and WebView start-up (W2)

Bead: hmy-b9hc.2.2.

- [ ] 2.1 Confirm the Step 0 S0b numbers (cold and warm workspace open
  time, renderer memory per WebView, idle WebView count) are recorded in
  `surface-guardrails-and-baseline/design.md`. Use them to set the
  trim-memory level in P7.
- [x] 2.2 [app] Pin `androidx.webkit` 1.17.x in
  `android/app/build.gradle.kts`. Call `WebViewCompat.startUpWebView`
  when the first workspace-capable surface becomes visible, with a
  fallback where unsupported. Verify with a unit test of the trigger and
  a test that nothing starts at launch.

## 3. Gateway: structural size_hint (P4)

Bead: hermes-agent-dc5.5.

- [x] 3.1 [gateway] Compute `size_hint` in `ui_surfaces/` from the
  complete component message (block kinds, row counts, chart and diagram
  aspect). Verify with unit tests over the shared fixtures, including a
  surface with no measurable blocks (no hint sent).
- [x] 3.2 [gateway] Add `size_hint` to the envelope and snapshot reads.
  Document it in `docs/ui-surfaces.md` §2 and its limits in §8. Verify
  with a wire test that an older client ignores it.

## 4. App: reservation, clamps, coalescing and keys (P4, P5)

Bead: hmy-b9hc.2.3.

- [x] 4.1 [app] Parse `size_hint` in `surface_wire.dart`. Reserve its
  height on the first frame with component-shaped skeletons. Verify with
  widget tests: a surface with a hint never changes height as rows fill
  in; a surface without one behaves as before.
- [x] 4.2 [app] Clamp streamed row text to one line inline, full text in
  the expanded view. Verify with a widget test using a 120-character
  label.
- [x] 4.3 [app] Queue surface events and apply them in one post-frame
  callback. Verify five events in one frame cause one layout.
- [x] 4.4 [app] Key each surface by `ValueKey(surface_id)`. Verify a new
  revision keeps the same element.

## 5. App: reader anchoring (P6)

Bead: hmy-b9hc.2.4.

- [ ] 5.1 [app] Start from `hmy-cf2g`'s merged scroll behaviour. Anchor
  on the item being read when not at the bottom. Verify with a widget
  test that streams a header, five rows and a chart above a read
  paragraph and measures 0px displacement.
- [ ] 5.2 [app] Add a regression test for `hmy-lt7.20` (no drift after a
  card turn) and keep `hmy-cf2g`'s scroll-to-bottom button working.

## 6. App: HTML posters, closed CSP and one live view (W1, P1–P3)

Bead: hmy-b9hc.2.5.

- [x] 6.1 [app] Replace the inline `WebViewWidget` with a poster widget
  and a capture queue (one offscreen WebView at a time, destroyed after
  capture, 3 s timeout). Verify with widget tests: ten HTML cards create
  no WebView after capture; a failed capture shows the file card.
- [x] 6.2 [app] Cache posters by content hash, width bucket and
  appearance. Verify a reopened chat creates no WebView, and a theme
  switch shows the other poster.
- [x] 6.3 [app] Change the CSP to the closed policy and add the WebRTC
  constructor shim. Verify with tests on the served document: no
  `https:` in any directive, a remote script and a fetch are blocked,
  inline script runs, `RTCPeerConnection` is undefined. Extend the genUI D15
  `knownOpenChannels` test to the T2 preview.
- [x] 6.4 [app] Make the fullscreen viewer the only live host, one at a
  time, destroyed on close, Back, background and trim memory. Verify with
  a widget test counting live WebViews.

## 7. App: gestures (G1–G5, P10)

Bead: hmy-b9hc.2.6.

- [x] 7.1 [app] Remove the inline Diagram's `InteractiveViewer`. Draw an
  oversized diagram scaled to fit with an expand control; pan and zoom in
  the expanded view. Verify a vertical drag on an inline diagram scrolls
  the chat.
- [x] 7.2 [app] Add the debug assertion that a `TrustedHostView` has no
  `Scrollable` ancestor. Verify with a test that expects the assertion.
- [x] 7.3 [app] Inset horizontal drag targets by
  `MediaQuery.systemGestureInsets`. Verify with a widget test at a
  screen edge.
- [x] 7.4 [app] Provide the targeting-mode hook (toggle or long-press)
  that `mock-studio` (as Comment mode) and the expanded HTML view (as
  Target mode) use. Verify a tap with the mode off reaches the content
  and with it on picks the element instead.

## 8. App: workspace survival, restoration and memory (W3–W5, P7–P9)

Bead: hmy-b9hc.2.7.

- [x] 8.1 [app] Prove the workspace platform view element survives the
  840dp switch both ways. Verify with a widget test at 600dp and 884dp.
- [x] 8.2 [app] Forward `onTrimMemory` from `MainActivity`. Destroy
  workspace and live HTML WebViews on trim memory and on pause; reload
  from gateway document and controller state. Verify with a lifecycle
  test.
- [x] 8.3 [app] Add `RestorationScope` for the scroll anchor, the
  expanded surface and the displayed revision. Re-apply local edits only
  when the revision matches, else show the one-line note. Verify with
  restoration tests.
- [x] 8.4 [app] One T1 host routed by renderer, kept alive for a
  60-second grace after its workspace closes, then destroyed; destroyed at
  once on background or trim; T2 and T3 separate; per-tier WebView
  profiles where supported (done in hmy-b9hc.2.7 and 2.12). Verify with
  tests: reopen within 60 s reuses the instance with no load; after 60 s a
  fresh instance loads; background during the grace destroys it; zero
  live WebViews after the grace.
- [x] 8.5 [app] New strings (capture failed, local change not kept) in
  every `lib/l10n/app_*.arb`, then `flutter gen-l10n`.

## 9. Conformance, checks and device acceptance

Bead: hmy-b9hc.2.8.

- [ ] 9.1 Material Expressive conformance check against
  `openspec/specs/material-expressive-design` for the poster card,
  skeletons, loading indicator and transitions, before any device build.
- [ ] 9.2 [app] `flutter analyze`, full `flutter test`, goldens for the
  poster and skeleton states, `tools/check_no_hardcoded_colors.sh`.
- [ ] 9.3 On the Fold8: zero live WebViews with the chat idle (after the 60 s grace); reader
  displacement 0px while a card streams; unfold and fold keep the canvas
  without a reload; background and return reload the canvas with the
  same viewport; W6 budgets (workspace open under 300 ms warm, under
  800 ms cold, no dropped frames while streaming). `needs-device-check`.
- [ ] 9.4 `openspec validate transcript-placement-and-streaming --strict`.
