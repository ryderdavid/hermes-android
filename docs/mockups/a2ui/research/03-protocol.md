# A2UI v1.0 protocol: what goes over the wire

Researched 2026-11-12 from the v1.0 specification
(https://a2ui.org/specification/v1.0-a2ui/ and
`specification/v1_0/docs/a2ui_protocol.md` in the repo). The spec page says
"Version 1.0, Status: Current, last updated Jun 8 2026".

## Agent to renderer

Every message is `{"version": "1.0", "<oneKey>": {...}}`.

| Message | Fields |
|---|---|
| `createSurface` | `surfaceId`\*, `catalogId`, `sendDataModel` (default false), `components`, `dataModel`, `metadata.extensions` |
| `updateComponents` | `surfaceId`\*, `components`\* (at least 1). Each component definition is replaced whole. |
| `updateDataModel` | `surfaceId`\*, `path` (default `/`), `value`\*. A `null` value deletes the key. |
| `deleteSurface` | `surfaceId`\* |
| `callRendererFunction` | `functionCallId`\*, `callFunction{@call, catalogId, args}`\*, `surfaceId` |
| `agentFunctionResponse` | `functionCallId`\*, `value` or `error{code,message}` |

\* = required.

**`createSurface`**
- It creates an implicit `Surface` with `child: "root"`. Rendering starts once a
  component with `id: "root"` exists, and updates before that are buffered.
- If the message carries both inline `components` and `dataModel`, the data
  model is applied first.
- `surfaceId` must be unique for the renderer's lifetime. Re-creating an
  existing ID is an `INTEGRITY_ERROR`.
- `catalogId` is fixed for the surface's lifetime.
- **Hermes rule:** prefix surface IDs with the session ID and turn ID, which also
  matches the spec's advice for subagents.

## Renderer to agent

Each message carries exactly one of these:

- **`action`.** Fields: `name`, `surfaceId`, `sourceComponentId`, `timestamp`,
  `context` (bindings already resolved), and optionally `userMessage` and
  `metadata`.
- **`callAgentFunction`.** Fields: `surfaceId`, `functionCallId`,
  `callFunction`.
- **`rendererFunctionResponse`.** Sent even for `void` functions. It echoes
  `functionCallId`.
- **`error`.** Two shapes:
  - validation: `VALIDATION_FAILED`, `UNALLOWED_PARENT` or `UNALLOWED_CHILD`,
    with `path`, `message` and `surfaceId`;
  - generic: `code` and `message`, plus either `surfaceId` or `functionCallId`.

Other error codes: `INTEGRITY_ERROR`, `INVALID_FUNCTION_CALL`,
`EXPRESSION_ERROR`, `EXECUTION_ERROR`.

## Components

- **Flat adjacency list.** Each component is
  `{id, component, …props, @catalogId?, @accessibility?, @metadata?, @checks?}`.
- **IDs** follow UAX #31: `user_card` is valid, `user-card` is not.
- **Children.**
  - `child` holds one ID.
  - `children` holds either an array of IDs or a template
    `{componentId, path}`, which renders the template once per item of the
    array at `path`.
- **Paths inside templates.** A path without a leading `/` is relative to the
  current item.
- **`@accessibility`** fields: `label`, `description`, `live`
  (off/polite/assertive), `hidden`. The Flutter renderer maps them to
  `Semantics`.
- **Nesting rules.** `allowedParents` and `allowedChildren` in the catalog
  restrict where a component may appear.

## Data binding

- **Dynamic values.** Every `Dynamic*` property takes one of:
  - a literal;
  - `{"@path": "/json/pointer"}`;
  - `{"@call": "fn", "args": {…}}`.
- **Undefined paths** render as empty or loading. This matters while data is
  still streaming.
- **Two-way inputs** (TextField, CheckBox, Slider, ChoicePicker, DateTimeInput)
  write to the local model at once. **Nothing reaches the agent until an action
  fires.** The data travels in the action's `context`, or in the full model when
  `sendDataModel` is set.

## Actions

- **`action.event`** has `{name, userMessage?, context{…dynamic}}`. When it
  fires, the renderer sends an `action` message to the agent.
- **`action.functionCall`** runs a catalog function locally, for example
  `openUrl`.
- **Buttons whose `@checks` fail are disabled.** This gives form validation for
  free.

## Security model, and why it fits Hermes

- **No code on the wire.** The agent can only place registered components and
  call functions the catalog declares.
- **Who may call a function.** `allowedCallers` (rendererOnly, agentOnly or
  rendererOrAgent) decides. `requiresUserActivation` functions such as `openUrl`
  run only from a user gesture, never from a passive binding.
- **No network references.** Catalog `$ref`s never resolve over the network.
- **Data flows only to the agent that created the surface.**
- **Strict schemas.** `additionalProperties: false` applies throughout.

**Compared with the inline HTML WebView preview:**
- **HTML preview:** arbitrary code, sandboxed, and its look does not match the
  app.
- **A2UI:** no code at all. It renders as native Material You widgets that
  follow the wallpaper palette and the user's text size.

## Streaming and transport

- **Delivery.** In order and framed: JSONL, WebSocket frames or SSE events.
- **End of turn** comes from the transport. There is no protocol message for it.
- **Named bindings:** AG-UI ("the standard transport binding"), A2A (an
  extension), MCP (tool output or resources), SSE+JSON-RPC, WebSockets and REST.
- **Hermes already has an ordered, framed, two-way JSON-RPC WebSocket.**
  - A2UI rides on it as two new frames: `ui.messages` events going down and
    `ui.action` requests coming up.
  - No A2A stack is needed.
