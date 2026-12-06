## ADDED Requirements

### Requirement: Quantitative visuals declare provenance, unit and time
Every `Chart`, `Metric` and `Sparkline` written against catalog version 1.1
SHALL carry `provenance` (`measured`, `estimated` or `illustrative`), a
non-empty `unit` and `as_of`. A `Chart` MAY give each point an `interval`,
except on `illustrative` data. The app SHALL show a footer chip with the
unit, the time and, when not measured, the provenance word. A version 1
component without these fields SHALL show the chip as "Source not
stated".

#### Scenario: Measured metric
- **WHEN** a `Metric` arrives with `provenance: measured`, `unit: "ms"` and
  an `as_of` timestamp
- **THEN** the number is drawn with a chip showing "ms" and the time in the
  device's locale and time zone

#### Scenario: Forecast chart
- **WHEN** a `Chart` has a measured series and an estimated series with
  intervals
- **THEN** the chip names the unit, the time and "estimate"

#### Scenario: Old chart
- **WHEN** a stored version 1 `Chart` without provenance is drawn
- **THEN** its chip reads "Source not stated" and the chart is otherwise
  unchanged

### Requirement: Estimates are drawn as estimates
The app SHALL draw `estimated` and `illustrative` series with a dashed
stroke and a legend entry marked "estimate" or "illustration", SHALL draw
each `interval` as a shaded band between its bounds beneath the line, and
SHALL draw `measured` series with a solid stroke. The screen-reader summary
SHALL say which series are estimated or illustrative and give the interval
level when one is set.

#### Scenario: Estimated series
- **WHEN** a line chart has one measured and one estimated series
- **THEN** the measured line is solid, the estimated line is dashed, and
  the legend marks the second as an estimate

#### Scenario: Interval band
- **WHEN** an estimated series has per-point intervals at a 90% level
- **THEN** a shaded band spans each point's bounds and TalkBack reads that
  the series is estimated with a 90% interval

### Requirement: Charts that do not fit fail closed to a table
When a `Chart`'s data cannot be drawn by its `kind`, or drawing fails, the
app SHALL draw a `Table` built from the same series values, with a one-line
note giving the reason, instead of only the summary. The summary SHALL stay
the screen-reader text. When the data cannot form a table, the app SHALL
show the summary alone. The gateway SHALL refuse at write time a chart
whose data plainly does not fit its `kind`.

#### Scenario: Pie with too many slices
- **WHEN** a stored pie chart has 20 slices
- **THEN** the app shows a two-column table of the slices and the note
  "Shown as a table" with the reason

#### Scenario: Drawing throws
- **WHEN** the chart library throws while drawing a valid-looking chart
- **THEN** the same values appear as a table and the transcript keeps
  scrolling normally

#### Scenario: Unfit chart at write time
- **WHEN** the agent submits a line chart whose points mix numeric and
  text x values
- **THEN** the gateway refuses it and returns the reason to the agent

### Requirement: Diagrams keep their layout across revisions
When a new revision of a `Diagram` arrives for a surface already drawn, the
app SHALL keep every existing node's layer and its relative order within
that layer, SHALL place new nodes by the barycenter of their neighbours,
and SHALL reorder only new nodes. A full re-layout SHALL happen only when
the owner asks for one or when kept positions would break the diagram's
bounds. Removing a node SHALL NOT reorder the others.

#### Scenario: Add one node
- **WHEN** a 20-node diagram gets a revision that adds one node connected
  to two existing nodes
- **THEN** no existing node changes layer or relative order

#### Scenario: Owner asks to tidy
- **WHEN** the owner asks the agent to tidy up the diagram
- **THEN** the next revision is laid out from scratch

### Requirement: Walkthroughs step through frames
A `Diagram` or `Sequence` MAY carry up to 12 `frames`, each a list of
highlighted ids and a note. The app SHALL draw a stepper with position,
previous, next and the note, highlighting the frame's ids and dimming the
rest. Stepping SHALL be local, SHALL NOT send a turn and SHALL NOT
autoplay. The notes SHALL also be offered as a numbered list. The gateway
SHALL refuse frame ids that do not exist.

