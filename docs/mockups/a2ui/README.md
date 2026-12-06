# A2UI 1.0 in Hermes: research, plan, mockups

Bead `hmy-8km`. This is research and design only. No app code has changed, and
`pubspec.yaml` is untouched. The mockups were rendered in a scratch copy of the
repo with `a2ui_flutter` added.

## In one paragraph

[A2UI](https://a2ui.org) is Google's open protocol that lets an agent send UI as
**data**: a flat list of components from a catalog, a JSON data model, and
action events coming back. It is not HTML and not code. Version 1.0 shipped on
2026-11-11. A Flutter renderer, `a2ui_flutter` 0.3.0, draws surfaces as
ordinary Material widgets. **Every card in these mocks is a real v1.0 payload.**
`a2ui_core` validated each one, and `a2ui_flutter` rendered it under
`hermesTheme`. The cards follow the wallpaper palette, the text-size setting and
dark or pure-black mode with no extra work, because 1.0 removed `theme` from the
protocol. The Hermes agent already has the server-side pieces this needs:
- plugin RPC;
- per-session replayable events;
- the blocking `clarify` callback;
- `prompt.submit(display_kind: 'hidden')` for talk-back turns.

A2UI can therefore ship as a **hermes-agent plugin plus a renderer in this
app**, with no gateway core changes.

## Why this beats what we have

| Today | With A2UI |
|---|---|
| `clarify` gives at most 5 questions × 4 choices in a dialog. | Agent-composed forms: chips, dates, sliders, text fields, and validation that disables Submit. |
| Status is described in prose, or shown as tool rows. | A card that updates itself while the turn runs (`updateDataModel`). |
| The inline HTML artifact preview (this branch) runs arbitrary code in a sandboxed WebView, and its look does not match the app. | No code on the wire. Only components from the catalogs the phone advertised. Native widgets, accessible and themed. |
| Cron output is a text note. | A cron job can pin a live card to Home. |
| Telegram and Discord get buttons only for approval and clarify. | Same mechanism, with a text fallback for every surface. |

**HTML previews are still the right tool for "build me a web page" prototypes.**
A2UI is for UI that belongs *in the app*: forms, controls, status and answers.

## Architecture

```
 hermes-agent (Mac Studio)                     hermes-android
 ┌───────────────────────────────┐             ┌────────────────────────────────┐
 │ plugin "a2ui"                 │             │ client.capabilities            │
 │  tools: ui_render, ui_ask     │◀── turn ────│   a2ui: {"1.0": {supported-    │
 │  prompt section: catalog      │   opt-in    │   CatalogIds: [basic, hermes]}}│
 │    instructions (+ Express)   │             │                                │
 │  validator (a2ui-agent-sdk)   │             │ A2uiSessionHost (per chat)     │
 │  text fallback per surface    │             │   MessageProcessor             │
 │  persist surfaces per session │             │   catalogs: basic + Hermes v1  │
 └──────────────┬────────────────┘             │   guard: unknown types → text  │
                │ event plugin.a2ui.messages   │   A2uiSurface in transcript    │
                │   {surfaceId, messages[],    │──▶ (replayable, ordered by seq) │
                │    fallback_text, turn_id}   │                                │
                │                              │ action / error                 │
                │◀─ rpc plugin.a2ui.action ────│   {version, action{name,       │
                │   resolves ui_ask, or        │    surfaceId, context…}}       │
                │   becomes a hidden turn      │                                │
                └──────────────────────────────┴────────────────────────────────┘
```

- **Opt-in for each turn.** The phone adds A2UI capabilities to
  `client.capabilities`, behind the Settings toggle in mock 09. The plugin
  offers `ui_render` and `ui_ask` only on sessions where a viewer advertised
  them. Telegram, the TUI and older app builds never see the tools.
- **Two tools, following the clarify precedent:**
  - `ui_render(surface_id, messages, fallback_text)`: non-blocking. Used for
    answers, dashboards and live progress.
  - `ui_ask(surface_id, messages, fallback_text, timeout)`: **blocks** like
    `clarify`. The first `action` on that surface becomes the tool result.
    Expiry and replay work like `clarify`'s open requests.
- **Actions on non-blocking surfaces become a hidden turn.** For example,
  "NAS breakdown" in mock 04 sends `prompt.submit(display_kind: 'hidden')` with
  the action JSON. Desktop's `::preview` widgets already use this path.
- **Device actions can skip the model entirely.** The HA toggles in mock 02
  carry `entity_id`. The plugin can map `set_entity` straight to a Home
  Assistant service call: instant, and costs no tokens.
- **Persistence.** The plugin stores each surface's final messages and data
  model, keyed by `surfaceId`, so `session.resume` and scroll-back re-render
  them. A submitted `ui_ask` surface is stored as answered (mock 05).
- **Surface IDs** take the form `<session>_<turn>_<name>`. They must be unique
  for the renderer's lifetime.

### Writing A2UI from the model

**Recommendation: A2UI Express, compiled on the server.**
- **What Express is.** The model writes a compact block such as:

  ```
  <a2ui>root = Card(Column(Text("### Homelab"), Metric("CPU","23%")))</a2ui>
  ```
- **Who compiles it.** The plugin compiles it with `a2ui-agent-sdk`, validates
  it and sends wire JSON.
- **Why.**
  - **Cost and accuracy.** Google's eval shows about half the input tokens and
    about a third of the output tokens of raw JSON, at the same pass rate.
  - **Clients stay strict.** The phone only ever sees validated wire JSON.
- **Self-correction.** When validation fails, the plugin returns the errors as
  the tool result so the model fixes its own output, the way `patch` errors
  work today.

## Planned UI features, mock by mock

All mocks come in dark-blue and light-gold. Re-rendering instructions are at the
bottom.

| # | Mock | Feature | What it shows | Mechanics |
|---|---|---|---|---|
| 01 | `01_clarify_form_*` | **Agent-composed forms** (`ui_ask`) | Cron-job form with chips, a time picker, multi-select days and a checkbox. "Create job" is disabled until `checks` pass. The footer says *Hermes is waiting for your answer* in the blocked status color. | Basic catalog only. The two-way bindings write to the local data model. The action's `context: {job: {@path:/job}}` sends the whole form in one message. |
| 02 | `02_home_control_*` | **Live device controls** | Living-room card: Hermes `Toggle` rows, a brightness `Slider`, scene buttons. | `Toggle` is a Hermes catalog component. Each change fires `set_entity`, which the plugin can route straight to HA. |
| 03 | `03_live_progress_*` | **Self-updating progress card** | Deploy steps (`StatusRow` from a template over `/steps`), a `Progress` bar, a latest-output `CodeBlock`, Stop. The app bar shows the turn spinner. | The agent streams `updateDataModel` as steps finish. One card replaces a scroll of tool rows. It complements the tool-activity rows rather than replacing them. |
| 04 | `04_dashboard_answer_*` | **Answers as dashboards** | Homelab metrics, a WAN-latency sparkline, a UniFi top-talkers bar list, a follow-up button and Open UniFi. | `Metric`, `Sparkline` and `BarList` from the Hermes catalog. "Open UniFi" is a local `openUrl` call (user activation required). "NAS breakdown" sends a hidden turn. |
| 05 | `05_answered_receipt_*` | **Scroll-back that reads like a conversation** | The answered form collapses to a user-side chip ("Create job · B2 · 02:30 …"). The agent's follow-up card is a receipt with Run now and Open in Cron. | The answered surface is stored and its summary derived from the action context. Mock 01's form is not left live in history. |
| 06 | `06_home_pinned_*` | **Cards pinned to Home by cron jobs** | Morning briefing (weather, meetings, due tasks, overnight job results) and an hourly NAS watch on the Home pane, each labelled with its cron source. | **Needs a server change:** a cron delivery type that carries an A2UI surface, plus a REST read of the latest surface per job. The card's actions open a chat. |
| 07 | `07_canvas_review_*` | **Full-screen canvas** | A PR-review surface with `Tabs` (Summary / Diff / Checks), a diff `CodeBlock`, a verdict `ChoicePicker`, a note `TextField`, and Send review. | The same renderer in a full-screen route. It fits the existing `fullscreen-artifact-canvas` openspec change. Opened from a chat card with "Expand". |
| 08 | `08_inspector_*` | **Card inspector** (developer) | Long-press a card to see the surface ID, catalog, component count, validation state, the JSON, Copy JSON, and Show text fallback. | Hidden behind a developer toggle. It is the main debugging tool while prompts and catalogs are being tuned. |
| 09 | `09_settings_*` | **Opt-in and transparency** | "Let Hermes show interactive cards", Home pinning, "Open links without asking" (off), the catalogs the phone offers, recent renderer errors. | The toggle controls whether A2UI capabilities are advertised. Turning it off means plain text, everywhere. |
| 10 | `10_streaming_in_*` | **Progressive rendering** | The card draws what has arrived (title and metrics) under a thin progress line: *Hermes is drawing this card…* | Real renderer behaviour: referenced components that have not arrived yet are left out. |
| 11 | `11_fallback_text_*` | **Graceful fallback** | The model asked for a `MapView` the app doesn't have, so the chat shows the surface's text fallback with an explanation. | **Hermes-side guard needed:** `a2ui_flutter` would otherwise draw an empty card (see the findings). The plugin always sends `fallback_text`. |

## The Hermes catalog, v1 (proposed)

- **Catalog ID:**
  `https://github.com/ryderdavid/hermes-agent/a2ui/catalogs/hermes/v1/catalog.json`.
  It is an identifier only; A2UI never fetches it.
- **Structure:** a superset of the basic catalog, so the agent uses one catalog
  ID per surface.
- **Basic components restyled once.** These keep the same names and schemas:
  - `Card`: 16dp padding;
  - `Text`: headings stepped down for the chat column.
- **Added:**

  | Component | Purpose | Two-way |
  |---|---|---|
  | `StatusRow` | One step: running / completed / failed / blocked / pending, plus a detail. Uses `HermesTokens` status colors. | — |
  | `Metric` | Stat tile: label, value, caption, tone (ok / warn / bad). | — |
  | `Sparkline` | Line over a bound number list. | — |
  | `BarList` | Horizontal bars over `[{label, value, display}]`. | — |
  | `Progress` | Determinate progress, 0–1, with a label. | — |
  | `CodeBlock` | Code or a diff, through the app's `MarkdownCodeBlock` (wrap and copy built in). | — |
  | `Toggle` | Switch row with an icon and a detail, plus an action. | ✓ |

- **Candidates for v1.1:**
  - `Approval`: risk-styled command and choices, to unify with the approval
    dialog;
  - `FileRef`: opens a `MEDIA:` artifact;
  - `Map`;
  - `Table`;
  - `Avatar` / `Person`.
- **What the catalog's `instructions` field must tell the model:**
  - when to use a card at all. The default is text, and a card is used only for
    input, controls, live status or dense numbers;
  - always pair a card with a one-sentence text reply;
  - use `formatString` for joining strings;
  - use `checks` for validation;
  - surface ID naming.

## Findings that change the plan

1. **`genui` is discontinued.** Use `a2ui_core` 0.7.0 with `a2ui_flutter` 0.3.0.
   Both are 0.x, so pin exact versions and expect API churn.
2. **The evolution guide says `@checks`, but the shipping code wants `checks`.**
   The validator rejects `@checks`. The plugin must emit what the renderer
   accepts. → `research/02`.
3. **An unknown component type renders an empty card silently.** The guard in
   the mock harness (`_guardComponentTypes`) shows the fix.
4. **The stock heading sizes and Card padding are off for a chat column.** Fixed
   by overriding `Text` and `Card` once in the Hermes catalog. No per-call-site
   styling, which keeps to the repo rule.
5. **Theming works out of the box.** The basic components are plain Material
   (`FilledButton`, `ChoiceChip`, `Switch`, `Slider`, `Card`). They pick up
   `hermesTheme` in all six golden variants.
6. **Release-status noise.** The a2ui repo README still says "1.0 is a release
   candidate". The blog and spec say stable. Expect small spec fixes for a few
   weeks.
7. **Jetpack Compose is still on 0.9.1.** That doesn't matter here: this app is
   Flutter, and the Flutter renderer is already on 1.0.

## Phased plan (epic `hmy-lt7`: P0 `.1` → P1 `.2` → P2 `.3` / P3 `.4` / P4 `.5`)

1. **P0: renderer behind a flag, with fixtures.**
   - Pin `a2ui_core` and `a2ui_flutter`.
   - Add the Hermes catalog in `lib/core/a2ui/`.
   - Add the guard and the `AgentSurface` chrome.
   - Render bundled fixture payloads from a debug screen.
   - Tests: golden tests for each catalog component in the matrix, and payload
     validation tests.
2. **P1: wire and plugin, read-only surfaces.**
   - Advertise capabilities in `client.capabilities`.
   - Handle `plugin.a2ui.messages`.
   - Write the plugin (`ui_render`, Express compilation, `fallback_text`,
     persistence).
   - Mocks covered: 03, 04 and 10.
3. **P2: interaction.**
   - `plugin.a2ui.action`.
   - `ui_ask` as a blocking tool, plus the answered receipt.
   - Hidden turns for non-blocking actions.
   - HA direct-action routing.
   - Mocks covered: 01, 02 and 05.
4. **P3: Home pinning from cron.** Server delivery type, REST read and the Home
   pane section. Mock 06.
5. **P4: canvas, inspector and settings.** Mocks 07, 08 and 09, plus the
   developer error log.

## Decisions for you

1. **Blocking or hidden turn as the default for actions?** Recommendation:
   `ui_ask` blocks, like clarify. Everything else becomes a hidden turn.
2. **Express or raw JSON from the model?** Recommendation: Express, compiled
   and validated in the plugin. The phone stays a strict wire-JSON consumer.
3. **Should A2UI replace the clarify dialog** on capable clients? `clarify`
   would be kept for Telegram and the TUI.
4. **Should the HA toggles act directly**, without a model turn, with only an
   audit note in the transcript?
5. **Catalog home.** Does the Hermes catalog JSON live in `hermes-agent`
   (source of truth, also usable by the desktop React renderer) with a
   generated Dart copy here?

## Files

- `research/01-launch-and-flutter.md`: the announcement, renderers and Flutter
  packages.
- `research/02-catalog-and-v1-changes.md`: the basic catalog, functions, v1.0
  breaking changes, the A2A binding, inference formats, and **spec-versus-code
  findings**.
- `research/03-protocol.md`: the wire protocol in detail.
- `research/04-hermes-agent-integration-points.md`: where it plugs into
  hermes-agent, with file:line references.
- `a2ui_mockup_test.dart.txt`: the mock harness. It contains the Hermes catalog
  prototype, the guard and all the payloads.

## Re-render

```bash
# in a scratch copy, NOT the real tree (adds packages):
#   pubspec.yaml: dependencies a2ui_flutter: ^0.3.0, a2ui_core: ^0.7.0
#                 dev_dependencies json_schema_builder: ^0.1.7
cp docs/mockups/a2ui/a2ui_mockup_test.dart.txt test/goldens/zz_a2ui_mockup_test.dart
flutter pub get
flutter test --update-goldens test/goldens/zz_a2ui_mockup_test.dart
cp test/goldens/mockups/a2ui/*.png docs/mockups/a2ui/
```
