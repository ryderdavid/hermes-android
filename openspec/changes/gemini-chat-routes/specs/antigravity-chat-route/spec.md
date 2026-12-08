# Spec Delta

## Purpose

Antigravity, through the owner's signed-in `agy` CLI over ACP, as a chat
session's own model: choosing it, the ACP session's lifecycle, how turns
map, and the subscription-only rule. The route is experimental.

## ADDED Requirements

### Requirement: A chat can choose Antigravity as its model
The gateway SHALL offer provider `antigravity` in the model inventory with
the models and thinking levels `agy` advertises, and SHALL let a chat
select one per chat and as the profile default, through the model picker
and the gateway's model commands. The route SHALL be labelled
Subscription and Experimental wherever it is named.

#### Scenario: Picking gemini-4-neon for a chat
- **WHEN** the owner selects `gemini-4-neon` under Antigravity for a chat
- **THEN** that chat's next turn runs in `agy` on `gemini-4-neon`, and
  other chats keep their models

#### Scenario: Models follow what agy advertises
- **WHEN** the installed `agy` advertises a model the recording did not
  have
- **THEN** it appears under Antigravity after the next picker refresh

#### Scenario: Same model id on two routes
- **WHEN** a model id is offered both by Antigravity and by the Gemini API
  and no provider is named
- **THEN** the gateway does not pick either route by itself

### Requirement: One ACP session per chat, kept open between turns
Each chat on Antigravity SHALL have at most one ACP session. The session
SHALL stay open after a completed turn and SHALL be closed only when no
turn has started for the idle timeout (default 30 minutes), when the chat
is closed or deleted, when the chat switches to another provider, when the
gateway stops, when the chat cap needs the slot of the longest-idle
session, or by a forced interrupt or a crash. A session in a turn, or
waiting on an approval or a form, SHALL NOT be closed for the cap.

#### Scenario: Second turn reaches the same session
- **WHEN** the owner sends a second message five minutes after the first
  turn ended
- **THEN** it is prompted into the same ACP session

#### Scenario: Card tap after the turn ended
- **WHEN** the owner taps a card Gemini drew, two minutes after the turn
  ended
- **THEN** the labelled action turn is sent to the same ACP session

#### Scenario: Idle close
- **WHEN** 30 minutes pass with no turn in that chat
- **THEN** its ACP session is closed and its `agy` process ends

#### Scenario: Viewer reconnects
- **WHEN** the app's connection drops and comes back while the session is
  idle
- **THEN** the ACP session is still open and its idle timer is unchanged

#### Scenario: Chat cap reached
- **WHEN** three chat sessions are open, one of them idle, and a fourth
  chat starts an Antigravity turn
- **THEN** the idle session is closed and the new chat gets the slot

### Requirement: A closed session comes back by resume or re-seed
When a chat's turn finds no live ACP session, the gateway SHALL resume
the chat's last ACP session only on an `agy` version verified for resume;
otherwise it SHALL start a new session whose first prompt carries the
chat's recent messages from the Hermes transcript, labelled as earlier
conversation and bounded in size, and SHALL tell the owner in the chat
that a fresh session was started.

#### Scenario: Gateway restarted
- **WHEN** the gateway restarts and the owner continues an Antigravity
  chat on an unverified `agy` version
- **THEN** a new ACP session receives the recent messages and the chat
  shows one line saying a fresh session was started

#### Scenario: Switching into Antigravity mid-chat
- **WHEN** a chat that ran on Claude switches to Antigravity
- **THEN** the first Antigravity prompt carries the chat's recent messages

### Requirement: Antigravity turns map onto Hermes turns
Streamed reply text, reasoning, tool calls, plans and stop reasons from
the ACP session SHALL appear as the chat's reply, reasoning, tool rows,
progress notes and turn result. A refusal SHALL end the turn as an error.
A model or thinking-level change reported by `agy` during a turn SHALL be
shown as a warning on that turn.

#### Scenario: A turn with a tool call
- **WHEN** Gemini runs a shell command during a turn
- **THEN** the chat shows a tool row for it and then the reply text

#### Scenario: agy switches models
- **WHEN** `agy` reports that the model moved from `gemini-4-neon` to
  another model during a turn
- **THEN** the turn carries a warning naming both models

