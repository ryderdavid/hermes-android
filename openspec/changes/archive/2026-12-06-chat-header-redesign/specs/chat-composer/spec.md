# Spec Delta

## MODIFIED Requirements

### Requirement: Model pill
The composer SHALL show the chat's model and, when known, its thinking effort in a tonal stadium pill reading `<model> · <effort>`, with the effort in the on-surface-variant colour (key `composer-model-pill`, semantics label "Model and effort"); tapping it SHALL open the per-chat model sheet. The pill SHALL be disabled while a turn runs, while the chat's history is resyncing, or while the model is loading or changing. The pill SHALL be the only place in the chat screen that shows the model and effort or opens the model sheet; the chat app bar SHALL NOT open it.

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
