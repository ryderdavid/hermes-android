# Design

## Context

See proposal.md for motivation. This section records what was checked on
2026-11-27 and where the two earlier plans were wrong.

**Repositories and bases**

| | App | Gateway |
|---|---|---|
| Checkout | `~/Code/hermes-android` | `~/Code/hermes-agent` |
| Fork of | `rusty4444/hermes-android` | `NousResearch/hermes-agent` |
| Working trunk | `feat/inline-html-artifact-preview` @ `6c3653d` (releases are cut here; 90 commits ahead of `main`) | `feat/per-turn-retitle` @ `6b6af86c53` (stacked on `feat/coordinator-threads`) |
| Dirty state | uncommitted `you.23` release work | untracked agent config only |
| OpenSpec | yes | no (Beads only) |

Production runs from a third clone, `~/.hermes/hermes-agent`, at the same
`6b6af86c53`, under launchd (`ai.hermes.gateway`, `ai.hermes.dashboard` on
`100.110.97.44:9119`, `ai.hermes.autoupdate`).

**Corrections to the handover brief**

1. The app is **Flutter 3.44.0 (Dart 3.12)**, not Jetpack Compose. The
   AndroidX A2UI Compose renderer is irrelevant.
2. The gateway is effectively **single-user**. A user id is stamped on
   connections, but ownership is not enforced. "Per-user authorization"
   reduces to per-session scoping.
3. There is **no foldable or two-pane layout** in the app. Chat is a full
   page route with an 800dp column. The split workspace is new work.
4. **No JS bridge exists anywhere in the app**, and two committed specs
   require that for the HTML preview. `webview_flutter` has no
   origin-scoped message listener and no request interception.

**Corrections to `docs/mockups/a2ui/README.md` (Nov 12)**

5. **It cannot ship as a plugin.** Plugin RPC and `emit_to_session` exist
   only on the gateway's session-authority socket. The phone connects to a
   standalone `hermes dashboard`, which serves the legacy `tui_gateway`
   surface. `docs/coordinator-threads.md` (Deviations 1) records the same
   limit.
6. **Tools cannot be offered per session by a plugin.** `check_fn` takes
   no arguments, and tool lists are frozen per session. Client-surface
   toolsets are folded in by session source in core.
7. **Plugins cannot add blocking server requests.** The server-request set
   is a closed contract, and the app answers `-32601` to anything outside
   its own allowlist.
8. **`client.capabilities` rejects unknown keys** (`extra="forbid"`) and
   stores only `server_requests` and `desktop_local`.
9. **Package versions moved.** Current `a2ui_flutter` 0.5.0 needs Flutter
   3.47 or later. The newest that resolves on 3.44 is 0.4.0 with
   `a2ui_core` 0.8.x. Releases are weekly and each is marked breaking.
10. **`@checks` is now what the renderer emits and expects**; bare
    `checks` is a legacy fallback that is slated for removal.
11. `preview.act` is not the iframe back-channel. The Desktop preview's
    talk-back is renderer code that ends in an ordinary hidden
    `prompt.submit`.

**Other facts the design relies on**

- Unknown WebSocket event types are dropped silently by the app. They
  must be added to `_asyncEventTypes` and a chat handler.
- `turn.reconcile` fails a whole recovery page if it contains an event
  type outside four allowed ones.
- The chat list builder ends in `item as Map`. An unhandled item type
  throws.
- The event replay ring is in memory: 512 events and 4 MiB per session,
  and a new epoch after every restart.
- Message rows already have `display_kind` and `display_metadata`
  columns, and REST history returns them. There is no public setter.
- MCP tool `_meta` is dropped at registration, and `read_resource` drops
  the MIME type and metadata.
- The A2UI basic catalog has no charts, tables, progress, or arithmetic
  functions.

## Goals / Non-Goals

**Goals:**

- One surface contract, two renderers now and room for a third, one host
  in the app.
- Every surface has a text fallback and a stored final state.
- Old app builds, Telegram, the TUI and stock gateways keep working
  without change.
- The gateway-side change stays small and separable, so upstream syncs
  stay cheap.
- Neither the alpha A2UI packages nor any one canvas engine becomes a
  dependency that is
  hard to remove.

**Non-Goals:**

- A new markup language. A2UI payloads, canvas documents and MCP Apps
  keep their own formats inside the envelope.
