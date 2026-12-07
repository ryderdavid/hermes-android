## ADDED Requirements

### Requirement: Explain the applied learning
An improvement card SHALL lead with a short headline about the learned behavior. Its existing disclosure SHALL explain what changed and why in one or two sentences, with the skill or memory receipt secondary. The backend SHALL ground that explanation in verified applied changes.

#### Scenario: Skill update names the right repository
- **WHEN** an applied workflow edit instructs Hermes to name Ryder's fork and its target branch in handoffs
- **THEN** the collapsed card names that lesson and the expanded card explains the distinction from upstream, with the skill name secondary

#### Scenario: A proposed edit was not applied
- **WHEN** the reviewer proposes a change but it is not applied
- **THEN** no card claims that Hermes learned or persisted that change

#### Scenario: The summary is unavailable
- **WHEN** the bounded fast summary fails or evidence cannot support a lesson
- **THEN** the card shows the verified receipt once without inventing an explanation

### Requirement: Preserve the review explanation with its original event
The backend SHALL persist the chosen headline, explanation or receipt fallback with a stable review ID and its original transcript position. Live updates and reopened history SHALL use that same record without regenerating or duplicating the card. Older receipt-only entries SHALL still render.

#### Scenario: Reopen after a review
- **WHEN** the user leaves and reopens a chat containing a described review
- **THEN** the same card appears once in the same position with the same expandable text and does not call the model again
