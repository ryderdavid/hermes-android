# Tasks

Beads assigned 2026-12-06: app epic hmy-b9hc, gateway epic hermes-agent-dc5. Cross-board blockers are gate beads (label cross-board-gate).
Tags: [app] is `hermes-android` (beads prefix `hmy-`), [gateway] is
`hermes-agent` (beads prefix `hermes-agent-`). Closing a bead cites
"spec: mock-studio". Device-only checks carry `needs-device-check`.

## 1. Owner review before apply

Bead: hmy-b9hc.4.1.

- [x] 1.1 Get the owner's verdict on the translated and heuristic rules in
  design.md MS3: SLOP-02, SLOP-05, SLOP-08, REQ-2. Record the answer in
  design.md and adjust the spec if a rule changes. (Done 2026-12-06:
  SLOP-05 and SLOP-08 as written; SLOP-02 without the number backstop;
  REQ-2 with only the empty `data-optional` clause. design.md MS3a.)
- [x] 1.2 Get the owner's answer on rule waivers (design.md Open
  Questions). (Done 2026-12-06: owner-only waivers, one rule for one mock,
  with a reason. design.md MS3b, spec requirement "Only the owner can
  waive a lint rule".)

## 2. Gateway: fragment, sanitizer, linter, tools (hermes-agent, cross-repo)

Bead: hermes-agent-dc5.10.

- [x] 2.1 Add `ui_surfaces/mock.py`: parse `fragment.html` with a real HTML
  parser into the node tree and `fragment.css` into the rule list, with the
  element, attribute and CSS property allowlists, structural checks S1–S3
  and the limits (64 KiB, 400 elements, depth 32, 2,000-character text,
  `data-mid` pattern). Verify with unit tests: every S1 vector (script,
  `on*`, `javascript:`/`vbscript:`/`http:`/`blob:` URLs, `url()`,
  `@import`, `@font-face`, `expression(`, frames, `<template>`, `<base>`),
  duplicate and missing `data-mid`, and each limit.
- [x] 2.2 Add `ui_surfaces/slop_linter.py` with SLOP-01..10 and REQ-1..3
  as predicates over the node tree and rule list (design.md MS3), returning
  every failure with id, text and `data-mid`. Verify with fixtures: the
  generic-slop fragment fails SLOP-01, 02, 03, 04, 06, 07 and REQ-1..3 as
  listed in the fixture; the crafted threads fragment and the Astro
  Sequencer HUD fragment pass all 13; one targeted fixture per rule fails
  only that rule; the linter runs under 20 ms on a 400-element fragment.
- [x] 2.3 Add the patch applier: `replace_text`, `set_attr`, `remove_attr`,
  `replace_subtree`, `insert_subtree`, `remove`, `move`, `set_css`;
  atomic batches; inserted subtrees through S1–S3; result through the
  linter; unknown `mid` refused with nearest ids. Verify with unit tests
  per op, an atomic-failure test (second op invalid, nothing applied) and a
  test that a 264-byte `replace_text` batch changes only its element.
- [x] 2.4 Add `tools/mock_tools.py` with `mock_render` and `mock_edit`
  (flat schemas, genUI D5), saving through `ui_surfaces/store.py` with
  `renderer "mock"` and the compare-and-set path used by `canvas_edit`;
  stale `base_revision` refused with the current revision and a change
  summary; `fallback_text` required (genUI D3). Verify with tool tests:
  create, edit, stale edit, concurrent write conflict, too many surfaces,
  refused calls store nothing.
- [x] 2.5 Advertise `ui.mock` in `ui_surfaces/capabilities.py` and offer the
  tools only when the viewer advertised `ui.mock` and the turn may draw
  surfaces (the hook added by `surface-guardrails-and-baseline`). Verify
  with tests: viewer without `ui.mock`; local-model turn; both present.
- [x] 2.6 Extend `ui_surfaces/selection.py` to accept a mock of the session
  with `comments: [{n, element_id, label}]` (design.md MS7): header
  `[surface selection]`, a `mock:` line, one line per comment mapping its
  number to the element id and label, the untrusted note; the canvas block
  unchanged. Verify with tests mirroring
  `tests/tui_gateway/test_ui_canvas_selection.py` for a mock: three
  comments kept in order, the owner's text stored unchanged, 21 comments
  refused, a vanished mock (context dropped, message still sent) and label
  limits.
- [x] 2.7 Add the poster worker: headless Chromium on the Mac loads the
  bundled Studio page and packs (from the app's built `assets/mock_studio/`
  copied into the gateway at release), renders populated, empty and error
  at compact width for the target pack, caches PNGs keyed by fragment hash,
  pack id, pack version, state and width class, and serves them by
  reference (as canvas images are served). Verify with a test that renders
  the crafted fixture, a cache-hit test, and a test that the card falls back
  to `fallback_text` when the worker is down.
- [x] 2.8 Add standalone export on request: one HTML file with the
  fragment, inlined pack CSS, `<meta>` CSP `script-src 'none'`, no script,
  delivered through `MEDIA:`. Verify the export passes the existing
  `design_artifact_store` standalone check and contains no `<script>`.
- [x] 2.9 Add the "Interface Prototyping" block to `ui_surfaces/guidance.py`,
  selected by tool name. Verify with prompt tests: present with the mock
  tools, absent without them.
- [x] 2.10 Write the mock section in `docs/ui-surfaces.md` (renderer
  `mock`, payload: node tree, rule list, pack, poster refs; `mock_render`
  and `mock_edit` schemas; ops; errors; `ui.mock`; selection). Verify it
  matches the code by the existing doc-contract tests or a new one.
- [x] 2.11 Add owner waivers (design.md MS3b): the `ui.mock.waive` host
  message from the app connection only, the in-memory latest refused
  attempt per mock, re-lint with waived rules skipped, `waivers` copied to
  every later revision of the same mock, removal, and the host note in the
  next turn. Verify with tests: waive turns a refused render into revision
  1; a tool call with a waiver field is refused; an edit keeps the waiver;
  a new mock does not get it; S1–S3 failures cannot be waived; removal
  makes the next edit lint in full.
- [x] 2.12 Add target platforms (design.md MS4a): optional `targets` on
  `mock_render`; the resolution order (owner, `mock_targets` in project
  config, inference from the session's working folder, all four); the
  build-script and CI check that ignores unused template folders; the set
  stored on the revision and named with its source in the tool result;
  posters and SLOP-08 limited to targets. Verify with tests over fixture
  projects: Android-only Flutter fork with unused `ios/` and `macos/`;
  SwiftPM app with iOS and macOS; a Vite web app; an empty folder (all
  four); a model `targets` that adds a platform is refused.
- [x] 2.13 Comment closing (design.md MS6, MS7): record each sent comment
  number on the mock as open (numbers per mock, never reused);
  `mock_edit.resolves [{n, reply}]` (reply 1 to 200 characters), with
  empty `ops` allowed when `resolves` is set (no new revision); refuse
  numbers that are not open, naming the open ones; `resolved` and
  `removed_mids` on the `ui.surface` event; guidance tells the model to
  close only what it acted on or answered. Verify with tests: two
  closed with an edit; one closed with empty ops (revision unchanged); an
  unknown number refused and nothing applied; a changed part with no
  `resolves` stays open; a `remove` op lists the id in `removed_mids`; a
  reopened comment arrives under a new number.

## 3. App: Studio page and token packs (hermes-android)

Bead: hmy-b9hc.4.2.

- [ ] 3.1 Spike first: under the real trusted-host header CSP on the Fold8
  WebView, build a node tree with element APIs in a closed shadow root and
  apply CSS through an adopted constructed `CSSStyleSheet`, then through
  per-element `style.setProperty`. Record which works (and the WebView
  version) in design.md MS1. If neither works, stop and report; do not
  change the CSP. Verify with an instrumentation test like the existing
  hostile-page tests. `needs-device-check`.
- [x] 3.2 Build `web/mock_studio/` into `assets/mock_studio/`: page that
  receives the node tree and rule list over the typed bridge, builds DOM
  without any markup sink, applies the chosen pack, state and width class,
  derives loading skeletons, draws the Target overlay and reports
  selections. Verify with page unit tests (a text node containing markup
  renders as text; state filtering; derived loading) and a bundle check
  like `web/canvas/build.sh`.
- [x] 3.3 Write the four packs `m3e.css`, `ios26.css`, `macos26.css`,
  `websaas.css` with `--pk-*` tokens, recipe classes (`pk-nav`, `pk-row`,
  `pk-button`, `pk-chip`, `pk-metric`, `pk-icon`, `pk-chrome`, `pk-fab`),
  icon maps, floors and width-class navigation. Check token values against
  the current HIG and Material 3 Expressive spec and cite the source in a
  header comment. Verify with page goldens of the crafted fixture in each
  pack at compact and expanded width, light and dark.
- [x] 3.4 Add the `mock` renderer adapter under `lib/core/surfaces/mock/`
  and register it beside A2UI and Canvas (`surface_renderers.dart`), with
  the Studio message types allowed in `TrustedHostWebView` and checked
  again in Dart. Verify with unit tests for message validation and a widget
  test for teardown when the workspace closes.

## 4. App: poster card, workspace and Comment mode

Bead: hmy-b9hc.4.3.

- [x] 4.1 Poster card in the transcript: the poster strip fetched by
  reference, title, height reserved from the poster aspect, no WebView, no
  2D gesture; text fallback and Open Studio when posters are missing.
  Verify with widget tests (no `WebViewWidget` or `TrustedHostView` in the
  chat list; scroll passes through; fallback state) and goldens light and
  dark.
- [x] 4.2 Open the live Studio in the workspace host (full screen below
  840dp, split at 840dp and wider) in the stable slot from
  `transcript-placement-and-streaming`. Verify with widget tests at both
  widths and a width change that keeps the Studio controller.
- [x] 4.3 Studio chrome: pack, width and state `ConnectedButtonGroup`s,
  Comment toggle `IconButton`, revision and patch `AssistChip`, lint
  findings sheet. Verify with widget tests and goldens; 48dp targets;
  TalkBack labels and states.
- [x] 4.4 Comment mode (design.md MS7): a tap picks the nearest
  `data-mid`; the comment box (bottom sheet below 840dp, anchored card at
  840dp and wider) with the "Send now" checkbox remembered on the device;
  the tray with Review and Send; one `prompt.submit` per send with the
  numbered text and `surface_context.comments` (≤ 20, labels ≤ 200
  characters), sent only when the gateway advertises `ui.mock`. Verify
  with widget tests: Send now on sends one comment; Send now off holds
  three and sends them as one message in order; 21 disables Send; Comment
  mode off picks nothing; folded width comments without closing the
  Studio.
- [x] 4.5 New strings in every `lib/l10n/app_*.arb`, `flutter gen-l10n`.
  Verify `flutter analyze` and `tools/check_no_hardcoded_colors.sh`.
- [x] 4.6 Waive action in the lint findings sheet (design.md MS3b,
  conformance table): "Waive for this mock", a reason dialog that requires
  1–200 characters, `ui.mock.waive`, and the inspector list of waived rules
  with their reasons and a remove action. Verify with widget tests (empty
  reason blocked; message sent; list and removal) and goldens light and
  dark.
- [x] 4.7 Target platforms in the Studio chrome (design.md MS4a,
  conformance table): one segment per target, "More platforms" menu, the
  single-target chip, and keeping an added platform. Verify with widget
  tests for one, two and four targets, and goldens at 360dp with 200%
  text.
- [x] 4.8 Pins and drafts (design.md MS7): the page draws numbered pins
  from the app's `pins` message; unsent comments kept on the device by
  surface id across closing, folding and restart, dropped with the mock;
  done pins from `resolved` with the detail (comment, reply, Reopen);
  "part removed" from `removed_mids`; "done pins hide once seen (on leaving the Studio or the next
  send) with the "Show done pins" switch in Review; Reopen sending
  under the next number with "(reopens m)"; the Review sheet with open
  and done lists, edit, delete, the batch note and
  "Comment on a part…". Verify with widget tests (drafts survive a
  restart; a `resolved` entry marks its pin done and Reopen returns it to
  the tray; a removed id moves its comment to
  the tray; TalkBack comments from the parts list) and page unit tests
  that pins follow a width-class change.

- [ ] 4.9 Device posters (design.md MS8a): when the Mac's posters are
  pending past 10 seconds, unavailable, or fail to fetch, draw the first
  pack's strip on the phone from the bundled poster page through
  `HtmlPosterCapture.kt` (`captureStudio`, T1 profile), cache it per
  revision on the device, never upload it, show it like a fetched poster,
  and let a later Mac poster replace it. Verify with widget tests (timeout
  leads to a capture and the card shows it; a fetch failure leads to a
  capture; a later Mac poster replaces it; the cache is reused on reopen)
  and `flutter build apk --debug`. Bead: hmy-b9hc.4.10.

## 4b. App: artboard (design.md MS8b)

Bead: hmy-b9hc.4.11.

- [ ] 4b.1 Page: an artboard mode in `web/mock_studio` that draws one
  frame per state × target pack (at most 16) in one document, each a
  closed shadow root built by the existing renderer, with captions,
  zoom and pan (pinch, double-tap, wheel), lazy building of frames
  outside the viewport, Comment mode picks that report their frame, and
  pins and the outline per frame at a fixed screen size. New bridge
  message `artboard`; `frame` on `pick`, `select` and pins. Rebuild
  `assets/mock_studio` with `build.sh` (bundle check). Verify with vitest
  (frame layout, the cap, fit and zoom, lazy building, pin mapping per
  frame, picks with their frame, a drag is not a tap) and a Playwright
  test under the header CSP that draws 16 frames and records time and
  heap.
- [ ] 4b.2 Studio chrome: the Artboard toggle, the default by window
  width (840dp), the owner's choice holding, the state switcher hidden in
  artboard. Verify with widget tests (toggle sends the mode; default at
  412dp and 900dp; choice survives a width change; TalkBack label and
  state).
- [ ] 4b.3 Comments carry their frame: recorded from the pick (artboard)
  or the view (single), kept with drafts, sent as
  `surface_context.comments[].frame` only when the gateway advertises
  `ui.mock.comment_frame`, drawn in their frame. Verify with widget and
  unit tests (the frame reaches the send; it is dropped without the
  capability; drafts keep it).
- [ ] 4b.4 Page goldens of the artboard in the app's light, dark and black
  appearances (Playwright, as the 3.3 page goldens). New strings in every
  `lib/l10n/app_*.arb`, `flutter gen-l10n`; `flutter analyze`;
  `tools/check_no_hardcoded_colors.sh`.
- [ ] 4b.5 Gateway (hermes-agent, separate bead): accept
  `comments[].frame {state, pack}` in `ui_surfaces/selection.py`, print it
  in the mock block, advertise `ui.mock.comment_frame`. Verify with tests
  mirroring the comment tests. Not done in hmy-b9hc.4.11.
- [ ] 4b.6 `needs-device-check`: on the unfolded Fold8 the Studio opens as
  an artboard beside the chat; pinch, pan and double-tap; comment on a
  frame other than populated; fold and see the single view.

## 5. Fixtures

Bead: hermes-agent-dc5.11.

- [x] 5.1 Shared fixtures in both repos: crafted "Coordinator Threads"
  fragment (list/table archetype), crafted "Astro Sequencer HUD" fragment
  (non-CRUD: histogram, meridian countdown, filter-wheel slots), the
  generic-slop fragment, one fixture per lint rule, a hostile fragment for
  every S1 vector, and a patch sequence r1→r4. Verify both repos' tests load
  the same files.

## 6. Conformance, checks and acceptance

Bead: hmy-b9hc.4.4.

- [x] 6.1 Material Expressive conformance check of the Studio chrome
  against `openspec/specs/material-expressive-design` before any device
  build; record deviations in design.md.
- [x] 6.2 Run `flutter analyze` (no issues) and the full `flutter test`;
  gateway `pytest` for the new modules and the selection tests. Record any
  pre-existing failure separately with its name and output.
- [ ] 6.3 `needs-device-check`: on the Fold8, render the HUD fixture, switch
  packs, states and width classes, comment on the filter card with "Send
  now" off, add a second comment, send both from the tray, see a
  patch-sized edit apply in place and both pins show done with the
  model's replies; reopen one and send it again; folded,
  comment and send without leaving the Studio; unfold and confirm the
  Studio sits beside the chat; scroll past poster cards with no WebView
  alive (W1).
- [x] 6.4 Run `openspec validate mock-studio --strict` and verify it passes.