#### Scenario: Step through a turn path
- **WHEN** the owner taps next on a diagram with five frames
- **THEN** the second frame's nodes are highlighted, its note shows, and no
  message is sent

#### Scenario: Reduced motion
- **WHEN** reduced motion is on and a diagram has frames
- **THEN** highlights change at once and the notes are listed in order

#### Scenario: Unknown id in a frame
- **WHEN** the agent submits a frame naming a node that does not exist
- **THEN** the gateway refuses it and returns the reason to the agent

### Requirement: Time-ordered flows use Sequence
The catalog SHALL include a `Sequence` component: 2 to 8 actors, 1 to 40
messages (sender, receiver, label, kind `sync`, `async`, `reply` or
`self`), optional frames and a required summary. The app SHALL draw actor
columns with lifelines and message rows in order, with no coordinates from
the agent. Under 600dp with more than four actors, the inline card SHALL
show four columns and a hint; the expanded view SHALL show all.

#### Scenario: Protocol handshake
- **WHEN** the agent sends a Sequence of 3 actors and 6 messages
- **THEN** the app draws three lifelines and six arrows in order, with a
  self-message as a loop and a reply as a dashed arrow

#### Scenario: Wide sequence on a phone
- **WHEN** a Sequence with 6 actors is shown on a 412dp screen
- **THEN** the card shows four columns and a "2 more actors" hint, and the
  expanded view shows all six

### Requirement: Complex statistical views open in a trusted Vega-Lite view
A statistical view that the `Chart` vocabulary cannot express SHALL be sent
as a Vega-Lite specification with inlined data and the same `provenance`,
`unit` and `as_of` fields. It SHALL be drawn by the Hermes-bundled `vega`,
`vega-lite` and `vega-interpreter` in the trusted host page, with no `eval`
and no network. Inline, the app SHALL show a static preview; brushing and
cross-filtering SHALL work only in the workspace. The gateway SHALL refuse
a specification that loads data from a URL.

#### Scenario: Faceted analysis
- **WHEN** the agent sends a faceted Vega-Lite view of benchmark results
- **THEN** the transcript shows a static preview and the workspace shows
  the live view with the provenance chip

#### Scenario: Remote data
- **WHEN** a Vega-Lite specification names `data.url`
- **THEN** the gateway refuses it and returns the reason to the agent

### Requirement: The agent is told the honesty and diagram rules
When `ui_render` is in the agent's tools, the gateway SHALL add an "Honest
numbers" and a "Diagrams, sequences and walkthroughs" block to the surface
prompt. They SHALL cover the provenance, unit, as_of and interval fields,
the Table fallback, Sequence for time order and Diagram for structure,
frames instead of more cards, and canvas for diagrams over 40 nodes. When
`ui_render` is absent, neither block SHALL be sent.

#### Scenario: Surface tools present
- **WHEN** a turn's tools include `ui_render`
- **THEN** the prompt holds both blocks

#### Scenario: Surface tools absent
- **WHEN** a turn's tools do not include `ui_render`
- **THEN** neither block is in the prompt

### Requirement: Catalog version 1.1 is shared and additive
The Hermes catalog SHALL be version 1.1, kept as byte-identical JSON in
the gateway and the app, with the app's generated code regenerated from
it. Version 1.1 SHALL add `Sequence`, `provenance`, `unit` and `as_of`
on `Chart`, `Metric` and `Sparkline`, an optional per-point `interval`
on `Chart`, and `frames` on `Diagram` and `Sequence`, and SHALL remove
or rename nothing. The app SHALL advertise both catalog ids and draw
either with one renderer.

#### Scenario: Catalog copies match
- **WHEN** the catalog JSON changes in either repository
- **THEN** a test in each repository fails until both copies are
  byte-identical and the app's generated catalog code is regenerated

#### Scenario: Stored version 1 surface
- **WHEN** the app opens a conversation holding a surface written against
  catalog version 1
- **THEN** the surface is drawn as before by the version 1.1 renderer