- Model-generated code in the native renderer.
- A second orchestration engine. Real work stays in the existing tools,
  approvals and coordinator threads.
- Production cutover, merging to `main`, or pushing upstream.
- Multiplayer editing.

## Decisions

### D1. One change, held in this repo, covering both repos

OpenSpec lives only in `hermes-android`. `coordinator-threads` set the
pattern: one change here, with gateway tasks that run in
`~/Code/hermes-agent` under that repo's own checks. This change follows
it. A matching branch name is used in both repos:
`feat/generative-ui-and-interactive-artifacts`. Each is created in its own
worktree, because both main checkouts are in use.

*Alternative:* initialise OpenSpec in the gateway repo. Rejected: it adds
a second source of truth for one feature.

### D2. Gateway work goes into the fork's `tui_gateway`, not a plugin

Context items 5 to 8 rule out a plugin. The logic lives in one new
package (validation, store, action routing). The touch points in existing
files are kept to: one methods module registered beside
`methods_threads.py`, contract additions, capability keys in
`session.info`, one toolset entry, and the MCP metadata fix.

*Alternative:* move the phone to the session-authority socket and use
plugin RPC. Rejected for now: coordinator threads work only on the legacy
surface, so the phone would lose them.

### D3. A small Hermes envelope around each renderer's own payload

```json
{
  "schema": 1,
  "surface_id": "s_<opaque>",
  "session_id": "<stored session id>",
  "renderer": "a2ui | canvas | mcp_app",
  "renderer_version": "1.0",
  "revision": 3,
  "title": "Option comparison",
  "fallback_text": "Three options; B is cheapest. (as of 14:02)",
  "status": "streaming | ready | answered | error | removed",
  "payload": {},
  "created_at": "...", "updated_at": "..."
}
```

Field names follow the gateway's snake_case wire style. The surface id is
generated by the gateway, not the model: the model supplies a short name,
and the gateway prefixes it so ids are unique for the renderer's lifetime
as A2UI requires.

### D4. Capability negotiation in both directions

- **App to gateway.** `client.capabilities` gains a `surfaces` object:
  schema version, a map of renderer to supported versions and catalog
  ids, and size limits. The contract is widened to accept it. The value
  is stored per transport.
- **Gateway to app.** `session.info.capabilities` gains dotted keys, in
  the coordinator convention: `ui.surfaces`, `ui.a2ui`, `ui.canvas`,
  `ui.mcp_apps`. A missing key means unsupported if never seen.
- **Per-session decision.** The `ui_surfaces` toolset is folded in when a
  session's agent is built and at least one attached viewer advertised
  surfaces. Tool lists are frozen per session, so the check also runs at
  call time (D6).

### D5. The model writes through tools with flat schemas

- `ui_render(name, title, fallback_text, a2ui, data?)`: non-blocking.
- `ui_ask(name, title, fallback_text, a2ui, timeout?)`: blocks until the
  owner answers (D9).
- `canvas_edit(surface, base_revision, ops[])`: see D13.

`a2ui` accepts A2UI Express text or a JSON message list. The gateway
compiles and validates with a pinned `a2ui-agent-sdk`, checks component
types against the catalogs the viewer advertised, and returns validation
errors as the tool result so the model corrects itself. Argument schemas
stay flat (strings and loose arrays): recursive schemas and top-level
`oneOf` are lossy on Gemini and stripped for Anthropic.

`fallback_text` is required. The system prompt section says when to draw:
text is the default, and a surface is for comparing options, making a
decision, showing structure or flow, dense numbers, or asking for input.
A surface is always paired with at least one sentence of text.

*Alternative:* `<a2ui>` blocks inline in the text stream. Deferred: it
needs changes to the delta path and to turn recovery (Context: the
four-type allowlist).

### D6. Storage: surface tables plus an annotated transcript row

- Tables `ui_surfaces` and `ui_surface_revisions` in the state database,
  added by a migration with a tested downgrade. Revision history is
  bounded (last 50 per surface, older ones dropped).
- The tool-result row for `ui_render`, `ui_ask` and the first
  `canvas_edit` is stored with `display_kind: "ui_surface"` and
  `display_metadata: {surface_id, renderer, revision, title, status}`. A
  public setter is added for this.
- On history load the app lifts such rows out of the activity fold and
  draws them in place as surfaces. An old app build shows the same row as
  an ordinary tool row, and the turn's own text carries the meaning.
