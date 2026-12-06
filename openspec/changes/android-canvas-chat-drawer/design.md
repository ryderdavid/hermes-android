# Design

## Context

See `proposal.md` for the motivation. The approved visual and behavioral
source is `assets/canvas-chat-drawer.r1.html` (Open Design project
`hermes-canvas-chat-drawer`, revision `63ac1bb4-5993-404c-9875-2fbfdf158cd2`,
sha256 `7e63f413…5c7ec2d65`). It is preserved here unchanged and is not
revised by this change.

The current state at `a48e2290`:

- `SurfaceWorkspaceHost` (`lib/core/surfaces/workspace/surface_workspace.dart`)
  covers the chat below 840dp. The chat stays alive in an `Offstage`, and
  a `_WorkspacePane` scaffold has `resizeToAvoidBottomInset: true`. A footer
  (`ChatScreen._buildFullViewFooter`: `FullViewReply`, then a second
  `ChatComposer` on the shared text controller) is placed under the body
  in a `Column`. Each reply, keyboard change or taller draft therefore
  resizes the canvas page. At 840dp and wider, the chat and the workspace
  are split side by side.
- `CanvasWorkspaceView` (`canvas_surface_renderer.dart`) places a native
  `_CanvasBar` (mode chip, read-only detail, Ask about selection, Add image,
  Share, and a dismissible note) above the `TrustedHostView` that hosts the
  bundled React Flow page. The page (`web/canvas/src/ui/App.tsx`) draws a
  second mode badge, a wrapping toolbar (Node, Note, Group, Card, Image and
  Select more, plus a pinned Fit) and a text selection bar.
- Ask on the page sends the `ask_about` surface action. The gateway runs a
  hidden follow-up turn, and `SurfaceFollowUpReply` appends its reply to
  the chat's `_messages`. That stream also carries the reply to a message
  sent from the composer.

Overlapping pending changes:

- `generative-ui-and-interactive-artifacts` owns `canvas-artifacts`. This
  change modifies one requirement there: wide screens get a trailing
  drawer instead of a split. **Archive order:**
  `generative-ui-and-interactive-artifacts` first, then this change.
  Until then, `openspec validate` reports that the target spec does not
  exist yet, which is expected.
- `contextual-visual-replies` (design-artifacts D11: the full-view composer
  and the reply strip, "Approval raised from full view") applies to
  artifact full view. That remains unchanged. The Canvas drawer replaces
  the footer only for canvas workspaces. The approval rule is reused
  unchanged: an answerable request while a workspace covers the chat
  brings the chat back with the draft kept.
- `fullscreen-artifact-canvas` (sandboxed HTML fullscreen and zoom) is
  untouched.

## Goals / Non-Goals

**Goals:** a native adaptive drawer for canvas workspaces that uses the
live chat transcript, draft and existing `TrustedHostView`; pending,
unread and read tracking bound to message identity; the approved toolbar
arrangement on the page; and tests that prove the canvas keeps its size
and page instance.

**Non-goals:** a new canvas engine; any gateway or contract change on the
server; the reply-footer press glow (`hermes-agent-4x0`); Threads or
Kanban; changes to artifact full view or to the A2UI and HTML fullscreen
viewers; device-only verification, which stays as open tasks.

## Decisions

**D1 — Canvas-only drawer mode is a property of the workspace.**
`SurfaceWorkspace` gains `chatDrawer` (a builder of the drawer's chat
parts). When it is set, the host uses the covering layout at every width:
`Offstage(chat)`, then a full-screen `_WorkspacePane` whose body is a
`WorkspaceChatDrawer`. Workspaces without it keep the existing breakpoint,
footer and split behavior.
*Rejected:* adding a Canvas case inside the split layout. That keeps the
45% chat pane and still resizes the canvas.

