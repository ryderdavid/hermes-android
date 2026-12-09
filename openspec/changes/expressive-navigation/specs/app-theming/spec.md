# Spec Delta

## MODIFIED Requirements

### Requirement: Expressive navigation bar
The workspace's narrow-window navigation SHALL be the floating navigation
bar defined by `expressive-navigation` (72 dp with labels, 64 dp compact,
plus the system inset below it) with a secondary-container pill. The
project screen's bottom navigation bar SHALL stay 64dp tall (plus system
insets) with a secondary-container pill indicator and labels always shown.

#### Scenario: Phone width
- **WHEN** the workspace shows on a phone at least 390 dp wide
- **THEN** the floating navigation bar is 72dp tall and every destination shows its label

#### Scenario: Project edge-to-edge navigation
- **WHEN** the project screen is visible with the keyboard closed
- **THEN** its navigation area and the space behind the system gesture indicator have an opaque themed background, and scrolling content stays above them
