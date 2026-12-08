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

**Images over the bridge are display copies.** The gateway stores the
original (up to the 5 MiB limit). The app sends the page a downscaled
copy that fits one bridge message: at most 393216 bytes as a data URL,
one `image` message per image, never inside `init`. The page never sees
or returns the original.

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
- `{"op": "set_engine_data", "engine_data": {...}}` replaces `engine_data`
  (or removes it with `null`). It is the only way to write it, raises the
  revision, and counts toward the document byte limit.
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
| `init` | `document`, `facts`, `revision`, `mode` (`edit` \| `read`), `theme`. Images follow as separate `image` messages. |
| `apply` | `ops`, `revision` — operations accepted by the gateway that the page has not applied itself |
| `ack` | `local_seq`, `revision` — the page's batch was accepted |
| `reject` | `local_seq`, `reason`, `document`, `revision` — the page's batch was refused; replace state with `document` |
| `facts` | `facts` (partial) |
| `hint` | `select`?, `viewport`? |
| `set_mode` | `mode` |
| `theme` | `theme` |
| `image` | `image_id`, `data_url` |
| `export_request` | `id` |
| `ref_options` | `id` (the request's), `options`: `[{"kind", "id", "title"}]` — the answer to `ref_options_request` |
| `insets` | `top`, `right`, `bottom`, `left` — CSS px of the page the app's chrome and chat drawer cover (0 to 10000 each) |
| `back` | none — system Back while the page said a dialog is open: close it |

Page to app:

| `type` | Fields |
|---|---|
| `ready` | `engine`, `engine_version` — sent once the page can accept `init` |
| `ops` | `ops`, `local_seq` (rises by 1 per batch), `base_revision` |
| `selection` | `ids`, `labels` (same order) |
| `action` | `name` (`open_ref` \| `start_thread` \| `ask_about`), `element_id` |
| `viewport` | `x`, `y`, `zoom` (debounced; view state only) |
| `export_result` | `id`, `png_data_url` |
| `ref_options_request` | `id` — asks what of this chat a new live card can show |
| `ui_state` | `dialog` (boolean) — whether one of the page's dialogs is open |
| `error` | `message` |

### Covered edges and Back (`insets`, `back`, `ui_state`)

Added 2026-12-02 (openspec `android-canvas-chat-drawer`). The app lays the
page out once at full size and draws its title bar, mode chip and chat
drawer over it; the page is never resized for them. The app sends
`insets` whenever what it covers changes (the drawer moving, the keyboard,
rotation). The page keeps Fit, its floating toolbars, notices and dialogs
inside the uncovered part, fits the document into it, and places new
elements in its middle. An app that predates the pair sends no `insets`
(all zero). `insets` may arrive before `init`.

While one of its dialogs is open the page sends `ui_state` with
`dialog: true`, and `dialog: false` when it closes. On system Back the app
first closes the keyboard, then (if the page said a dialog is open) sends
`back`, and the page closes the dialog; only then the chat drawer, and
last the canvas. Neither message touches the document.

### The live card picker (`ref_options_request`, `ref_options`)

Added 2026-11-28. So that "Add live card" does not ask the owner to type
a raw id, the page asks the app what this chat has:

```json
{"v": 1, "channel": "<id>", "type": "ref_options_request", "id": "r1"}
{"v": 1, "channel": "<id>", "type": "ref_options", "id": "r1",
 "options": [{"kind": "thread", "id": "sa-0-1a2b3c4d", "title": "Fix the model picker"},
             {"kind": "session", "id": "20261128_0705_ab12", "title": "Launch plan"}]}
```

- `id` is the page's own request id: 1 to 128 characters. The app repeats
  it; the page uses only the answer to its newest request.
- `options`: at most 100. Each has exactly `kind` (one of the `card` ref
  kinds: `thread`, `bead`, `session`, `artifact`), `id` (1 to 200
  characters, what goes into the card's `ref.id`) and `title` (at most 500
  characters, may be empty; shown to the owner and used as the new card's
  label). Any other key is ignored. A message with an option that breaks
  these rules is dropped whole, like every other message.
- The app answers from its own roster: the coordinator threads of this
  chat (`subagent_id`, goal), then the chat's own stored session. It does
  not read the document or ask the gateway, and an app with nothing to
  offer answers with an empty list. An app that predates the pair drops
  the request as an unknown type; the page then keeps showing "Looking…"
  with the manual way ("Other…": a kind and an id typed by hand) still
  offered.
- Picking an option is an ordinary `create` of a `card` through `ops`.
  The options are not facts: the card is drawn stale until facts arrive.
- The gateway is not involved: this pair never leaves the device.

### Theme

`theme` carries the app's colours so the page never hardcodes any:

```json
{"dark": true, "text_scale": 1.0, "reduce_motion": false,
 "colors": {"surface": "#...", "surface_container": "#...",
            "on_surface": "#...", "on_surface_variant": "#...",
            "outline": "#...", "primary": "#...", "on_primary": "#...",
            "ok": "#...", "warn": "#...", "bad": "#...", "info": "#...",
            "surface_container_high": "#...", "primary_container": "#...",
            "on_primary_container": "#...", "secondary_container": "#...",
            "on_secondary_container": "#..."}}
```

The page maps these to CSS variables. The last five (the floating
toolbars' tonal surfaces, added 2026-12-02) are optional; without them the
page uses neutral greys.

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

## 6. Deviations and notes from the canvas page

Added by the page's author. Nothing above was changed. These are the
places where the page had to choose, and one conflict inside the contract.

### Problems in the contract

1. **Images cannot reach the size the limits allow.** Section 1 allows an
   image of 5242880 bytes; section 4 drops any bridge message over 524288
   bytes, and images only arrive inside bridge messages (`init.images`,
   `image`). A base64 data URL is about 4/3 of the file, so one `image`
   message carries at most about 390 KB of image, and `init` must fit the
   document, the facts and every image together. The page follows section
   4 and drops the oversize message. The app should send each image in its
   own `image` message after `init`, scaled down to fit, or the contract
   needs a larger limit or chunking for images.
2. **`export_result` has the same ceiling.** The page exports at up to
   2048 px on the long side and halves that (1024, 512, 256) until the
   data URL fits one message. If even 256 px does not fit it sends `error`.

### Choices the contract leaves open

3. **Viewport units.** In `viewport`, `hint.viewport` and `set_viewport`,
   `x` and `y` are the canvas point shown at the top-left corner of the
   view and `zoom` is screen pixels per canvas unit. A viewport set by a
   hint is not reported back as a `viewport` message.
4. **One batch in flight.** The page sends the next `ops` only after the
   `ack` or `reject` of the previous one, so `base_revision` is always the
   last revision it was told. If the app never answers, edits stay
   applied on screen and queued ("Saving" badge).
5. **`reject` and `init` discard queued edits.** Edits made after the
   rejected batch was sent are dropped with it: the supplied document
   replaces everything. A `reject` is applied whatever its `local_seq`.
6. **Remote operations that do not apply.** An operation in `apply` that
   cannot be applied to the page's document (for example it names an id
   the page does not have) is skipped, the rest still apply, the revision
   still advances, and the page sends `error`. The page cannot ask for a
   resync; the app can send `init` again at any time.
7. **Hints inside `apply.ops`.** `select` and `set_viewport` found there
   are treated as hints. The page never puts them in its own `ops`.
8. **Facts are replaced per card**, not merged field by field: a `facts`
   message replaces the whole entry of each id it names.
9. **Validation is all or nothing.** A message with one malformed part is
   dropped whole, and for a message with the right `v` and `channel` the
   page sends `error` with the reason. Element ids must match the id
   pattern; `label`, `data`, `x`, `y`, `w`, `h`, `parent` must have the
   right type when present. Theme colours must be `#rgb`, `#rgba`,
   `#rrggbb` or `#rrggbbaa`. Image data URLs must be base64 `image/png`,
   `image/jpeg` or `image/webp`. `text_scale` is clamped to 0.5 to 3.
10. **Extra local limits.** The page also refuses, before sending, a label
    over 500 characters and `data` over 2048 bytes (section 1), counts the
    document limit in UTF-8 bytes of its JSON, and counts "images per
    canvas" as distinct `image_id` values in use.
10a. **The limits also apply to what arrives.** A message is dropped whole
    (note 9) when a document in `init` or `reject` has more than 500
    elements or is over 262144 bytes as the page serializes it, when an
    element, a `create`, an `update` patch or a `connect` has a label over
    500 characters (counted in code points) or `data` over 2048 bytes, or
    when `apply` carries more than 200 operations. A document the gateway
    accepted is within all of these.
10b. **Three key names are refused everywhere.** An object with a key
    named `__proto__`, `constructor` or `prototype` is not accepted in an
    element (any field, at any depth, `data` included), an `update` patch,
    `engine_data`, a `set_engine_data` block, the document's own top-level
    fields, a fact or a facts id, or an image id. The message is dropped
    whole and `error` is sent; the same in a local edit is an `invalid_op`.
    This is the one exception to "unknown fields are preserved": the page
    will not draw a document that carries such a key. Lookups keyed by a
    `kind`, an id or a `reason` never read an inherited property.
10c. **Nesting depth.** An element, a patch, a fact and an `engine_data`
    block may each nest at most 16 levels of objects and arrays (the value
    itself is level 1). Deeper is refused like 10b.
11. **Geometry is rounded to 0.1** canvas units when the owner moves or
    resizes. Elements the owner did not touch are never rewritten.
12. **`parent` on drag.** Dropping an element inside a group sets its
    `parent` to that group, dropping a note on an image attaches it, and
    dragging it out sends `parent: null`. Moving a group or an image moves
    its children by the same amount (their coordinates are absolute), as
    `update` operations in the same batch.
13. **New cards.** A card added by the owner carries the `ref` kind and id
    of the option they picked from the app's list (`ref_options`, section
    4), or the ones they typed under "Other…". It is drawn stale until
    facts arrive.
