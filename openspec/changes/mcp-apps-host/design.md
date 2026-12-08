# Design

## Context

Picked up on 2026-12-06 as part of the Intelligent UI plan (master
synthesis blueprint, beads bd-09 and bd-10; Report 3 §03 for the trust
tiers, the ladder, the consent table and persistence). The approach first
recorded in the archived generative-UI change, design D16, still holds;
this design refines it. "genUI D15" means design D15 of
`2026-12-06-generative-ui-and-interactive-artifacts`.

**What exists today (checked 2026-12-06)**

- Nothing of this change is built. The app has no `mcp_app` renderer and
  no `ui://` handling in `lib/` or `android/`. Only two renderers are
  registered (`lib/core/surfaces/surface_renderers.dart:9`): `a2ui` and
  `canvas`.
- The gateway forwards MCP `structuredContent` to the model as text or
  JSON and never draws it (`tools/mcp_tool_handlers.py:610-654`).
- MCP server trust is binary today, `trust: full | untrusted`
  (`tools/mcp_tool.py:518-526`). There are no trust tiers. Tiers T0 to T3
  are defined by `surface-trust-tiers` (change
  `surface-guardrails-and-baseline`).
- The trusted-host WebView (`TrustedHostWebView.kt`) serves only bundled
  assets from `https://appassets.androidplatform.net`, with a header CSP,
  Trusted Types and a typed message channel (genUI D15). Its spike found
  two channels it cannot close for a page whose script has been taken
  over: WebRTC from a fresh `about:blank` frame (STUN reached the
  listener) and `<link rel=preconnect>` (bare TCP). The owner accepted
  them on 2026-11-28 because the page is bundled. The test
  `knownOpenChannels` fails when either closes. On the MCP App host the
  blank-frame WebRTC path is closed: its CSP `frame-src` stops the
  `about:blank` frame (measured on the tablet, WebView 138, 2026-12-07;
  Fold8 to confirm). The trusted-host gap above is unchanged.
- The Fastmail MCP server Hermes uses is Fastmail's hosted server
  (`https://api.fastmail.com/mcp`). Hermes cannot make it send A2UI. Home
  Assistant appears in the gateway config as a messaging platform, not as
  an MCP server. Report 3 and the blueprint call both "servers you write";
  that is not true today.

## Goals / Non-Goals

**Goals**

- Draw third-party data natively whenever possible (rung 1), so most
  MCP results never need a WebView.
- Host real MCP Apps on the desktop with Hermes' own consent rules.
- Keep the phone safe by default, and make the risk of opting in plain.
- Persist what can be replayed, never DOM state.

**Non-Goals**

- Closing the two open WebView channels. That needs a WebView release, a
  helper APK without network permission, or a process-wide dead proxy
  (genUI D15 lists all three). None is in scope.
- Writing our own MCP servers for Fastmail or Home Assistant.
- Any change to how ordinary MCP tools without an interface behave.

## Decisions

### M1. One ladder, chosen in the gateway

The gateway picks the rung for each result, because only it sees the raw
MCP result and the device capabilities of the attached viewers. Rung 1
needs every component to resolve in a catalog the viewer advertises; one
unknown component drops to the next rung rather than drawing a partial
card. The model always gets the tool's text, the same idea as
`fallback_text`.

### M2. Rung 1 for hosted servers is a gateway mapper

A mapper is a small, registered function per server and tool that turns a
known result shape into A2UI using the Hermes catalog. Mapper output is a
normal surface and passes the normal validation. A mismatch falls back to
text. Mappers carry the server's name for the provenance chip. This is
the only practical rung 1 for Fastmail today.

First mappers (owner decision 2026-12-06): Fastmail email search and
read, calendar events, and contacts. On the hosted server today these are
`search_email`, `read_email` and `read_thread`; `search_events`; and
`search_contacts` (names as the server lists them now; the registry keys
on the name the server reports, so a rename falls back to text). Mappers
cover read results only. Tools that send, change or delete stay text and
keep the approval flow.

### M3. Desktop first; phone off by default (genUI D15 applied)

The D15 acceptance note says to revisit "if the canvas page ever loads
content it did not bundle". An MCP App is exactly that, and the MCP Apps
default CSP allows inline scripts. On this WebView a hostile app could
send what it shows over STUN to any host, whatever `connectDomains` it
declares. So the phone shows rung 1 or rung 3 as the primary result,
complete and actionable without the Mac, because the owner is often away
from it. "Open on the Mac" is a secondary action shown only while a
desktop host is attached (owner decision 2026-12-06). The per-server
opt-in states the risk in one or two plain sentences and can be turned
off.

### M4. Consent rules Hermes decides itself

The MCP Apps spec requires tool visibility checks but leaves consent to
the host. Hermes' rules (Report 3 §03):

| View → host | Rule |
|---|---|
| `tools/call` | Same server, visibility includes `app` (omitted visibility = `["model", "app"]`, the spec default). Read-only runs directly; others go through the approval policy as "<server>'s view wants to run <tool>"; destructive always held. |
| `ui/message` | Only within 5 s of a real gesture in that view; becomes a hidden turn `[app message · <server>]`, untrusted. |
| `ui/update-model-context` | Stored on the surface, about 4 KB cap, shown in the inspector, sent as labelled untrusted context only when the surface is displayed or selected. |
| `ui/open-link` | After a gesture; http, https, mailto, tel only (the allowlist `A2uiOpenUrlFunction` already enforces). |
| audit | One line per call: surface, server, method, tool, decision, request id. Never payloads (genUI D17). |

### M5. Fresh WebView per view (W3, W4)

