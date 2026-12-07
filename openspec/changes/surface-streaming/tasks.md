# Tasks

Tags: [app] is `hermes-android` (beads prefix `hmy-`), [gateway] is
`hermes-agent` (beads prefix `hermes-agent-`). Closing a bead cites
"spec: surface-streaming". Device-only checks carry `needs-device-check`.
Depends on `transcript-placement-and-streaming` (reservation, coalescing,
clamps, anchoring, `size_hint`).

## 1. Provider check (gateway)

Bead: hermes-agent-dc5.19.

- [x] 1.1 [gateway] (Done 2026-12-06; see design.md "Provider streaming check".) For each provider route that draws cards (Claude
  subscription direct SDK, Antigravity ACP, Codex), record whether tool
  arguments arrive as deltas the gateway can read before the call ends.
  Record the table in design.md (SS6). Verify with one logged
  `ui_render` call per route.

## 2. Gateway: stream, commit, withdraw

Bead: hermes-agent-dc5.20.

- [x] 2.0 [gateway] Claude route (task 1.1 finding): patch the
  `claude-subscription-directsdk-experimental` plugin (`directsdk.py`) to
  yield OpenAI `tool_calls` delta chunks from `content_block_start`
  (tool_use) and `input_json_delta` (now dropped), with the
  `mcp__hermes__` prefix removed, and stop re-sending the full calls in
  the final chunk. The plugin is upstream code under `~/.hermes/plugins`:
  carry it as a recorded local patch and offer it upstream. Verify with a
  unit test over a recorded Claude Code stream that the accumulator sees
  the same arguments once.
- [x] 2.1 [gateway] Argument listener on the accumulators
  (`agent/chat_completion_helpers_tool_calls.py`, relay
  `input_json_delta`) and on the Codex assembler
  (`_CodexResponseAssembler`, which does not use the shared accumulator),
  fed `(call id, tool name, fragment)`, and an incremental reader that
  forwards the `source` string and records `name` and `fallback_text`
  (SS2). Verify with unit tests over fragmented argument streams,
  including `source` before `name`.
- [x] 2.2 [gateway] Feed the SDK `open_stream` (both forms, the SDK's
  default progressive keys) and send `ui.surface.stream` parts with
  pending revision, sequence and `size_hint`, batched at most every 50 ms
  (SS1, SS3, SS5). Verify that no part contains partial JSON and that
  parts arrive in SDK order.
- [x] 2.3 [gateway] Commit with the normal snapshot at the pending
  revision; send `ui.surface.stream_abort` on validation failure, tool
  error, stop or disconnect (SS3, SS4). Verify with tests for each case
  and that history holds only committed revisions.
- [x] 2.4 [gateway] Capability `ui.surface.stream` both ways; fallback to
  the single snapshot (SS6). Verify an older viewer sees no stream events.
- [x] 2.5 [gateway] Guidance: write `name` and `fallback_text` before
  `source`. Update `docs/ui-surfaces.md`: `status: streaming` is now
  produced, the two events, history rules.

## 3. App: provisional rendering

Bead: hmy-b9hc.15.1 (3.1-3.5) and hmy-b9hc.15.2 (3.6, device).

- [x] 3.1 [app] Parse `ui.surface.stream` and `ui.surface.stream_abort`
  in `surface_wire.dart`; keep provisional parts beside the committed
  revision in `chat_surfaces_binding.dart`. Verify with unit tests for
  ordering, duplicates and a reconnect mid-stream.
- [x] 3.2 [app] Draw provisional parts into reserved space, once per
  frame, with one-line clamps and reader anchoring; replace with the
  committed snapshot; withdraw with a spring fade (none under reduced
  motion). Verify with widget tests and goldens for streaming, commit and
  withdraw.
- [x] 3.3 [app] Inert controls while streaming; one announcement on
  arrival and one on ready. Verify with widget tests and a semantics test.
- [x] 3.4 [app] Advertise `ui.surface.stream`.
- [x] 3.5 Material Expressive conformance check of the provisional card,
  hint, disabled state and withdraw against
  `openspec/specs/material-expressive-design`, before any device build.
- [ ] 3.6 [app] `needs-device-check`: on the Fold8, a long comparison card
  streams with no reader movement and no dropped frames; a forced
  validation failure withdraws cleanly.

## 4. Step 0 with streaming on

Bead: hermes-agent-dc5.21.

- [ ] 4.1 [gateway] Re-run the Step 0 harness (C1 task 0.2) with streaming
  on, providers in the owner's order, and record a second set of rows in
  `surface-guardrails-and-baseline/design.md`. Apply GB-D5 to the
  streaming numbers.

## 5. Close-out

- [ ] 5.1 `openspec validate surface-streaming --strict` passes.
