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

## Updated 2026-12-06

Picked up as part of the Intelligent UI plan (blueprint beads bd-09 and
bd-10). This change now also covers:

- **A three-rung ladder for every MCP result with an interface.** Rung 1:
  A2UI in `structuredContent`, fully resolved against a catalog Hermes
  advertises, is drawn natively (trust tier T0) with a chip naming the
  server. Rung 2: a mediated MCP App (`mcp_app`, tier T3) where this
  device allows it. Rung 3: the tool's text. The model always receives
  the tool's text.
- **Gateway mappers for servers Hermes does not control.** The Fastmail
  MCP server Hermes uses is Fastmail's own hosted server, so Hermes
  cannot make it send A2UI. Rung 1 for such servers is a gateway-side
  mapper that turns a known tool result into A2UI.
- **Desktop first, phone off by default.** Design D15 of the archived
  generative-UI change found two channels the trusted-host WebView cannot
  close (WebRTC from a fresh `about:blank` frame, and `preconnect`). They
  were accepted because the page was bundled. An MCP App runs third-party
  script, so on the phone it is off by default and enabled per server
  with a plain statement of that risk.
- **Hermes' own consent rules** where the MCP Apps spec leaves the host
  to decide: view tool calls, view messages, model-context updates,
  links, and an audit line per call.
- **Replayable persistence.** A stored record (resource, content hash,
  tool input and result) instead of DOM state.

A design.md and tasks.md are added.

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

- **Trust tiers** come from `surface-trust-tiers` (change
  `surface-guardrails-and-baseline`). **WebView rules** W3 and W4 come
  from `surface-placement-rules` (change
  `transcript-placement-and-streaming`). The provenance chip reuses the
  footer chip style from `hermes-catalog-v1-1`.

- **Depends on** `generative-ui-and-interactive-artifacts` (archived
  2026-12-06: the `ui-surfaces` contract and the trusted-host WebView),
  `hermes-catalog-v1-1` (rung 1, blueprint bd-04) and
  `transcript-placement-and-streaming` (rung 2, blueprint bd-03).
- **Gateway:** `tools/mcp_tool_schema.py`, `tools/mcp_tool_handlers.py`,
  two new RPCs beside the surface methods.
- **App:** a host page bundle, the official MCP Apps host bridge as a
  pinned dependency, a new renderer adapter.
- The approach is recorded in the parent change's design.md, D16, and
  refined in this change's design.md.
- **Desktop:** a host in the Hermes desktop client comes first; which
  desktop surface hosts it is settled at apply (design.md, Open
  Questions).
