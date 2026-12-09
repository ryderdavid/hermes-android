# Design

## Context

Checked on 2026-12-07 by reading the gateway source at
`~/Code/hermes-agent` on `local/epic-runner` (`600177d717`) and the app at
`main` `b2f40d96`. No live `agy` or Gemini API call was made. "Thread"
means a delegated background agent; "ACP" is the Agent Client Protocol
Hermes speaks to `agy acp` over stdio; "MCP" is the Model Context
Protocol, the way an ACP agent can be handed extra tools.

**Antigravity today**

- The turn runner already exists. `api_mode: antigravity_acp` is in
  `_EXPLICIT_API_MODES` (`agent/agent_init.py:273`) and in
  `_EXTERNAL_RUNTIME_TURNS` (`agent/conversation_loop.py:1668`), which calls
  `run_antigravity_acp_turn` (`agent/antigravity_runtime.py`). It reads
  `agent._antigravity_worker`, which only delegation sets
  (`tools/delegate_tool_workers.py:135`, `attach_external_worker`). A chat
  agent built by `_make_agent` (`tui_gateway/agent_factory.py`) never has
  one, and the inventory (`hermes_cli/inventory.py`) offers no Antigravity
  row, so no chat can pick it.
- After a completed turn the runner calls `park_idle`
  (`agent/antigravity_worker.py`), which closes any worker without a
  `subagent_id` ("finished"). The idle map is keyed by `subagent_id` only.
  A chat worker would lose its ACP session after every turn.
- `AntigravitySession.cancel` closes the session on every interrupt, even
  when `agy` honours `session/cancel` in time.
