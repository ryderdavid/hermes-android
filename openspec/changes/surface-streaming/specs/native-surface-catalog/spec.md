# Spec Delta

## Purpose

How a native surface behaves while it is still streaming.

## ADDED Requirements

### Requirement: Controls stay inert until the surface is ready
While a surface is streaming, its buttons, fields, sliders, toggles and
local bindings SHALL NOT respond to input and SHALL be shown in the
standard disabled state. They SHALL become live when the committed
snapshot arrives.

#### Scenario: Tap during streaming
- **WHEN** the owner taps a button on a card that is still streaming
- **THEN** nothing happens and no action is sent

#### Scenario: Card commits
- **WHEN** the committed snapshot arrives
- **THEN** the same button responds to a tap

### Requirement: A streaming card grows without moving the reader
A streaming card SHALL draw its parts into space reserved from the
streamed `size_hint`, apply arriving parts at most once per frame, clamp
streamed row text to one line, and keep the line being read in place
under the placement rules of `surface-placement-rules`.

#### Scenario: Rows stream in above the reader
- **WHEN** a card above the reader's position streams four rows
- **THEN** the line being read does not move

#### Scenario: Burst of parts
- **WHEN** ten parts arrive within one frame
- **THEN** the card lays out once for that frame

### Requirement: Streaming is announced once to assistive technology
A screen reader SHALL hear once that a card is arriving and once that it
is ready, not every streamed part.

#### Scenario: TalkBack while a card streams
- **WHEN** a card streams eight rows with TalkBack on
- **THEN** TalkBack announces that the card is arriving and, at commit,
  that it is ready, and nothing in between
