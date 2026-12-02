# Proposal

## Why

An open Canvas covers the chat on the cover screen, and the reply to a
canvas question is drawn in a footer strip under the page. Each reply,
keyboard change or longer draft resizes the page, so the owner loses the
spot they were looking at. There is no live transcript beside the canvas,
and nothing tells the owner that a reply came while they kept working.
The owner approved the Open Design study `hermes-canvas-chat-drawer`
r1 (revision `63ac1bb4-5993-404c-9875-2fbfdf158cd2`, preserved under
`assets/`). They asked for it to be implemented natively (bead
`hermes-agent-05m`).

## What Changes

- A Canvas workspace shows the live chat in an adaptive drawer over a
  canvas that keeps its size. On the cover screen, the drawer sits at the
  bottom and has collapsed, peek and expanded states. On an unfolded
  screen at least about 600dp wide, it is a trailing drawer that respects
  a separating hinge and the system insets. The composer, with a tonal
  Chat handle, stays visible in every state.
- The drawer uses the chat's own transcript, draft, focus and reply
  actions; Copy, Branch and Reply are unchanged. The transcript scrolls
  independently. Growing chat, an arriving reply and drawer movement never
  resize or reload the canvas, nor reset its camera or selection.
- Ask from the canvas opens the drawer to peek. A reply never opens the
  drawer, including one that arrives after the owner collapsed it. The
  handle plays one restrained morph or pulse, then keeps a count, a dot
  and accessible text until the matching reply has been shown in the
  drawer. Identity follows the message, never its text.
- Back closes the keyboard, then an open canvas dialog, then the drawer,
  and only then the workspace. Approval cards remain reachable. Generic
  A2UI and HTML full view keep their behavior.
- Canvas chrome follows the approved layout. One Editing (or Read only)
  chip; Add image and Share move to the title bar. Node, Note, Group,
  Card, Image and Select more move to a floating create toolbar, with Fit
  at the top right. A selection switches the toolbar to an action mode
  with Ask emphasized. Conditional actions are preserved. React Flow
  remains the engine.
- Tap is an alternative to every drag. A large-text or short-viewport
  fallback is provided. Reduced motion replaces animation with static
  state. All targets are at least 48dp and use the app's Material 3
  Expressive tokens in light and dark themes.
- Out of scope: reply-footer press glow (`hermes-agent-4x0`), the
  Threads roster, Kanban, backend changes, release signing, APK delivery.

## Capabilities

### New Capabilities
- `canvas-chat-drawer`: how the chat sits beside an open canvas, what it
  shows, how it moves, how replies are signalled and read, and how Back
  and accessibility behave.
- `canvas-workspace-chrome`: the Canvas workspace's mode chip, title-bar
  actions, floating create toolbar, selection action mode and Fit, and how
  they make room for the drawer.

### Modified Capabilities
- `canvas-artifacts` (pending in `generative-ui-and-interactive-artifacts`):
  "A canvas appears as a preview that opens into a workspace". On a wide or
  unfolded screen, the canvas now opens with the conversation in a
  trailing drawer instead of a side-by-side split. It still opens full
  screen on a phone.

## Impact

- App: `lib/core/surfaces/workspace/` (host layout, new drawer widget and
  model), `lib/core/surfaces/canvas/canvas_surface_renderer.dart` (chrome
  moved to the title bar and onto the page), `lib/core/screens/chat_screen.dart`
  (wiring the transcript, composer and reply tracking into the drawer),
  l10n catalogues (new strings in every `app_*.arb`).
- Canvas page: `web/canvas` (`App.tsx`, CSS, bridge message validation,
  contract) and the rebuilt bundle in `assets/canvas/`. The page contract
  gains app→page `insets` and `back` messages and a page→app `ui_state`
  message. All are optional: an older page ignores them, and the app
  treats a page that never sends `ui_state` as having no dialog open.
- Tests: new widget tests for the drawer and its wiring, updated
  workspace and canvas tests, fixture goldens for the drawer states and
  postures, page unit tests.
- No gateway, backend or engine change. No new dependency.
- Archive order: `generative-ui-and-interactive-artifacts` must be
  archived first, because it creates `canvas-artifacts`. The overlapping
  requirements in `contextual-visual-replies` (artifact full view, D11)
  and `fullscreen-artifact-canvas` (HTML fullscreen) are not changed; see
  `design.md`.
