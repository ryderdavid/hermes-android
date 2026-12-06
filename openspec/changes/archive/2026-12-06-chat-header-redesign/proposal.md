# Proposal

## Why

The chat screen spends about 96dp above the transcript on chrome: the
`ChatContextHeader` pill row (project, model, effort, connection) and the
`ThreadsStrip`. The app bar subtitle repeats the model a third time, and
tapping it opens the model picker. Thread status is spread across a strip,
a Coordinator label and the sheet, and connection state is a small dot in a
pill. Artifact and A2UI cards also carry wrapper chrome (filename header,
border, download row, "Interactive card" caption) that takes up room around
the content. The user went through six mock iterations and approved v6:
one dense two-line header that carries chat, project, connection and
thread status, model and effort only in the composer, and cards drawn
without wrappers. Over the same pass, the message text should read larger
than the tool activity rows. Today the sizes are the other way round.

Tracking: beads epic `hmy-7va` (children `hmy-7va.1`–`hmy-7va.8`, one per
tasks.md section, chained in order).

Visual source of truth: [`assets/chat-header-mock-v6.html`](assets/chat-header-mock-v6.html)
(open in a browser; `#conn=reconnecting`, `#conn=offline`, `#t=plain`,
`#open=1` and `#w=<px>` hash hooks select states).

## What Changes

- **Two-line app bar title block.**
  - Line 1 reads `<chat name> • <project name>`. When the gateway
    connection is degraded, the project is replaced by `Reconnecting`
    (theme warning colour) or `Disconnected` (theme danger/error colour).
    The first connect when a chat opens shows the normal line, never
    `Reconnecting`. The project shortens and then
    hides before the chat name does. The status word never truncates.
  - Line 2 shows only when the chat has threads:
    `[threads icon] N threads • M need you • O failed ▾`. `M need you`
    (warning) and `O failed` (danger) show only when their count is above
    zero. The threads icon is always primary. When space runs short, the
    caret drops first and then the line wraps. A bullet is never left
    dangling at a wrap.
- **Title block opens the thread picker, not the model picker.** The whole
  block is one tap target. A chat with no threads has no caret and the tap
  does nothing.
- **Connection state moves onto the app-bar `ChatMark`.**
  - Connected: its normal colour.
  - Reconnecting: the theme's warning colour as fill, a contrasting
    theme glyph colour, and the expressive morph (a fade under reduced
    motion).
  - Disconnected: the theme's danger (error) colour as fill, its on-error
    colour for the glyph, static.
  All colours come from existing theme roles. No new colour tokens or
  dependencies are added; the mock's colours are a visual reference only.
  There is no separate dot or chip. The line-1 status word and the title
  block's semantics label also carry the state, so colour is never the
  only cue.
- **REMOVED: the `ChatContextHeader` pill row** (AppBar `bottom`) and the
  `model • scope` subtitle. About 48dp back.
- **REMOVED: the `ThreadsStrip`** above the transcript and the Coordinator
  app-bar label. The thread picker replaces them. About 48dp back.
- **Thread picker.** An M3 menu surface (28dp corners, with a scrim)
  anchored under the app bar.
  - Rows: status icon, goal, then `State · N tools · time`, and a chevron.
    Tapping a row opens the thread.
  - Footer: `N of M slots · <connection>` and a `Manage` text button that
    opens the existing threads sheet (Pause new threads / Stop all).
- **Composer model pill is the only model and effort control.** It reads
  `<model> · <effort>` and opens the existing `ChatModelSheet`.
- **Chromeless cards.**
  - A2UI surface cards drop the "Interactive card" caption.
  - HTML artifact previews and inline image artifacts drop the filename
    header, border and download/share row. Each becomes a rounded surface
    clipped to the Material 3 Expressive extra-large corner
    (`HermesRadius.xl`, 24dp) with one floating expand button that opens
    the existing fullscreen viewer.
  - Filename, download and share move to the fullscreen top bar (HTML
    and image viewers) and to a long-press menu. Download and Share stay
    two entries on the existing share flow.
  - The sandbox, the HTML preview gating, the image auto-download gating
    (final messages only) and the image decode bound (`cacheWidth`) are
    unchanged. Artifacts that are neither HTML nor raster images (PDF,
    SVG and so on) keep their download card.
