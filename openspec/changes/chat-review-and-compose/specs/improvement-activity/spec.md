## ADDED Requirements

### Requirement: Chronological improvement bubble
The app SHALL show a review once in its chat transcript at its original event position, never pinned to the composer. Its single-line `Improvement:` summary and icon SHALL align with the tool rows. Tapping SHALL expand or collapse a factual explanation in place.

#### Scenario: Later activity
- **WHEN** a review falls between tool activity A and user message B, followed by a second review and another turn
- **THEN** the order remains A, review, B, second review, later turn; both reviews scroll away with the transcript and neither remains above the composer as a separate row

#### Scenario: Reopen and replay
- **WHEN** the chat is reopened, history is loaded or a previously observed review is replayed
- **THEN** each review retains its original position without duplication or promotion to the newest turn

#### Scenario: Inspect an older review
- **WHEN** the user taps the earlier review
- **THEN** its details open at that position without moving it to the bottom or triggering the action again