- After a Hermes restart a thread follow-up is refused ("Hermes
  restarted; ACP sessions are not resumed", `ended_reason`). Nothing calls
  `session/resume` or `session/load`.
- `agy` 1.5.21 (the recorded handshake,
  `tests/fixtures/antigravity_acp/handshake_1_5_21.json`) advertises
  `loadSession`, `sessionCapabilities` `resume`, `close`, `load`, `list`,
  prompt images, and `_meta.antigravity.systemPrompt.append`. Its
  `configOptions` are `model` (current `gemini-4-neon`; values
  `gemini-4-neon`, `gemini-4-carbon`, `gemini-4-hydrogen`,
  `gemini-pro-orchestrator-neon`, `gemini-pro-orchestrator`,
  `gemini-pro-orchestrator-argon`, `claude-opus-5-5`, `claude-sonnet-5-5`),
  `thought_level` (`low`, `medium`, `high`, `xhigh`; current `high`) and
  `mode` (`default` "Ask before edits and commands", `accept-edits`,
  `auto`, `plan`). Its auth methods include `gemini-api-key`.
- Billing protection that already exists: `worker_env` strips
  `GEMINI_API_KEY`, `GOOGLE_API_KEY`, Google Cloud variables and
  `GOOGLE_GENAI_*` from `agy`'s environment
  (`agent/transports/antigravity_acp_session.py`), and Hermes never calls
  ACP `authenticate`. A missing sign-in is error `-32000`, stage `auth`.
- Quota: no ACP error code for it is known. The served-model log scanner
  matches "no capacity", "resource exhausted", "quota", "rate limit",
  429 and 503 (`agent/transports/antigravity_served.py:39`); the epic
  runner's outage code recognises only the `auth` stage
  (`hermes_cli/kanban_provider_outages.py:98`).
- Approvals: `agy`'s `session/request_permission` goes to
  `PermissionRouter` (`agent/antigravity_permissions.py`), which raises it
  as a thread approval with choices `once` / `deny` and persists nothing.
- The generic `external_process` providers (`agent/acp_client.py`, e.g.
  Copilot ACP) are a different model: a short ACP session per request with
  the whole conversation flattened into one prompt and Hermes' tools
  emulated in text.

**The surfaces bridge** (`agent/transports/surface_mcp_bridge.py`,
`docs/ui-surfaces.md` §7c, bead `hermes-agent-dc5.22`, merged). It reuses
the `McpBridge` relay (private Unix socket, `nc` relay, a per-bridge
secret as the first line). `scope_for` gives a `chat` scope when the ACP
agent is a live UI session's own agent and a viewer draws surfaces, and a
`worker` scope for a thread with a visual grant. Each tool runs the native
handler in the bound session (`_bound_call`, `set_session_vars`). The chat
scope is built and tested but nothing reaches it, because no chat runs on
ACP. `_ensure_session` already passes the bridge in `session/new`.

**The Gemini API today**

- Provider `gemini` (`plugins/model-providers/gemini/__init__.py`,
  aliases `google`, `google-gemini`, `google-ai-studio`), auth `api_key`
  from `GOOGLE_API_KEY` / `GEMINI_API_KEY`, native `generateContent`
  through `agent/gemini_native_adapter.py`. The owner's `.env` has neither
  key, so the route is unconfigured.
- Keys for `api_key` providers are saved by `model.save_key`
  (`tui_gateway/methods_complete.py:334`) into `~/.hermes/.env`, in plain
  text.
- 1Password support exists as a secret source
  (`agent/secret_sources/onepassword.py`): it runs the `op` CLI and keeps
  resolved values in `<hermes_home>/op_cache.json`. The owner's config has
  `secrets.onepassword.enabled: true` and a service-account token in
  `.env`. The owner's standing rule is to use 1Password Connect, not `op`,
  which hangs on desktop prompts.
- Usage: Gemini's `usageMetadata` is read per call
  (`_usage_from_metadata`); `agent/usage_pricing.py` holds a dated Google
  rate card; sessions store `estimated_cost_usd`. Nothing enforces a
  spending limit (`hermes_cli/model_cost_guard.py` only warns on expensive
  models at selection).
- Streaming: the native adapter reads `streamGenerateContent` and turns
  each `functionCall` part into an OpenAI `tool_calls` delta, sending only
  the new suffix when Gemini re-sends growing arguments
  (`translate_stream_event`, `_tool_call_slot`). Those deltas reach the
  shared accumulator the surface-streaming listener hears
  (`_surface_stream_route_ok` allows any route that is not ACP). Whether
  Gemini actually sends a call's arguments in more than one event is not
  measured.

**Locality.** `agent/inference_locality.py` calls an `acp://` base URL
not local, and `tests/agent/test_inference_locality.py:59` already pins
`("antigravity-acp", "acp://agy")` as cloud. There is no `antigravity`
provider profile yet. `gemini` is an `https` Google endpoint, so not
local.

## Goals / Non-Goals

**Goals**

- Either Gemini route can be a chat's model, chosen in Settings as the
  default and per chat in the model picker.
- Route A feels like a normal Hermes chat: memory, skills, threads, cards,
  approvals, interrupts, errors.
- Route B costs no more than the owner allows, and the owner can see what
  it spent.
- The owner can always tell which route is free with the subscription and
  which is paid per call.

**Non-Goals**

- Using a Gemini API key, or any metered Google route, for Antigravity.
- Card streaming on route A (ACP has no argument deltas).
- Hermes' terminal, file, browser, computer-use, messaging or cron tools
  for route A (see GR8).
- Running auxiliary tasks (titles, summaries, compression) on route A.
- Moving delegated threads or epic-run workers onto the chat lifecycle.
- The Step 0 measurement on Antigravity (bead `hermes-agent-dc5.23`, which
  this change unblocks).

## Decisions

### GR1. Two routes, two provider names, never confused

Route A is a new provider profile `antigravity` (aliases `antigravity-acp`,
`agy`; `api_mode: antigravity_acp`; base URL marker `acp://agy`;
`local=False`). Route B is the existing `gemini` provider. A model id that
both offer (for example a future `gemini-4-neon` on the API) is ambiguous:
the gateway asks, and the picker keeps Apply disabled until a row is tapped
(the accepted "Ambiguous provider" rule). A bare Antigravity model id never
resolves to `gemini`, and a `gemini` id never resolves to `antigravity`.
Every place that names a route shows its billing label: **Subscription**
for A, **Metered** for B, and **Experimental** for A.

### GR2. Route A keeps `agy`'s own loop

Route A uses `api_mode: antigravity_acp`, the runner threads already use:
`agy` runs the turn with its own tools and keeps its own conversation.
The generic `external_process` facade was rejected: it would start an ACP
session per request, resend the flattened history every turn, and replace
`agy`'s tools with text-emulated Hermes ones.

`_make_agent` attaches an `AntigravityWorker` to a chat agent whose
provider is `antigravity`, with `subagent_id=None`, a new
`chat_session_key` (the Hermes session key), the chat's workspace as
`cwd`, and the delegation launch settings
(`delegation.external_workers.antigravity`: command, `--sandbox` on,
`add_dirs`, start-up and cancel timeouts). It is launched like a thread,
not like a sealed epic-run worker, so it uses the owner's signed-in `agy`.

### GR3. One ACP session per chat, and when it closes

A chat holder (in `agent/antigravity_worker.py`) maps a Hermes session key
to its worker. The rules:

- **Open:** at the chat's first Antigravity turn, or the first turn after
  the session closed.
- **Kept open between turns:** `park_idle` parks a chat worker under its
  session key instead of closing it. Card taps, form answers and thread
  results that become hidden turns reach this same ACP session.
- **Closed:** 30 minutes after the last turn ended with no new turn
  (`providers.antigravity.idle_timeout_seconds`, default 1800); at once
  when the chat is closed or deleted, when the chat switches to a model on
  another provider, or when the gateway stops. A reconnecting viewer does
  not reset or end the timer.
- **Cap:** at most 3 live chat sessions
  (`providers.antigravity.max_chat_sessions`), counted apart from the
  thread cap (`max_workers`, default 2). When a new chat needs a slot and
  the cap is reached, the chat session idle the longest is closed first;
  a session in a turn, or waiting on an approval or a `ui_ask` form, is
  never closed for the cap. If every slot is busy, the turn fails with
  "All Antigravity chat slots are busy" and nothing is queued.
- **Never** closed in the middle of a turn, except by a forced interrupt
  (GR5) or a crash.

Switching between Antigravity models in the same chat changes the live
session with `session/set_config_option` and keeps it.

### GR4. Coming back: resume, else re-seed

When a chat's turn finds no live session (idle close, cap eviction, crash,
gateway restart), the gateway tries in order:

