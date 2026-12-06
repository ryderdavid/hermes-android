## ADDED Requirements

### Requirement: An oversized diagram opens in the canvas
A `Diagram` with more than 40 nodes SHALL NOT be drawn natively inline.
The app SHALL show a poster with the node count, the summary and "Open in
canvas". Opening it SHALL create a linked canvas of the nodes and edges,
laid out once by the bundled `@dagrejs/dagre`, with positions stored as
ordinary canvas bounds; reopening SHALL reuse it. The agent SHALL NOT see
or write coordinates. A layout library not under MIT, BSD or Apache-2.0
SHALL need its licence recorded in the design first.

#### Scenario: Large dependency graph
- **WHEN** the agent sends a Diagram of 92 nodes
- **THEN** the transcript shows a poster reading "92 nodes · Open in
  canvas", and opening it shows a laid-out canvas with 92 node elements

#### Scenario: Reopen
- **WHEN** the owner moves some nodes, closes the canvas and taps "Open in
  canvas" again
- **THEN** the same canvas opens with the moved positions kept

#### Scenario: Small diagram
- **WHEN** a Diagram has 40 nodes or fewer
- **THEN** it is drawn natively in the transcript and no canvas is created
