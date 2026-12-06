## MODIFIED Requirements

### Requirement: Expressive loading and progress
Work in progress SHALL use the shape loading indicator (a rotating, pulsing expressive shape on a container) and running jobs SHALL show wavy progress where progress is known. Every indeterminate spinner in the app SHALL use the Material 3 Expressive loading indicator as androidx defines it: a morph every 650 ms through 7 shapes on a spring (damping 0.6, stiffness 200), a quarter turn per morph plus a steady turn every 4666 ms, a 38 dp shape in a 48 dp box. Under reduced motion it SHALL show a still shape. Sources for the indicator values: hmy-iid2.1 (artboard 28).

#### Scenario: Turn running
- **WHEN** Hermes is working on a turn
- **THEN** the chat's session mark in the app bar runs the shape loading morph (no separate corner spinner), not a circular spinner

#### Scenario: Any spinner
- **WHEN** any screen shows indeterminate loading
- **THEN** it shows the Expressive loading indicator morphing every 650 ms in a 48 dp box, and a still shape when animations are off