MCP App views never share a WebView with the trusted Hermes pages or with
each other (rule W3 in `surface-placement-rules`). Where the WebView
supports profiles, they use their own profile (W4), in addition to the
existing delete-on-load-and-teardown step. The nested isolated frame from
genUI D16 stays: the spec only requires a separate origin for web hosts,
so ours is stricter.

### M6. Replayable persistence

Stored: server id, resource URI and content hash, tool input, tool
result, last model context, display mode. Restore re-reads the resource,
starts a fresh view, and replays tool input then tool result, which is
the order the spec fixes. A changed hash shows "app updated since" and
the stored text. Anything a person builds inside a view that matters has
to come back as a tool result; views are stateless to Hermes.

### M7. `Hermes.app` is the first host, and must prove the D15 gaps closed

Owner decision 2026-12-06: the Electron desktop app (`apps/desktop` in
hermes-agent) hosts MCP Apps first, ahead of the web dashboard
(`ai.hermes.dashboard`). Electron is chosen because it can enforce what
the Android WebView cannot, but that is a claim to prove, not assume:

- **One throwaway session per view.** `session.fromPartition('mcp-app:
  <surface_id>')` with no `persist:` prefix: in memory only, discarded on
  close. Electron allows one `webRequest` listener per event per session,
  so a session per view also keeps each view's request filter from
  replacing another's.
- **WebRTC.** `webContents.setWebRTCIPHandlingPolicy(
  'disable_non_proxied_udp')` on every view's `webContents`, plus deny-all
  permission request and check handlers (`setPermissionRequestHandler`,
  `setPermissionCheckHandler`) except what the owner approved.
- **Preconnect, DNS and sockets.** `webRequest` does not see preconnect
  sockets or DNS prefetch, so it is not enough on its own. Each view's
  session is set with `session.setProxy({mode: 'fixed_servers', ...})` to
  a Hermes filtering proxy that allows only the app's declared
  `connectDomains`, or to a dead proxy when none are declared, and the
  `webRequest` filter repeats the same allowlist.
- **Proof.** The genUI D15 hostile page and its real TCP and UDP
  listeners run against `Hermes.app` in CI and on every Electron upgrade.
  Unlike the Android `knownOpenChannels` test, the expected set of open
  channels here is empty; any hit fails the build and keeps MCP Apps off.
  If a channel cannot be closed, the decision is revisited, not the test.

### M8. One host-agnostic mediator; hosts are thin transports

All policy sits in one shared mediator, never in a host's own message
code (not in Electron `ipcMain` handlers): JSON-RPC parsing, tool
visibility, consent and approval, the 5-second gesture window for
`ui/message`, the ~4 KB model-context cap, link schemes, and the genUI
D17 audit line. The mediator lives in the gateway
(`ui_surfaces/mcp_apps/`, behind `ui.mcp.*`), because the gateway already
owns approvals, MCP connections and audit, and every host (Electron, a
later dashboard proxy frame, an opted-in phone) can reach it. A host
forwards each view message with the view's surface id and the time since
the view's last real user gesture, then applies the decision as given. A
small shared transport package (`apps/shared`) frames the JSON-RPC for
the Electron and dashboard hosts. The dashboard can later add a host
behind a separate-origin sandbox proxy frame by writing transport code
only. *Alternative:* policy in Electron main. Rejected: the dashboard and
the phone would each need a second copy.

### M9. "Open on the Mac" is a gateway push

Owner decision 2026-12-06. When the owner taps "Open on the Mac", the
phone sends `ui.mcp.open_on_desktop {session_id, surface_id}` to the
gateway. The gateway checks that the surface belongs to that session and
that a desktop host is attached, then pushes the same pair to
`Hermes.app`, which opens that session and the view. Nothing goes from
the phone to the Mac directly, and no link or code is copied by hand. If
no desktop host is attached when the request arrives, the gateway answers
with an error and the phone shows a short message; the text result stays
on screen. *Alternative:* a deep link the owner opens on the Mac.
Rejected: it needs a second step on the Mac and a way to carry the link.

## Material Expressive conformance

UI touched: the provenance chip on rung 1 cards, the "Open on the Mac"
action, the per-server opt-in in settings, the approval prompt wording,
and the poster for an app surface on the phone.

- **Provenance chip:** reuses the footer chip from `hermes-catalog-v1-1`
  (M3 assist chip styling, `labelSmall`, `onSurfaceVariant` on
  `surfaceContainerHigh`). No new tokens.
- **"Open on the Mac":** a secondary M3 text button below the full text
  result, shown only while a desktop host is attached. No new chrome; the
  text stays first.
- **Opt-in:** an M3 list item with a switch in the existing settings
  group pattern (`settings_group.dart`), the risk text as supporting text
  in `bodyMedium`. Turning it on shows a standard M3 confirmation dialog
  with the risk statement; the confirm action is a text button, not a
  filled one, because it lowers a safety default.
- **Approval prompt:** the existing approval card; only the wording
  changes.
- **Motion:** none new. Existing HermesSprings apply to the card and
  dialog.
- **Deviations:** none planned.

## Risks / Trade-offs

- **No published native mobile host exists.** Desktop first limits the
  blast radius; the phone path is opt-in.
- **Mappers drift when a hosted server changes its result shape.** The
  mismatch rule falls back to text, so drift degrades rather than breaks.
- **Opt-in fatigue.** One server at a time keeps the risk statement
  meaningful.

## Open Questions

- ~~Which desktop client hosts MCP Apps first.~~ Decided 2026-12-06:
  `Hermes.app` (M7); the dashboard may follow on the same mediator (M8).
- ~~How `Hermes.app` learns which phone session to open for "Open on the
  Mac".~~ Decided 2026-12-06: a gateway push carrying the session id and
  surface id (M9).
- ~~Which Fastmail tools get a mapper first.~~ Decided 2026-12-06: email
  search and read, calendar events, and contacts (M2).
