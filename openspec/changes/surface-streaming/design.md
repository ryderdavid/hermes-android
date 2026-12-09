# Design

## Context

Checked on 2026-12-06 against the live gateway checkout
(`~/.hermes/hermes-agent`, the installed `a2ui-agent-sdk` 0.12.1) and the
app at `spec-backfill`. "genUI D7" means design D7 of the archived
`2026-12-06-generative-ui-and-interactive-artifacts`.

**The SDK can stream.**

- `a2ui.processor` exposes `open_stream`, which reads one model response
  chunk by chunk. Both inference formats report `supports_streaming =
  True`: Direct JSON and A2UI Express (`ExpressResponseStream`).
- Each message a stream emits is whole and has been applied to the
  stream's `RendererState`, so the state mirrors what a renderer that
  received those parts holds.
- Components are ordered top-down: the root first, parents before
  children, "so the streaming parser can yield and render the UI
  incrementally".
- Partial string values are healed (auto-closed) only for keys passed as
  `progressive_keys`; the SDK's `DEFAULT_PROGRESSIVE_KEYS` covers text-like
  keys (`literalString`, `valueString`, `label`, …). Structural keys such
  as `id`, `surfaceId` and `path` are never healed. By default nothing is
  healed.
- A streamed response cannot be rolled back inside the SDK
  (`utils/renderer_state.py`); rollback is the host's job.

**Hermes does not stream surfaces.**

- `ui_render` and `ui_ask` receive their arguments only when the model has
  finished the tool call. `compile_surface` compiles the complete source
  once and the gateway sends one `ui.surface.snapshot`.
- `docs/ui-surfaces.md` defines `status: streaming` and says "Nothing
  produces `streaming` yet".
- genUI D7 applied partial streams only as whole messages; in practice
  nothing partial is sent at all.

**Hermes already receives tool arguments as they stream.**

- `agent/chat_completion_helpers_tool_calls.py` collects argument deltas
  per call (`_argument_parts`) and joins them in `materialize`.
- `agent/relay_llm.py` handles Anthropic-style `input_json_delta`.
- `agent/codex_runtime.py` handles the Codex stream.
- *Not yet checked:* whether the Claude subscription route
  (`claude-subscription-directsdk-experimental`) and the ACP routes
  (Antigravity) surface argument deltas or only finished calls. Task 1.1
  finds out. Where they do not, the fallback applies (SS6).

## Goals / Non-Goals

**Goals**

- A card starts drawing while the model is still writing it, on every
  provider path that streams tool arguments.
- Nothing invalid or half-parsed is ever drawn; the committed revision is
  still all-or-nothing.
- No layout jumps and no lost reading position, by reusing the placement
  rules already specified.

**Non-Goals**

- Streaming `canvas_edit`, `mock_render` or `mock_edit`. Their batches are
  small and atomic by design.
- Streaming into stored history. Only committed revisions are stored.
- Changing the SDK.

## Decisions

### SS1. Stream whole messages, not characters (amends genUI D7)

The gateway sends only messages the SDK has emitted: whole and validated
against the catalog. This keeps the intent of genUI D7 and Report 3 §5.2
("incomplete JSON never reaches a renderer") at the level of each A2UI
message. The gateway opts into the SDK's default progressive keys, so a
long label or text value may grow while it streams; the app shows it under
the one-line clamp of `transcript-placement-and-streaming` until the
surface is ready.

### SS2. Read the source out of the arriving tool arguments

A listener on the argument accumulator receives each new fragment of a
`ui_render` or `ui_ask` call. A small incremental JSON scanner tracks the
argument object and forwards the characters of the `source` string (and
records `name` and `fallback_text` when they complete) to the SDK stream.
The guidance asks the model to write `name` and `fallback_text` before
`source`; if `source` starts first, its text is buffered until `name` is
known, so the surface id can be assigned. The compile at tool completion
is unchanged and remains the authority.

### SS3. Parts belong to a pending revision

Each part carries `surface_id`, the pending revision (the committed
revision plus one) and a sequence number. The app keeps provisional parts
beside the committed revision and never mixes them into it. When the tool
completes and the whole payload validates, the gateway sends the normal
`ui.surface.snapshot` at the pending revision; the app replaces the
provisional view with it. This fits the accepted "Updates apply in
revision order and repair themselves": a snapshot at the next revision is
exactly what the app expects.

### SS4. Withdraw on failure