1. **Resume.** The chat's last ACP session id is kept in the session
   row's model config (as thread rows keep `EXTERNAL_RUNTIME_KEY`).
   `session/resume` is used, with the same `mcpServers`, only when the
   `agy` version is in `VERIFIED_RESUME_VERSIONS` (empty until a live
   smoke shows that resume restores the conversation, like
   `VERIFIED_STEER_VERSIONS`). Updates `agy` replays during a load are
   not projected into the transcript again.
2. **Re-seed.** Otherwise a new ACP session whose first prompt starts with
   the chat's recent messages from the Hermes transcript: plain text,
   labelled "Earlier in this conversation (from Hermes)", newest kept,
   at most 32,000 characters, cards as their `fallback_text`, tool rows as
   one line each. The chat shows one line: "Antigravity started a fresh
   session and was given this chat's recent messages."

A chat that switches from another model to Antigravity is re-seeded the
same way. Threads keep today's rule (no resume after restart); this change
does not touch them.

### GR5. How a turn maps

| ACP | Hermes |
|---|---|
| `agent_message_chunk` | streamed reply text |
| `agent_thought_chunk` | reasoning |
| `tool_call` / `tool_call_update` | tool activity rows (whole arguments; no deltas), named by `agy`'s own `name` field (`mcp_hermes_<tool>` shows as the Hermes tool name), else `antigravity.<kind>` |
| `plan` | progress note with steps |
| `stopReason: end_turn` | turn complete |
| `stopReason: max_tokens` | turn complete, with "Antigravity stopped at its output limit" |
| `stopReason: refusal` | turn error: "Antigravity declined this request" |
| `stopReason: cancelled` | turn interrupted |
| `session/request_permission` | the chat's own approval card; allow without a card for the chat's own `hermes` server (GR6) |
| `config_option_update` moving model or level | a warning on the turn: "Antigravity switched the model from X to Y" |
| `session_info_update` with a title | the chat's title, only over no title or Hermes' placeholder (never the owner's or the title model's) |
| `usage_update` `{used, size}` | the chat's context ring (context in use and window) |
| prompt result `usage` | the chat's token counts |

- **Interrupt:** `session/cancel`; open permission requests are answered
  `cancelled`. If `agy` ends the turn within the cancel timeout, the
  session stays open and idle (a change from today, where every cancel
  closes it). Only a forced kill closes it; the next turn then resumes or
  re-seeds (GR4).
- **Typing during a turn:** steering is not verified for any `agy`
  version, so a message sent during a turn waits and goes as the next
  turn, the gateway's usual busy behaviour.
- **Attachments:** text only in this change; an attached image is not
  sent and the turn says so.
- **No silent fallback.** The chat's `fallback_model` is not used on route
  A. Every failure ends the turn with its message (GR11).
- **Compression:** Hermes' compression does not run on route A; `agy`
  manages its own context. Its `usage_update` (live smoke, 1.5.25) gives
  the context ring: `used` of `size` (1,048,576).
- **Usage:** token counts from each prompt result's `usage` (ACP
  `inputTokens` taken to include `cachedReadTokens`, a guess); no cost.
  The turn records requested and served model as threads do.
- **Title:** `agy`'s generated title (`session_info_update`) names the chat
  with no auxiliary model. It is stored at the title model's authority, so
  it replaces only an empty or placeholder title; the owner's title and a
  title the auxiliary model already wrote stay. Whichever of `agy` and a
  configured title model lands first wins.

### GR6. Approvals on route A

- `agy` runs in its `default` mode (asks before edits and commands):
  Hermes sets `mode` to `default` with `session/set_config_option` when it
  is advertised and refuses to start if `agy` reports another mode after
  selection. It never selects `accept-edits` or `auto`.
- Each `session/request_permission` becomes an approval card in the chat
  itself (not a thread approval), choices once or deny, nothing persisted.
  The chat's own approval setting applies: where the chat would
  auto-approve a dangerous command, the request is answered once; where no
  one can answer, it is denied.
