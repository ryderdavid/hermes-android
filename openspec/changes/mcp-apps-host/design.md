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
  `knownOpenChannels` fails when either closes.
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

### M3. Desktop first; phone off by default (genUI D15 applied)

The D15 acceptance note says to revisit "if the canvas page ever loads
content it did not bundle". An MCP App is exactly that, and the MCP Apps
default CSP allows inline scripts. On this WebView a hostile app could
send what it shows over STUN to any host, whatever `connectDomains` it
declares. So the phone shows rung 1 or rung 3, with "Open on the Mac"
where a desktop host is attached. The per-server opt-in states that risk
in one or two plain sentences and can be turned off.

### M4. Consent rules Hermes decides itself

The MCP Apps spec requires tool visibility checks but leaves consent to
the host. Hermes' rules (Report 3 §03):

| View → host | Rule |
|---|---|
| `tools/call` | Same server, visibility includes `app`. Read-only runs directly; others go through the approval policy as "<server>'s view wants to run <tool>"; destructive always held. |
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

## Material Expressive conformance

UI touched: the provenance chip on rung 1 cards, the "Open on the Mac"
action, the per-server opt-in in settings, the approval prompt wording,
and the poster for an app surface on the phone.

- **Provenance chip:** reuses the footer chip from `hermes-catalog-v1-1`
  (M3 assist chip styling, `labelSmall`, `onSurfaceVariant` on
  `surfaceContainerHigh`). No new tokens.
- **"Open on the Mac":** an M3 text button inside the card's existing
  action row. No new chrome.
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

- Which desktop client hosts MCP Apps first: the Hermes desktop app or
  the web dashboard. Decide at apply with the owner.
- Which Fastmail tools get a mapper first (likely search and read).
