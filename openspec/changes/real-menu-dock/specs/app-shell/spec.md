## ADDED Requirements

### Requirement: Home composer is the chat composer
Home SHALL show the chat's own composer, folded to its one row, as a launcher, with search added
to its trailing controls as one of the composer's buttons, so its shape, colours, shadow and tap
effects are the chat composer's.

#### Scenario: Ask Hermes
- **WHEN** the user taps the composer's field on Home
- **THEN** an unfiled Quick chat opens with the keyboard up

#### Scenario: Mic and attach
- **WHEN** the user taps the composer's mic or + on Home
- **THEN** an unfiled Quick chat opens already listening, or picking an attachment
