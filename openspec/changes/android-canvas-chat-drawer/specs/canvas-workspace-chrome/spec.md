# Spec Delta

## Purpose

Defines the controls around an open canvas: the mode chip, the title-bar
actions, the floating create toolbar, the selection action mode and Fit,
and how they make room for the chat drawer without removing any action.

## ADDED Requirements

### Requirement: The canvas shows one mode chip
An open canvas SHALL show exactly one chip saying Editing or Read only,
floating at the top start of the canvas. The reason for read-only or
offline queueing SHALL stay available next to it. The page SHALL NOT show
a second mode badge.

#### Scenario: Editing
- **WHEN** an editable canvas is open
- **THEN** one Editing chip is visible and no other mode label is on screen

#### Scenario: Read only
- **WHEN** a canvas is open read-only because the gateway closed it
- **THEN** one Read only chip is shown with the reason beside it

### Requirement: Add image and Share are in the title bar
Add image (when the app can pick images) and Share as image SHALL be
actions in the workspace title bar beside the title, with their existing
enabled conditions. Ask about the selection SHALL remain available as a
native action while a selection exists. Notes about saving, refusals and
sent actions SHALL still be shown and dismissible.

#### Scenario: Title bar actions
- **WHEN** an editable canvas has loaded
- **THEN** the title bar offers Add image and Share as image, and both work as before

### Requirement: The create toolbar floats over the canvas
In edit mode the canvas SHALL offer Node, Note, Group, Card, Image (with
its waiting count) and Select more in one floating toolbar near the bottom
of the visible canvas. Fit SHALL be a separate control at the top end. In
read-only mode Select more and Fit SHALL remain. Each control SHALL have a
target of at least 48dp and its existing accessible name; labels SHALL be
shown when there is room.

#### Scenario: Cover screen toolbar
- **WHEN** an editable canvas is open on a 360dp-wide screen with the drawer collapsed
- **THEN** the six create controls are reachable in the floating toolbar above the drawer and Fit is at the top end

### Requirement: A selection switches the toolbar to an action mode
While elements are selected, the floating toolbar SHALL become a selection
bar. It SHALL name the selection and offer Select more and Clear. Ask
SHALL be the emphasized action. Open, Thread, Edit, Connect, Attach note
and Delete SHALL appear only under their existing conditions. Clearing the
selection SHALL return the create toolbar.

#### Scenario: One node selected
- **WHEN** the owner selects one node in edit mode
- **THEN** the bar shows its name, an emphasized Ask, Thread, Edit and Delete, Select more and Clear

#### Scenario: A live card selected
- **WHEN** the owner selects one live card
- **THEN** Open appears before Ask, and Ask is named "Ask about this card"

### Requirement: Canvas controls make room for the drawer
The floating toolbar, the selection bar and Fit's framing SHALL stay clear
of the part of the canvas the drawer and the keyboard cover, and SHALL
follow the drawer as it moves. When too little canvas remains, the
toolbars SHALL hide rather than overlap the drawer.

#### Scenario: Drawer at peek
- **WHEN** the bottom drawer is at peek
- **THEN** the floating toolbar sits above the drawer and Fit frames the content in the canvas area left visible