- One exception (owner decision 2026-12-07): a request for a call to the
  chat's own bridge server (`hermes`, GR7) is answered allow once, with no
  card. Hermes' own approval layer still applies inside each such call
  (`approvals.mode`, e.g. `smart` with its classifier, and any guard in the
  handler that asks through the chat's card, GR7). Requests for any other
  MCP server, for `agy`'s file edits and for its commands keep the card.
- How the `hermes` server is recognised: `agy` 1.5.25 names no MCP server in
  a permission request or `tool_call`, only the tool, as
  `mcp_<server>_<tool>` in `tool_call`'s `name` field (a request without a
  `name` takes the one `agy` reported for the same `toolCallId`). Hermes
  allows only `kind: other` and exactly `mcp_hermes_<tool>` where `<tool>`
  is one the bridge offers this chat; a chat with no bridge allows nothing
  this way. Remaining risk: a server from the owner's own `agy` settings
  also named `hermes`, or one named `hermes_x` with a tool `y` where `x_y`
  is an offered tool, looks the same. If a later `agy` reports the server
  name, Hermes should match on it.
- What `agy` lets through without asking is decided by `agy` and the
  owner's `agy` settings. The design states this limit plainly in
  `docs/gemini-routes.md`.

### GR7. Hermes tools for Antigravity over MCP

The bridge's chat scope is generalised from cards to a fixed Hermes tool
set. The server keeps one name per session (`hermes`; the card-only name
`hermes_surfaces` stays for worker scopes). Offered in the chat scope:

| Tool | When | Notes |
|---|---|---|
| `ui_render`, `ui_ask`, `canvas_edit`, `mock_render`, `mock_edit` | a viewer draws the renderer (as today) | snapshot only |
| `skills_list`, `skill_view` | always | read only; `skill_manage` not offered |
| `memory` | when memory is on for the profile | same store and limits as native |
| `session_search` | always | the owner's past sessions |
| `delegate_task` | always | background only (GR9) |

Every tool is the native handler run in the bound session's context: the
session variables, the approval session key and the gateway approval
context a native turn of that chat uses. So any guard inside a handler
asks through the chat's approval card and waits, exactly as for a native
call. The bridge never marks a call pre-approved, unattended or
single-query. Schemas are the native ones (no drift). Binding stays one
secret per bridge, bound to one chat; a call without it is refused, and
a call after the chat ended is refused with `no_session`.

### GR8. Overlap with `agy`'s own tools

`agy` has its own shell, file read and edit, and web search and fetch.
Hermes does not offer its `terminal`, `process_manage`, `read_file`,
`write_file`, `patch`, `search_files`, web, browser, `execute_code`,
`computer_use`, `send_message` or `cronjob_manage` tools to route A:

- they would duplicate `agy`'s tools and leave Gemini two ways to run a
  command, with two approval paths;
- `agy`'s own tools are already gated by GR6, so every command or edit
  `agy` asks about reaches Hermes' approval card;
- browser, computer use, messaging and cron act outside the workspace and
  are out of scope for an experimental route.

The MCP instructions say so in one line: use Hermes' tools for memory,
skills, past sessions, threads and cards; use your own for files, shell
and the web. A later change can add tools to the chat set; any tool added
keeps its native guards.

### GR9. `delegate_task` from Antigravity