- If no attached viewer can draw the renderer at call time, the surface
  is still stored, and the tool result tells the model that the owner
  sees only text.

*To confirm in the first gateway task:* that annotating a tool-result row
does not change what the model sees on later turns. If it does, fall back
to a separate display-only row, as async delegation messages use.

### D7. Live delivery as async events, with snapshot repair

Events `ui.surface.snapshot`, `ui.surface.patch`, `ui.surface.status` and
`ui.surface.removed` carry `surface_id` and `revision`. They are async
events, kept out of the `turn.reconcile` stream. The app applies an event
only if its revision is the next one. On a gap, a duplicate, a new replay
epoch or a reconnect, it calls `ui.surface.get` and replaces its copy.
`ui.surface.list` returns a session's surfaces and any open `ui_ask`.

A surface payload is capped at 256 KiB, well under the 4 MiB frame limit
of the replay ring. Partial A2UI streams are applied as whole messages
only: incomplete JSON is never handed to a renderer.

### D8. Actions are scoped, idempotent, and never call tools

`ui.surface.action {session_id, surface_id, action, revision, request_id,
context}`. The gateway checks that the surface belongs to the session,
that the action name exists on that revision, and that `context` is within
size limits. A repeated `request_id` returns the first result. A stale
revision is refused with the current one.

Three kinds:

1. **Local.** Two-way bindings and catalog functions. Nothing is sent.
2. **Answer.** Resolves the surface's waiting `ui_ask`.
3. **Follow-up.** Becomes a hidden turn through the existing
   `prompt.submit` hidden path, with the action and context as
   structured, clearly labelled input. The agent then decides what to do,
   under the normal approval rules. "Start this as a thread" is a
   follow-up that the coordinator turns into `delegate_task`.

Action context is untrusted input to the agent. Nothing in a surface
payload, an MCP resource or a tool result can grant a capability.

### D9. `ui_ask` blocks in the tool, not through a server request

The tool handler waits on an event that `ui.surface.action` sets. This
avoids the closed server-request set and the app's `-32601` allowlist. The
wait ends on answer, timeout, turn interrupt or session teardown, and the
surface status becomes `answered` or `error` accordingly. Open asks are
reported by `ui.surface.list`, so a reconnecting app shows the form again.
The form is an inline card with a "waiting for you" footer, not a dialog.
The existing clarify dialog is unchanged.

### D10. Native renderer: `a2ui_flutter` behind an adapter, exact pins

A `SurfaceRenderer` interface hides the package. The adapter owns: the
message processor, the unknown-component guard (an unknown type shows the
fallback, not an empty card), error capture, and semantics.

Pin exact versions. Which versions depends on open decision O2: stay on
Flutter 3.44 with `a2ui_flutter` 0.4.0, or move the fork to a current
Flutter and use 0.5.x. `Video` and `AudioPlayer` are left out of the
advertised catalog, though `video_player` still comes in as a transitive
dependency.

### D11. The Hermes catalog, v1

One catalog id, a superset of the basic catalog, so a surface names one
catalog. Restyled once: `Card` padding and `Text` heading sizes.

| Group | Components |
|---|---|
| Status | `StatusRow`, `Badge`, `Progress`, `Metric` |
| Data | `Table`, `BarList`, `Sparkline`, `Chart` (line, bar, scatter, pie) |
| Brainstorm | `OptionCompare`, `DecisionCard`, `Diagram` |
| Content | `CodeBlock`, `FileRef` |
| Control | `Toggle` |

- `Chart` uses a maintained MIT chart package, themed from the colour
  scheme. Every chart exposes its values as a text alternative.
- `Diagram` is a typed schema: nodes, edges, optional groups, bounded
  counts and coordinates. No SVG or HTML strings.
- **Arithmetic functions.** The basic catalog cannot add two numbers. The
  Hermes catalog adds a small pure set (`add`, `subtract`, `multiply`,
  `divide`, `round`, `min`, `max`, `percent`), which is what makes a local
  calculator possible.

The catalog JSON is the source of truth in the gateway repo. A Dart copy
is generated into the app and checked by a test that compares hashes.

**Dependencies.** Charts (`Chart`: line, bar, scatter, pie) are drawn with
`fl_chart` 1.3.2, pinned exactly in `pubspec.yaml`. Licence: MIT (the
`LICENSE` file of the package as published on pub.dev, copyright Flutter 4
Fun). It resolves on Flutter 3.44 / Dart 3.12 and brings one transitive
package, `equatable` 3.0.0 (MIT). It is used in one file,
`lib/core/surfaces/a2ui/hermes_charts.dart`. `Sparkline`, `BarList`,
`Table` and `Diagram` are drawn by the app's own widgets and need no
package.