**D2 — The canvas is laid out once, at full size, under an overlay.**
The workspace body is a `Stack`: the canvas content (the same `contentKey`
subtree, so the same `TrustedHostView` and controller) is
`Positioned.fill`, and the drawer, the native chips and the notes sit
above it. The drawer scaffold sets `resizeToAvoidBottomInset: false`, so
the drawer reads `viewInsets` itself and moves above the keyboard. The
canvas size depends only on the workspace body, never on drawer state,
transcript length or the keyboard. An open trailing drawer also overlays
the canvas, so it does not shrink it. The page is told what is covered
(D8), so its toolbar and Fit avoid that area.
*Rejected:* docking the trailing drawer by shrinking the canvas, as the
r1 prototype does for the unfolded posture. A dock resizes the WebView
each time the drawer is shown or hidden, which conflicts with "never
resize when the chat slides".

**D3 — The drawer shows the chat's own transcript, not a copy.** The chat
body (`_buildBody()`: the list, its `ScrollController`, `ChatVisualScope`,
and the reply footers) is wrapped in a `GlobalKey`. While the canvas
drawer is shown, ChatScreen builds that subtree inside the drawer and an
empty placeholder in the offstage chat. The element moves rather than
being rebuilt, so the scroll position, the per-message state and the reply
actions are those of the chat. When the workspace closes, it moves back.
The composer is the full-view footer instance that already exists (a
second `ChatComposer` on the shared `TextEditingController`, which keeps
`footerComposerFocused` and `returnToComposer` working). The canvas
selection chip is placed above it.
*Rejected:* a second transcript renderer. It would fork message
rendering, duplicate the GlobalKeys in the items, and drift from the
chat.

**D4 — Drawer state machine.** `WorkspaceChatDrawerController` owns
`bottom ∈ {collapsed, peek, expanded}` and `trailingOpen`. It starts
collapsed at the bottom and open at the trailing edge, as in r1. It lives
in ChatScreen state, so a fold or unfold keeps it. Mapping across a
posture change follows r1: collapsed ↔ hidden, otherwise peek ↔ open.
Tapping the handle toggles collapsed and peek (hidden and open at the
trailing edge). The 48dp chevron steps peek ↔ expanded. A drag on the
bottom handle follows the finger with no animation and snaps on release
to the nearest state; a fling over 0.45 px/ms snaps in its direction.
Peek is `min(34% of body, available)`. Available is the body height minus
the keyboard inset, minus a 56dp canvas strip, minus the handle and
composer heights. If peek is under 120dp (large text or a short window),
peek is skipped: tapping goes collapsed ↔ expanded.

**D5 — Trailing layout and hinge.** The trailing drawer is used when the
body is at least 600dp wide and the drawer's region is at least 320dp
wide while 280dp of canvas remains. Its width is `clamp(0.44·W, 320, 400)`,
or up to 480 at 840dp and wider. A vertical `DisplayFeature` of type
hinge, or a fold that is half-open, splits the region at its far edge:
the drawer fills the region after it. If that region is narrower than
320dp, the bottom drawer is used instead. The collapsed trailing handle is
a floating card at the bottom end, 8dp from the edges, within the trailing
region. System padding (navigation and gestures) is applied to the
drawer, not to the canvas.

**D6 — Reply tracking by message position after an anchor, not text.**
`CanvasReplyTracker` is pure Dart. On Ask (the `ask_about` action accepted)
or a send from the drawer, it records an anchor: the identity of the last
completed reply in the transcript (its stored row id, or the map's object
identity for a live row), and whether one existed. A reply is a completed
assistant reply as defined by the existing reply-footer rule: the last
assistant message with text in a finished turn. On each transcript sync,
the replies after the anchor are numbered 0, 1 and so on, and each
ordinal is a stable reply identity. That numbering survives the live row
being swapped for its stored row after the history re-read, and older
history being prepended. Two replies with the same text are two ordinals.
A new ordinal is unread unless it is already visible. Pending is true from
the anchor until the first new reply, or until the chat goes idle without
one. The tracker keeps its state across drawer state and posture changes.

