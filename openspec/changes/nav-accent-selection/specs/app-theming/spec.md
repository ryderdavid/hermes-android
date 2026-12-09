# Spec Delta

## MODIFIED Requirements

### Requirement: Expressive navigation bar
The bottom navigation bar SHALL be 64dp tall (plus system insets) with labels always shown. The
bar and the navigation rail SHALL mark the selected destination without an indicator container:
its icon (the Phosphor fill glyph) and its label SHALL use the `primary` colour and the label SHALL
be semibold, while unselected destinations use `onSurfaceVariant`. When a destination becomes
selected its icon SHALL spring from 85% to full size (damping ratio 0.6, stiffness 800), except on
first build and when the platform asks to reduce animations. This deviates from the Material 3
Expressive `secondaryContainer` active indicator by owner decision (2026-12-08).

#### Scenario: Phone width
- **WHEN** the workspace shows on a phone
- **THEN** the navigation bar is 64dp tall and every destination shows its label

#### Scenario: Selected destination
- **WHEN** a destination is selected
- **THEN** no pill is drawn behind it, and its icon and label are drawn in `primary` with a semibold label

#### Scenario: Tap response
- **WHEN** the user taps an unselected destination and animations are enabled
- **THEN** its icon springs from 85% to full size with a small overshoot

#### Scenario: Reduced motion
- **WHEN** the platform asks to reduce animations
- **THEN** the selected icon changes without the spring

#### Scenario: Project edge-to-edge navigation
- **WHEN** the project screen is visible with the keyboard closed
- **THEN** its navigation area and the space behind the system gesture indicator have an opaque themed background, and scrolling content stays above them
