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

### Requirement: Review identity
The app SHALL identify a review event by the gateway's per-session event sequence number (`seq`) when the frame carries one, and SHALL never merge two reviews by their text alone when both carry different sequence numbers. A frame without a sequence number SHALL fall back to wording plus position, and that limit SHALL stay documented.

#### Scenario: Identical legitimate repeat
- **WHEN** two review events with identical wording and different `seq` arrive in the same turn
- **THEN** two improvement bubbles appear, each in its own slot

#### Scenario: Replay after later turns
- **WHEN** the gateway replays a review frame with the same `seq` after later turns, or into a reopened chat
- **THEN** no second bubble appears and the original keeps its slot

