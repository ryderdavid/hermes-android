# Spec Delta

## Purpose

Defines how the conversation stays with an open canvas: an adaptive
drawer that holds the chat's own transcript and composer, never moves or
reloads the canvas, signals replies without interrupting, and gives Back,
touch and accessibility a predictable order.

## ADDED Requirements

### Requirement: The chat stays with an open canvas in an adaptive drawer
While a canvas is open in the workspace, the conversation SHALL be shown
in a drawer over the canvas instead of being hidden. In a window narrower
than about 600dp, or when the trailing region would be narrower than the
drawer's minimum width, the drawer SHALL sit at the bottom with collapsed,
peek and expanded states. Otherwise it SHALL be a trailing drawer, open or
collapsed. Other workspaces SHALL keep their existing layout.

#### Scenario: Cover screen
- **WHEN** the owner opens a canvas on a folded phone
- **THEN** the canvas fills the workspace under the title bar and the chat appears as a collapsed bottom drawer with the composer visible

#### Scenario: Unfolded screen
- **WHEN** the owner opens a canvas on an unfolded screen about 744dp wide
- **THEN** the chat is shown in a trailing drawer beside the canvas with the composer visible

#### Scenario: Other workspace unchanged
- **WHEN** the owner opens an HTML artifact or an A2UI surface in full view
- **THEN** it opens exactly as before, with no chat drawer

### Requirement: The drawer respects the hinge and the insets
A trailing drawer SHALL begin at the far edge of a separating hinge or
fold and SHALL NOT straddle it. A collapsed trailing handle SHALL sit in
the trailing display region. The drawer and its composer SHALL stay clear
of the system navigation, gesture and keyboard insets.

#### Scenario: Half-open device
- **WHEN** a canvas is open on an unfolded device whose hinge separates the display
- **THEN** the open trailing drawer fills the region after the hinge and no drawer content lies under the hinge

#### Scenario: Keyboard opens
- **WHEN** the owner focuses the drawer's composer and the keyboard opens
- **THEN** the composer sits above the keyboard and the canvas keeps its size

### Requirement: The drawer holds the live chat
The drawer SHALL show the chat's own transcript, scrolling independently
of the canvas, and the chat's own composer and draft. The reply actions
(Copy, Branch in new chat and Reply), their order and positions SHALL be
unchanged. The canvas selection chip SHALL appear above the composer while
a selection is set.

#### Scenario: Draft carries over
- **WHEN** the owner types a draft in the chat, opens a canvas, and later closes it
- **THEN** the same draft is in the drawer's composer while the canvas is open and in the chat's composer after it closes

#### Scenario: Reply actions in the drawer
- **WHEN** a completed reply is shown in the drawer
- **THEN** Copy, Branch in new chat and Reply appear beneath it in the same order and positions as in the chat

### Requirement: The canvas never moves for the chat
Opening, collapsing, dragging or expanding the drawer, the transcript
growing, a reply arriving, and the keyboard opening SHALL NOT resize or
reload the canvas, nor change its camera or selection.

#### Scenario: Reply arrives while collapsed
- **WHEN** the owner asks about a node, collapses the drawer, a reply arrives, and the owner reopens the drawer
- **THEN** the canvas has the same size, page instance, camera and selection throughout

#### Scenario: Long conversation
- **WHEN** several messages are added while the drawer is at peek
- **THEN** the transcript scrolls inside the drawer and the canvas size is unchanged

### Requirement: The drawer moves by tap and by drag
The handle SHALL toggle the drawer with a single tap. A separate 48dp control SHALL step between peek and expanded at the bottom, or open and hide the trailing drawer. A vertical drag on the bottom handle SHALL follow the finger and snap to the nearest state; a fling SHALL snap in its direction. Every state SHALL be reachable without a drag.

#### Scenario: Tap only
- **WHEN** the owner taps the collapsed handle and then the expand control
- **THEN** the drawer goes to peek and then to expanded without any drag

#### Scenario: Drag
- **WHEN** the owner drags the bottom handle up past the midpoint between peek and expanded and releases
- **THEN** the drawer settles at expanded

### Requirement: The drawer adapts to large text and short windows
When the room above the composer cannot hold a useful peek, the bottom
drawer SHALL offer only collapsed and expanded. When the room left for the
canvas cannot hold its floating toolbar, the toolbar SHALL be hidden until
the drawer is collapsed again. The handle's text SHALL NOT truncate its
reply count.

