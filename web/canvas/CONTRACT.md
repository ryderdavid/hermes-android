# Canvas contract

Shared by three parties: the gateway (stores documents, applies
operations), the app (hosts the page in a WebView and relays), and the
canvas page in this folder (draws and edits). It extends the surface
contract in the gateway repo's `docs/ui-surfaces.md`. Design decisions:
`openspec/changes/generative-ui-and-interactive-artifacts/design.md` D13
to D15.

Nothing here names a canvas engine. React Flow is the first engine behind
the adapter; the stored document must work for any engine.

## 1. Document

The payload of a surface whose `renderer` is `canvas`
(`renderer_version` `"1"`):

```json
{"document": {"schema": 1, "elements": [], "engine_data": {}},
 "facts": {}}
```

### Elements

Every element has:

| Field | Type | Notes |
|---|---|---|
| `id` | string | stable. `[a-z][a-z0-9_]{0,47}`. The creator supplies it; the gateway refuses a duplicate. |
| `kind` | string | `node`, `note`, `image`, `group`, `card`, `edge`. **Any other value is legal and must be preserved** by every party, drawn as a placeholder. |
| `label` | string | at most 500 characters. May be empty. |
| `data` | object | optional, small free-form JSON (at most 2048 bytes serialized). Preserved untouched. |

Kinds other than `edge` also have `x`, `y`, `w`, `h` (numbers, canvas
units, top-left origin) and optional `parent` (the id of a `group` or,
for a `note` attached to an image, of that `image`). Child coordinates
are absolute, not relative to the parent.

Per kind:

| Kind | Extra fields |
|---|---|
| `node` | `tone`: `neutral` (default), `ok`, `warn`, `bad`, `info`. `shape`: `box` (default), `pill`, `diamond`. |
| `note` | `tone` as above. |
| `image` | `image_id` (an id issued by the gateway for a stored image), `alt` (string). |
| `group` | none. |
| `card` | `ref`: `{"kind": "thread" \| "bead" \| "session" \| "artifact", "id": "<string>"}`. A live card. Its displayed state comes from `facts`, never from the element. |
| `edge` | `source`, `target` (element ids), optional `directed` (boolean, default true). No geometry. |

Unknown fields on an element are preserved.

### Facts

`facts` maps a `card` element's id to the current state of what it
refers to. Facts are **not part of the document**: they are not stored
with it, do not change its revision, and cannot be written by the app or
the page.

```json
{"thread_a": {"title": "Fix the model picker", "status": "running",
              "detail": "Running the test suite", "progress": 0.6,
              "read_at": "2026-11-28T09:14:03Z", "stale": false}}
```

- `status`: one of `running`, `waiting`, `done`, `failed`, `open`,
  `closed`, `unknown`.
- `progress`: optional, 0 to 1.
- `stale: true` means the object could not be read; `read_at` is then the
  time of the last good reading, or absent if there never was one.
- A card with no entry in `facts` is drawn as stale.

### Engine data

`engine_data` is optional: `{"engine": "<name>", "version": "<v>", "data": {}}`.
An engine may keep private layout hints there. A party that does not
recognise `engine` keeps the field untouched. Nothing outside
`engine_data` may be engine-specific.

### Limits

| Limit | Value |
|---|---|
| elements | 500 |
| document bytes (serialized) | 262144 |
| operations per batch | 200 |
| images per canvas | 20 |
| image bytes | 5242880 |
| image types | `image/png`, `image/jpeg`, `image/webp` |

## 2. Operations

The only way a document changes. The agent, the app and the page all use
the same vocabulary.

```json
{"op": "create",  "element": { ...full element... }}
{"op": "update",  "id": "n1", "patch": {"label": "New", "x": 40}}
{"op": "delete",  "id": "n1"}
{"op": "connect", "id": "e1", "source": "n1", "target": "n2", "label": "then"}
```

- `update.patch` may set any field except `id` and `kind`. A patch value
  of `null` removes an optional field.
- `delete` on an element also deletes every edge that touches it, and
  clears `parent` on its children.
- `connect` is shorthand for creating an `edge`.
- A batch is atomic. If any operation is invalid the whole batch is
  refused and the document is unchanged.

Two **transient hints** use the same channel but are not operations on
the document: they change no revision and are not stored.