### Requirement: Interrupts keep the session when agy stops in time
An interrupt SHALL send `session/cancel` and cancel open permission
requests. If `agy` ends the turn within the cancel timeout, the session
SHALL stay open; only a forced termination SHALL close it.

#### Scenario: Stop honoured
- **WHEN** the owner presses Stop and `agy` ends the turn within the
  timeout
- **THEN** the turn ends interrupted and the next message reaches the same
  ACP session

#### Scenario: Stop not honoured
- **WHEN** `agy` does not end the turn within the timeout
- **THEN** the process is ended, and the next message resumes or re-seeds

### Requirement: Antigravity's permission requests use the chat's approvals
The gateway SHALL run `agy` in its `default` mode and SHALL never select
`accept-edits` or `auto`. Each permission request SHALL appear as an
approval in the chat with the choices allow once or deny, and nothing
SHALL be remembered beyond that request. Where no one can answer, the
request SHALL be denied unless the chat's own approval setting would
approve it.

#### Scenario: agy asks to edit a file
- **WHEN** Gemini asks to edit a file in the workspace
- **THEN** the chat shows an approval card, and the edit happens only
  after the owner allows it once

#### Scenario: agy reports another mode
- **WHEN** after option selection `agy` reports a mode other than
  `default`
- **THEN** the session is not started and the turn says why


### Requirement: The chat's own Hermes tools need no extra tap
A permission request from `agy` for one of the chat's own Hermes tools
offered over the bridge SHALL be allowed once without a card; Hermes's own
approval policy still judges that call inside the tool (owner decision
2026-12-07, GR6). This is the one exception to the requirement above.

#### Scenario: A Hermes tool call needs no extra tap
- **WHEN** `agy` asks permission to call `mcp_hermes_skills_list` in a chat
  whose bridge offers `skills_list`
- **THEN** the call is allowed once with no card, and a call to another MCP
  server or a file edit still raises the chat's approval card

### Requirement: The route runs only on the Antigravity subscription
The gateway SHALL NOT pass any credential to `agy`, SHALL NOT call ACP
`authenticate` or select the `gemini-api-key` sign-in method, and SHALL
remove Google and Gemini API variables from `agy`'s environment. If `agy`
reports that it is signed in with an API key, the route SHALL refuse to
start.

#### Scenario: A Gemini key is in the gateway's environment
- **WHEN** `GEMINI_API_KEY` is set in the gateway's environment
- **THEN** `agy`'s environment does not contain it

#### Scenario: agy not signed in
- **WHEN** `agy` answers start-up with "authentication required"
- **THEN** the turn ends with "Antigravity is not signed in. Run `agy`
  once on the Mac to sign in." and Hermes does not try to sign in

### Requirement: Route failures are named and never hidden
A missing `agy`, a missing sign-in, an exhausted quota, a crashed ACP
process, a start-up timeout and a full chat cap SHALL each end the turn
with a message naming the cause and SHALL offer Retry and Change model.
The route SHALL NOT move the chat onto another model on failure.

#### Scenario: ACP process crashes mid-turn
- **WHEN** the `agy` process exits during a turn
- **THEN** the turn ends with "Antigravity stopped during this turn", the
  chat's model is unchanged, and Retry resumes or re-seeds

#### Scenario: Quota used up
- **WHEN** `agy` reports that its quota or capacity is exhausted
- **THEN** the turn says the Antigravity quota is used up for now, and the
  ACP session stays open

### Requirement: Antigravity is classified as a cloud model
The inference-locality classification SHALL report provider
`antigravity` and its aliases as not local, so the local-model guardrail
does not withhold tools from it.

#### Scenario: Locality of the resolved runtime
- **WHEN** a chat's runtime resolves to provider `antigravity`
- **THEN** `runtime_is_local` returns false

### Requirement: Auxiliary tasks never run on Antigravity
Titles, summaries, compression and other auxiliary model calls SHALL NOT
use the Antigravity route, and Hermes' compression SHALL NOT run on an
Antigravity chat.

#### Scenario: Title for an Antigravity chat
- **WHEN** a new Antigravity chat has no title from the owner or the
  auxiliary model and `agy` reports a session title
- **THEN** the chat takes `agy`'s title, and a title the owner set or the
  auxiliary model wrote is never replaced
