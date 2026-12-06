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
