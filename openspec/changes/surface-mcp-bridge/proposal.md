# Proposal

## Why

On the `antigravity-acp` route, Hermes does not run the model loop: it
starts `agy acp` as a subprocess and talks to it over the Agent Client
Protocol (ACP). Antigravity brings its own loop and tools. Hermes' own
tools reach it only when Hermes hands them over as an MCP server in
`session/new`. Chat sessions get none today (`{"mcpServers": {}}`,
`agent/transports/antigravity_acp_seal.py:212`), so Gemini on this route
answers in plain text and cannot draw a card, a diagram or a mock. The
owner wants Antigravity/Gemini to be a first-class chat model in Hermes,
cards included (2026-12-06).

ACP itself defines the way to do this: the host exposes its tools as an
MCP server and passes it in `session/new` `mcpServers`. Hermes already
does exactly that for epic-run workers (`McpBridge` in
`agent/transports/antigravity_run_worker_mcp.py` serves `epic_run_handoff`,
`web_search` and `web_extract`).

## What Changes

- **A Hermes surfaces MCP server for ACP agents.** The gateway exposes
  `ui_render`, `ui_ask` and `canvas_edit` (and `mock_render`, `mock_edit`
  once `mock-studio` ships) as MCP tools, built on the existing
  `McpBridge` relay, and passes it in `session/new` for Antigravity chat
  sessions, and adds the same tools to the run-worker relay under the
  existing scoped worker-visual grant.
- **Same rules as native tools.** A call through the bridge is handled by
  the same surface service: validation, catalog checks, revisions, session
  scoping (genUI D17), `fallback_text`, the local-model guardrail. On
  success the gateway stores the surface and pushes `ui.surface.snapshot`
  to the app at once, without waiting for ACP's tool report.
- **Guidance travels with the tools.** agy does not see Hermes' system
  prompt, so the surface guidance is carried in the MCP server's
  instructions and the tool descriptions, chosen from the tool list as
  today.
- **Snapshot only.** ACP has no message for argument fragments, so cards
  from this route appear when the call finishes (`surface-streaming`
  SS6). The shorter Express form can still finish sooner; Step 0 decides.
- **Actions return to the right session.** A tap or form answer on a card
  drawn by an Antigravity chat session becomes the usual labelled,
  untrusted hidden turn (genUI D8), sent to that same ACP session.
- **Step 0 adds Antigravity** once the bridge works, so Gemini can be
  benchmarked on the route that will draw its cards.
- **Any other ACP or MCP agent** Hermes connects later can reuse the
  bridge.

No **BREAKING** changes. Sessions on other routes are unaffected.

## Capabilities

### New Capabilities

- `surface-mcp-bridge`: Hermes surface tools offered to ACP agents over a
  local MCP server: scoping, validation, guidance, actions, limits.

### Modified Capabilities

None. The bridge uses the accepted `ui-surfaces` rules unchanged.

**M3 Expressive components and tokens:** none new. Cards drawn through
the bridge use the existing renderers.

## Impact

- **Gateway** (`hermes-agent`): a surfaces tool set in the MCP relay
  (`agent/transports/antigravity_run_worker_mcp.py` or a sibling module),
  the chat-session launch for `antigravity-acp` passing it in
  `mcpServers`, per-session binding and authorization, the hidden-turn
  path back into an ACP session, `docs/ui-surfaces.md`.
- **App**: none; cards arrive as ordinary snapshots.
- **Related:** `surface-guardrails-and-baseline` (Step 0 order and the
  guardrail), `surface-streaming` (snapshot fallback), `mock-studio`.
- **Not in scope:** a direct Gemini API or OpenRouter chat route. That
  would give Gemini token-level streaming in Hermes' own loop; it is an
  open option for the owner (design.md, Open Questions).
