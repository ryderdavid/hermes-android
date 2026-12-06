## ADDED Requirements

### Requirement: Inline surfaces take no two-axis gestures
An inline surface SHALL NOT take two-axis drags, pan or zoom (placement
rule G1). A Diagram larger than its inline box SHALL be drawn scaled to
fit, down to a readable floor, and SHALL offer the expanded view for pan
and zoom.

#### Scenario: Large diagram inline
- **WHEN** a 30-node Diagram is larger than its inline box
- **THEN** it is drawn scaled to fit with an expand control, and dragging
  on it scrolls the chat

### Requirement: Streamed row text is clamped to one line inline
Text in rows that stream in SHALL be clamped to one line with an
ellipsis while inline, so a changing wrap never changes the card's
height. The full text SHALL be shown in the expanded view.

#### Scenario: Long row label
- **WHEN** a streamed row's label is longer than the column
- **THEN** the label shows on one line with an ellipsis inline, and in
  full in the expanded view

### Requirement: Space for arriving parts is reserved and updates are coalesced
The space for parts not yet drawn SHALL already be reserved, from the
surface's `size_hint`, as skeletons shaped like the components they
stand for. Events that arrive within one frame SHALL be applied together
after that frame, causing one layout, not several. A chart SHALL be
drawn only once its data is complete, into a box of fixed aspect ratio
that was already reserved.

#### Scenario: Burst of updates
- **WHEN** five data updates for one surface arrive within one frame
- **THEN** the card lays out once for all five

### Requirement: Local edits are tied to the revision they were made on
Local edits SHALL be stored per surface and revision on the device.
After the app is recreated they SHALL be re-applied only if the surface
is still at that revision. If the gateway has a newer revision, the
edits SHALL be dropped and the card SHALL say so in one line.

#### Scenario: Process death with a slider moved
- **WHEN** the owner moves a calculator slider, the system kills the app,
  and the surface is still at the same revision on return
- **THEN** the slider is where the owner left it

#### Scenario: Surface moved on while the app was gone
- **WHEN** the same happens but the agent sent a new revision meanwhile
- **THEN** the card shows the new revision with a one-line note that the
  earlier local change was not kept

### Requirement: View state is restored, documents are not
View state such as the scroll anchor and which surface is expanded SHALL
be restored through Flutter's restoration framework. Documents SHALL
never be stored there; they SHALL come from the gateway.


#### Scenario: App killed while a surface is expanded
- **WHEN** the system kills the app while a surface is expanded and the
  chat is scrolled up, and the owner returns
- **THEN** the same surface is expanded, the reading position is
  restored, and the surface's document is fetched from the gateway
