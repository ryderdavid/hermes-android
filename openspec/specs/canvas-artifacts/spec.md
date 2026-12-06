# canvas-artifacts Specification

## Purpose
Defines persistent, editable canvas documents inside a conversation:
diagrams of nodes, edges, notes and images that the owner and the agent
both edit, and that stay separate from the real work they depict.

## Requirements

### Requirement: A canvas appears as a preview that opens into a workspace
A canvas surface SHALL show a compact preview in the transcript with a
control to open it. On a narrow screen it SHALL open full screen. On a
wide or unfolded screen it SHALL open beside the conversation.

#### Scenario: Phone
- **WHEN** the owner opens a canvas on a folded phone
- **THEN** the canvas fills the screen and Back returns to the chat

#### Scenario: Unfolded
- **WHEN** the owner opens a canvas on an unfolded device
- **THEN** the conversation and the canvas are shown side by side

### Requirement: The workspace survives layout changes
Folding, unfolding and rotating SHALL keep the open document, the
selection and the viewport.

#### Scenario: Fold while editing
- **WHEN** the owner folds the device with a node selected
- **THEN** the same canvas is open full screen with that node selected

### Requirement: A canvas opens readable
A canvas SHALL open at a zoom where its content can be read, and SHALL
support pan and pinch zoom. The preview SHALL show the whole document or
a clearly marked part of it.

#### Scenario: Large diagram
- **WHEN** a canvas with many nodes is opened
- **THEN** labels are readable at the opening zoom and the rest is
  reachable by panning

### Requirement: The owner can edit a canvas
In edit mode the owner SHALL be able to add, move, resize, connect, label
and delete nodes, edges and notes, and place and annotate images. The
workspace SHALL show clearly whether it is in edit or read-only mode.

#### Scenario: Add and connect
- **WHEN** the owner adds a node and connects it to another
- **THEN** both are part of the document after the workspace is closed
  and reopened

#### Scenario: Read-only
- **WHEN** a canvas is open read-only
- **THEN** it says so and editing gestures change nothing

### Requirement: The agent edits with structured operations
The agent SHALL change a canvas only through operations that create,
update, delete, connect or select elements by stable id. Free-form code
or markup from the agent SHALL NOT be applied to a canvas.

#### Scenario: Agent adds a branch
- **WHEN** the agent adds two nodes and an edge to an existing canvas
- **THEN** they appear in the open workspace and existing elements keep
  their ids and positions

#### Scenario: Unknown element
- **WHEN** an operation names an id that does not exist
- **THEN** the whole batch is refused and the canvas is unchanged

### Requirement: Edits are revisioned and conflicts are detected
Every accepted batch of edits SHALL raise the canvas revision. An edit
based on an older revision SHALL be refused with the current revision,
and SHALL NOT silently overwrite newer work.

#### Scenario: Owner edits while the agent works
- **WHEN** the agent submits edits based on a revision the owner has
  since changed
- **THEN** the edits are refused, the agent is told what changed, and the
  owner's work is kept

### Requirement: Canvas documents persist
The gateway SHALL store each canvas with its session, with a bounded
revision history. Reopening the conversation on any supported client
SHALL show the same document.

#### Scenario: Reopen later
- **WHEN** the owner reopens a conversation after restarting the app and
  the gateway
- **THEN** the canvas shows the last saved state

#### Scenario: Offline edit
- **WHEN** the owner edits while disconnected
- **THEN** the edits are kept locally and saved on reconnect, or a
  conflict is reported

### Requirement: Canvas edits never change real work
Moving, editing or deleting a canvas element SHALL NOT start, stop, close
or change anything outside the canvas document, including an element
that represents a job, a task or a service.

#### Scenario: Delete a job card
- **WHEN** the owner deletes a node that represents a running thread
- **THEN** the node is removed from the canvas and the thread keeps
  running

#### Scenario: Act on a referenced object
- **WHEN** the owner chooses an explicit action on a node that references
  a real object
- **THEN** the request goes to the agent as a follow-up under the normal
  approval rules

### Requirement: A canvas can hold live cards for real things
A canvas element SHALL be able to represent a real object (a background
thread, a tracked task, a conversation, a file artifact) and show that
object's current state with the time it was read. The state SHALL come
from the gateway, not from the canvas or the model's memory.

#### Scenario: Thread card updates
- **WHEN** a thread shown as a card on an open canvas finishes
- **THEN** the card shows it as finished without the owner or the agent
  editing the canvas

#### Scenario: Object cannot be read
- **WHEN** the object a card represents can no longer be read
- **THEN** the card is marked stale with the time of its last good
  reading, and is not shown as healthy

#### Scenario: Open the real thing
- **WHEN** the owner taps a live card's open control
- **THEN** the app opens the thread, task, conversation or artifact it
  represents

### Requirement: The owner can point the agent at part of a canvas
The owner SHALL be able to send a message about the current selection.
The agent SHALL receive the selected elements' ids and labels with that
message.

#### Scenario: Ask about a node
- **WHEN** the owner selects a node and asks "why is this one blocked?"
- **THEN** the agent's turn includes that node's id and label

### Requirement: Canvas documents are bounded
The gateway SHALL enforce limits on element count, document size, image
size and image type, and SHALL refuse an edit that would exceed them.

#### Scenario: Too many elements
- **WHEN** an edit would exceed the element limit
- **THEN** it is refused with the limit stated

### Requirement: A canvas can be exported
The owner SHALL be able to export a canvas as an image through the app's
normal share flow.

#### Scenario: Share snapshot
- **WHEN** the owner chooses export
- **THEN** an image of the canvas is offered to the share sheet

### Requirement: The canvas view is isolated
The canvas view SHALL exchange only typed messages about its own document
with the app. It SHALL have no access to files, other surfaces,
credentials or the network beyond its own bundled content, and SHALL be
released when the workspace closes.

#### Scenario: Message for another document
- **WHEN** the view sends a message naming a different document
- **THEN** the app drops it

#### Scenario: Navigation attempt
- **WHEN** content in the view tries to navigate elsewhere
- **THEN** the navigation is blocked

### Requirement: Canvas documents do not depend on one engine
A canvas document SHALL be stored in an engine-neutral form. Changing the
canvas engine SHALL NOT lose elements, ids, labels, connections or live
references. An element the current engine cannot draw SHALL be kept and
shown as a placeholder.

#### Scenario: Different engine
- **WHEN** a canvas saved under one engine is opened under another
- **THEN** every element, connection and live card is present with the
  same ids

#### Scenario: Unsupported element
- **WHEN** a canvas contains an element kind the engine cannot draw
- **THEN** a placeholder is shown in its place and the element is still
  in the document after the next save

### Requirement: Canvas engine licensing is respected
The app SHALL ship only canvas engines whose licence terms are met for
the build being produced. An engine that needs a key SHALL stay disabled
until a valid key is configured, and the canvas SHALL fall back to its
preview image and text.

#### Scenario: Keyed engine without a key
- **WHEN** a build has no key for an engine that requires one
- **THEN** that engine is not loaded and no licence check is bypassed