### D12. Workspace host: inline, full screen, split

A surface card has an Expand control when its renderer supports a
workspace. Below 840dp width it opens a full-screen route. At 840dp or
more (an unfolded Fold) the chat screen itself becomes two panes:
transcript on one side, workspace on the other, with a draggable divider.
The workspace controller is held above the layout switch, so folding,
unfolding and rotating keep the document, selection and viewport.

*Alternative:* a shell-level list-detail layout. Rejected: it rewrites
navigation that upstream churns.

### D13. Canvas documents and operations

- **Document.** Stored per surface as a Hermes element list: stable id,
  kind (node, edge, note, image, group), label, optional `ref` to a real
  object (a bead, a session, a file), and bounds. This is the source of
  truth for every engine. An optional side field, tagged with the engine
  and its version, holds anything engine-specific (D14).
- **Operations.** `create`, `update`, `delete`, `connect`, `select`,
  `set_viewport`, against stable ids. A batch carries `base_revision`.
  The gateway applies a batch atomically and bumps the revision. A stale
  base is refused with the current revision and a summary of what
  changed.
- **Human edits.** The app sends the same operations, debounced, from the
  editor's change stream. Single-user optimistic sync with conflict
  detection. No multiplayer.
- **Limits.** Element count, document bytes, image bytes and image types
  are bounded. Images are stored by the gateway and referenced by id.
- **Live cards.** An element with a `ref` can be a live card: a custom
  shape that shows the referenced object's current state (a thread's
  status and progress, a bead's status, a service's health, an artifact's
  preview). The gateway resolves refs to facts and sends them with a
  timestamp; the canvas only displays them. v1 ref kinds: coordinator
  thread, bead, session, file artifact. A ref that cannot be resolved
  shows as stale, not as healthy.
- **Geometry is not work.** Deleting or moving an element, a live card
  included, never calls a tool, closes a bead or stops a job. Acting on
  the referenced object is a follow-up action (D8), offered from the
  card.
- **Follow-up by selection.** The current selection's ids and labels can
  be attached to the next message as context.

### D14. The canvas engine is React Flow, with tldraw as a second adapter

Decided by the owner on 2026-11-28 (O1), in two steps: tldraw first, then
React Flow as the engine to build on, so that the work does not depend on
a licence that has not been granted.

**React Flow (`@xyflow/react`, MIT) is the engine that ships.** It fits
the part of the vision that matters most: nodes are ordinary components,
so live cards for a thread, a bead, a session or an artifact are natural,
and edges, selection, pan and zoom are built in. Notes and placed images
are custom node types. An image is annotated by attaching notes or pins to
it.

What React Flow does not give: free drawing. There is no pen, no
hand-drawn shapes, no drawing over an image. That is the known gap.

React Flow shows a small attribution link by default. Keep it. Removing
it is tied to a paid subscription, and it costs nothing to leave in.

**tldraw is a second adapter, built later and only if wanted.** It adds
free drawing and a full whiteboard. Its position, as read on 2026-11-27:

- Development and evaluation need no key, and tldraw offers a free
  100-day trial key.
- Daily use needs a key. For a personal project that is the Hobby
  licence: an application tldraw reviews, a "made with tldraw" watermark,
  and a key bound to hostnames.
- On an HTTPS origin with no key the editor stops drawing after five
  seconds. The licence forbids working around the key check.

So the owner can evaluate tldraw separately, apply for the Hobby licence
if it is what they want, and the adapter is added then. If the licence is
refused, nothing is lost: the canvas already works on React Flow.

**What keeps the engines swappable.** The stored document is the Hermes
element index of D13 (ids, kinds, labels, refs, bounds, edges), not an
engine's private format. Engine-specific data sits in an optional,
engine-tagged side field. The operation vocabulary, the live-card refs
and the bridge messages are all engine-neutral. An element kind an engine
cannot draw (a free-drawn stroke on React Flow) is kept in the document
and shown as a placeholder, never dropped.

Hosting tldraw's own MCP App is not an alternative: it carries the same
SDK licence, and its current tools are `search` and `exec` (arbitrary
JavaScript against the editor), which D8 and D13 do not allow.

