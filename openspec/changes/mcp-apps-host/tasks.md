# Tasks

Repos: [gateway] is `hermes-agent` (beads prefix `hermes-agent-`), [app]
is `hermes-android` (beads prefix `hmy-`), [desktop] is `Hermes.app` in
hermes-agent `apps/desktop` (beads prefix `hermes-agent-`). Closing a bead cites this
change ("spec: mcp-apps-host").

## 1. Rung 1: native A2UI from MCP results (blueprint bd-09)

Bead: hermes-agent-dc5.12 (gateway) and hmy-b9hc.5.1 (1.3, app).

- [x] 1.1 [gateway] Rung selection in the MCP result path
  (`tools/mcp_tool_handlers.py`): detect A2UI in `structuredContent`,
  check every component against the catalogs the viewer advertises, and
  publish a T0 surface with the server's name; always pass the text
  result to the model. Verify with fixtures: a valid A2UI result, one
  with an unknown component (falls to rung 3), and one with no A2UI.
- [x] 1.2 [gateway] Mapper registry for servers Hermes does not control,
  with the first Fastmail mappers (M2): email search and read
  (`search_email`, `read_email`, `read_thread`), calendar events
  (`search_events`) and contacts (`search_contacts`), read results only.
  Verify a recognised result draws a card, an unrecognised one falls back
  to text, and a send or delete tool never gets a card.
- [x] 1.3 [app] Provenance chip on rung 1 cards using the catalog v1.1
  footer chip. Verify with a widget test and a golden.
  (Done 2026-12-07, hmy-b9hc.5.1: `SurfaceSource` reads `payload.source`;
  `SurfaceSourceChip` under the card says "From <label>";
  test/surface_source_chip_test.dart over the gateway's mcp fixtures and
  test/goldens/surface_source_golden_test.dart.)
- [x] 1.4 [gateway] Guidance: prefer rung 1, and app messages are
  untrusted (requirement "The agent treats app views as untrusted").
  Verify with a prompt fixture that the block appears only when a
  server with an interface is present.
- [x] 1.5 [gateway] Document the ladder in `docs/ui-surfaces.md`.
  (Done 2026-12-07, hermes-agent-dc5.12: hermes-agent 8cb53846f4, 68a51b26fd, 0e0f2bc7c1, merged 49740121ad, live at 720824306e; tests/ui_surfaces/test_mcp_results.py, tests/tools/test_mcp_native_cards.py, tests/ui_surfaces/test_mcp_cards_guidance.py pass.)

## 2. Rung 2: shared mediator in the gateway (blueprint bd-10)

Bead: hermes-agent-dc5.13.

- [ ] 2.1 [gateway] Keep `_meta.ui` on MCP tools; add `ui.mcp.resource`
  (read `ui://` through the declaring server only) and `ui.mcp.call`
  (same server, `app` visibility, approval policy, destructive held).
  Verify with a local fixture server and tests for every refusal case in
  the spec.
- [ ] 2.2 [gateway] The host-agnostic mediator (`ui_surfaces/mcp_apps/`,
  design M8): JSON-RPC parsing, tool visibility, consent, 5-second
  gesture window for `ui/message` (host supplies time since last
  gesture), ~4 KB model-context cap with display/selection gate, link
  scheme allowlist. No policy in any host. Verify with unit tests per
  rule and a test host that gets the same decisions as the real one.
- [ ] 2.3 [gateway] Audit line per view call, no payloads (genUI D17).
  Verify a test that greps the log for argument text and finds none.
- [ ] 2.4 [gateway] Replay record and restore order; "app updated since"
  on hash change. Verify with a restart test.

## 2a. Rung 2: `Hermes.app` desktop host (blueprint bd-10)

Bead: hermes-agent-dc5.18. Blocked by hermes-agent-dc5.13.

- [ ] 2a.1 [desktop] Shared JSON-RPC transport in `apps/shared` for the
  Electron host now and a dashboard proxy frame later; forwards view
  messages with surface id and gesture age, applies the mediator's
  decision unchanged. Verify no policy code in `ipcMain` handlers.
- [ ] 2a.2 [desktop] Host page with the official MCP Apps host bridge
  (pinned) and the nested isolated frame, one throwaway session per view
  (`session.fromPartition('mcp-app:<surface_id>')`, no `persist:`), deny-
  all permission handlers. Verify two concurrent views keep separate
  request filters and a reopened view has no storage.
- [ ] 2a.3 [desktop] Network lockdown per view:
  `setWebRTCIPHandlingPolicy('disable_non_proxied_udp')`, fixed proxy to
  a filtering proxy allowing only declared `connectDomains` (dead proxy
  when none), and the same allowlist in the `webRequest` filter.
- [ ] 2a.4 [desktop] Port the genUI D15 hostile page and its real TCP and
  UDP listeners to `Hermes.app`: fetch, WebSocket, form post, WebRTC from
  a blank frame, preconnect, DNS. Expected open channels: none. Run in
  CI and on every Electron upgrade; a hit keeps MCP Apps off. This gates
  enabling MCP Apps in `Hermes.app`.
- [ ] 2a.5 [desktop] Verify against the fixture server, then an MCP Apps
  example server, then one real permitted app.
- [ ] 2a.6 [gateway] [desktop] "Open on the Mac" push (M9): the
  `ui.mcp.open_on_desktop {session_id, surface_id}` method checks the
  surface belongs to the session, pushes to the attached desktop host,
  and errors when none is attached; `Hermes.app` opens the session and
  view. Verify with a gateway test (wrong session refused, no host
  errors) and a desktop test that the pushed pair opens the view.

## 3. Phone: off by default, per-server opt-in (blueprint bd-10)

Bead: hmy-b9hc.5.2.

- [ ] 3.1 [app] Default: no MCP App WebView on the phone; the rung 1 card
  or the full rung 3 text is the primary result. "Open on the Mac" is a
  secondary action below it, only while a desktop host is attached.
  Verify with widget tests: no platform view is created; with no desktop
  host there is no "Open on the Mac"; with one, the full text still comes
  first.
- [ ] 3.2 [app] Per-server opt-in in settings with the risk statement and
  confirmation dialog; revocable. New strings in every
  `lib/l10n/app_*.arb`. Verify with widget tests and `flutter gen-l10n`.
- [ ] 3.3 [app] Opted-in host: fresh WebView per view, separate profile
  where supported, at most one live view, poster or text elsewhere. Keep
  `knownOpenChannels` running against the MCP App host. Verify with
  instrumentation tests on the emulator; label the Fold8 run
  `needs-device-check`.
- [ ] 3.4 Material Expressive conformance check of the chip, action,
  opt-in and dialog against `openspec/specs/material-expressive-design`
  before any device build.

## 4. Close-out

Bead: closes with epic hmy-b9hc.5.

- [ ] 4.1 `openspec validate mcp-apps-host --strict` passes.