**D7 — "Visibly read" is measured.** Each unread reply's bubble is wrapped
in a `KeyedSubtree` with a per-ordinal `GlobalKey`. After each frame in
which the drawer is open, its rect is intersected with the drawer
transcript's rect. If the overlap is at least `min(50% of bubble, 50% of
viewport, 90dp)`, as in r1, the reply is read. When the drawer opens with
an unread reply, the first unread bubble is scrolled to the top of the
transcript and marked with a "New" divider. Otherwise the scroll position
is left alone, and after Ask it is moved to the end.

**D8 — Page contract additions (optional, backwards compatible).**
App→page `insets` `{top, bottom, end}` in CSS px gives the region the
native overlay covers. The page offsets its floating toolbar and
selection bar by `bottom + 12`, offsets Fit by `top`, uses the insets as
`fitView` padding, and hides the bars when less than 150px (200 with a
selection) of height remains. App→page `back` asks the page to close an
open dialog. Page→app `ui_state` `{dialog: bool}` reports whether one is
open. The page no longer draws its own mode badge when hosted. The native
chip is the one chip.

**D9 — Back order.** The drawer workspace's `PopScope` handles Back in
this order:
1. If the drawer composer has focus, unfocus it (hide the keyboard) and
   keep the draft.
2. Otherwise, if the page reported an open dialog, send `back`.
3. Otherwise, if the drawer is open, collapse it.
4. Otherwise, close the workspace.

Flutter dialogs are routes and pop before this scope. The existing
approval rule (`_revealChatOverWorkspace`) still closes a covering
workspace so the card is reachable.

**D10 — Arrival cue.** The handle shows the Expressive loading mark while
pending, with a still shape under reduced motion. On arrival it morphs
once into a 9dp dot over about 480ms, and the handle surface pulses once
from `primary` at 30% to transparent over 1.1s. The dot, a `primary` count
badge and the status line ("1 new reply") then stay. Under reduced
motion, only the static dot, count and text appear. The handle's
semantics label is "Chat. <status>. <Open|Collapse|Hide chat>". The
arrival is announced once with `SemanticsService.sendAnnouncement`, as a
polite announcement.

**D11 — Title bar and floating chrome.** `SurfaceWorkspace.actionsBuilder`
for canvases returns Ask about selection (only while a selection exists),
Add image and Share. These move out of `_CanvasBar` and keep their keys
(`canvas-ask-selection`, `canvas-add-image`, `canvas-share`). The mode
chip (`canvas-mode`) with its detail, and the note (`canvas-note`), float
at the top start over the canvas. Their measured height is sent as the
page's top inset.

## Architecture

```
ChatScreen ── SurfaceWorkspaceHost(controller, chat, footer)
                 │ workspace.chatDrawer != null
                 ▼
   Stack[ Offstage(chat: transcript slot = placeholder),
          _WorkspacePane(fullScreen, actions: Ask?/Add image/Share,
             body: WorkspaceChatDrawer(
                canvas: KeyedSubtree(contentKey → CanvasWorkspaceView
                         → TrustedHostView)            // never resized
                overlay: mode chip + detail + note      → page insets.top
                drawer:  handle(status, count, mark)
                         transcript: GlobalKey(_buildBody())  // moved
                         chip + footer ChatComposer(shared controller)
                         → page insets.bottom/end
             ))]
CanvasReplyTracker ← ChatScreen post-frame sync (_messages, idle state)
```

## Risks / Trade-offs

- [GlobalKey reparenting while a turn streams] → The key is placed exactly
  once per frame, chosen from `_workspace.current` in the same build. A
  widget test toggles the workspace while a reply streams and checks that
  the `ScrollPosition` is the same object.
- [Platform view under a Flutter overlay] → `TrustedHostView` already
  composes as a texture layer. The overlay is ordinary Flutter content.
  Device checks remain open tasks.
- [An older page bundle ignores `insets`] → The toolbar would sit under
  the drawer, but every action stays reachable when the drawer is
  collapsed. The bundle ships in the same commit.
- [Tracker anchor missing after a large history change] → The tracker
  falls back to "no change", so it never shows a false unread.

## Migration Plan

This is a client-only change. Rollback is a revert of the branch commits.
The page contract additions are optional in both directions.

## Open Questions

None that change the specs or the tasks. Device-only checks (Fold8 cover
and unfolded, a real hinge, TalkBack, IME back) are tracked as open tasks.