### D15. A separate trusted-host WebView class

The HTML preview keeps its sandbox and its no-bridge rule. The canvas and
MCP Apps pages are a different class:

- The page is **Hermes-authored**, bundled in app assets, and served from
  a fixed app-asset origin. It has no general network access.
- Messages pass over an **origin-scoped, typed channel**: a fixed message
  set, a per-document channel id, size limits, and schema validation on
  both sides. No blanket JavaScript interface.
- File and content access off, top-level navigation blocked, downloads
  and device permissions denied, one WebView per open workspace, torn
  down on close.

`webview_flutter` cannot do origin-scoped messaging or asset origins. The
first app task of the canvas milestone is a spike that chooses between
custom Kotlin on the native WebView that `webview_flutter_android`
exposes, and `flutter_inappwebview`. The spike's pass criteria are the
bullets above, tested with a hostile page.

#### Spike result (task 6.1)

**Chosen: custom Kotlin, a platform view that owns its own
`android.webkit.WebView`** (`android/.../trustedhost/TrustedHostWebView.kt`,
about 450 lines, no Flutter dependency in the security code; Dart side
`lib/core/trusted_host/`, widget `TrustedHostView`).

| Option | Version, licence | Result |
|---|---|---|
| Custom Kotlin + `androidx.webkit:webkit` | 1.15.0, Apache-2.0 | Builds. Adds no bytes: `webview_flutter_android` 4.14.1 already ships this exact artifact. |
| `flutter_inappwebview` | 6.1.5 (`flutter_inappwebview_android` 1.1.3), Apache-2.0 | **Does not build** with this project's AGP 9.0.1 / Gradle 9.1.0: its `build.gradle` line 44 calls `getDefaultProguardFile('proguard-android.txt')`, which AGP 9 refuses. Not evaluated further. |

Test-only additions (instrumentation APK, not the app):
`androidx.test:runner` 1.7.0 and `androidx.test.ext:junit` 1.3.0, both
Apache-2.0.

The page is served from `https://appassets.androidplatform.net/<asset key>`
by the view's own `shouldInterceptRequest` (not `WebViewAssetLoader`: the
allow-list is one directory and one regular expression, which is easier to
audit). The hostile page is `assets/trusted_host_test/`; it is packaged
only into the instrumentation test APK through the `androidTest` asset
source set, is not listed in `pubspec.yaml`, and is in no app build.

What each layer holds, measured on the emulator (Android 16, WebView
156.0.8078.47) by `TrustedHostWebViewTest`, with a TCP and a UDP listener
counting what actually arrives:

- Request interception refuses every request outside the page's own
  bundled directory with an empty 403. `setBlockNetworkLoads(true)` works
  together with interception.
- **WebSocket is not seen by interception or by `setBlockNetworkLoads`.**
  Without a CSP the `ws://` handshake reached the listener. The view
  therefore sends the CSP itself as a response header on every file
  (`connect-src 'none'`, `worker-src 'none'`, `frame-src 'none'` and the
  rest), so it does not depend on the page's `<meta>`.
- A POST form navigation is not offered to `shouldOverrideUrlLoading`;
  `form-action 'none'` in that header stops it.
- `localStorage` is off. Cookies, `sessionStorage` and IndexedDB for the
  asset origin cannot be turned off per WebView; the view deletes the
  origin's cookies and storage before a load and on teardown, and the test
  checks that a second view finds nothing.
- `window.android.webview` is WebView's own namespace (Media Integrity).
  It is set to disabled; a call is rejected.

**Not blocked.** Two channels stay open to a page whose own script has
been taken over. `flutter_inappwebview` would not differ: it is the same
engine.

1. **WebRTC from a new `about:blank` frame** sends UDP (STUN requests
   reached the listener; a data channel would follow). CSP `webrtc 'block'`
   is not recognised by this WebView, and no setting or callback covers
   WebRTC. A fixed document-start script removes the WebRTC constructors
   from the page's own window and from `srcdoc` frames, but an empty frame
   is a new realm the script does not reach.
2. **`<link rel="preconnect">`** opens a bare TCP connection (and a DNS
   lookup) to a host the page names. No request, no payload. It needs only
   injected markup, not script.

