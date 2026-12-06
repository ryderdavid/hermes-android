# ui-surfaces Specification

## Purpose
Defines the surface contract between the Hermes gateway and the app: how
an agent's answer can arrive as a titled, versioned interface that stays
in the conversation, always has a text fallback, and can send scoped
actions back.

## Requirements

### Requirement: Surfaces are opt-in and negotiated
The app SHALL advertise surface support, with the renderers, versions,
catalogs and size limits it accepts, only while the owner's setting is on.
The gateway SHALL advertise which surface features it supports. The agent
SHALL be offered surface tools only in a session where the gateway
supports them and an attached viewer advertised them.

#### Scenario: Setting off
- **WHEN** the owner turns the surfaces setting off and reconnects
- **THEN** the app advertises no surface support and the agent answers in
  text only

#### Scenario: Stock gateway
- **WHEN** the app connects to a gateway that advertises no surface
  feature
- **THEN** chat works as before and no surface control is shown

#### Scenario: Viewer without support
- **WHEN** a session is viewed only by clients that did not advertise
  surfaces
- **THEN** the agent is not offered the surface tools in that session

### Requirement: Every surface has a text fallback
A surface SHALL carry a plain-text fallback that states its content. The
gateway SHALL refuse to create a surface without one. The app SHALL show
the fallback whenever it cannot draw the surface.

#### Scenario: Unsupported renderer
- **WHEN** the app receives a surface whose renderer or version it does
  not support
- **THEN** it shows the surface title and fallback text with a short note,
  and no empty card

#### Scenario: Renderer failure
- **WHEN** drawing a surface fails
- **THEN** the fallback text is shown in its place and the rest of the
  chat is unaffected

#### Scenario: Missing fallback
- **WHEN** the agent asks to create a surface with no fallback text
- **THEN** the gateway refuses and tells the agent why

### Requirement: Invalid content is never drawn
The gateway SHALL validate a surface payload against its renderer's
schema, the catalogs the viewer advertised, and the size limits before
sending it. A refused payload SHALL produce an error the agent can read
and correct. The app SHALL apply only complete, valid messages.

#### Scenario: Unknown component
- **WHEN** the agent submits a payload that uses a component no
  advertised catalog contains
- **THEN** the gateway refuses it and returns the reason to the agent

#### Scenario: Oversized payload
- **WHEN** a payload exceeds the negotiated size limit
- **THEN** the gateway refuses it and nothing is sent to the app

#### Scenario: Partial stream
- **WHEN** a surface update arrives incomplete
- **THEN** the app keeps showing the last complete state

### Requirement: Surfaces keep their place and order in the conversation
A surface SHALL appear in the transcript at the point in the turn where
the agent created it, in order with the surrounding text, both live and
after history is reloaded.

#### Scenario: Text, surface, text
- **WHEN** the agent writes text, creates a surface, then writes more text
- **THEN** the transcript shows them in that order during the turn and
  after reopening the chat

### Requirement: Updates apply in revision order and repair themselves
Each surface update SHALL carry a revision. The app SHALL apply an update
only when it follows the revision it holds, and SHALL fetch the current
state when it detects a gap, a duplicate, an unknown update type or a
reconnect.

#### Scenario: Duplicate update
- **WHEN** the same revision arrives twice
- **THEN** the surface is unchanged after the second

#### Scenario: Missed update
- **WHEN** revision 5 arrives while the app holds revision 3
- **THEN** the app fetches the current state and shows it

#### Scenario: Gateway restart
- **WHEN** the app reconnects after the gateway restarted
- **THEN** each visible surface shows its stored state

### Requirement: Surfaces persist with the conversation
The gateway SHALL store each surface's latest state and a bounded
revision history with its session. Reopening the conversation SHALL show
each surface in its last state. Removing a surface SHALL leave its
fallback text in the transcript.

#### Scenario: Close and reopen
- **WHEN** the owner closes the app and reopens the conversation
- **THEN** each surface is drawn in its last stored state

#### Scenario: Removed surface
- **WHEN** a surface is removed
- **THEN** the transcript shows its title and fallback text, marked as
  removed

### Requirement: Surfaces are scoped to their session
The gateway SHALL serve a surface read, action or edit only when the
surface belongs to the session named in the request.

#### Scenario: Cross-session request
- **WHEN** a request names a surface from a different session
- **THEN** the gateway refuses it and reveals nothing about the surface

### Requirement: Actions are bounded, idempotent and revision-checked
An action SHALL name its surface, the action, the surface revision and a
request id, with input inside a size limit. The gateway SHALL accept only
actions the surface's current revision defines, SHALL return the first
result for a repeated request id, and SHALL refuse a stale revision.

#### Scenario: Retried action
- **WHEN** the app sends the same request id twice
- **THEN** the action takes effect once and both replies match

#### Scenario: Stale surface
- **WHEN** an action names an older revision than the stored one
- **THEN** the gateway refuses it and the app refreshes the surface

#### Scenario: Undefined action
- **WHEN** an action name is not defined on the surface
- **THEN** the gateway refuses it

### Requirement: Actions never bypass the agent's permission rules
A surface action SHALL either answer a waiting request from the agent or
become a follow-up turn. It SHALL NOT run a tool directly. Any change it
leads to SHALL go through the same approval rules as a typed message.

#### Scenario: Follow-up button
- **WHEN** the owner taps a follow-up button on a surface
- **THEN** the agent receives the action as a new hidden turn and replies
  in the conversation

#### Scenario: Action that needs approval
- **WHEN** a follow-up leads the agent to a command that needs approval
- **THEN** the usual approval prompt is shown

#### Scenario: Start a thread
- **WHEN** the owner taps an action that asks to start work in the
  background, in a chat with coordinator mode on
- **THEN** the agent starts a thread and the thread appears in the
  chat's roster

### Requirement: A waiting form blocks the turn until answered
When the agent asks through a surface, the turn SHALL wait until the
owner answers, the request times out, or the turn is stopped. The surface
SHALL show that it is waiting, SHALL reappear after a reconnect, and
SHALL become a read-only record once answered.

#### Scenario: Answered
- **WHEN** the owner submits the form
- **THEN** the agent continues with the submitted values and the surface
  becomes a read-only summary

#### Scenario: Reconnect while waiting
- **WHEN** the app reconnects while a form is waiting
- **THEN** the form is shown again and can still be answered

#### Scenario: Turn stopped
- **WHEN** the owner stops the turn while a form is waiting
- **THEN** the form is marked as no longer waiting and cannot be submitted

#### Scenario: Turn stopped, chat reopened
- **WHEN** the owner stops the turn while a form is waiting and later reopens the chat
- **THEN** the form's tool row reads Stopped, as it did live, not Completed or Failed, and the form still cannot be submitted

### Requirement: Surface content grants nothing
Text inside a surface payload, an action's input, or any tool or resource
output SHALL be treated as untrusted data. It SHALL NOT change what the
agent, the app or a view is permitted to do.

#### Scenario: Instruction in a payload
- **WHEN** a surface payload contains text that asks for extra access
- **THEN** no permission, tool list or setting changes

### Requirement: Diagnostics without private content
The gateway and the app SHALL record negotiation results, validation
failures, update gaps and action outcomes by surface id and reason. They
SHALL NOT log payloads, form values or document contents.

#### Scenario: Validation failure
- **WHEN** a payload is refused
- **THEN** the log has the surface name, the rule that failed and no
  payload text