A `delegate_task` call through the bridge always runs in background mode
(as `delegation.gateway_mode: background`), so the MCP call returns at
once with the thread ids and never nears `agy`'s MCP call timeout. The
threads belong to the chat (rows in the chat's thread list) and report back
as the usual hidden turns, which reach the same ACP session (GR3). A
thread on `worker_runtime=antigravity` counts against the thread cap, not
the chat cap.

### GR10. Model list for route A

The `antigravity` row's models come from `agy`'s advertised `model`
option, read by a no-prompt probe (`initialize`, `session/new`,
`session/close`; no inference, as the recorded handshake did), cached per
`agy` path and version, refreshed by the picker's refresh. Before the first
probe, or when it fails, the row shows the last cached list, or is
unavailable with its reason (GR11). All advertised models are listed,
Claude ones included, each named as `agy` names it. The thinking menu
shows the `thought_level` values. The default for a new Antigravity chat
is `providers.antigravity.default_model`, else `agy`'s own current value
(`gemini-4-neon` in the recording).

### GR11. Route A failures

| Failure | How it is found | What the chat shows |
|---|---|---|
| `agy` missing or older than 1.5.21 | `probe_antigravity` | row unavailable: "Install Antigravity CLI on the Mac" |
| not signed in | ACP `-32000` at start-up (stage `auth`) | "Antigravity is not signed in. Run `agy` once on the Mac to sign in." Hermes never signs in |
| quota or capacity | turn error or `agy` log line matching the served-log patterns | "Antigravity's quota is used up for now" plus any reset time `agy` gave; session kept |
| ACP process crash | transport lost | "Antigravity stopped during this turn"; Retry resumes or re-seeds (GR4) |
| start-up timeout | handshake deadline | "Antigravity did not start in 30 s" |
| all chat slots busy | cap (GR3) | "All Antigravity chat slots are busy" |

Each error row offers Retry and Change model. Quota detection is a guess
until a real quota error is recorded; task 3.3 records one.

### GR12. Subscription only on route A

On top of the existing key stripping and never calling `authenticate`:
the gateway never passes a credential to `agy`, never selects the
`gemini-api-key` auth method, and never sets a Google variable in its
environment. If `agy` reports which sign-in it is using (its
`_meta.antigravity` tier is a candidate; task 2.1 checks) and it is an API
key, the route refuses to start with "Antigravity is signed in with an API
key; this route runs only on the subscription".

### GR13. Route B is off until the owner turns it on

`providers.gemini.enabled` defaults to `false`. While off, the `gemini` row
is unavailable in the picker with "Turn on the Gemini API in Settings",
no chat or thread may select it, and auxiliary tasks never use it. A
`GEMINI_API_KEY` or `GOOGLE_API_KEY` that appears in the environment does
not turn it on. Turning it on needs both the switch and a linked key
(GR14).

### GR13a. Where the metered route may be used (owner decision 2026-12-07)

Turning route B on does not open it everywhere. Three switches under
`providers.gemini.allow` say where Gemini API models may run:

- `chat` (default `true`): a chat the owner sets to a Gemini API model.
- `delegation` (default `false`): a delegated thread or worker asked to run
  on a Gemini API model. While off, such a request is refused with "The
  Gemini API is not allowed for delegated tasks (Settings → Model →
  Gemini)", and a thread that would inherit its parent's Gemini API model
  runs on the delegation default instead. The owner's plan is Gemini as
  orchestrator with implementation delegated to ACP agents and other
  models, so delegation stays off unless turned on.
- `background` (default `false`): auxiliary tasks (titles, summaries,
  compression, vision and other side calls). While off, an auxiliary task
  configured for a Gemini API model is refused and falls to the next
  auxiliary candidate, never to the metered route.

Independently of the switches, route B is never picked by automatic
provider selection (`auto`, a first run with no provider configured, or an
auxiliary task set to `auto`): only an explicit choice, or the budget's own
Fall back (GR15), uses it. Every refused use names the switch that would
allow it. The budget, ledger and 80% notice (GR15) count every allowed use.

### GR14. The key comes from 1Password Connect and stays in memory

- Config holds only a reference, `providers.gemini.key_ref:
  op://<vault>/<item>/<field>`, never the key.
- The gateway reads it with a small 1Password Connect client (HTTP to the
  Connect server, with `OP_CONNECT_HOST` and `OP_CONNECT_TOKEN` from the
  profile's secret scope), not the `op` CLI, and not the existing secret
  source, which writes `op_cache.json`.
- The key lives only in the process's memory, cleared on profile switch
  and gateway stop. It is never written to `config.yaml`, `.env`,
  `op_cache.json`, logs, transcripts, error text or diagnostics; it is
  added to the redaction set at load. `model.save_key` is refused for
  `gemini` while `key_ref` is set, so the paste-a-key flow cannot write it
  to `.env`.
- A 401 or 403 from Google re-reads the key once; a second failure makes
  the route unavailable: "The Gemini API key from 1Password was refused".
  Connect unreachable: "Cannot reach 1Password Connect".
- The app never sees the key. The owner enters the reference, and a Test
  action asks the gateway to read it and make one free call (list models),
  answering only "Key works" or the reason.

### GR15. Monthly budget, per-call ledger, stop or fall back

- **Budget:** `providers.gemini.budget.monthly_usd`, default 40, labelled
  in Settings as "From your stated Google developer credit; not checked".
  The month is the calendar month in the profile's time zone.
- **Ledger:** one row per Gemini API call in the session database: time,
  session, thread or turn, model, input, cached, output and thinking
  tokens (from `usageMetadata`), and the estimated cost from the Google
  rate card in `agent/usage_pricing.py` with its dated source. Calls by
  threads, titles or any other task on route B count too. The figure is
  Hermes' estimate, not Google's bill, and Settings says so.
- **Check:** before each call the gateway refuses the call if this month's
  estimate has reached the budget. A call already sent finishes, so the
  month can end slightly over, by at most one call per active turn.
- **Warning:** at 80% the chat shows one notice per month and Settings
  shows the meter in the tertiary role; at 100% in the error role.
- **At the limit** the owner's choice (`budget.at_limit`):
  - `stop` (default): turns on route B end with "This month's Gemini API
    budget is used ($X of $Y). Raise it in Settings or pick another model."
  - `fallback`: the turn moves to the owner's chosen route
    (`budget.fallback_model`, provider and model; Antigravity if it is
    available, else none) and the chat says so once: "Gemini API budget
    reached; this chat now uses <model>". This is the only automatic move
    between routes in this change, and only because the owner set it.
- Raising the budget or a new month lifts the stop at once.

### GR16. Gemini as orchestrator on route B

- A new chat on route B starts in coordinator mode (the accepted
  `coordinator-mode` behaviour), and the owner can turn it off per chat.
- Threads it starts use the delegation route the owner set
  (`delegation` config or the call's `worker_runtime`, e.g. Antigravity
  threads); they do not inherit route B by default, so long work does not
  spend the Gemini budget. A thread that does run on route B is charged to
  it.
- Route B offers the Gemini 4 models: `gemini-4-hydrogen`,
  `gemini-4-neon` and `gemini-4-carbon` (owner decision 2026-12-07). The
  default, `providers.gemini.default_model`, is `gemini-4-neon` until the
  owner changes it in Settings. Whether the Gemini API serves these ids
  under these names is checked against the API's model list when the key
  is linked: an id the API does not list is shown as a row that cannot be
  used yet, with that reason, and no other model is swapped in. Because
  Antigravity offers the same ids, the ambiguity rule in GR1 applies.

### GR17. Cards

- **Route A:** the bridge's chat scope (GR7). Snapshot only: the gateway
  does not list `ui.surface.stream` for an `antigravity_acp` session
  (`_surface_stream_route_ok`), so the app draws the card when the call
  finishes, after the existing tool row.
- **Route B:** the native surface tools. The route is allowed to stream
  (not ACP), the listener is attached when the tools are offered, and the
  adapter feeds deltas. If Gemini sends a call's arguments in one event,
  the card simply appears whole; if in pieces, it streams. Measured
  2026-12-08 (task 5.6, 6 live calls on neon, carbon and hydrogen): every
  call's arguments arrived whole in one event, after thinking, about 0.5 s
  before the stream ended; `streamFunctionCallArguments` changed nothing.
  So on route B the card appears whole. Row recorded in the
  `surface-streaming` provider table.

### GR18. Locality

The `antigravity` profile sets `local=False`. `gemini` stays not local
(Google `https` endpoint). Tests pin both through `is_local_inference` and
`runtime_is_local`, including a resolved runtime from each route, so both
get the surface tools and the bridge.

### GR19. Gateway methods for Settings

- `gemini.routes.get`: for A, `agy` found, version, signed in (from the
  last start-up or probe), models, live chat sessions; for B, enabled, key
  reference set, key state (`works`, `refused`, `unreachable`, `unknown`),
  default model, budget, this month's spend, calls and tokens, at-limit
  choice and fallback.
- `gemini.routes.set`: enable or disable B; set `key_ref`, the three
  `allow` switches (GR13a), budget,
  at-limit choice, fallback, default models, A's idle timeout. Never
  accepts a key value.
- `gemini.key.test`: GR14's test.
- `gemini.usage.get`: this month's ledger totals by day and by session.
- Mirrored on the dashboard REST API (`/api/gemini/...`) for the app, the
  way `model.options` is mirrored at `api/model/options`.

### GR20. What the app shows

- **Settings → Model → "Gemini"** (a `ListTile` with `TonalIcon`, like
  Appearance) opens a page with two `SettingsGroup`s:
  - **Antigravity** with assist chips "Subscription" and "Experimental":
    status line (Ready, Not signed in, Not installed), the sign-in
    instruction when needed, default model, idle timeout.
  - **Gemini API** with an assist chip "Metered": an on/off switch
    (`SwitchListTile`), the 1Password reference field and Test, default
    model, a "Use the Gemini API for" list of three switches (Chats,
    Delegated tasks, Background tasks; GR13a), the budget field, a budget meter (M3 Expressive linear progress
    indicator, primary role, tertiary at 80%, error at 100%) with "$X of $Y
    this month (estimate)", tokens this month, a segmented button "At the
    limit: Stop / Fall back" with the fallback model, and a line "Paid per
    call from your Google developer credit".
- **Model sheet:** Antigravity and Gemini API rows carry the same chips;
  an unavailable row is disabled with its reason; the Gemini API group
  shows the budget line.
- **Chat:** error rows from GR11 and GR15 use the existing assistant error
  row with Retry and a "Change model" text button that opens the model
  sheet; the fresh-session line from GR4 is a one-line system note.
- Strings in all eleven `app_*.arb` catalogues.

## Material Expressive conformance

Checked against
`openspec/changes/material-expressive-default/specs/material-expressive-design/spec.md`.
Task 6.1's plan, written before the UI code (hmy-uca3.1) and kept as the
record of what was built.

- **Settings page** (`lib/core/screens/gemini_settings_screen.dart`):
  existing `SettingsGroup`, `ListTile` with `TonalIcon` (the entry in the
  Model section is a 72 dp `ListTile` like Appearance), `SwitchListTile`,
  `TextField` from `hermesTheme`'s input decoration, `FilledButton.tonal`
  (Test) and `TextButton` (Save), `LargeHeader`, `ErrorState` and
  `InlineErrorBanner`. Pickers (default models, idle timeout) are a
  `SimpleDialog` of `ListTile`s. Gaps are `HermesSpacing` tokens.
- **Route chips** (`lib/core/widgets/route_labels.dart`): Flutter's base
  `Chip` (the non-interactive M3 chip: no ink, no focus), compact density,
  `labelLarge`, `HermesRadius.sm` from `chipTheme`. Colours:
  `secondaryContainer`/`onSecondaryContainer` (Subscription),
  `tertiaryContainer`/`onTertiaryContainer` (Metered),
  `surfaceContainerHigh`/`onSurfaceVariant` with an `outline` border
  (Experimental). Labels differ by text first and colour second.
- **Budget meter**: M3 Expressive determinate `LinearProgressIndicator`
  (`year2023: false`): 4 dp track, 4 dp indicator–track gap and a stop
  indicator (MDC-Android `Widget.Material3.LinearProgressIndicator`
  `trackThickness`, `indicatorTrackGapSize`). Indicator
  `HermesProgressRoles.linearIndicator` (primary), `tertiary` from 80%,
  `error` at 100%; track `HermesProgressRoles.linearTrack`
  (`LinearProgressIndicatorTokens.TrackColor`, secondaryContainer). Each
  role change is paired with text ("80% of this month's budget used",
  "Budget reached") and "$X of $Y this month (estimate)"; the meter is
  spoken as "Gemini API budget, $X of $Y used this month (estimate)" with
  the percentage as its value.
- **Stop / Fall back**: M3 `SegmentedButton`, single choice, styled by
  `segmentedButtonTheme` (48 dp target).
- **Model sheet**: labels are pills after the provider header's title;
  the budget line is one `bodySmall` line under it (`onSurfaceVariant`, or
  `error` for "Budget reached"). An unavailable row keeps the row layout,
  has no ink (`onTap: null`, `Semantics(enabled: false)`), shows its title
  in `onSurfaceVariant`, its reason as the subtitle and a `block` icon.
  No alpha blends at the call site.
- **Errors**: the chat's route failure row
  (`lib/core/widgets/route_error_row.dart`) is an `errorContainer` block
  shaped like `InlineErrorBanner` (`HermesRadius.card`), the gateway's line
  in `onErrorContainer`, and `TextButton`s Retry and Change model. Route
  notes (fresh session, budget notices) reuse the chat's notice
  `ActivityRow`.
- **Motion:** none new; reduced motion unaffected.
- **Accessibility:** 48 dp targets (switch tiles, list tiles, the segmented
  button and the error row's buttons, tested); contrast measured by
  `test/gemini_routes_contrast_test.dart` across light, dark and pure
  black, blue seed and Hermes gold (lowest value of the six):
  route label text on its fill 7.20:1 (Subscription, Metered) and 7.56:1
  (Experimental); the Experimental outline on the tile 4.06:1; the meter
  on the tile 5.84:1 (primary), 5.84:1 (tertiary), 5.85:1 (error);
  warning text 5.84:1 and "Budget reached" 5.85:1 on the tile; the error
  row's text and buttons 7.24:1; an unavailable row's reason 8.41:1.
- **Deviations:**
  - The model sheet's labels are small text pills (`labelSmall`,
    `HermesRadius.sm`), not 32 dp chips: the sticky provider header is
    40 dp tall and the label is not an action. Same text, same colour
    roles as the page's chips. Marked in code (`RouteLabelChip.dense`).
  - The design named "the existing assistant error row"; the app has none
    (a failed turn was a plain reply bubble), so the route failure row is
    new, built from `InlineErrorBanner`'s tokens. Its text buttons take
    `onErrorContainer` as foreground, because `primary` on
    `errorContainer` does not reach 4.5:1 in every scheme.

## Risks / Trade-offs

- **`agy` changes.** Model names, modes and capabilities come from `agy`
  and can change in any release. Mitigation: read them from the handshake,
  never hard-code beyond the recorded defaults; the version floor stays at
  1.5.21.
- **Long-lived `agy` processes.** Up to 3 chat sessions plus 2 threads.
  Mitigation: the caps and the 30-minute idle rule; orphans are reaped at
  start-up as today.
- **What `agy` does without asking.** Route A's safety on the Mac depends
  on `agy`'s `default` mode, `--sandbox` and the owner's `agy` settings.
  Marked experimental for this reason.
- **Re-seed loses detail.** A fresh session sees at most 32,000
  characters of history. The chat says when this happens.
- **Budget is an estimate.** Google's bill may differ (rate card age,
  credit rules, free tier). Mitigation: show it as an estimate with its
  source date; the owner can set the budget below the credit.
- **One call over the line.** The check runs before a call, so the last
  call of a month can pass the budget.
- **Connect token.** The design keeps the Gemini key out of files, but the
  Connect token itself must be in the gateway's secret scope (see Open
  Questions).

