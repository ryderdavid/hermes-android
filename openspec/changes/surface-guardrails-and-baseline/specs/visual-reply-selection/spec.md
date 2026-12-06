# Spec Delta

## Purpose

Decide the form of each Hermes reply on the phone: plain text by default,
the lowest escalation level that earns its space, a native visual surface
when it makes a decision or relationship clearer, a software UI mock when
the owner is designing an app, and a durable design artifact only when the
owner asks for one. This capability moved here from
`contextual-visual-replies` on 2026-12-06; that change now covers durable
briefings and decks only.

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

### Requirement: The answer comes first, in prose
A reply that includes any visual SHALL state its answer or conclusion in
prose before the visual. The agent SHALL NOT hide an answer behind an
interaction the owner must perform.

#### Scenario: Card with a conclusion
- **WHEN** the agent answers a comparison question with a comparison card
- **THEN** the text above the card already names the recommended option

### Requirement: Replies climb the escalation ladder only as far as needed
The agent SHALL choose the lowest escalation level that serves the
request: 0 conversation; 1 static visual (chart, diagram, sequence, table,
metric); 2 inline interaction (one-axis controls, choices, approvals); 3
mini-app with local bindings; 4 persistent artifact (canvas, UI mock or
durable artifact); 5 dedicated workspace. This SHALL be a rule in the
agent's prompt, not an app setting.

#### Scenario: Direct question
- **WHEN** the owner asks how many days are left before a release date
- **THEN** the reply is text at level 0, with no surface

#### Scenario: What-if question
- **WHEN** the owner asks how light-gathering changes across telescope
  apertures
- **THEN** the reply first states the answer in text, then may add a
  level 3 card whose slider recomputes locally

#### Scenario: Large dependency graph
- **WHEN** the owner asks to see a graph of more than 40 modules
- **THEN** the reply states the main finding in text and offers the graph
  in the canvas, a level 4 form, rather than an inline card

### Requirement: A card is updated in place, not redrawn
When the agent revises something it already drew in the conversation, it
SHALL update that surface (`ui_render` under the same `name`, or a canvas
operation with `base_revision`) and SHALL NOT draw a near-duplicate card.

#### Scenario: Correct one row
- **WHEN** the owner asks to fix one value in a comparison the agent drew
  earlier in the chat
- **THEN** the existing comparison is updated and no second comparison
  card appears

### Requirement: UI mocks, durable artifacts and native surfaces are separate forms
When the owner is designing software and the mock tools are offered, a
mock of an interface SHALL be produced with the `mock-studio` tools, not
as a native surface or a durable artifact. A durable briefing, one-pager
or deck SHALL stay a durable artifact (`design-artifacts`). A comparison,
decision, structure or set of numbers SHALL stay a native surface. When
the mock tools are not offered, a request for a UI mock SHALL be answered
in text, or as a durable artifact if the owner asks for a file.

#### Scenario: Designing an app screen
- **WHEN** the owner asks to see what the threads screen of an app they
  are planning could look like and the mock tools are offered
- **THEN** the reply uses `mock_render` and pairs the mock with text

#### Scenario: Briefing request
- **WHEN** the owner asks for a one-page briefing on a project
- **THEN** the reply produces a durable artifact, not a mock

#### Scenario: Mock tools absent
- **WHEN** the owner asks for an app screen mock in a session without the
  mock tools
- **THEN** the reply describes the screen in text and does not draw an
  HTML page unasked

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
and in the existing full view (fullscreen preview or expanded surface).
They SHALL NOT add a tab, a header element, a composer control or a new
navigation destination. Showing the existing composer in full view SHALL
NOT count as new chrome, and full view SHALL add no control beyond the
existing composer and its existing close. Reply text shown above the
composer in full view is content, not a control.

#### Scenario: Chat with artifacts
- **WHEN** a chat contains surfaces and artifact revisions
- **THEN** the app bar, the chat header and the composer show the same controls as a chat without them

#### Scenario: Composer in full view
- **WHEN** an artifact revision or a native surface is open in full view
- **THEN** the composer shown there has the same controls as the chat's composer and no additional control

### Requirement: Artifact file actions stay in the actions sheet
An artifact's file actions (Download and Share) SHALL stay in its
existing actions sheet, opened by a long press on its card or on the full
view title and offered to a screen reader as actions there, not as
buttons in full view.

#### Scenario: Export from full view
- **WHEN** revision 2 is open in full view and the owner long-presses its title
- **THEN** the artifact's actions sheet offers Download and Share for revision 2, and full view's bar holds only its close

### Requirement: Visual content is visible without a tap
A native surface SHALL show its content inline in the transcript, and the
head revision of an artifact SHALL show its document preview inline,
without the owner tapping, expanding or opening anything first. Expand
and full view SHALL be optional.

#### Scenario: Comparison arrives
- **WHEN** a reply with a native comparison surface is delivered
- **THEN** the comparison's rows and values are visible in the transcript with no tap

#### Scenario: Briefing arrives
- **WHEN** revision 1 of a briefing is delivered as the head
- **THEN** its card shows a preview of the document in the transcript with no tap

### Requirement: Full view stays reachable for every revision
Every artifact revision SHALL have a route to full view. A revision drawn
inline at its content height, which shows no expand button, SHALL offer
Open in full view in its actions sheet and to a screen reader. An ordinary
file that is not a revision SHALL gain no such entry and no button.

#### Scenario: Content-height briefing opens in full view
- **WHEN** revision 1 opts into inline content height and fits, so its card has no expand button, and the owner long-presses it and chooses Open in full view
- **THEN** revision 1 opens in full view with the existing composer, and a message sent there carries revision 1 as its referent

#### Scenario: Ordinary report
- **WHEN** an HTML report with no revision identity is drawn at its content height
- **THEN** its card has no expand button and its actions sheet has no Open in full view entry

### Requirement: Native surfaces render inline and expanded
Rich chat cards and visualizations SHALL be native A2UI surfaces from the
existing Hermes catalog. Each SHALL render inline in the transcript and
SHALL be openable in the expanded (full) view, where its content is
visible without a further tap and the existing composer is available
with the same full-view behaviour as for artifacts: sending keeps the
view open, the reply appears above the composer once available, the
expanded surface is the referent, and Back restores the chat.

#### Scenario: Expand a comparison
- **WHEN** the owner expands an inline native comparison
- **THEN** the same surface is shown in the expanded view with the existing composer, and closing it returns to the transcript

#### Scenario: Send from an expanded comparison
- **WHEN** a native comparison is expanded and the owner asks "which option is cheapest?" with the composer shown there
- **THEN** the expanded view stays open, the message carries the comparison as its referent, and the answer text appears above the composer once available

### Requirement: The dedicated canvas stays React Flow
The dedicated, editable `canvas` renderer SHALL remain React Flow. This
change SHALL NOT add tldraw or replace the canvas renderer; tldraw is
left to a possible future change.

#### Scenario: Canvas surface
- **WHEN** the gateway sends a surface with the `canvas` renderer
- **THEN** it renders with the existing React Flow canvas, unchanged by this change

### Requirement: Visual replies follow the app's design
Surfaces and artifact cards SHALL use the app's active colour scheme,
type scale and existing components. Where an outside guideline conflicts
with the app's existing design, the app's design SHALL win.

#### Scenario: Theme change
- **WHEN** the owner switches between light and dark appearance
- **THEN** surfaces and artifact cards follow the active theme without a reload
