# chat-transcript-presentation Specification

## Purpose
Define how Android chat presents tool activity, machine notices, and images attached by the user.

## Requirements

### Requirement: Compact tool activity rows
Individual and grouped tool-call rows, and Hermes review notices (memory and self-improvement reviews), SHALL have a 40dp minimum height at standard text size, grow to accommodate scaled text, and retain separate full-width tap targets and accessible detail actions. Reasoning, fold, background-task notice and process-completion rows SHALL retain the 48dp minimum.

#### Scenario: Consecutive tool calls
- **WHEN** a completed or running turn displays consecutive individual or grouped tool rows
- **THEN** the compact rows remain independently actionable without overlapping hit targets, and tapping a row opens its own details

#### Scenario: Review notices among tool rows
- **WHEN** consecutive Hermes review notices, or a mix of review notices and tool rows, are shown live or after the chat is reopened
- **THEN** each review row has the same 40dp pitch as a tool row and abuts its neighbours without gap or overlap, keeps its review glyph, text, accessible button label and detail sheet, and a tap just inside its edges opens its own details

### Requirement: Machine process completions are not user messages
A typed process-completion record SHALL render as one compact Hermes activity entry with a safe summary, not as a user message or a retry/edit input. Its assistant follow-up SHALL remain visible.

#### Scenario: Live completion and reopening history
- **WHEN** a background process completes and the chat is later reopened
- **THEN** both views preserve the record's origin and order, without a duplicate row, raw command/output in a user bubble, or a hidden assistant follow-up

#### Scenario: Human quotes a completion
- **WHEN** a human sends text that resembles a process completion
- **THEN** it remains an ordinary user message; text matching does not determine authorship

### Requirement: Native Hermes review icon
A Hermes review row and its detail sheet SHALL show the same rounded Material fact-check glyph. Only the known decorative prefix on a typed review notice SHALL be removed from display.

#### Scenario: Review with a generated prefix
- **WHEN** a review starts with the known floppy-disk marker
- **THEN** the row and details omit that marker while retaining the notice identity, other emoji, selectable text, and its full-width tap target (40dp, like a tool row)

### Requirement: User photo rounded-square thumbnails
Images attached by the user to a chat message SHALL render inside its bubble as compact cropped rounded squares using the shared Expressive card radius, without distortion. A tap SHALL open the uncropped original. Captions, long-press actions, and assistant media SHALL keep their behavior.

#### Scenario: Cropping and opening a user photo
- **WHEN** a portrait, landscape, or square image attached by the user is shown live or after history reload
- **THEN** portrait uses a top anchor, landscape uses its leading edge, square fits the thumbnail, and the entire source is available in the viewer