## Live smoke 2026-12-07 (agy 1.5.25)

Task 2.5, run on the Mac from the gateway worktree (`hermes-agent-m82.4`)
with a temporary Hermes home, through route A's own code
(`tests/tui_gateway/test_antigravity_live_smoke.py`, opt-in). Six short
prompts on the subscription; no quota or rate-limit error occurred, so its
shape is still unrecorded (GR11 detection stays a guess).

- **Handshake.** Same model ids as 1.5.21: `gemini-4-neon` (current),
  `gemini-4-carbon`, `gemini-4-hydrogen`, `gemini-pro-orchestrator-neon`,
  `gemini-pro-orchestrator`, `gemini-pro-orchestrator-argon`,
  `claude-opus-5-5`, `claude-sonnet-5-5`; levels `low` to `xhigh`. New:
  `sessionCapabilities` `additionalDirectories` and `fork`.
- **Sign-in (GR12).** Still no sign-in method over ACP. `session/new` and
  `session/resume` carry `_meta.antigravity.tier` as an object `{name, id,
  upgradeUri}` (a Google AI plan, id `g1-…-tier`). The guard now reads only
  its `id` and `name`. How an API-key sign-in would show is still unknown.
  `agy`'s own log names `authMethod=consumer`, but the log also names the
  account, so Hermes does not read it.
