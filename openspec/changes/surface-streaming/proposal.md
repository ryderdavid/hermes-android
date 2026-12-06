# Proposal

## Why

The Intelligent UI work is meant to be the 1.0 of rich chat and design in
Hermes. Today a card appears only when the model has finished writing the
whole `ui_render` call: the gateway receives the tool arguments, compiles
the complete payload once (`compile_surface` in `ui_surfaces/a2ui.py`)
and sends a single snapshot. The wire contract defines a `streaming`
status, but nothing produces it.

Nothing outside Hermes stops it from doing better. The pinned
`a2ui-agent-sdk` 0.12.1 reads a model's output chunk by chunk for both
payload forms (Direct JSON and A2UI Express, `ExpressResponseStream`),
emits only whole, validated A2UI messages, and orders components top-down
(root first, parents before children) so a renderer can draw a card as it
arrives. Hermes also already receives tool-call arguments as streamed
pieces from its providers; it simply joins them before running the tool.

The owner asked (2026-12-06) for streaming to be part of this work.

## What Changes

- **Gateway: stream surface payloads.** While the model is still writing a
  `ui_render` or `ui_ask` call, the gateway reads the payload source out of
  the arriving tool arguments, feeds it to the SDK's stream, and sends each
  whole, validated A2UI message to viewers as a provisional part of the
  next revision. Half-written JSON never leaves the gateway. Text inside
  the SDK's healable text fields may appear progressively.
- **Both payload forms stream.** The owner asked for Express streaming.
  Direct JSON streams through the same SDK path at no extra cost, and it is
  the default form for every provider until Step 0 shows a clear Express
  win, so it streams too. Dropping it is one line in the design if wanted.
- **Commit or withdraw.** When the tool call completes and the full
  payload validates, the gateway commits the revision exactly as today. If
  validation fails or the turn stops, the provisional parts are withdrawn
  and the last committed revision (or nothing) is shown again.
- **App: draw provisional parts safely.** Parts render into reserved space
  under the placement rules of `transcript-placement-and-streaming`
  (reserved height, one apply per frame, one-line clamps, reader
  anchoring). Controls stay inert until the surface is ready.
- **Negotiated, with fallback.** Viewers and providers that cannot stream
  get today's single snapshot.
- **Step 0 re-run.** Once streaming ships, the Step 0 harness is run again
  with streaming on, because time to first control changes for both forms.
- **Amends genUI D7.** D7 applied only complete messages. That rule now
  holds per A2UI message: each part is a complete, validated message, and
  the revision is still committed only when the whole payload validates.

No **BREAKING** changes. A client without the streaming capability sees
exactly today's behaviour.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `ui-surfaces`: ADDED requirements for streamed parts, pending
  revisions, withdrawal, negotiation and fallback, and both payload forms.
  The accepted text is unchanged.
- `native-surface-catalog`: ADDED requirements for inert controls while
  streaming, growth without moving the reader, and one announcement for
  assistive technology. The accepted "Streaming surfaces show progress"
  is unchanged; this change is the first thing that makes it happen.

**M3 Expressive components and tokens:** the existing card container, the
M3 Expressive loading indicator already chosen by
`transcript-placement-and-streaming` for skeletons, `onSurfaceVariant`
for the "still arriving" hint, and HermesSprings for the withdraw fade.
No new tokens.

## Impact

- **Gateway** (`hermes-agent`): a listener on the streamed tool-call
  argument accumulator (`agent/chat_completion_helpers_tool_calls.py`,
  the relay's `input_json_delta` path, the Codex runtime), an incremental
  reader for the `source` argument, the SDK's `open_stream`, new
  `ui.surface.stream` and `ui.surface.stream_abort` events, and the
  `docs/ui-surfaces.md` sections for status, events and history.
- **App** (`hermes-android`): `surface_wire.dart`,
  `chat_surfaces_binding.dart` and the A2UI renderer for provisional
  parts, inert controls and withdrawal; tests and goldens.
- **Depends on** `surface-guardrails-and-baseline` (Step 0 harness) and
  `transcript-placement-and-streaming` (reservation, coalescing, clamps,
  anchoring, `size_hint`).
