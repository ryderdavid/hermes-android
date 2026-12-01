# Spec Delta

## ADDED Requirements

### Requirement: Folded idle composer
While the message field does not have focus, the composer SHALL fold into one row inside the same floating card: attach, the message field as a single line, then Stop when a turn runs, dictation, and Send/Steer. Focusing the field SHALL restore the existing expanded composer unchanged. Folding SHALL follow focus only, never a typing pause.

#### Scenario: Reading the chat
- **WHEN** a chat is open with an empty draft and the message field is not focused
- **THEN** the composer is one row showing attach, a "Tap to type…" field, dictation and a disabled Send, and the model pill is not shown

#### Scenario: Tapping the folded field
- **WHEN** the user taps the folded field
- **THEN** the field gains focus and the existing expanded composer appears with the field above the controls row and the model pill, with the same keys, sizes and layout as before this change and no added inner outline

#### Scenario: Pause while typing
- **WHEN** the user stops typing for any length of time while the field keeps focus
- **THEN** the composer stays expanded and the field keeps focus

#### Scenario: Keyboard hidden while focused
- **WHEN** the keyboard is hidden but the field keeps focus
- **THEN** the composer stays expanded

#### Scenario: Back to scrolling the transcript
- **WHEN** the field has focus and the user drags the transcript vertically, including from message text
- **THEN** the field gives up its focus and the composer folds, keeping any draft, cursor and selection, and the next tap on the field expands it again

#### Scenario: Automatic transcript movement
- **WHEN** the field has focus and the transcript moves without the user dragging it (end alignment, streaming follow, Go to end, keyboard insets) or a scrollable inside a message scrolls
- **THEN** the field keeps focus and the composer stays expanded

### Requirement: Folding preserves the draft and actions
Folding and expanding SHALL keep the same TextField instance, its draft, cursor and selection, and SHALL NOT change send eligibility, Stop, Steer or dictation behaviour. A folded non-empty draft SHALL show as one ellipsized line.

#### Scenario: Unsent draft
- **WHEN** the user types a two-line draft, selects a word and taps the transcript
- **THEN** the composer folds showing the draft's first line ellipsized with an enabled Send, and tapping the field restores both lines with the same selection

#### Scenario: Turn running while folded
- **WHEN** a turn is running and the field is not focused
- **THEN** the folded row shows Stop, dictation and Send/Steer, and Stop stops the turn as before

### Requirement: In-progress composer content stays expanded
While attachment drafts, a reply quote or active dictation are present, the composer SHALL stay expanded even when the field is not focused.

Compaction SHALL appear as a live status row at the end of the transcript. Starting compaction SHALL preserve composer focus and folding state.

#### Scenario: Attachments while reading
- **WHEN** two photos are attached and the user taps the transcript
- **THEN** the drafts tray, its move and remove controls, and the controls row stay visible

### Requirement: Fold keeps the transcript end
When the composer folds or expands while the transcript is at its end, the transcript SHALL stay at its end, and its end padding SHALL follow the measured composer region.

#### Scenario: Folding at the end of the transcript
- **WHEN** the transcript is at its end and the field loses focus
- **THEN** the last message stays just above the folded card

## MODIFIED Requirements

### Requirement: One controls row
In the expanded composer, one row below the field SHALL hold, left to right: attach, the model pill, then right-aligned Stop when applicable, dictation, and Send/Steer. Attach, dictation and Send/Steer SHALL be 44dp circles inside 48dp touch targets. Stop SHALL be a separate tonal rounded square inside a 48dp touch target. The folded composer SHALL use its single row instead.

#### Scenario: Control placement
- **WHEN** the message field has focus and the viewport is not short
- **THEN** attach, the model pill, mic and Send appear on one row under the field

#### Scenario: Stop does not displace Send or Voice
- **WHEN** a turn starts or ends
- **THEN** Stop appears to the left of Voice only while available and the centers of Voice and Send/Steer do not move

### Requirement: Model pill
The expanded composer SHALL show the chat's model and, when known, its thinking effort in a tonal stadium pill reading `<model> · <effort>`, with the effort in the on-surface-variant colour (key `composer-model-pill`, semantics label "Model and effort"); tapping it SHALL open the per-chat model sheet. The pill SHALL be disabled while a turn runs, while history resyncs, or while the model is loading or changing. It SHALL be the only chat-screen entry to the model sheet and SHALL be hidden only while the composer is folded.

#### Scenario: Changing model from the composer
- **WHEN** the user taps the model pill
- **THEN** the per-chat model and thinking-effort sheet opens

#### Scenario: Model and effort label
- **WHEN** the chat uses `claude-opus-5-5` with thinking effort High
- **THEN** the pill reads "claude-opus-5-5 · High", with "· High" in the on-surface-variant colour

#### Scenario: Effort unknown
- **WHEN** the chat has no known thinking effort
- **THEN** the pill shows the model alone

#### Scenario: Blocked while history resyncs
- **WHEN** the chat is re-fetching its authoritative history after a reattach
- **THEN** the pill is disabled and tapping it does not open the sheet

#### Scenario: App bar does not open the sheet
- **WHEN** the user taps the chat app bar title
- **THEN** the model sheet does not open

#### Scenario: Reaching the model while folded
- **WHEN** the composer is folded and the user taps the field
- **THEN** the expanded composer shows the model pill in its usual place, enabled or disabled as above