What limits them: the header CSP allows only bundled script (`script-src
'self'`, no inline, no eval), so (1) needs a flaw in the bundled page's own
code. (2) used to need only injected markup; since the review of
2026-11-28 the header also carries `require-trusted-types-for 'script';
trusted-types 'none'`, so a string cannot become markup at all and (2)
needs script too. The test `knownOpenChannels` records both and fails when
either closes.

Added after the review (2026-11-28), measured by the same test class on
Android 16 (6 tests, 0 failures):

- **Trusted Types, no policy allowed**, in the host-sent header and in the
  page's own `<meta>`. `innerHTML`, `insertAdjacentHTML`, `srcdoc`, a named
  policy and a `default` policy are all refused in the hostile page. The
  bundled React page needed no policy.
- **`img-src data:` only.** `blob:` is gone from both policies: images
  arrive as data URLs and the export is a data URL.
- **Safe Browsing is off for this view.** It only shows bundled files and
  refuses every navigation, so the feature had nothing to check and could
  only add a contact with Google. The HTML artifact preview keeps it.
- The test that ran without the response CSP is renamed
  `withoutTheResponseCspOnlyAWebSocketHandshakeCanLeave`: it allows one TCP
  connection, and that allowance is its finding (only the header's
  `connect-src 'none'` stops WebSocket).

#### Finding, accepted by the owner (2026-11-28)

**Decision:** the owner accepted this gap on 2026-11-28. The canvas may
ship with it. Revisit if the canvas page ever loads content it did not
bundle, or renders document text as markup.

The finding as revised after review:

The spike met every isolation requirement except one. Two network
channels stay open to a page **whose own bundled script has been taken
over** (injected markup alone no longer reaches either: see Trusted Types
above):

1. WebRTC created inside a fresh `about:blank` frame sends UDP. Android
   WebView has no switch to turn WebRTC off, and the content policy
   directive for it is not recognised by this WebView version.
2. `<link rel="preconnect">`, created with the element API, opens a bare
   TCP connection and a DNS lookup (no request, no payload).

Neither is reachable today: the page loads only its own bundled script
under a host-sent content policy, renders every document string as text
(tested), and cannot turn a string into markup or script (Trusted Types).
So this is a defence-in-depth gap, not a known hole. It means the spec
line "no access to the network beyond its own bundled content" is not
fully met.

**The fix recorded here before was wrong as written.** It said: host the
WebView in a separate process that lacks the `INTERNET` permission. That
does not work: permissions belong to the app's UID, and a second process
of the same app (`android:process`) has the same UID and therefore keeps
`INTERNET`. A process that really has none is an `isolatedProcess`
service, and that cannot host a WebView (WebView needs its own sandboxed
renderer and app data, which an isolated process may not create). It was
never tried, and should not be.

What is actually available:

- **Accept the gap**, with the layers above as the mitigation. This is
  what the canvas ships with for examination.
- **A separate helper APK** with no `INTERNET` permission in its manifest,
  hosting the WebView and embedded with `SurfaceControlViewHost` (API
  30+). A different package has a different UID, so the kernel would
  refuse its sockets. Cost: a second installable, signed and updated in
  step with the app, and an IPC bridge in place of the in-process one. A
  design of its own.
- **`ProxyController.setProxyOverride` to a dead loopback proxy**
  (`androidx.webkit`), so that the preconnect and its DNS lookup go
  nowhere. Two limits: it is **process-wide**, so it would also apply to
  every other WebView in the app, the HTML artifact preview included
  (which loads `https:` images when its policy allows); and a proxy
  setting is not known to cover WebRTC's UDP, which does not go through
  an HTTP proxy. **Not enabled, and not tried**: recorded as an option
  only.

Closing the gap or accepting it is the owner's decision before any
release.

### D16. MCP Apps host (moved to change `mcp-apps-host`)

Kept here as the recorded approach. It is not built under this change.

- **Gateway.** Keep `_meta.ui` when registering MCP tools. Read `ui://`
  resources through the existing MCP connection with their MIME type and
  metadata. Expose `ui.mcp.resource` and `ui.mcp.call`. `ui.mcp.call` is
  limited to the same server and to tools whose visibility includes
  `app`, and goes through the existing approval policy. The gateway never
  fetches a URL on a view's behalf.
- **App.** The trusted host page runs the official host bridge. The app's
  HTML runs in a nested sandboxed frame on a second origin, with the
  content security policy from the resource's metadata and a deny-all
  default. Host context reports `platform: mobile`, theme, size and safe
  areas.
