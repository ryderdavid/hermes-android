## ADDED Requirements

### Requirement: Harness wrappers are not shown as message text
Displayed message text SHALL drop the gateway's out-of-band user-message wrapper (`[OUT-OF-BAND USER MESSAGE …]` … `[/OUT-OF-BAND USER MESSAGE]`) and keep only the trimmed inner text, including a lone opening or closing marker left by truncated history. Ordinary bracketed text SHALL be left alone. This SHALL apply wherever message text is displayed: chat bubbles, thread transcripts and detail sheets. Sources: hmy-2p3.

#### Scenario: Wrapped user message
- **WHEN** a stored user message reads `[OUT-OF-BAND USER MESSAGE from phone] check the build [/OUT-OF-BAND USER MESSAGE]`
- **THEN** the bubble shows only "check the build"

#### Scenario: Ordinary brackets
- **WHEN** a message contains `[notes]`
- **THEN** it is shown unchanged

### Requirement: Low-chrome code blocks with highlighting
A fenced code block in the transcript SHALL render as one bordered slab. With a fence language, the language label SHALL sit top left and a copy control top right on one header row above the code; without a language, there SHALL be no label and the copy control SHALL sit beside the first line in its own column so code never runs under it. Long lines SHALL scroll sideways. Code in a known language SHALL be highlighted locally with native text spans; unknown, unlabelled or very long code (over 16,000 characters) SHALL render plain. Copy SHALL put the exact source on the clipboard and confirm for 2 seconds by turning the icon into a check and announcing a localized "Code copied" once to screen readers, without a snackbar. Sources: hmy-9j3, hmy-9l9.

#### Scenario: Python block
- **WHEN** a reply contains a fenced `python` block
- **THEN** "python" shows top left, the copy control top right, and keywords and strings are coloured

#### Scenario: Copy with a screen reader
- **WHEN** a TalkBack user activates Copy code
- **THEN** the source is copied, the label changes to "Code copied" and is announced once, and no snackbar appears

### Requirement: Message prose is selectable in place
Prose in main-chat messages SHALL be selectable directly: a long press on an assistant reply SHALL select the word in place with handles and the standard selection toolbar, which SHALL include a "Message actions" entry that opens the message's actions. Code blocks, media and tool rows SHALL sit outside the selection region. A reply with no prose SHALL keep its long-press actions, and screen readers SHALL reach each message action without selecting text. While the composer is focused, a plain tap on prose SHALL leave the keyboard open; a selection made by long press or double tap SHALL take focus, and that selection SHALL clear when focus moves elsewhere. Worker thread transcripts SHALL also allow native text selection. Sources: hmy-u47, hmy-7f7.

#### Scenario: Selecting part of a reply
- **WHEN** the user long-presses a word in an assistant reply
- **THEN** that word is selected in place with handles, without first choosing "Select text", and the toolbar offers Message actions

#### Scenario: Typing, then tapping a reply
- **WHEN** the composer is focused with the keyboard open and the user taps once on a reply
- **THEN** the keyboard stays open and the composer keeps focus

#### Scenario: Double tap while typing
- **WHEN** the composer is focused and the user double-taps a word in a reply, then taps the composer again
- **THEN** the double tap selects the word and takes focus, and the selection clears when the composer regains focus

### Requirement: Conversation summarizing is visible
While the gateway compacts the conversation (a `status.update` of kind `compacting` or `compressing`), the open chat SHALL show a "Summarizing conversation…" row at the end of the transcript with a loading indicator (a still icon under reduced motion), announced as a live region, and the context ring SHALL show its compacting state. The row SHALL clear when compaction finishes, the reply starts streaming, the turn ends or the send fails. Sources: hmy-n9h.

#### Scenario: Compaction during a turn
- **WHEN** the gateway reports that it is compacting the open chat's conversation
- **THEN** "Summarizing conversation…" shows at the end of the transcript and disappears when the first reply text arrives

#### Scenario: Another chat compacts
- **WHEN** a different chat's session reports compaction
- **THEN** the open chat shows no summarizing row

### Requirement: Wide tables scroll sideways
A Markdown table in the transcript SHALL cap its column widths, wrap long cells at 220 dp, and scroll sideways inside its own outlined box instead of widening or clipping the message. Sources: hmy-iid2.4 (artboard 31).

#### Scenario: Six-column table
- **WHEN** a reply contains a table wider than the screen
- **THEN** the table sits in an outlined box that scrolls sideways, long cells wrap, and the rest of the reply keeps the screen width

## MODIFIED Requirements

### Requirement: Machine process completions are not user messages
A typed process-completion record SHALL render as one compact Hermes activity entry with a safe summary, not as a user message or a retry/edit input. Its assistant follow-up SHALL remain visible. The live chat SHALL show a completion and its follow-up even when the gateway sends no status update for it. Sources for the suppressed-status case: hmy-zk0.

#### Scenario: Live completion and reopening history
- **WHEN** a background process completes and the chat is later reopened
- **THEN** both views preserve the record's origin and order, without a duplicate row, raw command/output in a user bubble, or a hidden assistant follow-up

#### Scenario: Human quotes a completion
- **WHEN** a human sends text that resembles a process completion
- **THEN** it remains an ordinary user message; text matching does not determine authorship

#### Scenario: Wake turn without a status update
- **WHEN** a failed background process wakes the agent in a chat without threads and the gateway omits its diagnostic `status.update` but sends the wake turn's start and terminal frames
- **THEN** the chat re-reads its history once, the completion appears once as a row followed by the follow-up reply, and no raw command output appears in the transcript
