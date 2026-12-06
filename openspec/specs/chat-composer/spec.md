# chat-composer Specification

## Purpose
The message composer at the bottom of a chat: a floating card detached from the screen edges, with the text field on top and one row of controls (attach, model pill, dictation, Send/Stop) below, behaving the same as before the redesign.
## Requirements
### Requirement: Floating composer card
The composer SHALL render as a card detached from the screen: 12 dp from both side edges and 12 dp above the keyboard or bottom system inset, with a 28 dp corner radius, the surface-container-low role and a soft shadow.

#### Scenario: Idle composer
- **WHEN** a chat opens with an empty draft
- **THEN** the composer is a rounded card inset 12 dp from the sides and bottom, not a full-bleed bar

#### Scenario: Keyboard open
- **WHEN** the keyboard opens
- **THEN** the card rides 12 dp above it, and the region keyed `chat-input-bar` ends at the keyboard top

#### Scenario: System navigation or taskbar
- **WHEN** the keyboard is closed and the window reports a bottom navigation inset (3-button bar, gesture handle, or a large-screen or unfolded taskbar), including after an OEM leaves a stale keyboard inset behind
- **THEN** the card and all its controls sit 12 dp above that inset, which is reserved exactly once; a reported system-gesture area taller than the bar is reserved instead, and both shrink away continuously as the keyboard opens

### Requirement: Transcript scrolls under the card
The transcript SHALL extend underneath the composer and SHALL pad its end by the measured composer region (card plus margins) so the last message clears the card at the end of the list. When the composer changes height while the transcript is at its end, the transcript SHALL stay at its end.

#### Scenario: Scrolling past the floating composer
- **WHEN** transcript content scrolls beneath the floating composer, with the keyboard open or closed
- **THEN** no full-width surface fade covers the transcript above the card; the card's tonal surface, border and shadow provide separation

#### Scenario: Navigation backdrop
- **WHEN** transcript content scrolls beneath the floating composer with the keyboard closed and a bottom navigation inset present
- **THEN** behind the composer the transcript fades over 24 dp into the fully opaque app surface covering that inset, so no transcript is readable behind the system navigation; the backdrop takes no touches or semantics, adds no layout space, stays below the card's top edge, and is not painted while the keyboard is open

#### Scenario: Header boundary
- **WHEN** transcript content scrolls beneath the chat header, with the keyboard open or closed, in light or dark appearance
- **THEN** at the top of the transcript, below the header rather than over it, the content fades over the same 24 dp linear ramp as the navigation backdrop into the header's effective (scrolled-under) background, so there is no hard seam; the fade takes no touches, semantics or layout space, leaves the header's size, title and controls unchanged, comes in proportionally over the first 24 dp scrolled, and is absent at the start of history so the first message, and any chat too short to scroll, is fully readable

#### Scenario: Reading the last message
- **WHEN** the transcript is scrolled to its end
- **THEN** the last message ends above the card's top edge

#### Scenario: Draft grows
- **WHEN** a multi-line draft makes the card taller while the transcript is at its end
- **THEN** the list end padding grows by the same amount and the transcript stays at its end

### Requirement: Text field
The text field SHALL span the card with about 12 dp inner padding and a 52 dp minimum height, centre a single line vertically, and grow to a bounded maximum as text wraps, then scroll internally.

#### Scenario: Long draft
- **WHEN** the draft wraps past one line
- **THEN** the field grows up to its maximum height and the controls row stays below it

### Requirement: One controls row
Below the field, one row SHALL hold, left to right: attach, the model pill, then (right-aligned) the steer-send button when applicable, dictation, and Send/Stop. Attach, dictation and Send/Stop SHALL be 44 dp circles inside padded 48 dp touch targets, about 6 dp apart.

#### Scenario: Control placement
- **WHEN** the composer is idle
- **THEN** attach, the model pill, mic and Send appear on one row under the field

### Requirement: Model pill
The composer SHALL show the chat's model and, when known, its thinking effort in a tonal stadium pill (key `composer-model-pill`, semantics label "Model and effort"); tapping it SHALL open the per-chat model sheet. The pill SHALL be disabled while a turn runs or the model is changing. The chat app bar subtitle SHALL keep opening the same sheet.

#### Scenario: Changing model from the composer
- **WHEN** the user taps the model pill
- **THEN** the per-chat model and thinking-effort sheet opens