13a. **Where new elements go.** A new node, note, group, card or image is
    placed in free space: centred in the view when nothing is there,
    otherwise at the nearest place around the centre that overlaps no
    existing element (groups do not count: an element may be put inside
    one).
13b. **Fitting.** A document opens fitted to the view but never below
    half size, so labels can be read; a larger canvas opens on its middle.
    "Show the whole canvas" fits everything, down to the pane's smallest
    zoom (0.2), and reports the result as a `viewport` message.
13c. **Actions on any element.** `ask_about` and `start_thread` are
    offered for a selected node, note, group, image or card (not an
    edge); `open_ref` only for a card.
14. **`engine_data`.** The React Flow engine stores nothing there and
    never writes the field. The page does know the gateway's
    `{"op": "set_engine_data", "engine_data": {...} | null}` operation
    (`docs/ui-surfaces.md` C2): in an `apply` batch it replaces or removes
    the block, and the page's store can send one itself
    (`CanvasStore.setEngineData`), as an ordinary `ops` batch that needs
    edit mode; several queued in a row travel as the newest only. Every
    other operation keeps the block exactly as it came.
15. **The list engine (`?engine=list`) is read-only**: it shows "Read
    only" whatever `mode` says, and sends no `ops`.
16. **Messages are JSON strings**, on both transports and in both
    directions, so the size limit is counted on the exact bytes sent.
