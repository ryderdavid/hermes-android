# Proposal

## Why

The owner wants Gemini to be a first-class chat model in Hermes, cards
included (2026-12-06), and asked (2026-12-07) for two ways to run it, both
offered in the app's Settings and per chat in the model picker:

- **A. Antigravity on the subscription (experimental).** Gemini through the
  signed-in `agy` CLI, paid by the owner's Antigravity subscription, as a
  real primary chat that can use Hermes' own tools.
- **B. The Gemini API, metered.** Paid per call from the owner's Google
  developer credit (about $40 a month, as the owner states it; not
  checked). Its use is Gemini as the **orchestrator**: it talks with the
  owner and hands the long work to ACP workers and other models, so its
  own calls stay small.

Today neither works as a chat. Antigravity runs only as delegated threads
(`delegate_task worker_runtime=antigravity`) and epic-run workers; a chat
session cannot pick it, and the model picker does not list it
(`hermes_cli/inventory.py` has no Antigravity row). The gateway's
`gemini` provider (`plugins/model-providers/gemini`, native
`generateContent`) exists, but it is an ordinary API-key provider: its key
would be pasted into `~/.hermes/.env` in plain text, and nothing limits
what it spends.

## What Changes

- **Route A: a foreground Antigravity chat route.** A chat session can
  pick provider `antigravity` and any model `agy` advertises (today
  `gemini-4-neon`, `gemini-4-carbon`, `gemini-4-hydrogen`, the
  `gemini-pro-orchestrator` family, and Claude Opus/Sonnet 5.5 through
  Antigravity), with `agy`'s thinking levels. `agy` runs the whole turn
  over ACP, as it does for threads.
- **One ACP session per Hermes chat, kept open between turns.** It closes
  on a clear rule (30 minutes without a turn, or at once when the chat
  closes, switches model or the gateway stops) and is resumed or re-seeded
  from the Hermes transcript when it comes back. This also fixes the gap
  that `park_idle` closes a worker with no `subagent_id`, so a tap on a
  card can reach the same ACP session.
- **Hermes' tools for Antigravity over MCP.** The surfaces MCP bridge
  (`agent/transports/surface_mcp_bridge.py`) grows from the card tools to
  a chosen Hermes tool set for chat sessions: cards, skills (read),
  memory, past-session search and `delegate_task` (background only). It
  stays bound to one session by secret. `agy` keeps its own shell, file
  and web tools; Hermes' terminal and file tools are not offered. Every
  risky action, from either side, goes through Hermes' approval flow.
- **Route B: the Gemini API as an opt-in, budgeted route.** Off until the
  owner turns it on and links a key. The key is read from 1Password
  Connect and held only in memory: never in `config.yaml`, `.env`, a cache
  file or a log. A monthly budget (default from the owner-stated credit)
  is checked before every call; spending is recorded per call and shown in
  Settings with token counts; at the limit the route stops or falls back,
  as the owner chooses. A Gemini API chat starts in coordinator mode.
- **Settings page and labels in the app.** A "Gemini" page under the
  Model settings shows both routes, each marked plainly as
  **Subscription** or **Metered**, with Antigravity marked
  **Experimental**. The model picker shows the same labels.
- **Cards on both routes.** Route A draws through the bridge's chat
  scope, snapshot only (ACP has no argument deltas). Route B uses the
  native surface tools; its client already passes tool-call fragments to
  the streaming listener, so cards stream if Gemini sends a call in
  pieces. Whether it does is measured, not assumed.
- **Both are cloud models.** The local-model guardrail does not withhold
  tools from either, and `agent/inference_locality.py` must report both as
  not local.
- **Failures are said plainly, never hidden.** `agy` not installed or not
  signed in, quota reached, the ACP process crashing, the key unreadable,
  the budget reached: each gives a clear message and an action. No route
  silently moves a chat onto another model, except the budget fallback the
  owner chose.

No **BREAKING** changes. Other routes, delegated Antigravity threads and
epic-run workers behave as before.

## Capabilities

### New Capabilities

- `antigravity-chat-route`: picking Antigravity as a chat's model; the ACP
  session's lifecycle; how turns, tool calls, approvals, interrupts and
  errors map; the subscription-only billing guard.
- `hermes-mcp-tool-bridge`: Hermes tools offered to an ACP chat agent over
  the bound MCP server, which tools, approvals, overlap with the agent's
  own tools.
- `gemini-api-route`: the metered Gemini API route: opt-in, key from
  1Password Connect, monthly budget, per-call usage, the stop or fallback
  at the limit, orchestrator defaults, card streaming.
- `gemini-route-settings`: the app's Settings page for both routes.

### Modified Capabilities

- `chat-model-sheet`: ADDED requirements for route labels (Subscription,
  Metered, Experimental), rows that cannot be used yet with their reason,
  and a route's budget state. The accepted text is unchanged.

**M3 Expressive components and tokens:** existing `SettingsGroup`,
`ListTile`, `SwitchListTile`, `TonalIcon`, M3 Expressive linear progress
indicator (budget meter), assist chips for route labels, segmented button
(stop or fall back), `InlineErrorBanner`. Colors from the scheme's
primary, tertiary and error container roles. No new tokens.

## Impact

- **Gateway** (`hermes-agent`): an `antigravity` provider profile and
  inventory row; a chat holder for `AntigravityWorker` with its own idle
  map and cap (`agent/antigravity_worker.py`,
  `agent/antigravity_runtime.py`); interrupt that keeps the session; ACP
  resume or re-seed; the bridge's chat tool set and approval context
  (`agent/transports/surface_mcp_bridge.py`); the `gemini` provider's
  opt-in gate, 1Password Connect key resolver, budget ledger and check;
  `gemini.routes.*` methods and their dashboard mirror;
  `docs/ui-surfaces.md` §7c and a new `docs/gemini-routes.md`.
- **App** (`hermes-material`): the Gemini settings page, model sheet
  labels and unavailable rows, route error rows, strings in all eleven
  `app_*.arb` catalogues, tests and goldens.
- **Completes** `surface-mcp-bridge` tasks 1.3 and 1.8 (chat sessions on
  Antigravity, device check). **Unblocks** `hermes-agent-dc5.23` (Step 0
  measurement on Antigravity), which stays its own bead.
- **Related:** `coordinator-mode` (route B's default), `surface-streaming`
  (route B streaming, route A snapshot fallback),
  `surface-guardrails-and-baseline` (locality).
