# Spec Delta

## ADDED Requirements

### Requirement: Folded idle steering composer
On a thread worker's page, while the steering field does not have focus, the steering composer SHALL fold into one row inside the same floating card: the steering field as a single line followed by the controls the page currently offers for that thread. Focusing the field SHALL restore the page's existing expanded steering UI unchanged. Folding SHALL follow focus only, never a typing pause.

#### Scenario: Reading a running worker
- **WHEN** a running thread's page is open, steering is supported, and the steering field is not focused
- **THEN** the steering composer is one row with the steer hint, Stop and a disabled Steer send, and no attach, voice or model control is added

#### Scenario: Tapping the folded steering field
- **WHEN** the user taps the folded steering field
- **THEN** the field gains focus and the page's existing expanded steering UI appears with the same keys, sizes and layout as before this change

#### Scenario: Pause while typing a steer
- **WHEN** the user stops typing while the steering field keeps focus, or the keyboard is hidden while it keeps focus
- **THEN** the steering composer stays expanded

#### Scenario: Back to scrolling the worker transcript
- **WHEN** the steering field has focus and the user drags the worker transcript vertically, including from message text
- **THEN** the field gives up its focus and the steering composer folds, keeping any draft and selection, while automatic or nested scrolling leaves it expanded; the next tap on the field expands it again

#### Scenario: Finished thread that can be continued
- **WHEN** a finished thread that the gateway can continue is open and the field is not focused
- **THEN** the folded row shows the follow-up hint and Continue, and no Stop

### Requirement: Folded steering keeps draft, actions and target
Folding and expanding the thread steering composer SHALL keep the same field, its draft, cursor and selection, the status line, and the existing availability of Stop, Steer send and Continue. Every steering action SHALL still go only to that page's thread, never to the parent chat or another thread.

#### Scenario: Unsent steer draft
- **WHEN** the user types a steer, selects a word and taps the worker transcript
- **THEN** the row folds with the draft's first line ellipsized and Steer send enabled, and tapping the field restores the draft with the same selection

#### Scenario: Steering from the folded row
- **WHEN** the user taps Steer send in the folded row
- **THEN** the steer is delivered to that page's thread only, the parent chat's composer draft is unchanged, and no other thread receives it

#### Scenario: Steering unsupported
- **WHEN** the gateway reports the thread does not accept steering and the field is not focused
- **THEN** the folded row keeps the field and controls disabled exactly as the expanded UI does, with the explanation still shown

#### Scenario: Steer that did not land
- **WHEN** a steer did not land and its text came back into the field while folded
- **THEN** the folded row shows that text and the status line still states the steer did not land

## MODIFIED Requirements

### Requirement: Approvals raised by threads
An approval, secret or sudo request raised by a thread SHALL be presented in
the parent chat's screen and SHALL name the thread that raised it. Answering
it SHALL answer only that request. An approval request SHALL appear as an
inline approval card in the parent chat's transcript; secret and sudo
requests keep their existing presentation.

#### Scenario: Thread asks for approval
- **WHEN** the "Check CI matrix" thread needs approval to run a command
- **THEN** an inline approval card appears in the parent chat's transcript, names "Check CI matrix", no sheet covers the chat, and Allow or Deny goes back to that thread's request

#### Scenario: Thread approval while the user is in another chat
- **WHEN** a thread raises an approval while its parent chat is not open
- **THEN** a notification names the chat and the thread, and opening it shows the inline approval card in the parent chat
