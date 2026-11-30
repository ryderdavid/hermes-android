# Spec Delta

## Purpose

Decide the form of each Hermes reply on the phone: plain text by default,
a native visual surface when it makes a decision or relationship clearer,
and a durable design artifact only when the owner asks for one.

## ADDED Requirements

### Requirement: Text is the default reply form
A reply SHALL be plain text unless a native surface or a durable artifact
is warranted under the requirements below.

#### Scenario: Status report stays text
- **WHEN** the owner says a project has slipped two weeks and asks what that means
- **THEN** the reply is text, with no surface and no artifact

#### Scenario: Surfaces turned off
- **WHEN** the surfaces setting is off or the gateway does not advertise surfaces
- **THEN** every reply is text, and a request for a durable artifact is answered in text that says it cannot be shown on this device

### Requirement: Native surfaces are used for decisions and relationships
A native surface SHALL be used only when it helps the owner compare
options, make a decision, or see a relationship, sequence or structure
that prose would hide. It SHALL use the existing native catalog and SHALL
NOT be used for content that reads as well as text.

#### Scenario: Hypothetical timeline
- **WHEN** the owner asks what the timeline would look like if the slipped milestone moved and later work shifted with it
- **THEN** the reply includes a native surface showing the shifted sequence, drawn from the existing catalog, alongside text

#### Scenario: Simple fact
- **WHEN** the owner asks for a single date or number
- **THEN** no surface is drawn

### Requirement: Every visual is paired with text
A reply that contains a native surface or a durable artifact SHALL also
contain at least one sentence of text that states its point, so the reply
is understandable if the visual cannot be drawn.

#### Scenario: Visual cannot be drawn
- **WHEN** a surface or artifact fails to render on the phone
- **THEN** the paired text and the surface's fallback text still convey the answer

### Requirement: Durable artifacts only on request
A durable design artifact SHALL be created only when the owner asks for a
durable output (for example a briefing, one-pager, deck or document).
The agent SHALL NOT create one unprompted.

#### Scenario: Explicit request
- **WHEN** the owner says "make this a one-page briefing"
- **THEN** a durable artifact is created

#### Scenario: No request
- **WHEN** the owner is discussing a timeline and has not asked for an output
- **THEN** no durable artifact is created

### Requirement: Visual replies add no new app chrome
Visual replies and artifacts SHALL appear only as items in the transcript
and in the existing fullscreen preview. They SHALL NOT add a tab, a
header element, a composer control or a new navigation destination.

#### Scenario: Chat with artifacts
- **WHEN** a chat contains surfaces and artifact revisions
- **THEN** the app bar, the chat header and the composer show the same controls as a chat without them

### Requirement: Visual replies follow the app's design
Surfaces and artifact cards SHALL use the app's active colour scheme,
type scale and existing components. Where an outside guideline conflicts
with the app's existing design, the app's design SHALL win.

#### Scenario: Theme change
- **WHEN** the owner switches between light and dark appearance
- **THEN** surfaces and artifact cards follow the active theme without a reload
