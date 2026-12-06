# Spec Delta

## ADDED Requirements

### Requirement: Surface writes from local-model turns are refused
The gateway SHALL refuse any surface create, update or canvas operation
that comes from a turn served by a local model, including a turn that a
fallback moved from a cloud model to a local one after the agent was
built. The refusal SHALL be returned to the agent as the tool result. The
turn SHALL be stored as text-only, and the app SHALL show a single line
of secondary text on that turn saying it was answered by a local model in
text only.

#### Scenario: Fallback to a local model mid-session
- **WHEN** a session built on a cloud model falls back to a local model
  and the agent then calls `ui_render`
- **THEN** no surface is created, the agent receives a refusal as the
  tool result, and the reply is shown as text

#### Scenario: Text-only mark
- **WHEN** a turn was served by a local model
- **THEN** the transcript shows one line under the reply saying it was
  answered by a local model in text only, and no empty card

#### Scenario: Cloud turn unaffected
- **WHEN** a turn served by a cloud model calls `ui_render` with a valid
  surface
- **THEN** the surface is created as before and no mark is shown

### Requirement: Payload form follows the provider benchmark
The gateway SHALL tell each provider to write A2UI payloads either as
A2UI Express or as Direct JSON, from a per-provider table set from
measured results. A provider with no measured result SHALL be told to
write Direct JSON. The gateway SHALL accept both forms from every
provider, whatever it was told.

#### Scenario: Unmeasured provider
- **WHEN** a session runs on a provider that has no entry in the table
- **THEN** the surface guidance asks for Direct JSON

#### Scenario: Provider measured better on Express
- **WHEN** the table records Express for a provider
- **THEN** the surface guidance for that provider asks for Express

#### Scenario: Model writes the other form
- **WHEN** a provider told to write Direct JSON sends a valid Express
  payload
- **THEN** the gateway compiles and accepts it

### Requirement: Local models are not offered surface tools
The gateway SHALL NOT offer the surface tools (`ui_render`, `ui_ask`,
`canvas_edit`, `mock_render`, `mock_edit` and any later surface tool) to
an agent built for a local model, whatever the viewers advertise. A
local model is one served from the owner's own machines or network: the
LM Studio provider, a local Ollama, or a custom provider at a loopback,
link-local or private address, unless the owner's configuration marks it
as not local.

#### Scenario: Session on a local model
- **WHEN** a session whose viewer advertised surfaces runs on the LM
  Studio provider
- **THEN** the agent is not offered the surface tools and the surface
  guidance is left out of its prompt

#### Scenario: Custom provider on the owner's network
- **WHEN** a session runs on a custom provider whose address is
  `127.0.0.1` or a private network address
- **THEN** the agent is not offered the surface tools

#### Scenario: Cloud model
- **WHEN** a session whose viewer advertised surfaces runs on a cloud
  provider
- **THEN** the agent is offered the surface tools as before
