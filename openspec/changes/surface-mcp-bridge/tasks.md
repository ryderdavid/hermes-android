# Tasks

Tags: [gateway] is `hermes-agent` (beads prefix `hermes-agent-`).
Closing a bead cites "spec: surface-mcp-bridge". Device-only checks carry
`needs-device-check`.

## 1. Surfaces MCP bridge (gateway)

Bead: hermes-agent-dc5.22.

- [x] 1.1 [gateway] Surface tool set on the `McpBridge` relay (MB1, MB2):
  MCP schemas generated from the native tool schemas; adapters call the
  native surface service. Verify a schema-drift test and that a refused
  call returns the native error text.
- [x] 1.2 [gateway] Per-session binding by secret (MB3) and genUI D17
  lookups. Verify refusals for a missing binding and another session's
  surface id.
- [x] 1.3 [gateway] Chat sessions on `antigravity-acp`: warm a relay
  instance and pass it in `session/new` `mcpServers` when a viewer
  advertised surfaces and the model is not local (MB7). Verify with a
  launch test that the tools are listed, and absent without a viewer.
  Done by the gemini-chat-routes route A chat (hermes-agent-m82.1):
  `agent/antigravity_runtime.py` `_surface_bridge` passes the chat-scope
  bridge; `tests/tui_gateway/test_bridge_chat_tools.py` 15/15 on a604ebd572.
- [x] 1.4 [gateway] Run workers: add the surface tools to the existing
  relay under the worker-visual grant, `base_revision` required. Verify a
  worker card lands in the originating chat.
- [x] 1.5 [gateway] Guidance in MCP instructions and tool descriptions,
  payload form from the provider table (MB4). Verify a fixture that the
  instructions match the offered tools.
- [x] 1.6 [gateway] Immediate snapshot push (MB5); actions as hidden turns
  to the same ACP session; `ui_ask` timeout under agy's MCP timeout
  (MB6). Verify with tests for a tap, an answer and a timeout.
- [x] 1.7 [gateway] Document the bridge in `docs/ui-surfaces.md`
  (who gets it, binding, snapshot-only).
- [ ] 1.8 `needs-device-check`: on the Fold8, an Antigravity chat draws a
  comparison card and a tap on it reaches the same session.
- [x] 1.9 [gateway] Offer the bridge to every ACP agent by default
  (MB8): the decision reads the ACP transport, the viewer's surface
  capability and model locality, never an agent-name list. Verify with a
  launch test that a fixture ACP agent other than Antigravity gets the
  tools, and gets none on a local model.
  (Done 2026-12-07, hermes-agent-dc5.34: cf7042d7ec, 5380b43c92, merged
  720824306e and live; tests/tui_gateway/test_surface_mcp_bridge.py passes.)

## 2. Step 0 on Antigravity

Bead: hermes-agent-dc5.23.

- [ ] 2.1 [gateway] Run the Step 0 harness (C1 task 0.2) on Antigravity
  gemini-4-neon through the bridge, both forms, and add its rows to
  `surface-guardrails-and-baseline/design.md`. Apply GB-D5.

## 3. Close-out

- [ ] 3.1 `openspec validate surface-mcp-bridge --strict` passes.