17. **A render error is recoverable.** If the page or the engine's view
    throws while drawing, the owner sees "The canvas could not be drawn."
    with a "Try again" button in place of the failed part, and the page
    sends `error` with the message `render: the canvas could not be drawn`
    once per page load (no detail: an error's text may quote the
    document). "Try again" draws again from the page's stored document;
    nothing is re-requested and `ready` is not sent again. The bridge
    keeps working meanwhile, so the app may also send `init` again.

### Notes from the app (2026-11-28)

18. **What the app does around the page.** These follow the gateway's
    `docs/ui-surfaces.md` and change nothing in sections 1 to 5.
    - The app checks a document against the limits of section 1 and the
      page's own (notes 10a to 10c) before it draws or sends it. One that
      fails shows the surface's fallback text; the page is not loaded.
    - A canvas `ui.surface.patch` from this gateway also carries
      `updated_at`, and `title` and `fallback_text` when the edit changed
      them. The app uses them for the card and the workspace; the page is
      not told (it has no use for them).
    - `action` with `ask_about` or `start_thread` becomes `ui.surface.action`
      with context `{"element_id", "label"}` and nothing else. `open_ref`
      opens nothing unless the card's fact is not stale, and only after the
      owner has seen the kind and the title the gateway read.
    - `selection` is kept by the app after the workspace closes and is sent
      as `surface_context` with the owner's next message, once, when the
      gateway advertises `ui.canvas.selection`.
    - If the page's process ends the app discards the view and offers
      "Reload canvas". The new page gets `init` with the app's copy of the
      document, then a `hint` with the selection and viewport it had.

