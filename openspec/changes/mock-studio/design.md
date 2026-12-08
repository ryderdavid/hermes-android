# Design

Decision numbers here are `MS1`, `MS2`, … so they do not collide with the
two existing sets: generative-UI D1–D19 (archived
`2026-12-06-generative-ui-and-interactive-artifacts`, cited as "genUI Dn")
and contextual-visual-replies D1–D15 (cited as "cvr Dn").

## Context

Sources: the locked master guide (Coordinator Override #1, Lab 5, §09 rows
`slop_linter.py` and `mock_tools.py`, the guidance delta "Interface
Prototyping") and Report 3 §02 (anti-slop rules, patches, persistence) and
its `lint()` function. Report 3's Mock IR, role vocabulary and scaffold
export are **not** adopted (Override #1).

What exists today:

- **T2 HTML preview** (`chat-artifacts`): a `webview_flutter` view with no
  bridge, JavaScript on, navigation blocked, an injected CSP. Model HTML
  runs there. It cannot support tap-to-target, and each revision is a whole
  file.
- **Open Design artifacts** (`contextual-visual-replies`,
  `design-artifacts`): standalone HTML up to 5 MiB per revision, made on
  the Mac. Right for briefings and decks; it stays that way.
- **The trusted-host WebView** (genUI D15,
  `android/.../trustedhost/TrustedHostWebView.kt`): serves only bundled
  assets from `https://appassets.androidplatform.net`, every other request
  gets 403, network loads are blocked, one origin-scoped message object
  (`addWebMessageListener`), messages at most 512 KiB JSON with `v` 1, a
  channel id and an allowed `type`. Every served file carries:
  `default-src 'none'; script-src 'self'; style-src 'self'; img-src data:;
  connect-src 'none'; worker-src 'none'; frame-src 'none'; object-src
  'none'; base-uri 'none'; form-action 'none'; frame-ancestors 'none';
  webrtc 'block'; require-trusted-types-for 'script'; trusted-types 'none'`.
  A document-start script removes the WebRTC constructors. Accepted gap
  (genUI D15, 2026-11-28): WebRTC from an `about:blank` frame and
  `<link rel=preconnect>`, acceptable only because the page is bundled.
- **Canvas store** (`ui_surfaces/store.py`, `canvas_service.py`): a surface
  row per name, a revision table capped at `MAX_REVISIONS_PER_SURFACE` (50)
  full snapshots, and a compare-and-set write (`expected_revision`,
  `SurfaceRevisionConflict`). `canvas_edit` refuses a stale
  `base_revision` with the current revision and what changed.
- **C9b selection** (`docs/ui-surfaces.md` C9b, `ui_surfaces/selection.py`):
  `prompt.submit` takes `surface_context {surface_id, revision,
  element_ids ≤ 20, labels ≤ 200 chars}`. The gateway accepts it only for a
  canvas of the session, prepends a labelled untrusted block to that one
  message, and stores the typed text unchanged.
- **Workspace host** (genUI D12, `surface_workspace.dart`): inline, full
  screen below 840dp, split at 840dp and wider, `contentKey` GlobalKey.

## Goals / Non-Goals

**Goals**

- Platform-faithful mocks in four looks from one ~4 KB fragment.
- Every declared state from one fragment.
- Edits of 150–400 bytes that change only what was named.
- Tap-to-comment with no model code running anywhere.
- Lint "AI slop" as rules, not taste, at gateway speed.
- Inline posters that cost no WebView, live Studio on expand.

**Non-Goals**

- A semantic Mock IR or role vocabulary (Override #1).
- Scaffold code generation for Flutter, Compose or Angular (Override #1).
- Interactive prototypes with behaviour (no script, by design).
- Briefings and decks (`design-artifacts`).
- A Windows/Fluent pack (Report 3 lists one; the guide locks four packs).

## Decisions

### MS1. The fragment is data the gateway parses; the page never parses strings

The model sends `fragment: {html, css}`. The gateway parses `html` with a
real HTML parser into a **node tree**: elements from an allowlist, an
attribute allowlist per element, and text nodes. It parses `css` into a
**rule list** with a property allowlist. The app receives only the tree
and the rule list. The Studio page builds DOM with `createElement`,
`setAttribute` (allowlisted names only), `textContent` and SVG element APIs
inside a closed shadow root, and applies the rules through CSSOM
(a constructed `CSSStyleSheet` adopted by the shadow root, or per-element
`style.setProperty` as the fallback).

Why this and not a `srcdoc` frame or `innerHTML`:

- The host CSP has `require-trusted-types-for 'script'` and
  `trusted-types 'none'`. `innerHTML`, `srcdoc` and `DOMParser` with a
  string are refused by the browser, and no policy can be created. That is
  a property worth keeping, not working around.
- `frame-src 'none'` forbids frames, so a nested `srcdoc` frame would need
  a CSP change on the trusted host. Any CSP change reopens genUI D15.
- `style-src 'self'` refuses `style="…"` from markup and `<style>`
  elements, but CSSOM changes from bundled script are allowed. Task 3.1 is
  a spike that proves both CSSOM paths under the real header CSP before
  anything else is built. If neither works, the change stops and comes
  back for a decision; it does not loosen the CSP.

Spike result (task 3.1, 2026-12-07): both CSSOM paths work under the
exact header CSP, unchanged. In a closed shadow root the page built the
tree with element APIs; a constructed `CSSStyleSheet` adopted by the
shadow root applied (`replaceSync`, and `insertRule` with each declaration
set through the rule's `style.setProperty`); per-element
`style.setProperty` applied; a bundled pack stylesheet linked inside the
shadow root applied and its `--pk-*` variables reached the constructed
rules. A `style` attribute, a `<style>` element and `innerHTML` stayed
refused, and a markup string in a text node stayed text. Measured in
Chromium 143.0.7499.4 (Playwright, page served with the header from
`TrustedHostWebView.RESPONSE_CSP`; `web/mock_studio/scripts/spike-desktop.mjs`).
The same checks run on the device as
`TrustedHostWebViewTest.cssomSpikeBuildsAndStylesUnderTheResponseCsp`,
which logs the WebView version; the Fold8 run is still to do
(`needs-device-check`). The Studio uses the adopted sheet, rule by rule,
with per-element `setProperty` as the fallback.

Android tablet (not the Fold8), 2026-12-07: passed. Amazon Fire tablet,
model KFONWI, Android 9, Amazon WebView 138.0.7204.244 (user agent
`... Android 9; KFONWI ... wv ... Chrome/138.0.7204.244 ...`). The spike
test passed with every check as on desktop: constructed sheet
`replaceSync` and `insertRule`, per-element `setProperty`, the pack link
and its variables applied; `style` attribute, `<style>` element and
`innerHTML` (TypeError) refused; markup text stayed text. All 7
`TrustedHostWebViewTest` tests passed on that tablet, with the CSP
unchanged. The Fold8 run is still to do.

Result: model markup never executes, the existing CSP and the genUI D15 analysis
stay valid, and the mock is a T1 surface (data from the agent, code from
Hermes).

### MS2. What the sanitizer rejects outright (structural checks)

These are hard rejections, separate from the 13 lint rules. A fragment
that fails one is never stored.

| Id | Rejects |
|---|---|
| S1 Executable content | `script`, `iframe`, `frame`, `object`, `embed`, `link`, `meta`, `base`, `form` actions, `template`, any `on*` attribute, any URL value whose scheme is not `data:image/...` or `#fragment` (so `javascript:`, `vbscript:`, `http(s):`, `file:`, `blob:` are refused), CSS `url()` other than `data:image`, `@import`, `@font-face`, `expression(`, `behavior:` |
| S2 Element identity | missing or duplicate `data-mid`, or one that does not match `[a-z][a-z0-9_-]{0,47}`; every element that a patch or a tap can name (sections, headers, nav, lists, rows, cards, buttons, inputs, figures) carries one |
| S3 Size and shape | serialized fragment over 64 KiB, more than 400 elements, depth over 32, a text node over 2,000 characters, an element or attribute outside the allowlist, an unknown pack id |

Reconciling "13 checks": the guide's §09 row lists "script-src 'none',
data-mid uniqueness, state coverage, and SLOP-01..10", and its Lab 5 shows
"13 / 13". Report 3's `lint()` has SLOP-01..10 plus REQ-1..3, also 13.
This change takes Report 3's count as **the 13 lint rules** (SLOP-01..10,
REQ-1..3). Script and `data-mid` checks are the structural rejections
S1–S2 above, outside the 13. The guide's "state coverage" is SLOP-06, not
a separate check, so it is counted once.

### MS3. The 13 lint rules, as HTML/CSS predicates

Each rule is a predicate over the node tree and rule list. It runs in
milliseconds and comes back as a validation error naming its id.
"Translated" means the rule was rewritten from Report 3's IR form because
the IR no longer exists.

| Id | Rule (Report 3 wording) | HTML/CSS predicate | Status |
|---|---|---|---|
| SLOP-01 | No emoji used as icons; the skin owns the icon set | No text node or attribute value contains `\p{Extended_Pictographic}`. Icons are `<i class="pk-icon" data-icon="name">`, resolved by the pack. | direct |
| SLOP-02 | No vanity metric rows (each metric needs a threshold, time window or action) | Every element with class `pk-metric` has at least one of `data-window`, `data-threshold`, `data-action`. | translated, owner approved without the number backstop (MS3a) |
| SLOP-03 | No placeholder or famous-fake data | No text matches `/lorem|ipsum|acme|john doe|\btask \d\b|^1,234$|^99\.9%$/i`. | direct |
| SLOP-04 | No gradients; glass only where the platform uses it (iOS chrome) | No CSS value uses `linear-gradient`, `radial-gradient`, `conic-gradient` or their `repeating-` forms. `backdrop-filter` and pack glass classes are allowed only on `pk-chrome` elements, and only with pack `ios-26` or `macos-26`. | translated |
| SLOP-05 | Navigation is a role, so the skin places it per platform and width class | Primary navigation is a `<nav class="pk-nav">`. Model CSS never sets `position: absolute`, `fixed` or `sticky`, nor `inset`/`top`/`bottom`/`left`/`right`, on a `pk-nav` or any of its ancestors. The pack places it (bar, rail, sidebar, tab bar) by width class. | translated, owner approved (MS3a) |
| SLOP-06 | Empty and error states are declared (loading is derived) | The tree contains at least one element with `data-state="empty"` and one with `data-state="error"`. | translated |
| SLOP-07 | Screen title names the domain, not "Dashboard" or "Welcome back" | The first `h1` (or the element with `data-mid="title"`) is not `dashboard`, `overview` or `home` (case-insensitive, whole text), and no text contains "welcome back". | direct |
| SLOP-08 | Interactive elements meet the platform floor | No model CSS sets `height`, `min-height`, `block-size`, `width`, `min-width` or `inline-size` below the pack floor on `button`, `a`, `input`, `select`, `[role=button]`, `.pk-button`, `.pk-chip`, `.pk-row`. Floors: `android-m3e` 48dp, `ios-26` 44pt, `macos-26` 22pt, `web-saas` 28px (Report 3 `FLOOR`). The pack's own CSS meets its floor. | translated, owner approved (MS3a) |
| SLOP-09 | One accent hue; status colours are semantic | Literal colour values in model CSS (hex, `rgb()`, `hsl()`, named colours other than `transparent` and `currentColor`) fall in at most one hue family (±20° of hue, greys excluded). Status colour comes from pack variables `--pk-status-*`. | translated |
| SLOP-10 | No centered body paragraphs in a productivity screen | No `p`, and no element whose own text exceeds 120 characters, resolves to `text-align: center` from model CSS. | translated |
| REQ-1 | Evidence: at least one long string, to test truncation | Some visible text node in the populated state is longer than 60 characters. | direct |
| REQ-2 | Evidence: at least one missing optional field | Some element carries `data-optional` and has no text. | translated, owner approved with one clause (MS3a) |
| REQ-3 | Evidence: live-looking values carry a time | The `data-state="error"` subtree contains a time matching `\b\d{1,2}:\d{2}\b`. | direct |

### MS3a. Owner review of the rules (2026-12-06)

The owner reviewed the four rules marked for review against side-by-side
failing and passing mocks (artboards, 2026-12-06).

- **SLOP-05** and **SLOP-08**: approved as written.
- **SLOP-02**: the heuristic backstop (three or more sibling elements whose
  text is only a number with a short label) is dropped. The rule checks only
  `pk-metric` elements for `data-window`, `data-threshold` or
  `data-action`. A plain number outside a `pk-metric` is not checked.
- **REQ-2**: only the first clause stays: some element carries
  `data-optional` and has no text. The second clause (a sibling with fewer
  `data-mid` children than the others) is removed.

With these changes no rule is heuristic: each is a plain check on
attributes, text or CSS.

### MS3b. Owner waivers

The owner, and never the model, can waive a named lint rule for one mock.

- **Where.** In the Studio's lint findings sheet, each failing rule has a
  "Waive for this mock" action that asks for a reason (1–200 characters,
  required). The app sends it as a host message `ui.mock.waive {surface,
  rule, reason}` on the owner's authenticated connection. `mock_render` and
  `mock_edit` have no waiver field; a tool call that carries one is refused
  as an unknown field.
- **Refused attempts.** The gateway keeps the latest refused attempt of each
  mock (by surface name for a first render) in memory for the session. It
  is never shown and never stored as a revision. When the owner waives a
  rule, the gateway lints that attempt again with the waived rules skipped.
  If it now passes, it is stored as the next revision and its snapshot is
  sent. If other rules still fail, the findings sheet updates.
- **Stored on the revision.** Each revision carries `waivers: [{rule,
  reason, at}]`. Every later revision of that mock copies the list. A new
  mock starts with none; waivers are never inherited from another mock.
- **Visible.** The inspector lists each waived rule with its reason. The
  owner can remove a waiver there; the next edit is then linted in full.
- **The model is told.** The next turn gets a short host note naming the
  mock, the waived rule and the owner's reason, so the model stops
  repairing that rule. Waiving starts no turn on its own.
- **Not waivable.** The structural checks S1–S3 can never be waived.
- **A refused first render.** (Decision 2026-12-07, hmy-b9hc.4.6.) A
  first render refused by lint rules has no mock, so no poster card and
  no Studio. The refusal takes the place of its `mock_render` call in the
  transcript: a card with the mock's title (from the call's arguments),
  "Refused by lint rules" and the failing rule ids, and "Lint findings",
  which opens the same inspector with "Waive for this mock" on each rule.
  The app sends `ui.mock.waive {name, rule, reason}` (no `surface_id`),
  which the gateway already takes. If the attempt then passes, the stored
  mock's poster card takes the refusal's place at that call; if rules
  still fail, the card lists them and the inspector lists the waived rules
  (with no remove action, since no revision holds them yet). A later
  render of the same name settles the refusal: the call is an ordinary
  tool row again. The card lives only as long as the chat screen that saw
  the call, like the gateway's in-memory attempt; a chat opened again
  later shows the refused call as a tool row.

A refused render or edit returns **every** failing rule at once, with
`id`, the rule text and the offending `data-mid` where there is one, so one
retry can fix them all. Nothing is stored for a refused call.

### MS4. Token packs own the platform

A pack is one CSS file plus an icon map, bundled under
`assets/mock_studio/packs/`:

| Pack id | File | Floors and rhythm (Report 3, verify against current HIG/M3 when built) |
|---|---|---|
| `android-m3e` | `m3e.css` | 4dp grid, 8dp rhythm, Body Large 16/24sp, 48dp targets, list items 56/72/88dp, nav bar → rail → rail + list-detail by width class, tonal containers |
| `ios-26` | `ios26.css` | 8pt rhythm, 16pt margins, Body 17pt, 44×44pt targets, inset grouped cells ≥ 44pt, floating tab bar, glass on chrome only |
| `macos-26` | `macos26.css` | 4pt grid, 20pt margins, 13pt body, 22–28pt pointer controls, sidebar source list + toolbar, vibrancy sidebar, flat content |
| `web-saas` | `websaas.css` | 4px grid, 13–14px body, 28–32px pointer controls, left sidebar + top bar, 1px borders, almost no shadow |

The pack exposes `--pk-*` custom properties (colour, type, shape, spacing,
status) and recipe classes (`pk-nav`, `pk-row`, `pk-button`, `pk-chip`,
`pk-metric`, `pk-icon`, `pk-chrome`, `pk-fab`, …). The model writes
layout freely (flex, grid) and uses pack classes and variables for
anything platform-specific. Fonts are system font stacks or fonts already
bundled with the app; packs fetch nothing.

`mock_render` names the **target pack**. In the Studio the owner may
preview the same fragment in the other three packs; that is view state,
not a new revision. Width class (compact < 600, medium 600–839, expanded
≥ 840) is also view state and drives the pack's navigation placement.

### MS4a. Only the platforms the work targets

A project that only ships for Android has no use for the iOS, macOS and
Web packs. Each mock carries a **target platform set**, and the Studio and
the posters use only those packs. The set is chosen in this order, first
match wins:

1. **The owner's explicit choice.** Something the owner said in this
   session ("Android only", "it's a web app"), passed by the model as
   `targets` on `mock_render`, or a platform the owner adds or removes in
   the Studio. The model may only narrow or repeat what the owner or the
   project says; it cannot add a platform on its own.
2. **The project's declaration.** A `mock_targets` list in the project's
   `openspec/config.yaml` (or `.hermes/project.yaml` where there is no
   OpenSpec), when present.
3. **Inference from the session's working folder** (the session's terminal
   working directory, `_terminal_scope_cwd` in `gateway/run.py`):
   - `AndroidManifest.xml` or an Android Gradle plugin gives
     `android-m3e`;
   - an Xcode project or `Package.swift` with an iOS deployment target
     gives `ios-26`;
   - one with a macOS target gives `macos-26`;
   - a web app (`index.html` or a web framework dependency in
     `package.json`, a Flutter `web/` folder that the build actually
     targets) gives `web-saas`.

   Platform folders that a cross-platform template creates but the
   project never builds (for example Flutter's default `ios/` or
   `macos/` folder in a fork that only builds Android) do not count:
   inference checks the project's own build scripts, CI workflows and
   release config for the platforms actually built. If nothing is found,
   inference returns nothing.
4. **All four packs**, when none of the above says anything.

The gateway resolves the set once per mock at `mock_render`, stores it on
the revision, and tells the model in the tool result which set it used
and why ("targets: android-m3e, from the project's build scripts"), so
the owner can correct it in one message.

In the Studio:

- **Two or more targets:** the platform group shows one segment per
  target. The other packs are not shown; a trailing "More platforms" icon
  button opens a menu to add one for this mock.
- **One target:** the platform group is replaced by a single label chip
  ("Android") with the same menu. This also removes the 360dp / 200% text
  fit problem for most projects.
- Adding a platform from the menu is the owner's explicit choice (rule 1).
  It is view state until the owner keeps it, then it is stored on the
  mock's next revision and the poster worker renders that pack too.

Posters are rendered only for the target packs (MS8). SLOP-08 checks the
floors of the target packs only.

### MS5. States are attributes in one fragment

Elements with `data-state="populated|loading|empty|error"` show only in
that state. Elements without `data-state` (title bar, navigation, other
chrome) show in every state. Loading, if not declared, is derived by the
page: populated text becomes skeleton bars sized from its layout. A patch
to the title bar therefore shows in every state at once.

### MS6. Patches reuse the canvas store

`mock_edit(surface_id | name, base_revision, ops)` with ops:

| Op | Effect |
|---|---|
| `replace_text` `{mid, value}` | replace the element's own text |
| `set_attr` / `remove_attr` `{mid, name, value?}` | allowlisted attributes only (`class`, `data-*`, `aria-*`, `alt`, `title`, `data-state`) |
| `replace_subtree` `{mid, html}` | replace an element with a new fragment subtree |
| `insert_subtree` `{parent_mid, index | before_mid, html}` | insert a fragment subtree |
| `remove` `{mid}` | remove an element and its subtree |
| `move` `{mid, parent_mid, index}` | reorder |
| `set_css` `{css}` | replace the model stylesheet (it is small) |

`mock_edit` also takes an optional `resolves: [{n, reply}]` that closes
owner comments (MS7). `ops` may be empty when `resolves` is not; that
closes comments without making a new revision.

Every inserted subtree goes through S1–S3, and the whole result goes
through the 13 lint rules. The batch is atomic. It is applied through the
existing store's compare-and-set (`expected_revision`). A stale
`base_revision` is refused with the current revision and a one-line
summary of what changed, exactly as `canvas_edit` does. An unknown `mid` is
refused with the list of nearest known ids.

### MS7. Comments on a mock ride C9b

Owner decision 2026-12-07: the Studio has a Comment mode instead of a bare
Target mode (Report 3 G5: targeting is a mode, not a tap). With Comment
mode on, a tap or long-press inside the mock picks the nearest element
with a `data-mid` and opens a comment box for it. With it off, taps act on
the mock and nothing is picked. Mocks no longer use the composer selection
chip; the chat composer still takes ordinary messages.

- **Comment box.** Native Flutter, not page HTML, so typing, l10n and
  TalkBack use the app's own fields. The page reports the picked element's
  `data-mid`, its visible text clipped to 200 characters (the label) and
  its box. Below 840dp the box is a bottom sheet docked above the
  keyboard, headed by the label; at 840dp and wider it is a card anchored
  beside the element. It holds a text field (1 to 1000 characters) and a
  "Send now" checkbox. The checkbox is off by default and its last value
  is remembered on the device. The confirm button reads "Send" when it is
  checked and "Add" when it is not.
- **Pins.** Each comment becomes a numbered pin, drawn by the page on its
  element so it follows layout, width class and scrolling. The app passes
  the page `{surface, pins: [{n, mid, status}]}` as a typed message; the
  page draws pins from it and nothing else.
- **Tray.** While one or more comments are unsent, a bar sits at the foot
  of the Studio: "N comments", Review, Send. Review opens a sheet that
  lists them in order to edit or delete, with an optional note for the
  whole batch. Send sends all of them as one message.
- **Drafts** are kept on the device, keyed by surface id, across closing
  the Studio, folding and app restarts, until sent or deleted. They are
  dropped when the mock is deleted.
- **What is sent.** One `prompt.submit` per send. `text` is the owner's
  words: the optional note, then one line per comment, "n. comment".
  Numbers run per mock across sends and are never reused, so a number
  names one comment for the life of the mock. The gateway records each
  sent comment's number on the mock as open.
  `surface_context` is the C9b context for the mock plus
  `comments: [{n, element_id, label}]`, at most 20, within the existing
  C9b limits (`MAX_SELECTED` 20, `MAX_LABEL_CHARS` 200). `selection.py`
  accepts it only for a mock of the session and prepends a
  `[surface selection]` block with a `mock:` line that maps each number to
  its element id and label, marked as untrusted input. It stores `text`
  unchanged. A context over the limits is refused, as C9b refuses one
  today, so the app disables Send above 20 ("Send up to 20 at a time"). A
  mock that has vanished drops the context and still sends the message.
  Sending while a turn runs follows the app's normal rule for a message
  sent mid-turn.
- **The model closes what it addressed** (owner decision 2026-12-07,
  following how Claude handles artifact comments). Its `mock_edit` lists
  `resolves: [{n, reply}]`, one entry per comment it acted on or
  answered, each with a one-line reply (1 to 200 characters). A change to
  a part does not close its comment; only a `resolves` entry does. The
  gateway accepts only numbers that are open comments on this mock and
  refuses the whole call otherwise, naming the open numbers. The
  `ui.surface` event then carries `resolved: [{n, reply}]`, and the pin
  shows "done" with a check. Tapping it shows the owner's comment, the
  reply and Reopen. The reply is model text: shown as plain text, it
  grants nothing.
- **Open comments stay open.** A sent comment the model did not list keeps
  its outlined pin, so nothing quietly disappears. Review lists open and
  done comments separately.
- **Done pins hide once seen** (owner decision 2026-12-07). Pins closed by
  a revision show their check until the owner leaves the Studio or sends
  the next batch; then they are hidden from the mock. They stay in Review
  under Done, with Reopen, and a "Show done pins" switch there shows them
  again until the Studio closes.
- **Reopen** puts the comment back in the tray as unsent with its text.
  Sending it gives it the next number, and its line reads
  "n. (reopens m) comment".
- **Removed parts.** The `ui.surface` event also carries `removed_mids`.
  An open comment whose element was removed moves to the tray marked
  "part removed", where the owner can delete it or send it without a
  part. Pins never change the mock themselves.
- **Without pointing.** The Review sheet has "Comment on a part…", a list
  of the mock's labelled parts, so a TalkBack user can comment without
  hitting a point inside the WebView.
- **Canvases** keep `[canvas selection]` and its single-selection form
  unchanged. Comments on canvases could follow later in their own change.

### MS8. Posters inline, Studio live on expand

The transcript row is a **poster card**: a PNG strip of the first target pack (MS4a)
at compact width in populated, empty and error, plus the title. No WebView
in the chat list (W1), nothing 2D-draggable inline (G1). The card height
is known from the poster's aspect, so it reserves its space on the first
frame (`transcript-placement-and-streaming`).

Posters are rendered on the Mac by a headless Chromium worker that loads
the **same** bundled Studio page and pack CSS, fed the same node tree, so a
poster is exactly what the live Studio draws. They are keyed by
`(fragment hash, pack id, pack version, state, width class)` and cached
under the Hermes home. The app fetches them by reference, as canvas images
are fetched today, never inside the 256 KiB surface envelope. If the
worker is unavailable, the card shows `fallback_text` and "Open Studio";
the mock still works.

Tapping the card opens the live Studio in the workspace host: full screen
below 840dp, beside the chat at 840dp and wider (genUI D12), in the stable
workspace slot that `transcript-placement-and-streaming` defines. Whether
the Studio shares one warm trusted-host instance with the canvas (Report 3
W3, one host page routing by renderer) is decided there; this change only
requires that the Studio is bundled T1 content in the trusted-host class.

### MS8a. The phone draws missing posters itself (owner, 2026-12-08)

The Mac's posters stay primary: they come from the gateway's headless
Chromium worker, made reliable by hermes-agent-dc5.33. When a mock's Mac
posters are missing, the phone draws the strip itself instead of leaving
the card on its text fallback. Bead hmy-b9hc.4.10.

- **When.** Any of: `ui.mock.posters` has not reported `ready` for the
  revision **10 seconds** after the card first saw it `pending`; the
  gateway reports `unavailable`, or `ready` without the first target
  pack's three compact posters; or `ui.mock.poster.get` fails. Ten seconds
  covers the worker rendering the first pack's three posters one after
  another (a few seconds once the revision is stored) with room to spare,
  and is short enough that the owner is not left reading the text.
- **How.** The phone loads the same bundled poster page the Mac's worker
  loads (`assets/mock_studio/poster.html`, its `studio.js` and pack CSS)
  in an off-screen WebView, with the mock's node tree and rules in a
  generated `poster-data.js` beside it, exactly as the worker writes it
  (JSON, non-ASCII escaped). It reuses the HTML artifact poster capture
  (`HtmlPosterCapture.kt`, method `captureStudio`): the trusted host's
  asset origin and response CSP (`script-src 'self'`, so nothing in the
  mock can run; the tree is built with element and CSSOM APIs), network
  and every other request refused, the T1 profile since the page is
  bundled T1 content. One poster per state (populated, empty, error) of
  the first target pack at compact width, drawn when the page marks itself
  `data-poster="ready"`, at 412 x 892 CSS px and 1x on white: the Mac
  strip's layout and aspect.
- **Cached, never uploaded.** The strip is kept in the app's cache
  directory, keyed like the Mac's posters (fragment hash, pack, pack
  version, compact width), so each revision has its own and a chat opened
  again reuses it without drawing. It is never sent to the gateway. A
  capture that fails is not retried until the app restarts; the card keeps
  its text fallback and Open Studio.
- **Shown as a fetched poster.** The card draws the phone's strip exactly
  like the Mac's. When the Mac's posters arrive later, they replace it:
  each slot shows the phone's poster until the Mac's has loaded.

### MS8b. Artboard: every state and platform on one live page (owner, 2026-12-08)

The owner compared how Claude Design, Google Stitch and tldraw show many
screens and chose their common answer: one live canvas page holding many
frames. Bead hmy-b9hc.4.11.

- **What it shows.** The Studio's one live page lays the mock out as
  frames, one per state (populated, loading, empty, error) and target
  platform (the mock's packs, MS4a, plus any the owner added in the
  Studio): states run across, platforms down, each frame captioned
  "State · Platform". Every frame draws at the chosen width class
  (compact unless the owner picks another) and the app's light or dark
  theme. Frames are the size of a device screen at that width (compact
  412 × 892, medium 720 × 1024, expanded 1024 × 768 CSS px) and clip what
  does not fit; the single view still scrolls a whole screen.
- **Zoom and pan.** The artboard opens zoomed to fit every frame. One
  finger or the mouse pans; two fingers pinch to zoom about their midpoint;
  Ctrl or pinch on a trackpad zooms about the pointer; a double-tap zooms
  to 100% at that point, and from 100% or closer back to fit. Zoom runs
  from half the fit scale to 200%. A drag or pinch never counts as a tap.
- **One WebView.** The artboard is drawn by the same bundled Studio page in
  the same trusted host view: each frame is its own closed shadow root
  built with element and CSSOM APIs (MS1), all in one document. No view
  per frame, no CSP change. It stays out of the transcript (W1); poster
  cards are unchanged (MS8).
- **Bounded and lazy.** At most 16 frames (4 states × 4 packs). A frame
  is built only while it is within the viewport or a margin of half the
  viewport around it; the rest are empty placeholders with their caption.
  A new revision empties every frame and builds the visible ones again.
  Measured 2026-12-08 in desktop Chromium under the header CSP
  (`web/mock_studio/e2e/artboard.spec.ts`, the Coordinator Threads
  fixture): 16 frames built and laid out in about 105 ms, adding about
  0.8 MiB of JS heap and 3,200 DOM nodes. Not yet measured on the Fold8
  (`needs-device-check`, task 4b.6).
- **Comments on any frame.** Comment mode, pins, the outline and done pins
  work in every frame. A tap in Comment mode picks the nearest `data-mid`
  in the frame it lands in, and the page reports that frame
  (`{state, pack}`) with the pick. A comment records the frame it was made
  on; in single view that is the state and pack on screen. A pin draws on
  its part in its own frame; a comment with no frame (made before this
  change, or on a pack no longer shown) draws once, in the first frame
  that shows its part. Pins keep their screen size at any zoom.
- **The frame rides with the comment.** Each entry of
  `surface_context.comments` gains an optional `frame: {state, pack}`.
  The gateway's C9b parser today refuses unknown keys in a comment and
  with them the whole message, so the app sends `frame` only to a gateway
  that advertises `ui.mock.comment_frame`, and drops it otherwise (the
  comment is still sent). The gateway change, which this bead describes
  but does not make: accept `frame` with `state` one of the four states and
  `pack` one of the four pack ids (nothing else), print it on the comment's
  line in the `[surface selection]` block (`comment 1: row_2 "label"
  (frame: error, ios-26)`), keep the block marked untrusted, and advertise
  `ui.mock.comment_frame`.
- **The toggle.** The Studio chrome has an Artboard toggle icon button
  beside the Comment toggle. Until the owner touches it, the Studio opens
  as an artboard when the window is 840dp or wider (the unfolded Fold) and
  as the single view below, and follows the window across fold and unfold.
  Once touched, the owner's choice holds while the Studio is open. In
  artboard the state switcher is hidden (every state is on the board); the
  platform, width, revision and findings controls stay. "Comment on a
  part…" lists the parts of the state and platform the single view shows,
  and records that frame.

### MS9. Persistence and export

Stored per revision (within the existing 50-revision cap): the fragment
(node tree and rule list), the target pack, and the ops that produced it.
Derived and rebuildable: posters, the standalone HTML export. Export on
request writes one self-contained HTML file (fragment, the pack CSS
inlined, a `<meta>` CSP with `script-src 'none'`, no script) and delivers
it through `MEDIA:` as an ordinary T2 artifact.

### MS10. Guidance

The guide's "Interface Prototyping" block is added to
`ui_surfaces/guidance.py`, selected by tool name like the existing
sections, so it costs nothing when the tools are absent. Its text is in
the spec requirement "The agent is told how to prototype".

## Architecture

```
model --mock_render{pack, fragment}--> gateway
                                        | S1-S3 sanitize -> node tree + rules
                                        | 13 lint rules (all failures at once)
                                        | store.save (compare-and-set)
                                        | poster worker (headless Chromium, Mac)
                                        v
                       ui.surface event (renderer "mock", tree, rules, poster refs)
                                        v
app: transcript poster card  --tap-->  workspace: TrustedHostView
                                         assets/mock_studio/index.html
                                         builds DOM via element + CSSOM APIs
                                         pack CSS, state, width class
                                         Comment mode --> pins, tray, Send
                                                           |
prompt.submit{text: "1. ...", surface_context{mock, comments}} <--+
gateway: "[surface selection] ... untrusted input" + owner's text
model --mock_edit{base_revision, ops, resolves}--> gateway (same path)
```

## Risks / Trade-offs

- **CSSOM under the header CSP** may not behave as expected in this
  WebView version. Mitigation: spike first (task 3.1); stop rather than
  loosen the CSP.
- **A rule refuses a good mock.** The heuristic parts were removed in
  owner review (MS3a), but a plain rule can still be wrong for one design.
  Mitigation: fixtures pin each rule's behaviour; the error names the
  element so the model can fix it in one retry; the owner can waive the
  rule for that mock (MS3b).
- **A retry loop on lint.** A model that cannot satisfy a rule could keep
  retrying. Mitigation: all failures returned at once; the tool result
  says which rule; the normal tool-iteration cap applies. Only the owner
  can waive a rule (MS3b); the model cannot.
- **Pack fidelity drifts** as iOS 26 and macOS 26 evolve. Mitigation: packs
  are versioned; posters key on pack version.
- **Poster worker on the Mac** is a new long-lived dependency. Mitigation:
  the card degrades to text plus "Open Studio".

## Material Expressive conformance

The mock **content** follows its target pack, not the app's theme; that is
the point. The Studio **chrome** around it follows
`material-expressive-design`.

| Element | Component | Tokens | Notes |
|---|---|---|---|
| Pack switcher | `ConnectedButtonGroup` (`lib/core/expressive/buttons.dart`) | selected `secondaryContainer`/`onSecondaryContainer`, `labelLarge`, `HermesRadius.full`, height ≥ 48dp | one segment per target platform (MS4a), labels from "Android", "iOS", "macOS", "Web"; trailing "More platforms" `IconButton` (48dp) opens a `MenuAnchor` of the others |
| Single target | `AssistChip` with the platform name and a trailing dropdown icon | `surfaceContainerHigh`, `labelLarge` | replaces the group when the mock has one target; opens the same menu |
| Width class | `ConnectedButtonGroup` | as above | Compact, Medium, Expanded |
| State switcher | `ConnectedButtonGroup` | as above | Populated, Loading, Empty, Error |
| Comment toggle | toggle `IconButton` with the comment icon | on: `primary`/`onPrimary`; off: `onSurfaceVariant` | 48dp, `HermesSprings.effectsFast` colour change |
| Comment box | `ModalBottomSheet` below 840dp, anchored `Card` at 840dp and wider; `TextField`, `Checkbox` labelled "Send now", `TextButton` Cancel, `FilledButton` "Add" or "Send" | `surfaceContainerHigh`, `HermesRadius.xl`, `bodyLarge` field, `labelLarge` buttons | sheet docks above the keyboard; header is the part's label |
| Pin (in page) | page CSS | numbered 24px disc in the app's `primary`/`onPrimary`, passed in as CSS variables; 48dp hit area | unsent filled, sent and open outlined, done with a check |
| Comment tray | `Surface` bar at the foot of the Studio with `TextButton` Review and `FilledButton` Send | `surfaceContainerHigh`, `labelLarge` | "3 comments"; after a revision, "2 done · 1 open" with Review |
| Done pin detail | same sheet or card as the comment box: the owner's comment, the reply in `bodyMedium`, `TextButton` Reopen | `surfaceContainerHigh`, `HermesRadius.xl` | reply shown as plain text |
| Review sheet | `ModalBottomSheet` of `ListTile` rows with edit and delete `IconButton`s, a note `TextField`, and a "Comment on a part…" row | `surfaceContainer`, `bodyMedium` | the TalkBack path to comment without pointing |
| Revision and patch chip | `AssistChip` | `surfaceContainerHigh`, `labelMedium` | "r4 · 264 B" |
| Lint findings (inspector) | `ListTile` rows in a bottom sheet | `error`/`onErrorContainer` for failures, `bodyMedium` | only shown if a revision was refused in this turn |
| Waive action | trailing `TextButton` "Waive for this mock" on a finding row, then an `AlertDialog` with a required `TextField` for the reason | `primary` label, `labelLarge`; dialog `surfaceContainerHigh`, `HermesRadius.xl` | 48dp target; waived rules then listed in the inspector with their reason and a remove action |
| Poster card | existing surface card | `surfaceContainer`, `HermesRadius.lgPlus` | poster image with `fallback_text` as its semantics label |
| Selection outline (in page) | page CSS | outline uses the app's `primary` passed in as a CSS variable | animates with a spring-shaped CSS transition, none under reduced motion |
| Artboard toggle (MS8b) | standard toggle `IconButton` with the artboard icon | on: `primary` icon, filled icon; off: `onSurfaceVariant`, outlined icon | 48dp; TalkBack: button, toggled, "Artboard" |
| Artboard (in page) | page CSS | board background the app's `surface` (black in the pure black theme), frame captions `labelMedium`-sized in `onSurfaceVariant`, frame edge 1px `outlineVariant`, all passed in as CSS variables | pins keep their 24px size at any zoom; zoom changes are immediate (they follow the fingers) |

Deviations: none planned. If `ConnectedButtonGroup` cannot fit four
segments at 360dp with 200% text, the pack switcher falls back to a menu
button; that would be recorded as a deviation with its reason. As built, a
switcher that doesn't fit first drops its labels for icons and only then
becomes a menu; see "Groups that don't fit their row" below.

### Conformance check of the build (2026-12-07, hmy-b9hc.4.4)

Checked against `material-expressive-design` (in
`openspec/changes/material-expressive-default/specs/`) before any device
build: the poster card, the refused-first-render card, the Studio chrome,
the comment box and done detail (card and sheet), the tray, the Review
sheet, the inspector and waive dialog, and the page's pins and outline.
Where the build differs from the planned table above, this table is what
ships. "Kit" is `lib/core/expressive/`; "theme" is `hermesTheme`.

| Element | As built | Source or deviation |
|---|---|---|
| Platform, width and state groups | kit `ConnectedButtonGroup`: 40dp visual, 48dp target, 2dp gap, inner corners 8dp, outer fully round; selected `secondary`/`onSecondary` with an 18dp check, unselected `surfaceContainerHighest`/`onSurfaceVariant`; `labelLarge` w600; shape on `spatialFast`, fill on `effectsDefault` | kit values (M3 Expressive connected button group, small size). The planned `secondaryContainer`/`onSecondaryContainer` is not what the kit paints; the kit is shared with the rest of the app and wins. |
| Groups that don't fit their row (e.g. 360dp, 200% text) | each switcher keeps its size and the user's text size and drops its labels: icon-only segments, 48 × 48dp each (40dp visual, 24dp icon, 2dp gap), the selected one filled `secondary`/`onSecondary` with its own icon in place of the check; TalkBack reads the full name and long-press shows it in a `Tooltip`. Only if even the icons don't fit does the switcher become one `FilledButton.tonal` (48dp) with the current choice's icon and name and a drop-down icon, opening a `MenuAnchor` of every choice (icon, name, check on the current one). The single-target chip shows the platform icon instead of the name the same way. The fit is measured, not a breakpoint: a `LayoutBuilder` gives the row's width and `ConnectedButtonGroup.naturalWidth` the group's width from the same type and padding the kit paints (`MockFitGroup`, `lib/core/surfaces/mock/mock_fit_group.dart`) | **Changed** (hmy-b9hc.4.9, owner decision 2026-12-08): replaces the sideways scroll, which hid segments with no cue. M3 Expressive button groups allow icon-only segments and an overflow menu; the label moves to the tooltip and semantics. Icons (Material Symbols names): platforms `android`, `phone_iphone` (iOS), `laptop_mac` (macOS), `language` (Web); widths `smartphone` (Compact), `tablet` (Medium), `desktop_windows` (Expanded), the M3 window-size-class pictures; states `view_agenda` outlined (Populated), `hourglass_empty` (Loading), `inbox` outlined (Empty), `error` outlined (Error). `phone_iphone` and `smartphone` look alike, but sit in different groups with their own names. The chip's fit uses an upper bound for the M3 chip's padding, so its icon can show up to 8dp early. Goldens: `studio_targets_{one,two,four}_360_200`, `studio_targets_four_360_200_dark`; tests: `test/goldens/mock_studio_fit_test.dart`. |
| Single target chip, revision chip | `ActionChip` on `surfaceContainerHigh`, 8dp corners (theme `chipTheme`), padded to a 48dp target; platform label `labelLarge` with an 18dp drop-down icon; revision label `labelMedium` ("r4 · 264 B") | `ActionChip` is Flutter's M3 assist chip (its API docs: "Assist and Suggestion chips"; Flutter has no `AssistChip` class), so it is the planned component, not a stand-in. 18dp chip icon: M3 chip icon size (`_ActionChipDefaultsM3` icon size 18). **Deviation**: the M3 flat assist chip has no fill and a 1dp outline; the fill and `labelMedium` (M3 chip label is `labelLarge`) follow the planned table, so the chips read as status beside the groups. |
| More platforms, findings | `IconButton` (48dp target), `MenuAnchor` of `MenuItemButton`s (48dp rows); findings icon in `error` with `Badge.count` (`error`/`onError`) | M3 standard icon button, menu and large badge defaults. |
| Keep platforms | `TextButton`, `primary`, `labelLarge`, 48dp target | M3 text button defaults. |
| Comment toggle | `IconButton`, 48 × 48dp minimum, 24dp icon; on: `primary` fill, `onPrimary` icon, filled icon; off: no fill, `onSurfaceVariant`, outlined icon; fill colour on `HermesSprings.effectsFast`; TalkBack: button, toggled, "Comment" | **Deviation**: M3 toggle icon buttons come in one style per variant (standard: selected icon `primary`, no fill; filled: unselected `surfaceContainerHighest`). This mixes standard-off with filled-on, as the planned table says, because Comment mode changes what a tap does and "on" has to be seen at a glance. |
| Chrome strip | 12dp side and 8dp vertical padding; 8dp between controls, 4dp between rows (`HermesSpacing`) | **Deviation**: M3 gives 16dp as the compact window margin and no value for spacing inside a control strip. Reason: at 412dp the four-segment state group is about 378dp wide (measured on the golden), and 16dp margins would leave it 2dp to spare. |
| Comment box, sheet | `ModalBottomSheet`, drag handle, `surfaceContainerHigh`, 28dp top corners (theme `bottomSheetTheme`); label `titleMedium` as a header; `TextField` `bodyLarge`, filled `surfaceContainerHighest`, 1000-character counter; `CheckboxListTile` "Send now"; `TextButton` Cancel and `FilledButton` Add/Send | 28dp: M3 bottom sheet corner (extra-large). Components and roles as planned; the planned `HermesRadius.xl` applies to the card only. Body padding 24dp sides, 8dp top, 16dp bottom above the keyboard: **deviation**, M3 gives no content padding for a sheet; 24dp is the M3 dialog's content padding, used for the same role. |
| Comment box and done detail, card (840dp and wider) | `Card`, `surfaceContainerHigh`, 24dp corners (`HermesRadius.xl`), 16dp padding, 320dp wide, 8dp from the part, kept on screen | Colour, corners: planned table. 16dp: M3 card padding. **Deviation**: 320dp width and the 280dp height used to keep it on screen have no M3 source (no M3 component anchors a form beside content); hand-chosen to hold the field, the checkbox row and two buttons. |
| Done detail | part `titleMedium`; "Your comment"/"Reply" `labelLarge`; texts `bodyMedium`, the reply as plain text; `TextButton` "New comment" and Reopen | planned table. |
| Tray | `Material` bar, `surfaceContainerHigh`; 16dp sides, 4dp vertical; count `labelLarge` (live region), note `bodySmall` `onSurfaceVariant`; `TextButton` Review, `FilledButton` Send (disabled above 20 or without `ui.mock`) | 16dp: M3 compact window margin. **Deviation**: M3 has no component for a comment tray (a bottom app bar is 80dp with icons); this is a custom bar from roles and the type scale, 56dp tall (48dp buttons plus 4dp). |
| Review sheet | `ModalBottomSheet`, `surfaceContainer`; title `titleLarge`; section headers `titleSmall` in `primary`; `ListTile` rows (56dp minimum, theme) with edit and delete `IconButton`s (48dp); note `TextField`; `SwitchListTile` "Show done pins"; `Divider` (`outlineVariant`, 1dp); "Comment on a part…" row | 56dp: M3 one-line list item. **Deviation**: row titles are `bodyMedium`, as the planned table says, where the M3 list headline is `bodyLarge`; the rows carry a number, the part's label and the comment, and the smaller size keeps a batch of 20 short. **Fixed**: the comment rows were inset 16dp while the headers, note field, switch and "Comment on a part…" were inset 24dp; all rows now use 24dp. |
| Inspector | sheet as the comment box; title `titleLarge`; "Refused by lint rules" `titleSmall` in `error`; finding rows: `error` icon, rule id, rule text and ids in `bodyMedium`, trailing `TextButton` "Waive for this mock" (48dp); waived rules with reason and a 48dp remove `IconButton` | roles from the scheme; the planned `onErrorContainer` is not used (no error container is drawn). **Fixed**: the "Waived rules" header was indented 24dp more than everything else in the sheet (it added the sheet's margin a second time). |
| Waive dialog | `AlertDialog`, `surfaceContainerHigh`, 28dp corners (theme `dialogTheme`); reason `TextField` (1–200 characters) ; `TextButton` Cancel, `FilledButton` Waive (disabled until a reason) | 28dp: M3 dialog corner (extra-large); the planned `HermesRadius.xl` is superseded by the theme's M3 value. |
| Poster card | inside `SurfaceCard`: theme `Card`, `surfaceContainerLow`, 20dp corners (`HermesRadius.card`), 16dp padding, title `titleMedium` w600; three posters with 12dp corners (`HermesRadius.md`), 8dp apart, height from the poster aspect, labels `labelSmall` in `onSurfaceVariant`; one tap target (the strip) with `fallback_text` as its label; fallback: text `bodyMedium` and `FilledButton.tonalIcon` "Open Studio" | 20dp: M3 Expressive large-increased corner (cards). The planned `surfaceContainer` is not what ships: the poster card is an ordinary surface card and takes the app's card colour. |
| Refused-first-render card | the same `Card`, padding and title as a surface card; `error` icon (24dp) with "Refused by lint rules" and the rule ids in `bodyMedium`; `TextButton.icon` "Lint findings" with `Badge.count` | as the surface card and the badges above. |
| Pins (page CSS) | numbered 24px disc, 2px ring, text 600 12px system font; unsent: `primary` fill, `onPrimary` number; open: `onPrimary` fill, `primary` number; done: as unsent with a check | colours: the app's `primary`/`onPrimary`, passed in. **Deviation**: no M3 component for a numbered annotation pin (the large badge is 16dp with `labelSmall`); 24px holds a two-digit number. **Deviation**: pins take no taps (`pointer-events: none`, so they never block a pick); a tap lands on the part under the pin, which opens its comment in Comment mode, and Review lists every comment for TalkBack. The planned 48dp pin hit area is not built. **Fixed**: the done check sat half outside the disc in `onPrimary` with no fill, so on a light mock it could vanish (a state mark needs 3:1); it now sits on its own 14px `primary` disc with a 1px `onPrimary` ring. |
| Selection outline (page CSS) | 2px `primary`, 6px corners, 2px outside the part; moves and resizes on the fast spatial spring as a CSS `linear()` curve over 350ms; none under reduced motion (the app's flag and `prefers-reduced-motion`) | **Fixed**: it moved on a 220ms `cubic-bezier(0.2, 0, 0, 1)` ease, not a spring. The curve now samples `HermesSprings.spatialFast` (stiffness 800, damping ratio 0.6) over 350ms, the duration m3.material.io gives for that spring in "Web: Convert springs to curves". **Deviation**: 2px and 6px have no M3 source for an outline drawn on content. |

Text contrast (`test/mock_studio/mock_studio_contrast_test.dart`, the golden
matrix): every text and icon in each part, measured as rendered against the
fill painted under it. Disabled buttons are exempt. Lowest ratio per part:

| Part | Light (blue / gold) | Dark and black (blue / gold) | Floor |
|---|---|---|---|
| Chrome text (groups, chips, Keep platforms, badge) | 6.15 / 6.13 | 7.21 / 7.31 | 4.5 meets |
| Chrome icons (Comment, More platforms, findings, check) | 6.16 / 6.13 | 7.70 / 7.65 | 3 meets |
| Tray (count, note, Review, Send) | 5.25 / 5.26 | 7.70 / 7.73 | 4.5 meets |
| Comment box and done detail, card | 5.25 / 5.26 | 7.21 / 7.31 | 4.5 meets |
| Comment box and done detail, sheet | 5.25 / 5.26 | 7.21 / 7.31 | 4.5 meets |
| Review sheet text | 5.54 / 5.55 | 7.21 / 7.31 | 4.5 meets |
| Review sheet icons | 7.97 / 8.05 | 9.65 / 9.68 | 3 meets |
| Inspector text | 5.25 / 5.26 | 8.41 / 8.43 | 4.5 meets |
| Inspector icons | 5.26 / 5.26 | 8.46 / 8.44 | 3 meets |
| Waive dialog | 5.00 / 4.99 | 7.19 / 7.29 | 4.5 meets |
| Poster card, strip and fallback (text / icons) | 7.20 / 7.21 | 7.20 / 7.21 | meets |
| Refusal card text | 5.84 / 5.86 | 7.72 / 7.72 | 4.5 meets |
| Refusal card icons | 5.84 / 5.86 | 10.07 / 10.09 | 3 meets |
| Pin numbers (`onPrimary` on `primary`, and swapped) | 6.45 / 6.46 | 7.70 / 7.73 | 4.5 meets |

Pins and the outline also sit on the mock itself, whose colours come from
its pack and the model; no ratio can be promised there. The 2px ring and
the done check's own ring are what keep them apart from it.

## Migration Plan

New renderer and tools behind `ui.mock`. Old clients never see them.
Rollback: stop advertising `ui.mock`; stored mocks show `fallback_text`.

## Open Questions

- Decided 2026-12-06: owner review of SLOP-02, SLOP-05, SLOP-08 and REQ-2
  (MS3a) and owner-only waivers (MS3b).
- Decided 2026-12-07: Comment mode with "Send now" or a batched tray
  replaces Target mode and the composer chip for mocks (MS7).
- Does the Studio share the canvas's warm host page (W3)? Decided in
  `transcript-placement-and-streaming`.
- Should canvases get the same comment mode? Not in this change.
