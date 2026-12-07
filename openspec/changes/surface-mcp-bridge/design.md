# Design

## Context

Checked on 2026-12-06 against the live gateway checkout
(`~/.hermes/hermes-agent`). See also the provider check in
`surface-streaming/design.md` (task 1.1).

- **Chat sessions on `antigravity-acp` get no Hermes tools.**
  `antigravity_acp_seal.py:212` writes `{"mcpServers": {}}`, and agy runs
  the whole turn with its own tools.
- **Run workers already get a Hermes MCP server.**
  `antigravity_acp_run_worker.py` starts `McpBridge`
  (`antigravity_run_worker_mcp.py`), warms it before agy starts (agy waits
  only about 10 s for a session's MCP servers), and passes
  `bridge.relay_server()` in `session/new` (`antigravity_acp_session.py:275`).
  Its tools are bound to the attempt and served outside the seal.
- **Delegated workers can already publish visuals** through
  `tools/worker_visuals.py` under a scoped grant
  (`tools/delegate_tool_toolsets.py`), with `base_revision` required.
- **ACP reports tool calls whole.** `tool_call` / `tool_call_update`
  carry the finished `rawInput` (`antigravity_acp_projector.py:125-142`);
  ACP has no argument-delta message. An MCP server also receives finished
  arguments.

## Goals / Non-Goals

**Goals**

- Antigravity/Gemini chat sessions can draw every surface a native chat
  session can, under the same rules.
- One bridge, reusable by any ACP or MCP agent Hermes connects.

**Non-Goals**

- Streaming cards from ACP routes (protocol limit).
- A direct Gemini API or OpenRouter route (specified separately in
  `gemini-chat-routes`, route B).
- Giving agy any Hermes tool beyond the surface tools in this change.

## Decisions

### MB1. Reuse the `McpBridge` relay

The surface tools are a tool set served by the same relay pattern run
workers use, so warm-up, process ownership, logging and teardown are
already solved. Chat sessions get their own relay instance per ACP
session; run workers get the surface tools added to their existing relay.

### MB2. The bridge calls the surface service, never a copy of it

Each MCP tool is a thin adapter over the same code path as the native
tool (`tools/ui_render_tool.py`, `ui_ask_tool.py`, `canvas_edit_tool.py`
and later `mock_tools.py`). Validation errors return as the MCP tool
result, the way they return as a native tool result, so the model can
correct its call.

### MB3. Bound to one session, by token

Each relay instance is bound to one Hermes session (and, for workers, the
existing worker-visual grant and attempt). The binding is a per-instance
secret in the relay's environment, never sent to the model. A call
without a valid binding is refused. Surfaces are looked up by session and
surface together (genUI D17), so an ACP agent cannot touch another
session's cards.

### MB4. Guidance in the MCP server

agy never sees Hermes' system prompt. The surface guidance (reply forms,
the L0–L5 ladder, honest numbers, diagrams, prototyping) is sent as the
MCP server's instructions and condensed into each tool's description,
chosen from the tools offered, as the native sections are. The payload
form follows the provider table (C1 GB-D5): Direct JSON until Step 0
shows a clear Express win for Gemini on this route.

### MB5. Push the snapshot immediately

On success the surface service stores the revision and sends
`ui.surface.snapshot` to the app as it does for native calls. Nothing
waits for agy's `tool_call_update`. The ACP tool report is used only to
show the tool row in the transcript.

### MB6. Actions go back to the ACP session

A card's actions follow genUI D8: a tap or answer becomes a labelled,
untrusted hidden turn. For a card drawn by an Antigravity chat session,
that turn is sent as the next `session/prompt` to the same ACP session.
`ui_ask` blocks inside the MCP tool call until answered or timed out, the
same as the native tool (genUI D9); the timeout stays under agy's MCP
call timeout.

### MB7. Guardrail and tiers unchanged

Antigravity is a cloud model, so the local-model guardrail (C1) does not
withhold the bridge. If a later ACP agent runs a local model, the same
rule applies and the bridge is not offered. Every surface drawn through
the bridge keeps its renderer's trust tier.

### MB8. On by default for every ACP agent

Owner decision 2026-12-06. Every ACP agent Hermes starts a session for,
not only Antigravity, is offered the bridge by default, under the same
conditions as Antigravity: a viewer advertised surfaces (MB1) and the
model is not local (MB7). The gateway decides from the ACP transport,
never from the agent's name, so a newly added ACP agent gets the card
tools without a code change. There is no per-agent switch in this change;
if an agent misuses the tools, a per-agent off switch can be added later.

## Material Expressive conformance

No new UI. Cards drawn through the bridge use the existing renderers and
the transcript's existing tool rows. No deviations.

## Risks / Trade-offs

- **agy's MCP start-up wait.** Warm the relay before agy starts, as run
  workers do.
- **Two descriptions of one tool.** The native schema and the MCP schema
  must not drift: generate the MCP schema from the native one.
- **Guidance length.** MCP instructions add tokens to every Antigravity
  turn; keep them to the sections the offered tools need.

## Open Questions

- ~~A direct Gemini API or OpenRouter provider for chat.~~ Decided
  2026-12-06: the owner wants a direct Gemini API route. It is specified
  in `gemini-chat-routes` (route B), not in this change.
- ~~Whether other ACP agents get the bridge by default or per agent.~~
  Decided 2026-12-06: on by default for every ACP agent (MB8).