If the final compile fails, the call errors, the turn is stopped or the
connection drops, the gateway sends `ui.surface.stream_abort` with the
surface id and pending revision. The app removes the provisional view with
a short spring fade and shows the last committed revision again, or
nothing if there was none. The model receives the validation error as the
tool result, as today. A reconnect discards any provisional state; the
normal repair (`ui.surface.get`) restores the committed revision.

### SS5. Wire and pacing

- `ui.surface.stream`: `{surface_id, revision, seq, messages: [...],
  size_hint?}`. `messages` are whole A2UI messages in SDK order;
  `size_hint` is resent when structure grows.
- `ui.surface.stream_abort`: `{surface_id, revision, reason}`.
- The gateway batches parts at most every 50 ms (proposed) so a fast model
  does not flood the socket. The app still applies at most once per frame.
- Capability keys: the app advertises `ui.surface.stream`; the gateway
  advertises it only when it can stream for the session's provider.
- Provisional parts go to every attached viewer that advertised
  `ui.surface.stream`, not only the one that started the turn (owner
  confirmed 2026-12-06). Other viewers get the snapshot.

### SS6. Fallback is today's behaviour

A viewer without the capability, or a provider path without argument
deltas (task 1.1 records which), gets the single snapshot at tool
completion, exactly as now. No surface ever depends on streaming to be
correct.

### SS6a. Per-route outcome (from task 1.1)

- **Claude:** streams once the provider plugin passes argument fragments
  through (task 2.0). Until then it uses the SS6 snapshot.
- **Codex:** streams; needs its own listener hook on the Codex assembler.
- **Gemini API (route B):** allowed to stream, but Gemini sends each
  call's arguments whole in one event (task 5.6), so the card appears
  whole about half a second before the turn's last event, after the
  model has finished thinking. No skeleton phase and no head start worth
  designing for; nothing to fix in Hermes.
- **Antigravity:** snapshot only, permanently: ACP has no argument-delta
  message. Its chat sessions first need the surface tools, which
  `surface-mcp-bridge` provides.

### SS7. Both payload forms stream

The owner asked for Express streaming. Direct JSON streams through the
same `open_stream` call, and it is the default form for every provider
until Step 0 shows a clear Express win (C1 GB-D5), so streaming only
Express would leave the default path slowest and skew the comparison. To
stream Express only, gate SS2 on the provider's form.

### SS8. Controls are inert until ready

While a surface is streaming, its buttons, fields, sliders and local
bindings do not respond and are announced as unavailable. They become
live on the committed snapshot. A tap on a provisional control does
nothing, so no action can carry a revision that may never exist.

### SS9. Step 0 is run again with streaming on

Time to first control changes for both forms once cards stream. When this
change ships, the Step 0 harness (C1 task 0.2) runs again with streaming
on and records a second set of rows; GB-D5's clear-win rule is applied to
the streaming numbers. This replaces the earlier note in C1 that waited
for the SDK to add Express streaming: the SDK already has it.

## Provider streaming check (task 1.1)

Code reading only, 2026-12-06, live checkout `~/.hermes/hermes-agent` at
`3aa321a417` (line numbers are from that commit) and the installed plugin
`~/.hermes/plugins/claude-subscription-directsdk-experimental` 0.3.4. No
live probe was run for those three rows; the Gemini API row was measured
live on 2026-12-08 (gemini-chat-routes task 5.6; raw evidence in
`~/Code/handoffs/iui-build/gemini-5-6/`). "Deltas" means fragments of a tool call's arguments
that reach Hermes before the call is finished.