### Diagrams opened in the canvas (2026-12-07)

19. **A converted diagram is laid out once** (openspec
    `hermes-catalog-v1-1` C3-D8). A catalog `Diagram` over 40 nodes opens
    as a canvas the app creates (`ui.canvas.create`) and fills with
    ordinary `group`, `node` and `edge` elements. The app places them in a
    plain grid and marks each node and group with
    `data: {"hermes_layout": "down" | "right"}` (the diagram's direction).
    The first time the page holds such a document in edit mode it lays the
    marked elements out with the bundled `@dagrejs/dagre` (a group gets the
    box around its members) and sends the positions as one ordinary `ops`
    edit of `update`s that also remove the mark. Nothing is marked after
    that, so it never runs again and the owner's moves are kept. In read
    mode the marked elements are drawn where the app put them until the
    page can edit. No message type was added; an older page simply shows
    the grid.

### Loading the page (for the app)

- Files: `assets/canvas/index.html`, `canvas.js`, `canvas.css`,
  `THIRD_PARTY_LICENSES.md`, all in one flat folder, relative links only.
  Serve them from an `https` app-asset origin (the policy's `'self'` does
  not work on `file:`).
- URL: `index.html?channel=<id>` (or `#channel=<id>`), where `<id>` is 1
  to 128 characters of `A-Z a-z 0-9 . _ ~ -`. Optional `&engine=list`.
  Without a valid channel the page sends nothing and accepts nothing.
- Injected object: `window.hermesCanvasHost`, present before the page's
  script runs, with `postMessage(string)` and a settable `onmessage`
  property. The page calls `hermesCanvasHost.postMessage(json)` and sets
  `hermesCanvasHost.onmessage = (event) => ...`, reading `event.data` as a
  string. This is the shape `WebViewCompat.addWebMessageListener` injects.
  Without that object the page uses `window.parent.postMessage` (same
  origin) for tests and the dev harness.
- `ready` is `{"v":1,"channel":"<id>","type":"ready","engine":"reactflow","engine_version":"12.12.1"}`
  (or `"list"`, `"1"`). It is sent once. Send `init` after it; before
  `init` only `init` and `theme` are honoured.
- Images: the page never asks for one. An `image` message whose id no
  element uses yet appears under the toolbar's "Image" button, and the
  owner places it from there.
- React Flow's attribution link (`https://reactflow.dev`, `target=_blank`)
  is kept visible. The WebView should block that navigation or open it in
  the browser.
- Content security policy: `default-src 'none'; script-src 'self';
  style-src 'self'; img-src data:; connect-src 'none'; base-uri 'none';
  form-action 'none'; require-trusted-types-for 'script'; trusted-types
  'none'`. No `unsafe-inline` was needed. Trusted Types is enforced with
  no policy allowed: React and React Flow as bundled never write markup
  or script as a string, so none had to be defined. `blob:` is not in
  `img-src`: images arrive as data URLs and the export is
  `canvas.toDataURL`, so nothing in the page makes an object URL (the
  bundle check fails if `createObjectURL` or `trustedTypes` appears).
  `scripts/bundle-allowlist.mjs` holds this exact string; the bundle check
  and the dev server (which also sends it as a response header, as the
  app's host does) read it from there.
