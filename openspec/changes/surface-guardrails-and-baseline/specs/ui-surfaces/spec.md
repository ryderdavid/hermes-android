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
measured results. Every provider SHALL be told to write Direct JSON
until a measurement shows a clear win for Express, and the switch SHALL
be a configuration change, not code. The gateway SHALL accept both forms
from every provider, whatever it was told.

#### Scenario: Unmeasured provider
- **WHEN** a session runs on a provider that has no entry in the table
- **THEN** the surface guidance asks for Direct JSON

#### Scenario: Provider measured better on Express
- **WHEN** the table records Express for a provider
- **THEN** the surface guidance for that provider asks for Express

#### Scenario: Express measured but not clearly better
- **WHEN** Step 0 finds Express no better than Direct JSON for a provider,
  or better on one measure and worse on another
- **THEN** that provider stays on Direct JSON

#### Scenario: Model writes the other form
- **WHEN** a provider told to write Direct JSON sends a valid Express
  payload
- **THEN** the gateway compiles and accepts it

### Requirement: Local models are not offered surface tools
The gateway SHALL NOT offer any surface tool (`ui_render`, `ui_ask`,
`canvas_edit`, `mock_render`, `mock_edit`) to an agent built for a local
model, whatever the viewers advertise. A model is local when its
inference runs on the owner's own network, physical or virtual: LM
Studio, a local Ollama, or a provider at a loopback, private or
Tailscale address, unless configuration marks it not local. Where the
harness runs does not count.

#### Scenario: Session on a local model
- **WHEN** a session whose viewer advertised surfaces runs on the LM
  Studio provider
- **THEN** the agent is not offered the surface tools and the surface
  guidance is left out of its prompt

#### Scenario: Custom provider on the owner's network
- **WHEN** a session runs on a custom provider whose address is
  `127.0.0.1` or a private network address
- **THEN** the agent is not offered the surface tools

#### Scenario: Model served over Tailscale
- **WHEN** a session runs on a custom provider whose address is a
  Tailscale address (`100.64.0.0/10`) or a tailnet host name, such as LM
  Studio on the Mac Studio reached from another machine
- **THEN** the agent is not offered the surface tools

#### Scenario: Cloud model driven from the Mac Studio
- **WHEN** a session runs a cloud model (Claude, Codex or Gemini) through
  a harness or CLI that itself runs on the Mac Studio
- **THEN** the model is not local and the agent is offered the surface
  tools as before

#### Scenario: Cloud model
- **WHEN** a session whose viewer advertised surfaces runs on a cloud
  provider
- **THEN** the agent is offered the surface tools as before