- **Fixtures.** A local fixture server first, then an example server from
  the MCP Apps repo, then one real permitted app.

There is no published precedent for a native mobile MCP Apps host. This
is the highest-risk part and comes last.

### D17. Authorization in a single-user gateway

Every surface read, action, canvas operation and MCP call is looked up by
session and surface together. A surface id alone is never enough. Tests
cover cross-session access. Audit lines record surface id, action name,
request id and outcome, and never payloads or form values.

### D18. Isolated test gateway

A second home (`~/.hermes-staging`) with its own config, database, socket
and ports, started by hand from the feature worktree. Not a launchd job.
The debug app (`com.ryderdavid.hermes_you.dev`) installs beside the
release app and points at it. Before first use, confirm that the
dashboard process matcher and the autoupdate job key on the home path and
will not act on the second instance.

### D19. Milestones

| | Scope | Replaces |
|---|---|---|
| A | Negotiation, `ui_render`, one native card, fallback, storage and reload, one follow-up action, local calculator | `hmy-lt7.1`, `.2` |
| C | Workspace host, bridge spike, React Flow canvas, live cards, `canvas_edit`, persistence | part of `hmy-lt7.5` |
| B | Full Hermes catalog, charts, diagram, brainstorm components, `ui_ask`, inspector, settings | `hmy-lt7.3`, part of `.5` |
| E | Integrated acceptance on the Fold 8 against the staging gateway, two provider paths, measurements | new |

Build order is A, C, B, E. The canvas needs only the surface contract
from A, it matters most to the owner, and it carries the most risk, so it
goes second. MCP Apps (formerly D) is the separate change
`mcp-apps-host`.

Each milestone ends with the app and gateway branches in a state that
passes both repos' checks. `hmy-lt7.4` (Home pinning) stays open and
outside this change.

## Risks / Trade-offs

- [A2UI Dart and Python packages break weekly] → exact pins, an adapter
  on each side, golden and payload-fixture tests that fail loudly on an
  upgrade.
- [The app is pinned to upstream's Flutter 3.44] → O2. Staying means an
  older renderer; moving means the fork's CI pin differs from upstream's.
- [Annotating tool-result rows may affect model context] → first gateway
  task proves it either way (D6).
- [The model draws too often or too badly] → text-first prompt rule,
  validation errors returned to the model, the opt-in switch, the
  inspector.
- [No capable viewer when the tool runs] → surface stored, model told,
  text carries the answer.
- [Gateway restart mid-surface] → the ring is lost; the app repairs from
  `ui.surface.get`. A waiting `ui_ask` ends with an error status.
- [Custom WebView bridge is security-sensitive] → spike with explicit
  pass criteria and hostile-page tests before any feature is built on it.
- [React Flow has no free drawing] → accepted for now; the tldraw
  adapter is the route to it, if the owner gets a licence (D14).
- [tldraw Hobby licence refused] → no effect on this change; the canvas
  ships on React Flow.
- [Fork divergence in `tui_gateway`] → one new module and a short, listed
  set of touch points (D2).
- [Scope] → five milestones is a lot for one change. A and B alone
  deliver the brainstorming benefit; C and D can be split into follow-on
  changes without changing the `ui-surfaces` contract.

## Migration Plan

1. Create both worktrees and branches from the bases in Context. Record
   base SHAs and baseline test results.
2. Gateway: migration adds the two tables. Downgrade drops them; rows
   with `display_kind: "ui_surface"` then read as ordinary tool rows.
3. App: the feature is off until the Settings switch is on.
4. Rollback at any point is: switch off, or check out the previous
   branch. No production data is migrated, because production is not
   touched.

## Open Questions

All three were answered by the owner on 2026-11-28.

- **O1. Canvas engine.** React Flow, behind the engine adapter. tldraw
  stays a possible second adapter, waiting on a Hobby licence. See D14.
- **O2. Flutter version.** Stay on 3.44 with `a2ui_flutter` 0.4.0 and
  `a2ui_core` 0.8.0 pinned exactly. Moving to the current renderer means
  moving the fork to Flutter 3.47 or later, which is a separate change.
- **O3. First loop.** Everything except MCP Apps, in one run. See
  goal.md.

Deferrable, with a default already chosen:

- Whether `ui_ask` should later replace the clarify dialog on capable
  clients. Default: no.
- Whether Express or JSON is taught first in the prompt. Default:
  Express, with JSON accepted.
