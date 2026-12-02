# Spec Delta

## Purpose

Updates how a canvas opens on a wide or unfolded screen: the conversation
is a trailing drawer beside the canvas rather than a side-by-side split.

## MODIFIED Requirements

### Requirement: A canvas appears as a preview that opens into a workspace
A canvas surface SHALL show a compact preview in the transcript with a
control to open it. On a narrow screen it SHALL open full screen with the
conversation in a bottom drawer. On a wide or unfolded screen it SHALL
open with the conversation in a trailing drawer beside the canvas.

#### Scenario: Phone
- **WHEN** the owner opens a canvas on a folded phone
- **THEN** the canvas fills the screen with the chat in a collapsed bottom drawer, and Back returns to the chat once the drawer is collapsed

#### Scenario: Unfolded
- **WHEN** the owner opens a canvas on an unfolded device
- **THEN** the conversation and the canvas are shown side by side, the conversation in a trailing drawer
