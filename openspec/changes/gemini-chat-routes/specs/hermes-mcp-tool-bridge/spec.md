# Spec Delta

## Purpose

Hermes tools offered to an ACP chat agent (today Antigravity) over the
session-bound MCP bridge: which tools, under which rules, and how they sit
beside the agent's own tools.

## ADDED Requirements

### Requirement: An ACP chat agent is offered a fixed Hermes tool set
When an ACP agent is a live chat's own agent and its model is not local,
the gateway SHALL pass a Hermes MCP server in `session/new` offering
`skills_list`, `skill_view`, `session_search` and `delegate_task`, `memory`
when memory is on for the profile, and the surface tools under the
existing viewer rules. It SHALL NOT offer `skill_manage`, `terminal`,
`process_manage`, file tools, web tools, browser tools, `execute_code`,
`computer_use`, `send_message` or `cronjob_manage`.

#### Scenario: Tools listed to agy
- **WHEN** `agy` lists the tools of an Antigravity chat's Hermes server
  with the app attached
- **THEN** it sees the skills, memory, session search, delegate and card
  tools, and no terminal or file tool

#### Scenario: No viewer draws cards
- **WHEN** the chat has no viewer that advertised surfaces
- **THEN** the card tools are absent and the other Hermes tools are still
  offered

### Requirement: Bridge calls run as the chat's own calls
Each bridge tool SHALL run the native handler in the bound chat's context,
including the approval session and the gateway approval context a native
turn of that chat uses. A guard inside a handler SHALL ask through the
chat's approval card and wait for the answer. A bridge call SHALL never be
treated as pre-approved, unattended or single-query.

#### Scenario: A handler needs approval
- **WHEN** a bridge tool's native handler raises an approval
- **THEN** the chat shows the approval card and the call waits for the
  owner's answer

#### Scenario: Owner denies
- **WHEN** the owner denies that approval
- **THEN** the MCP result carries the native denial text

### Requirement: A bridge serves exactly one chat
Each bridge instance SHALL be bound to one chat by a secret the model never
sees, SHALL refuse calls without it, SHALL read and write only that chat's
memory scope, threads and surfaces, and SHALL refuse calls after the chat
has ended.

#### Scenario: Call after the chat closed
- **WHEN** a bridge call arrives after its chat was closed
- **THEN** it is refused with `no_session` and nothing runs

### Requirement: The agent is told which tools to use for what
The bridge's MCP instructions SHALL tell the agent to use Hermes' tools
for memory, skills, past sessions, threads and cards, and its own tools
for files, shell and the web, followed by the guidance for the offered
tools.

#### Scenario: Instructions present
- **WHEN** `agy` initializes the Hermes server
- **THEN** the instructions contain that split and the card guidance for
  the offered card tools

### Requirement: delegate_task from the bridge runs in the background
A `delegate_task` call through the bridge SHALL start its threads in
background mode and return their ids at once. The threads SHALL belong to
the chat, and their reports SHALL reach the same ACP session as hidden
turns.

#### Scenario: Gemini hands off a coding task
- **WHEN** Gemini calls `delegate_task` with `worker_runtime=antigravity`
- **THEN** the MCP call returns with a thread id within seconds, the
  thread appears in the chat's thread list, and its result arrives later
  as a hidden turn in the same ACP session
