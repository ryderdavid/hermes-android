# Spec Delta

## Purpose

Hermes surface tools offered to ACP agents, such as Antigravity, over a
local MCP server, under the same rules as native surface tools.

## ADDED Requirements

### Requirement: ACP chat sessions are offered the surface tools
When Hermes starts an ACP chat session for a cloud model and a viewer
advertised surfaces, it SHALL pass a Hermes MCP server in `session/new`
`mcpServers` that offers `ui_render`, `ui_ask` and `canvas_edit`, and
`mock_render` and `mock_edit` once they exist.

#### Scenario: Antigravity chat with the app attached
- **WHEN** the owner chats on the `antigravity-acp` route from the app
- **THEN** agy's session lists the Hermes surface tools

#### Scenario: No viewer supports surfaces
- **WHEN** the same session runs with no viewer that advertised surfaces
- **THEN** no surface tools are offered

### Requirement: Run workers get the surface tools under their visual grant
An ACP run worker that holds a worker-visual grant SHALL find the surface
tools on its existing Hermes MCP relay, limited to the scope of that
grant, with `base_revision` required as for delegated workers.

#### Scenario: Worker publishes a card
- **WHEN** an Antigravity run worker with a visual grant calls `ui_render`
- **THEN** the card is published to the chat that started the run

### Requirement: Bridge calls follow the native surface rules
A surface tool call through the bridge SHALL be handled by the same
surface service as a native call: schema and catalog validation,
revisions, `fallback_text` and size limits. A refused call SHALL return
its error as the MCP tool result.

#### Scenario: Invalid card from Gemini
- **WHEN** agy sends a `ui_render` call with a component outside the
  catalog
- **THEN** the MCP result carries the same error a native call would get,
  and nothing is drawn

### Requirement: A bridge is bound to one session
Each bridge instance SHALL be bound to one Hermes session by a secret
that the model never sees, and SHALL refuse calls without a valid
binding. It SHALL read and change only that session's surfaces.

#### Scenario: Another process calls the bridge
- **WHEN** a process without the session's binding calls a bridge tool
- **THEN** the call is refused

#### Scenario: Surface of another session
- **WHEN** a bridge call names a surface id that belongs to another
  session
- **THEN** it is refused as not found

### Requirement: Cards from the bridge reach the app at once
On a successful bridge call the gateway SHALL store the revision and send
the surface snapshot to the app immediately, without waiting for the ACP
agent's tool report.

#### Scenario: Snapshot timing
- **WHEN** agy's `ui_render` call returns success to agy
- **THEN** the app has already been sent the snapshot

### Requirement: The agent behind the bridge gets the surface guidance
The bridge SHALL carry the surface guidance for the tools it offers in
its MCP instructions and tool descriptions, and SHALL tell the agent which
payload form to write from the provider table.

#### Scenario: Guidance present
- **WHEN** agy lists the bridge's tools
- **THEN** the instructions include the reply-form rules for those tools
  and ask for Direct JSON unless the table says Express

### Requirement: Card actions return to the ACP session
A tap or form answer on a card drawn through the bridge SHALL become the
usual labelled, untrusted hidden turn and SHALL be sent to the same ACP
session. A `ui_ask` call SHALL block until it is answered or times out,
with the timeout shorter than the agent's MCP call timeout.

#### Scenario: Tap on a Gemini card
- **WHEN** the owner taps an option on a card Gemini drew
- **THEN** the next prompt to that ACP session is the labelled action
  turn

#### Scenario: Form timeout
- **WHEN** a `ui_ask` form from Gemini is not answered in time
- **THEN** the tool returns "not answered" before agy's MCP call times out

### Requirement: Every ACP agent gets the bridge by default
The bridge SHALL be offered by default to every ACP agent session Hermes
starts, not only Antigravity, under the same conditions: a viewer
advertised surfaces and the model is not local. The gateway SHALL decide
from the ACP transport and SHALL NOT keep a list of agent names that may
use it.

#### Scenario: A second ACP agent
- **WHEN** the owner chats through an ACP agent other than Antigravity,
  on a cloud model, with the app attached
- **THEN** the agent's session lists the Hermes surface tools without
  any per-agent setting

### Requirement: Local-model sessions do not get the bridge
The bridge SHALL NOT be offered to an ACP session whose model is local
under the guardrail of `surface-guardrails-and-baseline`.

#### Scenario: ACP agent on a local model
- **WHEN** an ACP agent session runs on a model served from the owner's
  network
- **THEN** no surface tools are offered
