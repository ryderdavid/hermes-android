## ADDED Requirements

### Requirement: Surfaces carry a structural size hint
Once a surface's component structure is complete, the gateway SHALL send
a structural `size_hint` with it: the kinds of blocks it holds, their
row counts, and the aspect ratio of each chart or diagram box, never
pixel sizes. The app SHALL reserve the height the hint implies, at its
own width and text scale, from the first frame the surface appears. A
surface without a `size_hint` SHALL be shown as before.

#### Scenario: Height reserved before data
- **WHEN** a surface with a header, five rows and a chart arrives, and its
  row values are still streaming
- **THEN** the card takes its final height on the first frame and does not
  grow as the rows fill in

#### Scenario: Gateway without size hints
- **WHEN** a surface arrives with no `size_hint`
- **THEN** the app shows it as it did before this change

### Requirement: A new revision updates its surface in place
A new revision of a surface SHALL update the same element in place,
keyed by `surface_id`, rather than remounting it.

#### Scenario: Revision updates in place
- **WHEN** the agent sends revision 2 of a surface already on screen
- **THEN** the same card updates in place and is not removed and re-added
