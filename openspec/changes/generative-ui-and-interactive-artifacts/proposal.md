# Proposal

## Why

A Hermes chat can only answer in Markdown, tool rows and file cards. When
the owner brainstorms from the phone, options, trade-offs, structures and
numbers arrive as prose, and every follow-up ("take option B", "what if it
were 40%?", "start that as a thread") is another typed message. ChatGPT's
intelligent UI shows the alternative: the answer is a small interface. This
change gives Hermes the same thing, owned by Hermes and independent of the
model: the agent can answer with a **surface** that is drawn natively,
stays in the conversation, can be edited by the owner and the agent, and
can start real work.

Two earlier pieces make this the right time. The research and 22 mockups
in `docs/mockups/a2ui/` (bead `hmy-8km`, epic `hmy-lt7`) showed that A2UI
1.0 payloads render under `hermesTheme` with no extra theming. The
sandboxed HTML preview and fullscreen canvas changes already put a WebView
card and a fullscreen route into the transcript.

This proposal replaces the plan in `docs/mockups/a2ui/README.md` and the
external handover brief (`hermes-generative-ui-handover.md`). Both were
written before the code was checked, and both are wrong on points that
change the design. See design.md, Context, for the list.

## What Changes

- **Surfaces in the transcript.** A new kind of chat item: a titled,
  versioned surface with a stable id, drawn by one of three renderers, with
  a plain-text fallback that is always present. Surfaces stream in, update
  in place, survive history reload and reconnect, and can be referred to in
  later turns.
- **Native cards (renderer `a2ui`).** A2UI 1.0 payloads drawn with the
  Flutter renderer and a Hermes catalog: layout, text, status, metrics,
  progress, tables, charts (line, bar, scatter, pie), simple diagrams,
  forms and controls. Controls keep local state, so a calculator or a
  what-if slider works with no network call.
- **Brainstorming components.** The catalog includes components for the
  owner's main use: side-by-side options, a decision card, a small
  node-and-edge diagram, and buttons that send a follow-up or start a
  coordinator thread.
- **Actions.** A surface can send a scoped action back to the gateway. An
  action answers a waiting form, or becomes a hidden follow-up turn. It
  never calls a tool directly, so the existing approval rules still apply.
- **Canvas artifacts (renderer `canvas`).** A persistent, editable diagram
  document: nodes, edges, notes and placed images. It shows as a compact
  preview in chat, opens full screen, and docks beside the conversation on
  a wide or unfolded screen. The owner edits by touch. The agent edits with
  structured operations against stable ids and revisions. Moving or
  deleting a shape never changes real work.
- **MCP Apps (renderer `mcp_app`).** A host for MCP servers that ship a
  `ui://` interface. The app runs in an isolated frame, and every tool
  call it makes goes through the gateway, limited to that server's
  app-visible tools.
- **Gateway (cross-repo, `ryderdavid/hermes-agent` fork).** Capability
  negotiation, the agent tools (`ui_render`, `ui_ask`, `canvas_edit`),
  validation, a surface store with revision history, live events, a
  snapshot read, the action entry point, and MCP Apps metadata and proxy
  support. These go into the fork's `tui_gateway` surface, the way
  coordinator threads did.
- **Settings.** One switch decides whether the app advertises surfaces at
  all. Off means plain text everywhere. A developer inspector shows a
  surface's id, revision, payload and fallback.

No **BREAKING** changes. A gateway without the capability sends no
surfaces. A client without it is never offered the tools, and sees
ordinary text.

Not in this change: cards pinned to Home by cron jobs (`hmy-lt7.4`),
direct Home Assistant actions that skip the model, replacing the clarify
dialog, multi-user or multiplayer canvases, and the Desktop and TUI
renderers.

## Capabilities

### New Capabilities

- `ui-surfaces`: the surface contract between gateway and app. Capability
  negotiation, the envelope, streaming and ordering, persistence and
  history, the text fallback, actions and their limits, and the opt-in
  setting.
- `native-surface-catalog`: what the native renderer can draw and how it
  behaves. The Hermes catalog, local state, charts and diagrams,
  accessibility, theming, and what happens with unknown or invalid
  content.
- `canvas-artifacts`: persistent editable canvas documents. Preview,
  full-screen and split workspace, human and agent edits, revisions and
  conflicts, and the rule that geometry is separate from real work.
- `mcp-apps-host`: hosting third-party MCP App interfaces. Discovery,
  isolation, mediated tool calls, lifecycle and graceful refusal.

### Modified Capabilities

None. `chat-artifacts` (the HTML preview) is still an unarchived change
and is not modified: the HTML preview keeps its no-bridge sandbox exactly
as specified. The canvas and MCP Apps hosts are a separate, stricter
WebView class.

## Impact

- **App** (`hermes-android`):
  - `pubspec.yaml`: `a2ui_core`, `a2ui_flutter`, a chart package, and
    whichever WebView layer the bridge spike selects.
  - new `lib/core/surfaces/` (model, store, renderer registry, the three
    adapters, the Hermes catalog) and `lib/core/widgets/surface_*.dart`.
  - `lib/core/utils/chat_display_items.dart` and
    `lib/core/screens/chat_screen.dart` (new item type, event handling,
    split workspace).
  - `lib/core/services/ws_client.dart`, `desktop_gateway_client.dart` and
    `capability_registry.dart` (capability advert, new events and RPCs).
  - `lib/core/screens/settings_screen.dart`,
    `config_backup_service.dart`, all `lib/l10n/app_*.arb`.
  - `android/`: Kotlin for origin-scoped WebView messaging, if the spike
    picks that route. New web bundle sources for the canvas and MCP Apps
    host pages, built into app assets.
- **Gateway** (`~/Code/hermes-agent`, branched from the production tip
  `6b6af86c53`):
  - `tui_gateway/contracts/` (`client.capabilities`, new methods and
    events, regenerated shared contract), a new `methods_surfaces.py`,
    capability keys in `session.info`.
  - new tools and a toolset for `ui_render`, `ui_ask` and `canvas_edit`.
  - state database: surface and revision tables with a reversible
    migration, and a public way to set a message's display metadata.
  - `tools/mcp_tool_schema.py` and `mcp_tool_handlers.py` (keep
    `_meta.ui`, read `ui://` resources with their type and metadata).
  - new dependency `a2ui-agent-sdk`, pinned exactly.
- **Deployment.** A second, isolated gateway home and ports for testing.
  The production clone at `~/.hermes/hermes-agent`, its launchd jobs and
  its config are not touched.
- **Licences.** tldraw's SDK may not be used in production without a key.
  See design.md D14 for how the canvas avoids depending on that.
- **Beads.** Supersedes the phase plan under epic `hmy-lt7`. Its children
  are re-pointed at this change's task groups when tasks.md is written.
