# Spec Delta

## ADDED Requirements

### Requirement: Components come from the Material libraries
Material 3 Expressive components, shapes and motion SHALL come from the
`material_ui` package, or from `material_3_expressive` where `material_ui`
has no such component, rather than from hand-built approximations. A widget
the libraries cannot provide MAY stay custom only when the reason is
recorded in the `material-ui-library` design.

#### Scenario: Shapes
- **WHEN** a project, connection or agent mark is drawn
- **THEN** its shape is a `MaterialShapes` shape from material_ui

#### Scenario: Menus
- **WHEN** the user opens the server menu or an overflow menu
- **THEN** it is the M3E menu component from the library

#### Scenario: Navigation
- **WHEN** the workspace shows its navigation bar or rail
- **THEN** it is the library's M3E navigation bar or rail, keeping the accent selection of `nav-accent-selection`

### Requirement: Packages on the bundled Material library keep the app's look
Packages still drawn with Flutter's bundled Material library SHALL receive a
theme generated from the app theme and that library's localizations, so
their controls use the app's colours, type scale, filled fields and reduced
motion.

#### Scenario: Agent form
- **WHEN** an agent-drawn form shows a text field and a check box
- **THEN** the field is the app's filled field at the app's type size, and with reduced motion nothing ripples

## MODIFIED Requirements

### Requirement: Spring motion
Shape and position changes on primary controls (connected-button selection, theme changes, navigation selection) SHALL animate with the library's Material 3 Expressive spring tokens rather than fixed-duration easing. Icon buttons change shape with the motion material_ui gives the expressive variant.

#### Scenario: Connected button selected
- **WHEN** the user selects a button in a connected group
- **THEN** its corners morph to fully round with the library's motion

#### Scenario: Send becomes Stop
- **WHEN** a turn starts
- **THEN** the send button becomes the square Stop shape with material_ui's icon button shape motion
