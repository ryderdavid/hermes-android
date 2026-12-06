# native-surface-catalog Specification

## Purpose
What the native surface renderer can draw and how it behaves: the Hermes catalog, local state, charts and diagrams, accessibility, theming, and what happens with unknown or invalid content (from the generative-ui-and-interactive-artifacts proposal).

## Requirements

### Requirement: Ready surface cards carry no caption
A surface card in its ready, interactive state SHALL render without a caption line under it (no "Interactive card" label). Status lines for other states SHALL remain: drawing, waiting for an answer, answered, closed, and notices.

#### Scenario: Ready card
- **WHEN** a fully drawn interactive surface card is shown in the transcript
- **THEN** no "Interactive card" caption appears under it

#### Scenario: Waiting form keeps its status
- **WHEN** a surface form is waiting for the user's answer
- **THEN** the "Hermes is waiting for your answer" status line still shows under the card

### Requirement: Surfaces are drawn from a fixed catalog
The native renderer SHALL draw only components from the catalogs the app
advertised. The catalog SHALL cover layout, text, status, metrics,
progress, tables, charts, diagrams, option comparison, decisions, code,
file references, buttons, fields, selections, sliders and toggles.

#### Scenario: Multi-part answer
- **WHEN** the agent sends a surface with text, a metric row, a chart and
  a button
- **THEN** all four are drawn inside one card in the order given

#### Scenario: Component outside the catalog
- **WHEN** a surface names a component the app does not have
- **THEN** the app shows the fallback text, not a blank or partial card

### Requirement: No code or styling from the agent
The native renderer SHALL NOT run code supplied in a surface, and SHALL
NOT accept colours, fonts or raw markup from it. Vector content SHALL be
described with typed shapes inside fixed size and count limits.

#### Scenario: Markup in a text field
- **WHEN** a component's text contains HTML or script
- **THEN** it is shown as text and nothing is executed

#### Scenario: Diagram too large
- **WHEN** a diagram exceeds the element limit
- **THEN** the surface is refused and the fallback is shown

### Requirement: Surfaces follow the app's theme
Native surfaces SHALL use the app's colour scheme, type scale and text
size setting in light, dark and pure-black modes, with no hardcoded
colours.

#### Scenario: Theme change
- **WHEN** the owner switches theme or wallpaper palette
- **THEN** open surfaces redraw in the new colours

### Requirement: Controls work locally
Inputs on a surface SHALL update the surface's own state immediately.
Values derived from that state with catalog functions, including
arithmetic, SHALL update with no request to the gateway or the model.

#### Scenario: Local calculator
- **WHEN** the owner changes an input on a calculator surface while
  offline
- **THEN** the result updates and no request is sent

#### Scenario: Chart follows a slider
- **WHEN** the owner moves a slider bound to a chart's data
- **THEN** the chart redraws from the new value

### Requirement: Local state survives the screen being rebuilt
A surface's local state SHALL survive rotation, folding and unfolding,
scrolling out of view, and the app being recreated by the system.

#### Scenario: Rotate mid-edit
- **WHEN** the owner types into a field and rotates the device
- **THEN** the typed text and the other inputs are unchanged

### Requirement: Validation controls submission
A surface SHALL be able to declare checks on its inputs. A submit control
SHALL be disabled while a check it depends on fails, and the failing
input SHALL show why.

#### Scenario: Required field empty
- **WHEN** a required field is empty
- **THEN** the submit button is disabled and the field shows a message

### Requirement: Surfaces are accessible
Every interactive element SHALL have a label, a touch target of at least
48dp, and a sensible focus order. Charts and diagrams SHALL expose their
values and structure as text. Motion SHALL respect the reduced-motion
setting.

#### Scenario: Screen reader on a chart
- **WHEN** a screen reader focuses a chart
- **THEN** it reads the title and the data values

#### Scenario: Reduced motion
- **WHEN** the system asks for reduced motion
- **THEN** surfaces appear and update without animation

### Requirement: Surfaces fit the transcript
A surface SHALL lay out within the chat column without a nested vertical
scroll area. Content too wide or too long for the column SHALL scroll
sideways within its own component or be offered in an expanded view.

#### Scenario: Wide table
- **WHEN** a table is wider than the column
- **THEN** the table scrolls sideways and the transcript still scrolls
  normally

### Requirement: Streaming surfaces show progress
While a surface is still arriving, the app SHALL draw the parts that are
complete and show that more is coming. Parts that reference content not
yet received SHALL be left out until it arrives.

#### Scenario: Card arriving
- **WHEN** a surface's title and first row have arrived but the chart has
  not
- **THEN** the title and row are shown with a progress indicator

### Requirement: Links and external actions need a tap
A surface SHALL open a link or leave the app only from a tap by the
owner, and only for web links. Other link schemes SHALL be refused.

#### Scenario: Link on load
- **WHEN** a surface tries to open a link without a tap
- **THEN** nothing opens

#### Scenario: Unsafe scheme
- **WHEN** a button's link is not a web link
- **THEN** the app refuses to open it

### Requirement: Surfaces can be inspected
With the developer setting on, the owner SHALL be able to open an
inspector for any surface showing its id, renderer, revision, validation
state, payload and fallback text, with a copy action.

#### Scenario: Inspect a card
- **WHEN** the owner long-presses a surface with the developer setting on
- **THEN** the inspector opens for that surface