- **Resume (GR4).** Works: after `session/close` and a new `agy acp`
  process, `session/resume` restored the conversation and replayed no
  updates. 1.5.25 is now in `VERIFIED_RESUME_VERSIONS`.
- **Turns.** Replies stream as `agent_message_chunk` (coarse chunks), the
  second turn reuses the ACP session. An interrupt is honoured in a few
  milliseconds (`stopReason: cancelled`); the session stays and the next
  turn reaches it.
- **MCP (GR7).** `agy` shows the bridge's tools to its model as
  `mcp_<server>_<tool>`, e.g. `mcp_hermes_skills_list`, and puts that name
  in a non-standard `name` field of `tool_call`. In `default` mode it asks
  permission (`kind: other`, options `allow` / `deny`) before every MCP
  call, so each Hermes tool call, card tools included, raised the chat's
  approval card (since `hermes-agent-m82.12` these are answered allow
  without a card, GR6). The MCP call timeout is not visible: `agy` has a
  per-server `timeoutSeconds` in its own `mcp_config.json`, ACP
  `mcpServers` carries none, so the 600 s figure stays a guess.
- **Also seen, not used then** (used since `hermes-agent-m82.11`, GR5).
  `usage_update` (context used and size, 1,048,576), `session_info_update`
  with a generated title, and token `usage` on each prompt result.