```json
{"op": "select", "ids": ["n1", "n2"]}
{"op": "set_viewport", "x": 0, "y": 0, "zoom": 1}
```

## 3. Gateway methods and events (app to gateway)

### `ui.canvas.apply`

```json
{"method": "ui.canvas.apply", "params": {
  "session_id": "<live id>", "surface_id": "s_...", "base_revision": 4,
  "request_id": "<client uuid>", "ops": [ ... ]}}
```

Result: `{"revision": 5}`. Idempotent by `request_id`.

Refusals (`error.data.reason`):

| `reason` | Extra `error.data` |
|---|---|
| `unknown_surface` | |
| `stale_revision` | `revision` (current), `changed` (ids changed since `base_revision`, at most 50) |
| `unknown_element` | `id` |
| `duplicate_element` | `id` |
| `invalid_op` | `index`, `message` |
| `limit_exceeded` | `limit` (name from the table above) |

### Events

| `type` | `payload` |
|---|---|
| `ui.surface.patch` | for a canvas: `{"surface_id", "base_revision", "revision", "ops": [...]}`. The originating client receives it too; it matches its `request_id` by the `revision` it was told. |
| `ui.canvas.facts` | `{"surface_id", "facts": {"<element id>": {...}}}`. Partial: only changed entries. |
| `ui.canvas.hint` | `{"surface_id", "select"?: [...], "viewport"?: {"x","y","zoom"}}` |

The agent's `canvas_edit` tool takes `surface` (the surface `name`),
`base_revision` and `ops` (a JSON array as a string) and follows the same
rules. The image upload and read endpoints are defined by the gateway in
`docs/ui-surfaces.md`.

## 4. Bridge messages (app and page)

JSON objects passed over the WebView's origin-scoped message channel.
Every message is `{"v": 1, "channel": "<id>", "type": "<name>", ...}`.
`channel` is a random id the app generates per open document and gives
the page at load. **Each side drops any message whose `v` or `channel`
does not match, any unknown `type`, and any message over 524288 bytes.**
There is no other interface between the page and the app.

App to page:

| `type` | Fields |
|---|---|
| `init` | `document`, `facts`, `revision`, `mode` (`edit` \| `read`), `theme`, `images` (`{"<image_id>": "<data URL>"}`) |
| `apply` | `ops`, `revision` — operations accepted by the gateway that the page has not applied itself |
| `ack` | `local_seq`, `revision` — the page's batch was accepted |
| `reject` | `local_seq`, `reason`, `document`, `revision` — the page's batch was refused; replace state with `document` |
| `facts` | `facts` (partial) |
| `hint` | `select`?, `viewport`? |
| `set_mode` | `mode` |
| `theme` | `theme` |
| `image` | `image_id`, `data_url` |
| `export_request` | `id` |

Page to app:

| `type` | Fields |
|---|---|
| `ready` | `engine`, `engine_version` — sent once the page can accept `init` |
| `ops` | `ops`, `local_seq` (rises by 1 per batch), `base_revision` |
| `selection` | `ids`, `labels` (same order) |
| `action` | `name` (`open_ref` \| `start_thread` \| `ask_about`), `element_id` |
| `viewport` | `x`, `y`, `zoom` (debounced; view state only) |
| `export_result` | `id`, `png_data_url` |
| `error` | `message` |

### Theme

`theme` carries the app's colours so the page never hardcodes any:

```json
{"dark": true, "text_scale": 1.0, "reduce_motion": false,
 "colors": {"surface": "#...", "surface_container": "#...",
            "on_surface": "#...", "on_surface_variant": "#...",
            "outline": "#...", "primary": "#...", "on_primary": "#...",
            "ok": "#...", "warn": "#...", "bad": "#...", "info": "#..."}}
```

The page maps these to CSS variables.

## 5. Rules for every party

1. **Geometry is not work.** No operation, hint or bridge message starts,
   stops or changes anything outside the document. Acting on what a card
   refers to is the page's `action` message, which the app turns into a
   surface action for the agent.
2. **Preserve what you do not understand**: unknown kinds, unknown
   fields, `data`, and foreign `engine_data`.
3. **The page has no network access.** Images arrive as data URLs over
   the bridge.
4. **The gateway is the authority** for the document and its revision.
   The page applies its own edits optimistically and accepts `reject`.