| Route | Deltas before call ends | Granularity | Listener point | Streaming on in config | Work needed if no |
|---|---|---|---|---|---|
| Claude (`claude-subscription-directsdk-experimental`, Opus/Sonnet 5.5) | **No.** Claude Code sends them, the plugin drops them | Upstream: token-sized `input_json_delta`. Hermes today: whole call, once, at turn end | None today. After the fix: `agent/chat_completion_helpers.py:3180` (`tool_calls.feed(tc_delta)`, name known on first fragment) | Yes (`model.streaming` unset = on; `agent/agent_init.py:1140`) | Plugin change in `directsdk.py`: on `content_block_start` (tool_use) and `input_json_delta` (now discarded at `:994`) yield OpenAI `tool_calls` delta chunks (index, id, name without the `mcp__hermes__` prefix, `arguments` fragment); stop re-sending the full calls in the final chunk (`:1096`) or they double up in the accumulator. About 40–80 lines plus tests (guess). The plugin is Nous' upstream code installed under `~/.hermes/plugins`: carry it as a local patch or send upstream |
| Antigravity (`antigravity-acp`, gemini-4-neon) | **No, and `ui_render` is not reachable** | n/a | n/a | n/a (own runtime, `api_mode antigravity_acp`) | agy runs the whole turn with no Hermes tools: chat sessions get `{"mcpServers": {}}` (`agent/transports/antigravity_acp_seal.py:212`). Cards would first need a Hermes MCP server carrying `ui_render` (as run workers get one for `web_search`). Even then ACP reports a tool call as `tool_call` / `tool_call_update` with whole `rawInput` (`agent/transports/antigravity_acp_projector.py:125-142`); ACP has no argument-delta message, and the MCP server receives finished arguments. Snapshot only (SS6); a protocol limit, not fixable in Hermes |
| Codex (`openai-codex`, gpt-6.2-sol, `codex_responses`) | **Yes** (code path present; live arrival not probed) | Token-sized `response.function_call_arguments.delta`; name from `response.output_item.added` | `agent/codex_runtime.py:980-988` (`_CodexResponseAssembler._on_function_call`, appends to `pending["arguments"]`); name at `:913` (`_on_item_added`). Raw-event hook: `on_event` in `_consume_codex_event_stream` (`:1139`, wired at `:1426`) | Yes: Codex always streams, even on the non-streaming path (`agent/chat_completion_helpers.py:770`) | None in transport; add a per-call listener hook in the assembler |
| Gemini API (route B, `gemini`, gemini-4-neon; also gemini-4-carbon, gemini-4-hydrogen) | **No** (measured 2026-12-08, gemini-chat-routes task 5.6) | Whole call in one SSE event: complete `args`, no `partialArgs`, after all thinking, about 0.5 s before the final `STOP` event (0–0.6 s). Six calls, 1.1–8.2 KB of arguments, every one in a single event. `streamFunctionCallArguments: true` in `functionCallingConfig` is accepted but changes nothing | `agent/gemini_native_adapter.py` `translate_stream_event` (one `tool_calls` delta per event, name and id included); then `_ToolCallAccumulator` like other chat-completions routes | Yes (native `streamGenerateContent?alt=sse` via `MeteredGeminiClient`) | None. The route keeps `ui.surface.stream` (GR17): the card arrives as one part and appears whole, then commits. Revisit if Google starts sending `partialArgs` here |

Findings:

- The main Claude route cannot stream cards today. The data is there
  (Claude Code runs with `--include-partial-messages`), but the plugin
  turns every non-text event into an empty keep-alive chunk and builds
  tool calls only from the finished message.
- `agent/relay_llm.py:639` does collect `input_json_delta`, but only on
  the Anthropic Messages / Relay path, not on the subscription route.
- The two streaming routes do not share one point: chat-completions routes
  go through `_ToolCallAccumulator` (`chat_completion_helpers.py:3180`),
  Codex through `_CodexResponseAssembler`. SS1's reader needs a small
  adapter at each, fed `(call id, tool name, fragment)`.
- Antigravity stays on the SS6 snapshot path; it cannot draw cards at all
  until Hermes tools are bridged into agy, which is a separate decision.
- No route has streaming switched off in the owner's config; the runtime
  fallback `_disable_streaming` can still turn it off after stream errors.

## Material Expressive conformance

- **Provisional card:** the existing surface card container and shape;
  skeletons and the M3 Expressive loading indicator as chosen in
  `transcript-placement-and-streaming` (no second loading style).
- **"Still arriving" hint:** one line of `labelSmall` in
  `onSurfaceVariant` in the card footer, removed on commit.
- **Inert controls:** standard M3 disabled state (38% content opacity per
  the M3 state spec), so they read as not yet usable rather than broken.
- **Withdraw:** fade out with the HermesSprings default spatial spring;
  reduced motion removes it without animation.
- **Deviations:** none planned.

## Risks / Trade-offs

- **A card that appears and is then withdrawn.** Rare when the model is
  good, jarring when it happens. Mitigation: provisional drawing starts
  only once the root and its first children are known, and the fade is
  short.
- **Provider variance.** Some routes may deliver finished calls only.
  Mitigation: SS6; task 1.1 records the table.
- **Extra events.** Batching (SS5) and per-frame application bound the
  cost.
- **Model writes `source` first.** Buffering (SS2) costs only the head
  start on that call.

## Open Questions

- The batching interval (50 ms proposed) after the first device runs.
- ~~Whether provisional parts reach a second attached viewer.~~ Decided
  2026-12-06: all attached viewers that advertised the capability (SS5).
