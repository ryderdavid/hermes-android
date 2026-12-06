## MODIFIED Requirements

### Requirement: Transcript scrolls under the card
The transcript SHALL extend underneath the composer and SHALL pad its end by the measured composer region (card plus margins) so the last message clears the card at the end of the list. When the composer changes height while the transcript is at its end, the transcript SHALL stay at its end. In the main chat, a solid band in the app surface colour SHALL sit behind the whole composer overlay (canvas chip, threads pill or tray, and card) down to the bottom edge, with a 32 dp fade above it that clears as the transcript reaches its end; the go-to-end (Latest) button SHALL float above the band. Sources for the band: hmy-iid2.4 (artboard 31).

#### Scenario: Scrolling past the floating composer
- **WHEN** transcript content scrolls beneath the floating composer in the main chat, with the keyboard open or closed
- **THEN** the content passes under a 32 dp fade into the solid band behind the composer overlay, so no transcript text is readable behind the card, pill or tray, and the fade is gone when the transcript is at its end

#### Scenario: Latest button above the band
- **WHEN** the transcript is scrolled away from its end
- **THEN** the go-to-end button floats above the band and its fade, not inside them

#### Scenario: Navigation backdrop
- **WHEN** transcript content scrolls beneath the floating composer with the keyboard closed and a bottom navigation inset present
- **THEN** behind the composer the transcript fades over 24 dp into the fully opaque app surface covering that inset, so no transcript is readable behind the system navigation; the backdrop takes no touches or semantics, adds no layout space, stays below the card's top edge, and is not painted while the keyboard is open (the main chat's band, painted above it, still covers the overlay)

#### Scenario: Header boundary
- **WHEN** transcript content scrolls beneath the chat header, with the keyboard open or closed, in light or dark appearance
- **THEN** at the top of the transcript, below the header rather than over it, the content fades over the same 24 dp linear ramp as the navigation backdrop into the header's effective (scrolled-under) background, so there is no hard seam; the fade takes no touches, semantics or layout space, leaves the header's size, title and controls unchanged, comes in proportionally over the first 24 dp scrolled, and is absent at the start of history so the first message, and any chat too short to scroll, is fully readable

#### Scenario: Reading the last message
- **WHEN** the transcript is scrolled to its end
- **THEN** the last message ends above the card's top edge

#### Scenario: Draft grows
- **WHEN** a multi-line draft makes the card taller while the transcript is at its end
- **THEN** the list end padding grows by the same amount and the transcript stays at its end

### Requirement: Composer behaviour parity
The redesign SHALL preserve existing composer behaviour: Enter-to-send setting, multi-attachment drafts with reorder/remove/retry, voice dictation, durable per-chat drafts, and keyboard inset handling (including the stuck-inset guard). The stuck-inset guard SHALL treat a reported keyboard inset as zero whenever no text field has focus, and SHALL drop the field's focus when system Back dismisses the keyboard without popping a route. Sources for the guard: hmy-43m, hmy-21f, hmy-15m, hmy-dfi, hmy-j89.

#### Scenario: Attachments still work
- **WHEN** the user attaches three images
- **THEN** the attachment tray appears inside the card above the field with reorder, remove and retry, and sending uploads them in order as before

#### Scenario: Keyboard opens short of the transcript end
- **WHEN** the transcript is scrolled a little up from its end and the user taps the message field, so the opening keyboard makes the go-to-end button appear
- **THEN** the field is not rebuilt, keeps its focus and the keyboard stays open

#### Scenario: Returning to the app with the field focused
- **WHEN** the app was hidden or paused with the message field focused and comes back while the platform still reports a keyboard inset
- **THEN** the field gives up its focus, the stale inset is ignored and the composer sits at the bottom; tapping the field opens the keyboard again, and a brief inactive state alone (notification shade, dialog) keeps the keyboard

#### Scenario: Stuck inset without focus
- **WHEN** the platform still reports a keyboard inset after no text field has focus
- **THEN** the inset is treated as zero and the composer docks above the system navigation, with no empty gap below it

#### Scenario: Back dismisses the keyboard
- **WHEN** the user closes the keyboard with system Back while the field keeps focus and Back does not pop a screen
- **THEN** the field loses focus and the composer docks at the bottom; when Back pops a screen, focus is left to the navigator
