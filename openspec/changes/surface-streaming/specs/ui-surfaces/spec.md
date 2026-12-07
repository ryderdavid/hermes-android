# Spec Delta

## Purpose

Surfaces stream to the viewer while the model is still writing them, as
whole validated messages, and are committed only when the whole payload
validates.

## ADDED Requirements

### Requirement: Surfaces stream as whole, validated messages
When the provider delivers tool arguments as they are written and the
viewer advertised streaming, the gateway SHALL feed a `ui_render` or
`ui_ask` payload to the A2UI SDK's stream as it arrives and SHALL send
each whole message the SDK emits, validated against the catalog, to the
viewer. It SHALL never send partial JSON. Only the SDK's text-like
progressive fields MAY grow while they stream.

#### Scenario: Card starts before the call ends
- **WHEN** the model is halfway through writing a comparison card and its
  root and first rows are complete
- **THEN** the viewer has already received those messages and is drawing
  them

#### Scenario: Half-written component
- **WHEN** a component's JSON or Express statement is incomplete
- **THEN** nothing of that component is sent until the SDK emits it whole

### Requirement: Streamed parts belong to a pending revision
Each streamed part SHALL carry the surface id, the pending revision (the
committed revision plus one) and a sequence number. Streamed parts SHALL
NOT change the committed revision and SHALL NOT be stored. The revision
SHALL be committed only when the tool call completes and the whole
payload validates, by the normal snapshot at the pending revision.

#### Scenario: Successful stream
- **WHEN** the tool call completes and the payload validates
- **THEN** the gateway stores and sends the snapshot at the pending
  revision, and the app replaces the provisional view with it

#### Scenario: History after a stream
- **WHEN** the conversation is reloaded after a streamed card
- **THEN** only the committed revision is in history

### Requirement: A failed stream is withdrawn
If the final payload fails validation, the call errors, the turn is
stopped or the connection drops, the gateway SHALL send a stream abort
for the pending revision, the app SHALL remove the provisional view and
show the last committed revision or nothing, and the model SHALL receive
the validation error as the tool result.

#### Scenario: Final validation fails
- **WHEN** a card streamed three rows and the completed payload is
  refused for a missing required field
- **THEN** the three provisional rows disappear and the agent receives
  the error to correct

#### Scenario: Turn stopped mid-stream
- **WHEN** the owner stops the turn while a card is streaming
- **THEN** the provisional card is removed and nothing is stored

### Requirement: Streaming is negotiated and falls back to a single snapshot
The app SHALL advertise its support for streamed surfaces, and the
gateway SHALL stream only to viewers that advertised it and only for
provider paths that deliver tool arguments as they are written. Every
other case SHALL receive the single snapshot at tool completion, as
before.

#### Scenario: Two viewers attached
- **WHEN** the phone and the desktop app are both attached and both
  advertised streaming, and the turn started on the phone
- **THEN** both receive the provisional parts

#### Scenario: Older app
- **WHEN** a viewer that did not advertise streaming is attached
- **THEN** it receives only the snapshot at tool completion

#### Scenario: Provider without argument streaming
- **WHEN** the session's provider delivers tool calls only when finished
- **THEN** the card appears at tool completion as before

### Requirement: Both payload forms stream
Streaming SHALL work for payloads written as A2UI Express and as Direct
JSON.

#### Scenario: Express payload
- **WHEN** a provider set to Express writes a card
- **THEN** the card streams

#### Scenario: Direct JSON payload
- **WHEN** a provider on the Direct JSON default writes a card
- **THEN** the card streams the same way