## Open Questions

- ~~Route B default model.~~ Decided 2026-12-07: the Gemini 4 models
  (Hydrogen, Neon, Carbon), default Neon (GR16). Still to check at build
  time: that the Gemini API lists those ids.
- **Does the developer credit cover API calls?** The $40 a month is the
  owner's statement. Whether Google applies it to Gemini API usage, and
  on what month boundary, is not checked.
- **Fallback default.** At the budget limit, is Antigravity the right
  default fallback, or should the default be stop with no fallback model?
- **Where the Connect host and token live** for the gateway. Today `.env`
  holds a 1Password service-account token in plain text.
- **Hermes context for `agy`.** Should a short Hermes note (persona,
  memory summary) be sent through `_meta.antigravity.systemPrompt.append`?
  Not in this change.
- **Claude models through Antigravity.** List them on route A (as now
  designed) or Gemini only?
- **Images on route A.** `agy` accepts prompt images; sending them is left
  out of this change.
- **`agy`'s MCP tool names and call timeout.** Names: `mcp_hermes_<tool>`
  (live smoke above). The call timeout is still unverified (600 s is a
  guess from the Gemini CLI).
- ~~**`agy` asks before every MCP call.**~~ Decided 2026-12-07: Hermes
  answers allow for its own `hermes` server without a card; Hermes' own
  approvals still apply inside each call (GR6).
- **Hermes terminal and file tools for route A.** Left out on purpose
  (GR8); say if they should ever be offered.