- **Swap transcript text roles.**
  - Message paragraph text in user and assistant bubbles, including thread
    view bubbles (all through `MessageBubble`), moves from `bodyMedium`
    (14/20) to `bodyLarge` (16/24).
  - Tool activity row labels move from `bodyLarge` to `bodyMedium`. Rows
    stay 48dp.
  - Bold and italic (markdown strong/em) follow the paragraph to
    `bodyLarge`, so emphasis is never smaller than its sentence.
  - Headings, inline code, links and blockquotes are unchanged.
- **Paused** new threads show only in the threads sheet (via Manage), not
  in the header or the picker footer.

No **BREAKING** wire or storage changes. Some public test keys are retired
or migrated (see design D10).

## Capabilities

### New Capabilities

- `chat-header`: the chat app bar's title block (chat, project and
  connection line; thread summary line), the thread picker it opens, and
  the absence of context and roster rows under the app bar.

### Modified Capabilities

- `chat-composer`: the Model pill requirement. The pill is the only model
  and effort entry point, and the app bar no longer opens the model sheet.
- `chat-icons`: the busy-mark requirement gains connection precedence. A
  new requirement covers the connection treatment of the app-bar mark.
- `app-theming`: a new requirement for the transcript text roles (message
  paragraphs `bodyLarge`, activity rows `bodyMedium`).
- `chat-artifacts` (proposed by the in-flight `inline-html-artifact-preview`
  and `fullscreen-artifact-canvas` changes, not yet in `openspec/specs/`):
  chromeless HTML preview and chromeless inline image, a floating expand
  button, and download and share moved to the fullscreen bar and
  long-press.
- `agent-threads` (in-flight `coordinator-threads`): the roster strip
  requirement is replaced. The threads sheet is reached from the picker's
  Manage.
- `coordinator-mode` (in-flight `coordinator-threads`): the toggle no
  longer adds an app-bar Coordinator label.
- `native-surface-catalog` (in-flight
  `generative-ui-and-interactive-artifacts`): surface cards in the ready
  state show no caption.

## Impact

- **Code (app only):**
  - `lib/core/screens/chat_screen.dart`: `_buildAppBarTitle`, the AppBar
    `bottom`, `_threads.buildStrip`, `_chatConnectionStatus`,
    `MessageBubble._messageStyleSheet`.
  - `lib/core/widgets/chat_threads_binding.dart`: `buildStrip` and
    `buildAppBarLabel` are retired, and a summary line and picker are
    added.
  - Deleted: `lib/core/widgets/chat_context_header.dart`, with the
    `ChatConnectionStatus` enum relocated, and
    `lib/core/widgets/threads_strip.dart`.
  - New thread picker widget and new pure helpers in `lib/core/utils/`.
  - `lib/core/chat_icons/chat_mark.dart` and `lib/core/expressive/shapes.dart`
    (`ShapeMark` fill override).
  - `lib/core/widgets/chat_composer.dart`, `lib/core/widgets/surface_card.dart`,
    `lib/core/widgets/media_artifact_card.dart` (HTML and image paths, both
    fullscreen viewers) and `lib/core/widgets/activity_row.dart`.
  - Not touched: `lib/core/theme/hermes_theme.dart` tokens, `pubspec.yaml`.
- **l10n (`lib/l10n/app_en.arb` + gen):** new keys for
  - the plural thread count;
  - `need you` and `failed` counts;
  - `Reconnecting` and `Disconnected`;
  - `Manage` and the picker footer;
  - the title-block semantics label;
  - the expand, download and share actions in the fullscreen bar and the
    long-press menu.
  Retired: `model_scope_label`, `choose_chat_model`, `coordinator_label` and
  `surface_status_ready` usage, if no other caller remains.
- **Tests:** about 11 test files reference removed keys or widgets (listed
  in design D10). No existing golden renders `MediaArtifactCard`; a new
  media-card golden group covers the chromeless HTML and image cards. Golden groups regenerate: `screens/chat_*`,
  `screens/approval_sheet*`, `threads/*`, `activity/*`, `composer/*`,
  `surfaces/*` and `pure_black/surfaces*`.
- **Cross-repo / gateway:** none. Connection state, thread roster and slot
  data already exist client-side, and no new capability key is needed.
- **Sequencing:** the `chat-artifacts`, `agent-threads`, `coordinator-mode`
  and `native-surface-catalog` deltas modify requirements that land in
  `openspec/specs/` only when their originating changes archive. Archive
  those first (design D11).