### Requirement: Remaining-context ring in the model pill
When the chat is served by the desktop gateway, the expanded model pill SHALL start with a small ring showing the share of the model's context window still free, read only from the gateway's nested `usage.context_used`/`usage.context_max` (session resume/create `info.usage`, `session.usage`, `message.complete.usage`). The ring SHALL add no tap target, SHALL be part of the pill's spoken value (e.g. "Context: about 64% left"), and SHALL NOT appear in the folded composer. Missing or invalid figures SHALL show a dotted "not reported" ring, never 0% or 100%. Low space SHALL add a "!" mark; compaction SHALL show a turning arc (static under reduced motion). A sample SHALL be discarded on a lost socket, rebind, compaction start or model change, and not replaced by an older one. The model sheet SHALL show the same state as a chip on its title row ("N% left") only when reported.

#### Scenario: Context reported
- **WHEN** the gateway reports 36,000 of 100,000 tokens used
- **THEN** the ring shows about 64% left and the pill is announced with "Context: about 64% left"

#### Scenario: Context not reported
- **WHEN** a resume after a gateway restart carries usage counters without context figures
- **THEN** the ring is dotted and announced as "Context: not reported"

### Requirement: Compact single row on short viewports
When the space for the composer is below the regular card's minimum (for example landscape with the keyboard up), the composer SHALL fall back to one bottom-aligned row (attach, field, dictation, Send/Stop) with tighter margins, keeping the same TextField instance so focus, selection and draft survive the switch. While attachment drafts are present, the regular card's minimum SHALL include room for one draft row (56 dp), so the drafts tray never shrinks to a sliver.

#### Scenario: Landscape keyboard
- **WHEN** the keyboard leaves less height than the regular card needs
- **THEN** the controls remain visible above the keyboard without overflow, and the field keeps focus

#### Scenario: Landscape keyboard with attachment drafts
- **WHEN** two photos are attached and the keyboard leaves room for the regular card but not for a draft row as well
- **THEN** the composer uses the compact row, the drafts tray keeps its full share of the height, and each draft's move and remove controls stay reachable

### Requirement: Send button sizing and state
Send/Stop SHALL show Send when the draft is non-empty, Stop while a turn is running, and SHALL be disabled-styled when nothing can be sent. Send is round; Stop springs to a rounded square.

#### Scenario: Typing enables send
- **WHEN** the user types the first character
- **THEN** the trailing button becomes an enabled primary-colored Send button

#### Scenario: Turn in progress
- **WHEN** the agent is streaming a response
- **THEN** the trailing button shows Stop and stopping the turn works as before

### Requirement: Steer-send while a turn runs
While a turn is running and the draft has text or attachments, an additional compact send button (key `composer-steer-send`) SHALL appear just left of dictation and Stop; tapping it sends the draft to the gateway mid-turn, where `busy_input_mode` decides whether it interrupts, queues, or steers. With an empty draft, only Stop SHALL appear.

#### Scenario: Steering a running turn
- **WHEN** the agent is streaming and the draft is non-empty
- **THEN** a steer send button appears next to Stop, and tapping it submits the draft without stopping the turn

### Requirement: No turn-status bar above the composer
While sending or streaming, work-in-progress SHALL be represented by the timeline activity rows and the animated session mark in the chat app bar (which carries the gateway's live turn-status text, ellipsized, in its semantics label); the composer SHALL NOT grow a status bar above the field.

#### Scenario: Status lives in the app bar
- **WHEN** a turn is running
- **THEN** the composer height is unchanged and the app bar shows only the animated session mark (live status text rides its semantics label)

### Requirement: Composer behaviour parity
The redesign SHALL preserve existing composer behaviour: Enter-to-send setting, multi-attachment drafts with reorder/remove/retry, voice dictation, durable per-chat drafts, and keyboard inset handling (including the stuck-inset guard).

#### Scenario: Attachments still work
- **WHEN** the user attaches three images
- **THEN** the attachment tray appears inside the card above the field with reorder, remove and retry, and sending uploads them in order as before

#### Scenario: Keyboard opens short of the transcript end
- **WHEN** the transcript is scrolled a little up from its end and the user taps the message field, so the opening keyboard makes the go-to-end button appear
- **THEN** the field is not rebuilt, keeps its focus and the keyboard stays open

#### Scenario: Returning to the app with the field focused
- **WHEN** the app was hidden or paused with the message field focused and comes back while the platform still reports a keyboard inset
- **THEN** the field gives up its focus, the stale inset is ignored and the composer sits at the bottom; tapping the field opens the keyboard again

### Requirement: Spoken replies outside the composer
Spoken replies SHALL stay in the chat overflow menu, not in the composer.

#### Scenario: Toggling spoken replies
- **WHEN** the user opens the chat overflow menu
- **THEN** the spoken replies toggle is there and the composer has no spoken-replies control
