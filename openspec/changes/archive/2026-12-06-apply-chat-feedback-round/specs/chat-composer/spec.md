# Spec Delta

## ADDED Requirements

### Requirement: Reply quote above the draft
When the user replies to a Hermes reply, the floating composer SHALL show the quote inside the card, above and separate from the text field, with an accessible remove control in its own 48 dp target. The quote alone SHALL not enable Send. Selecting, switching or removing it SHALL keep the same TextField, its focus, draft and attachments. A long quote SHALL show a bounded preview while the whole quote is sent.

#### Scenario: Quote with the keyboard open on a narrow screen
- **WHEN** a long quote is selected on a narrow screen with large text and the keyboard open
- **THEN** the quote shows at most three lines, the regular card reserves 56 dp for it before going compact, and the field and Send stay on screen above the keyboard without overflow

## MODIFIED Requirements

### Requirement: One controls row
Below the field, one row SHALL hold, left to right: attach, the model pill, then right-aligned Stop when applicable, dictation, and Send/Steer. Attach, dictation and Send/Steer SHALL be 44dp circles inside 48dp touch targets. Stop SHALL be a separate tonal rounded square inside a 48dp touch target.

#### Scenario: Control placement
- **WHEN** the composer is idle
- **THEN** attach, the model pill, mic and Send appear on one row under the field

#### Scenario: Stop does not displace Send or Voice
- **WHEN** a turn starts or ends
- **THEN** Stop appears to the left of Voice only while available and the centers of Voice and Send/Steer do not move

### Requirement: Compact single row on short viewports
On a short viewport the composer SHALL use one bottom-aligned row (attach, field, Stop when applicable, dictation, Send/Steer), retaining the same TextField instance, focus, selection, and draft. When attachment drafts are present the regular card's minimum SHALL include 56dp for one draft row, so the tray never shrinks to a sliver.

#### Scenario: Landscape keyboard
- **WHEN** the keyboard leaves less height than the regular card needs
- **THEN** the controls remain visible above the keyboard without overflow, and the field keeps focus

#### Scenario: Landscape keyboard with attachment drafts
- **WHEN** two photos are attached and the keyboard leaves room for the regular card but not for a draft row as well
- **THEN** the composer uses the compact row, the drafts tray keeps its full share of the height, and each draft's move and remove controls stay reachable

### Requirement: Send button sizing and state
The trailing button SHALL remain a circular Send/Steer action, enabled only when the existing send eligibility is satisfied. It SHALL never become Stop. The separate Stop SHALL stop the active turn using the existing stop behavior.

#### Scenario: Typing enables send
- **WHEN** the user types the first character in an idle composer
- **THEN** the trailing button becomes an enabled primary-colored Send button

#### Scenario: Turn in progress
- **WHEN** the agent is streaming a response
- **THEN** the separate Stop control is available, and the trailing action stays in its Send/Steer slot, disabled when there is nothing eligible to send

### Requirement: Steer-send while a turn runs
While a turn runs and the draft is eligible, the trailing Send/Steer button SHALL submit it through the same busy path. The gateway's existing `busy_input_mode` SHALL determine whether to interrupt, queue, or steer. The separate Stop action SHALL not submit or clear the draft.

#### Scenario: Steering a running turn
- **WHEN** the agent is streaming and the user activates the trailing action with an eligible draft
- **THEN** the draft is submitted for the configured busy-input behavior rather than invoking the Stop action
