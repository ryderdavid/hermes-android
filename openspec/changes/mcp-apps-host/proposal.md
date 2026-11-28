# Proposal

## Why

Some MCP servers ship their own interface (an "MCP App") for things a
native card or a canvas cannot do: a 3D viewer, a simulation, a specialist
dashboard. Hosting those inside a Hermes chat would let the owner use them
without each one being rebuilt natively.

This was split out of `generative-ui-and-interactive-artifacts` on
2026-11-28. It is the least connected to that change's main purpose
(clearer brainstorming, with cards and a canvas), and the least proven:
no published example of a native mobile MCP Apps host was found. It
should start after that change has delivered the surface contract and the
trusted-host WebView bridge, both of which it reuses.

## What Changes

- A third surface renderer, `mcp_app`, on the surface contract defined by
  `ui-surfaces`.
- Gateway: keep interface metadata on MCP tools, read `ui://` resources
  through the existing MCP connection, and proxy a view's tool calls,
  limited to the declaring server's app-callable tools and the existing
  approval rules.
- App: a host page in the trusted-host WebView class, with the app's HTML
  in a nested isolated frame, following the MCP Apps host protocol.
- Graceful refusal: an app that cannot be hosted safely shows the tool's
  text result.

No **BREAKING** changes.

## Capabilities

### New Capabilities

- `mcp-apps-host`: hosting third-party MCP App interfaces. Discovery,
  isolation, mediated tool calls, lifecycle and graceful refusal.

### Modified Capabilities

None.

## Impact

- **Depends on** `generative-ui-and-interactive-artifacts` (the
  `ui-surfaces` contract and the WebView bridge chosen by its spike).
- **Gateway:** `tools/mcp_tool_schema.py`, `tools/mcp_tool_handlers.py`,
  two new RPCs beside the surface methods.
- **App:** a host page bundle, the official MCP Apps host bridge as a
  pinned dependency, a new renderer adapter.
- The approach is recorded in the parent change's design.md, D16. A
  design.md and tasks.md for this change are written when it is picked
  up.