#### Scenario: Largest font on the cover screen
- **WHEN** a canvas is open on a 360dp-wide screen with text at 200% and the owner taps the collapsed handle
- **THEN** the drawer expands directly and the reply count stays readable

### Requirement: Ask opens the drawer to peek and replies never open it
Ask on a canvas element, or a message sent from the drawer while it is
collapsed, SHALL open a collapsed bottom drawer to peek, or show a hidden
trailing drawer. A drawer that is already open SHALL stay in its state. A
reply arriving SHALL NOT open, expand or scroll the drawer, whether it
arrives while the drawer is open, after the owner collapsed it, or after
it was never opened.

#### Scenario: Ask then collapse
- **WHEN** the owner taps Ask on a node, collapses the drawer while Hermes replies, and the reply arrives
- **THEN** the drawer stays collapsed

#### Scenario: Ask from collapsed
- **WHEN** the drawer is collapsed and the owner taps Ask on a node
- **THEN** the drawer opens to peek with the end of the transcript in view

### Requirement: A waiting and an unread reply are shown until read
While a reply to the owner is awaited, the handle SHALL say so. When a
reply arrives and is not on screen in the drawer, the handle SHALL show
one restrained morph or pulse, then keep a dot, an unread count and the
text "N new reply/replies" until each reply has been shown in the drawer.
Under reduced motion the cue SHALL be static, and the dot and count SHALL
remain.

#### Scenario: Reply after collapse is read on reopen
- **WHEN** a reply arrives while the drawer is collapsed and the owner reopens it
- **THEN** the handle shows "1 new reply" with a count until the reply is visible in the drawer, then the count and dot clear

#### Scenario: Reduced motion
- **WHEN** animations are disabled and a reply arrives while the drawer is collapsed
- **THEN** no animation plays and the dot, the count and the accessible unread text are shown

### Requirement: Replies are read by identity and visibility
A reply SHALL count as read only when the drawer is open and at least
half of the reply, or half of the transcript's visible height, has been
on screen. Each reply SHALL be tracked by message identity, never by its
text. The handle's accessible name SHALL state the waiting or unread
status, and an arrival SHALL be announced politely once.

#### Scenario: Identical replies
- **WHEN** two replies with identical text arrive while the drawer is collapsed
- **THEN** the handle counts 2 unread replies

#### Scenario: Open but scrolled away
- **WHEN** a reply arrives while the drawer is open and the owner has scrolled the transcript up, away from the end
- **THEN** the reply stays unread, and the drawer does not scroll, until the owner scrolls it into view

#### Scenario: Accessible status
- **WHEN** a screen reader focuses the collapsed handle with one unread reply
- **THEN** it reads the chat handle with "1 unread reply" and the action to open it

### Requirement: Reopening keeps the reader's place
Reopening the drawer SHALL keep the transcript's scroll position, the
draft, the composer's focus state and the canvas selection. If an unread
reply exists, reopening SHALL bring the first unread reply into view and
mark it as new. Otherwise, reopening after Ask SHALL show the end.

#### Scenario: Scrolled up with a draft
- **WHEN** the owner scrolls the drawer's transcript up, types a draft, collapses the drawer and reopens it
- **THEN** the transcript is at the same place and the draft is unchanged

### Requirement: Back unwinds in a fixed order
With a canvas open, system Back SHALL first hide the keyboard (keeping the
draft), then close an open canvas dialog, then collapse an open drawer,
and only then close the workspace. An approval or connection request that
needs an answer SHALL remain reachable in the transcript.

#### Scenario: Back sequence
- **WHEN** the drawer is at peek with the keyboard open and the owner presses Back three times
- **THEN** the first press hides the keyboard, the second collapses the drawer, and the third closes the workspace

#### Scenario: Canvas dialog open
- **WHEN** a canvas dialog such as Edit element is open and the owner presses Back
- **THEN** the dialog closes and the workspace stays open

#### Scenario: Approval while the canvas covers the chat
- **WHEN** an approval request arrives while a canvas is open on the cover screen
- **THEN** the approval card is reachable with the draft kept, as for any workspace that covers the chat

### Requirement: The drawer follows the app's design
The drawer SHALL use the app's Material 3 Expressive theme tokens and
components in light and dark, with no new colours. Every control SHALL
have a separate touch target of at least 48dp and an accessible name.

#### Scenario: Dark theme
- **WHEN** the app is in the dark theme and a canvas is open
- **THEN** the drawer, handle and composer use the theme's tonal surfaces, and every control has a target of at least 48dp
