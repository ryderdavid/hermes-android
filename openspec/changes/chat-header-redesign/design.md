# Design

Visual source of truth: [`assets/chat-header-mock-v7.html`](assets/chat-header-mock-v7.html)
(approved v7, which moves the project to line two — see "v7 revision" at the
end; it supersedes the line layout of
[`assets/chat-header-mock-v6.html`](assets/chat-header-mock-v6.html), approved v6; hash hooks `#conn=ok|reconnecting|offline`, `#t=both|need|calm|plain`,
`#open=1`, `#w=<px>`). The user settled every decision below in that mock.
This document records how to build them, not whether to.

## Context

See proposal.md for the motivation. Current code (line numbers as of
`feat/floating-composer-model-sheet`; they drift, so the apply phase re-reads
them):

- **App bar title.** `_ChatScreenState._buildAppBarTitle`
  (`lib/core/screens/chat_screen.dart:5525-5665`) has three parts.
  - A `ChatMark` (40dp, `busy: _streaming || _sending`, with the live
    turn-status semantics wrapper at 5557-5563).
  - A title `Text`, then an `ExcludeSemantics` row with
    `_threads.buildAppBarLabel` (the Coordinator label), a loading indicator
    and `l10n.model_scope_label(model, scope)`.
  - A `Positioned.fill` `TextButton` keyed `chat-model-chip`. It opens
    `_showModelSelector` and is disabled by `modelBlocked` (sending,
    streaming, `_pendingReattachResync`, loading or changing the model).
- **AppBar `bottom`** (`chat_screen.dart:5677-5686`): a 48dp `PreferredSize`
  holding `ChatContextHeader` (`lib/core/widgets/chat_context_header.dart`),
  which renders pills for project, model, effort and connection. The
  `ChatConnectionStatus` enum (`connecting/connected/reconnecting/offline`)
  is declared in that file and computed by `_chatConnectionStatus`
  (`chat_screen.dart:5485-5498`).
- **Body column.** It starts with `_threads.buildStrip(context)`
  (`chat_screen.dart:5755`) → `ChatThreadsBinding.buildStrip`
  (`lib/core/widgets/chat_threads_binding.dart:258-277`) → `ThreadsStrip`
  (`lib/core/widgets/threads_strip.dart`, 52dp, chips + "All" → `showThreadsSheet`).
  The strip and the Coordinator label are gated on `showsThreads`
  (`support.roster`) and `threads.hasThreads`, and on `coordinatorActive`
  respectively.
- **Thread data** lives on `AgentThreadsController`
  (`lib/core/services/agent_threads_controller.dart`): `threads`
  (needs-you first), `hasThreads`, `paused`, `slotsInUse`, `slotLimit`, and
  `refreshStatus()`. `AgentThreadState` has `queued, running, needsYou,
  done, failed, stopped`. `ThreadStateIcon`, `threadStateLabel`,
  `threadGoalLabel` and `threadMetaLine` ("Running · 7 tools · 2m 4s") are in
  `lib/core/widgets/thread_state.dart`.
- **Marks.** `ChatMark` (`lib/core/chat_icons/chat_mark.dart:57`) delegates
  to `ShapeMark` (`lib/core/expressive/shapes.dart:224`). `ShapeMark` takes
  its fill and ink from `MarkStyle.colors(scheme)` and, when `busy`, runs
  `_MorphingShapeMark` (a repeating `ExpressiveMorphPainter`). There is no
  colour override and no reduced-motion path today.
- **Composer pill.** `ChatComposer._buildModelPill`
  (`lib/core/widgets/chat_composer.dart:380-450`, key `composer-model-pill`)
  already renders `model · effort` with the effort in the muted colour,
  using `effortLabel` from `reasoningEffortShortLabel`
  (`chat_screen.dart:5904-5908`). Only the app-bar entry point and the spec
  text need to change.
- **Surface caption.** `SurfaceCard` (`lib/core/widgets/surface_card.dart`)
  always renders `_StatusLine(key: surface-card-status)`. In the ready state
  it reads `l10n.surface_status_ready` = "Interactive card"
  (`surface_card.dart:393-397`, `522-527`).
- **HTML artifact card.** `MediaArtifactCard.build`
  (`lib/core/widgets/media_artifact_card.dart:393-510`) is a bordered
  container (radius 12, `outlineVariant`). Inside it:
  - a "Live preview" header row with `media-card-maximize` and
    `media-card-open-external`;
  - the preview (`minHeight 240`, `AspectRatio 16/11`, radius 8);
  - then the filename `ListTile` with `media-card-download-<path>`.
  Both buttons call `_saveAndShare` (share sheet with MIME). The fullscreen
  view (`_showFullscreenPreview`, 277-305) is a black `Dialog.fullscreen`
  with only a close button. Gating (`isPreviewableHtmlRef`,
  `shouldMountPreview`, `kMaxPreviewBytes`) lives in
  `lib/core/utils/html_artifact_preview.dart`.
- **Text roles.** `MessageBubble._messageStyleSheet`
  (`chat_screen.dart:6217-6288`) uses `textTheme.bodyMedium` for `p`, `em`
  and `strong`, for both user and assistant. `ThreadScreen` reuses
  `MessageBubble` (`lib/core/screens/thread_screen.dart:308`). `ActivityRow`
  (`lib/core/widgets/activity_row.dart:274`) uses `textTheme.bodyLarge`.
  `HermesTypography._m3` (`lib/core/theme/hermes_theme.dart:163-178`)
  defines only headlineSmall, titleLarge, titleMedium, bodyMedium and
  labelMedium for the tokens ramp. `ThemeData.textTheme` is the M3 base
  (`useMaterial3: true`), recoloured by `applyTo` (`hermes_theme.dart:200-207`,
  colours only). So bodyLarge resolves to the M3 default of 16/24 and
  bodyMedium to 14/20. Neither is overridden.
- **Tokens.** `HermesTokens` (`hermes_theme.dart:212-287`) has `success`,
  `warning` and `blocked`, which are harmonized constants per brightness
  (`_statusBase`: warning is a light amber on dark, a dark amber on light).
  `danger` is `scheme.error`, and `scheme.onError` is its paired on-colour.
  The mock's colours are a visual reference for layout and behaviour only;
  this change takes every colour from these existing theme roles (D5).
- **Radius tokens.** `HermesRadius` (`hermes_theme.dart:75-94`) has
  `xl = 24` (and `lgPlus = 20`, `xlPlus = 28`). The chromeless cards use
  `HermesRadius.xl`.
- **Image artifact card.** In the same `build`, a raster image ref
  (`_imageExts`: png, jpg, jpeg, gif, webp, bmp, tiff;
  `media_artifact_card.dart:235-245`) renders `Image.memory(fit: cover,
  cacheWidth: 1080)` inside an `InkWell` that opens `_showImagePreview`
  (415-425), still inside the bordered container and above the filename
  `ListTile`. Images auto-download only when `allowPreview` is true (the
  message is final; `_maybeStartPreviewDownload`, 104-108). There is no
  byte cap on the image path today; the decode bound is `cacheWidth: 1080`.
  `_showImagePreview` (199-233) is a black `Dialog.fullscreen` with an
  `InteractiveViewer` and an unkeyed close button. SVG is not in
  `_imageExts`, so it gets the download card.

## Goals / Non-Goals

**Goals:**
- Make the header match mock v6 in every connection × thread state, on
  compact widths and at 1.3× text.
- Put all fit and label logic in pure functions under `lib/core/utils/`, so
  widget tests only check the wiring.
- Delete the context header and strip outright. Don't hide them behind a
  flag.
- Keep thread opening, the threads sheet, model sheet behaviour, the
  artifact sandbox and the preview gating exactly as they are.

**Non-Goals:**
- No gateway or wire changes and no new capability keys. The picker uses
  roster data the binding already has.
- No change to marks on Home or in Chats. The connection treatment applies
  only to the chat app bar's mark.
- No change to download cards for artifacts that are neither HTML nor
  raster images (PDF, SVG, archives and so on).
- No new colour tokens, no hard-coded colours and no new dependencies.
  Connection colours come from existing theme roles (D5).
- No change to the threads sheet's content, the thread view, or thread
  cards in the transcript.
- No new type sizes. The text change swaps two existing M3 roles.

## Decisions

### D1. Pure helpers in `lib/core/utils/chat_header.dart`

These are pure functions with no `BuildContext`. Width inputs are
pre-measured doubles, so the fit ladders are unit-testable without a
widget.

- `enum HeaderConnection { normal, reconnecting, disconnected }` and
  `HeaderConnection headerConnectionOf(ChatConnectionStatus)`:
  - `connected` and `connecting` → `normal` (see D9);
  - `reconnecting` → `reconnecting`;
  - `offline` → `disconnected`.
- `ThreadCounts threadCountsOf(Iterable<AgentThreadState>)` returns
  `total`, `needYou` (count of `needsYou`) and `failed` (count of `failed`).
  `stopped` and `queued` count only toward `total`.
- `TitleLine composeTitleLine({chatName, project, connection})` returns
  `name` plus an optional trailing segment of kind
  `project | reconnecting | disconnected`. When project is null or blank
  and the connection is normal, there is no trailing segment.
- `TitleLineFit fitTitleLine({available, nameWidth, sepWidth, trailingWidth,
  trailingIsStatus, minProjectWidth = 56})` returns `showTrailing`,
  `trailingMaxWidth` and `nameMaxWidth`. The rules:
  - A status word always gets its full width, and the name gets the rest.
  - A project gets what remains after the name, down to
    `minProjectWidth`. Below that, the project and its separator are
    hidden, and the name gets everything.
  The 56px threshold is the mock's (`pj.offsetWidth < 56`).
- `List<ThreadSummarySegment> threadSummarySegments(ThreadCounts)` returns
  `[threads(n), needYou(m)?, failed(o)?]`, keeping only non-zero optional
  segments, in that order.
- `ThreadLineFit fitThreadLine({available, iconWidth, segmentWidths,
  sepWidth, caretWidth})` returns `showCaret` and
  `rows: List<List<int>>`. It tries three levels in order:
  - all segments on one row with the caret;
  - one row without the caret;
  - a greedy wrap between segments.
  A separator is emitted only between segments in the same row. Segments
  are never truncated or dropped.
- `String titleBlockSemanticsLabel(TitleSemanticsStrings s, {chatName,
  project, connection, counts})` builds the label from injected localized
  strings, so tests can pass `AppLocalizationsEn()`.
- `(Color, Color)? connectionMarkColors(HeaderConnection, ColorScheme,
  HermesTokens)` maps the connection to the mark's fill and glyph from
  existing theme roles only (D5).

*Alternative:* do the fitting with `Wrap` and `Flexible` only. Rejected:
`Wrap` cannot drop the caret before wrapping or hide a separator at a
break. Nesting `Flexible` cannot express "hide the project below 56px".
And neither can be unit-tested.

### D2. `ChatTitleBlock` widget (`lib/core/widgets/chat_title_block.dart`)

A `StatelessWidget` with no state of its own.

- **Inputs:** `chatName`, `project`, `connection` (`HeaderConnection`),
  `counts` (`ThreadCounts?`; null means no line 2), `onTap` (null when
  there are no threads) and `expanded` (rotates the caret while the picker
  is open).
- **Measuring:** `LayoutBuilder` + `TextPainter` measure the segments with
  the resolved styles (honouring `MediaQuery.textScalerOf`) and feed the D1
  fit functions.
- **Line 1:** `titleMedium` w600 for the name and `labelLarge` w500
  `onSurfaceVariant` for the project. The status word is `labelLarge` w600
  in `tokens.warning` (Reconnecting) or `tokens.danger` (Disconnected; this
  is `colorScheme.error`) (D5). The separator is in `outlineVariant`.
- **Line 2:** `bodySmall` w500 `onSurfaceVariant`. A 16dp `Icons.hub_outlined`
  sits in `colorScheme.primary` (the icon the Coordinator label already
  uses). "need you" is in `tokens.warning` w600 and "failed" in
  `tokens.danger` w600. The caret is `Icons.arrow_drop_down` and turns
  180° when `expanded`. *Superseded for line 2 by "Thread-status counters
  revision" below (you.40): the hub icon and worded counts are gone.*
- **Tap target and semantics:** the block is a single `InkWell`
  (`HermesRadius.md` shape, `minHeight: 52`, which is at least 48). It is
  wrapped in one `Semantics(container, button: onTap != null, label:
  titleBlockSemanticsLabel(...), excludeSemantics: true, onTap)`.
- **Busy semantics:** the busy status that rode the mark
  (`chat_screen.dart:5557-5563`) stays on the mark.
- **App bar height:** the screen sets `AppBar.toolbarHeight` from the fit
  result: 64dp for one or two text lines, growing by one line-2 height for
  each wrapped row. A wrap therefore never clips.

*Alternative:* keep the `Stack` + `Positioned.fill` `TextButton`
pattern. Rejected: it makes a second semantics node, and the block's label
now has to carry the connection and thread counts.

### D3. Connection treatment on the mark

- **`ShapeMark` gains two optional parameters:**
  - `colors: (Color fill, Color ink)?`, which overrides
    `MarkStyle.colors`;
  - `motion: MarkMotion { none, morph, pulse }`. The existing `busy` maps
    to `morph`. `pulse` is a new `_PulsingShapeMark`: the static shape with
    an opacity loop from 1.0 to 0.55 to 1.0 over 1.6s.
- **`ChatMark`** passes them through.
- **The screen decides the treatment:**
  - `disconnected` → `colors: (tokens.danger, colorScheme.onError)`
    (`tokens.danger` is `colorScheme.error`), `motion: none`. This also
    applies while `_streaming`, per the chat-icons precedence.
  - `reconnecting` → `colors: (tokens.warning, colorScheme.surface)`.
    `motion` is `morph`, or `pulse` when
    `MediaQuery.disableAnimationsOf(context)` is true.
  - `normal` → today's behaviour (`busy` → `morph`).
- **Busy morph under reduced motion:** it is unchanged and keeps morphing.
  Changing it is out of scope.
- **Lists:** marks on Home and in Chats never receive the override.

*Alternative:* a connection dot on the mark's corner (like `badge`).
Rejected by the user in v3/v4. The approved design moves the state onto the
mark itself.

### D4. Thread picker (`lib/core/widgets/thread_picker.dart`)

- **Entry point:** `Future<void> showThreadPicker(BuildContext context,
  {required AgentThreadsController controller, required double top,
  required String connectionLabel, required ValueChanged<AgentThread>
  onOpenThread, required VoidCallback onManage})`. It pushes a `PopupRoute`
  with:
  - `barrierColor` set to `scheme.scrim` at 0.32 alpha and
    `barrierDismissible: true`;
  - `semanticsLabel` = `l10n.threads_title`.
- **Surface:** the menu is a `Material` (`surfaceContainerHigh`, radius 28,
  elevation 3). It is inset 8dp left and right, and its top sits at the app
  bar's bottom edge, read from a `GlobalKey` on the `AppBar` render box.
- **Entry motion:** fade + `scaleY` from 0.96 to 1 with
  `Curves.easeOutCubic` / emphasized-decelerate over 280ms. Under reduced
  motion it is an instant fade.
- **List:** a `ListenableBuilder` on `controller` rebuilds it live. It is a
  scrollable list capped at 60% of screen height. Rows are at least 60dp
  tall and are keyed `thread-picker-row-<id>`. Each row has:
  - leading `ThreadStateIcon(size: 20)`;
  - title `threadGoalLabel`;
  - subtitle `threadMetaLine(now: controller.now)`, which is already
    "Needs you · 7 tools · 2m 4s";
  - a trailing `Icons.chevron_right`.
  Tapping a row pops the route, then calls `onOpenThread`.
- **Footer:** a divider, then
  `"<used> of <limit> slots · <connectionLabel>"`. The slot part is
  omitted when `slotsInUse`/`slotLimit` is null. Next to it is a `TextButton`
  keyed `thread-picker-manage` (`l10n.thread_picker_manage` = "Manage").
  It pops the route and calls `onManage`, which is `showThreadsSheet`.
  `controller.refreshStatus()` runs when the picker opens, as the sheet
  already does.
- **Binding API:** `ChatThreadsBinding` drops `buildStrip` and
  `buildAppBarLabel`, and gains:
  - `ThreadCounts? headerCounts` (null unless `showsThreads &&
    threads.hasThreads`);
  - `Future<void> openPicker(BuildContext, {required double top, required
    String connectionLabel})`, which wires `openThread` and
    `showThreadsSheet`.

*Alternatives:*
- `PopupMenuButton`: no scrim, a 280dp width cap, and fixed item metrics.
- `MenuAnchor`: no scrim, and awkward full-width placement.
- A bottom sheet: the mock anchors the menu under the header.
All three were rejected.

### D5. Connection colours: existing theme roles only (settled)

The user chose no custom red. `HermesTokens` gains no tokens, and
`pubspec.yaml`/`pubspec.lock` do not change. The mock is a visual reference
for layout and behaviour; its hex values are not requirements.

| Use | Colour |
|---|---|
| Line-1 `Reconnecting`, line-2 `need you` | `tokens.warning` |
| Line-1 `Disconnected`, line-2 `failed` | `tokens.danger` (= `colorScheme.error`) |
| Disconnected mark fill / glyph | `tokens.danger` / `colorScheme.onError` |
| Reconnecting mark fill / glyph | `tokens.warning` / `colorScheme.surface` |

- **Why `onError`:** it is the scheme's own on-colour for `error`, so the
  mark letter contrasts in both brightnesses (light: white on a dark red;
  dark: a dark red on the pale red).
- **Why `surface` on warning:** there is no `onWarning` role and the user
  ruled out adding one. `_statusBase` picks a light amber for dark themes
  and a dark amber for light themes, so the scheme's `surface` (dark in
  dark, near-white in light) is the contrasting existing role in both. On
  the baseline seeds that is about 11:1 (dark) and 5:1 (light) by the
  sRGB contrast formula. Task 1.3 checks it in a unit test.
- **Pure mapping:** `connectionMarkColors(HeaderConnection, ColorScheme,
  HermesTokens) → (Color fill, Color ink)?` goes in
  `lib/core/utils/chat_header.dart` (D1). It returns null for `normal`, so
  `MarkStyle.colors` applies as today.

*Alternatives:*
- New `dangerText`/`dangerFill`/`onDangerFill`/`onWarning` tokens derived
  from tonal palettes, with a `material_color_utilities` dependency.
  Rejected by the user: no custom red, use the theme's colours.
- A white glyph on the disconnected fill. Rejected: in dark themes
  `error` is pale, so white would not contrast. `onError` is the paired
  role.

### D6. Composer pill and the model sheet

- Remove the app-bar model entry point (`chat-model-chip`) along with the
  `model_scope_label` subtitle and its inline loading indicator.
- The composer pill already shows `model · effort` and already uses the
  same `modelBlocked` predicate (`chat_screen.dart:5880-5908`, which
  includes `_pendingReattachResync`).
- When the effort is unknown (`_sessionReasoningEffort == null`), the pill
  keeps showing the model alone. That is today's behaviour, and the removed
  header used to show the raw string "default" there.
- The model-change progress that the subtitle used to show is shown by the
  pill being disabled. No new indicator is added.
- **Settled:** the removed header's "default" effort chip is not replaced.
  When the chat has no effort override, the effective effort is visible in
  the model sheet only. The user kept this default.

### D7. Chromeless HTML preview and image cards

Both inline renderings, the HTML preview and the raster image, drop the
card frame (filename header, border, download row) and sit in the
transcript as a rounded surface clipped with
`ClipRRect(borderRadius: BorderRadius.circular(HermesRadius.xl))` (24dp,
the Material 3 Expressive extra-large corner). The HTML preview's current
literal `BorderRadius.circular(8)` is replaced with the token too. Each
surface has one floating expand button, and filename, download and share
move to the fullscreen top bar and a long-press menu.

**Shared pieces:**
- **Expand button:** a `Stack` overlays a `Positioned(top: 8, right: 8)`
  40dp `IconButton.filledTonal`, keyed `media-card-maximize`, with the
  tooltip `media_card_maximize` and `Icons.fullscreen`. One per card.
- **Long-press menu:** `onLongPress` opens a `showModalBottomSheet` with
  the filename as its title and two actions, `media-card-menu-download`
  and `media-card-menu-share`. The same actions are exposed as
  `Semantics(customSemanticsActions: {download, share})` on the surface.
- **Fullscreen top bar:** one private `_FullscreenTopBar` widget is used
  by both `_showFullscreenPreview` (HTML) and `_showImagePreview` (image),
  over the black canvas. It holds:
  - close (`media-card-close-preview`; the image viewer's close button,
    unkeyed today, gains this key and keeps its tooltip);
  - the filename (ellipsized, white);
  - download (`media-card-fullscreen-download`);
  - share (`media-card-open-external`, key kept; tooltip becomes
    `media_card_share`).
- **Actions:** download and share both call the existing `_saveAndShare`
  with the existing MIME mapping (`text/html`, `image/png`, `image/jpeg`
  and so on). Today's card wires its buttons to that flow too (there is no
  separate save-to-device path), so behaviour stays the same (D14).

**HTML preview** (when `_showPreview && _bytes != null`):
- `MediaArtifactCard.build` returns the chromeless tree: no outer border
  container, no "Live preview" header row, no `ListTile`. The rounded clip
  holds the same `ConstrainedBox(minHeight: 240)` + `AspectRatio(16/11)`
  preview, keyed `media-card-preview-<path>`.
- **Platform view gestures:** the WebView platform view takes its own
  gestures, so the long-press is detected on the card padding/frame, with
  the semantics actions as a fallback. The apply phase verifies on device
  that a long-press inside the WebView region reaches the handler (see
  Risks).

**Image** (when `_isImage && _bytes != null`):
- The chromeless tree is the rounded clip around the existing
  `Image.memory(_bytes!, fit: BoxFit.cover, cacheWidth: 1080)`, keyed
  `media-card-image-<path>`, with the expand button over its top-right
  corner. The image fills the bubble width at its own aspect ratio, as
  today.
- A tap on the image still opens `_showImagePreview` (today's
  `InkWell.onTap`), and the expand button opens the same viewer. The
  long-press menu works on the whole image (no platform view).
- The viewer keeps its `InteractiveViewer(maxScale: 8)` and gains the
  shared top bar.

**Unchanged:**
- Gating: images still auto-download only when `allowPreview` is true
  (final message). On a streaming message nothing downloads and the
  bordered card with "Tap to download" shows, as today. HTML still mounts
  only through `isPreviewableHtmlRef` + `shouldMountPreview` (final, at
  most `kMaxPreviewBytes`).
- Decode bound: `cacheWidth: 1080` on the inline image. The image path has
  no byte cap today, and this change adds none.
- Fallback: until bytes arrive (downloading, failed, streaming), and for
  every artifact that is neither HTML nor a raster image (PDF, SVG and so
  on), the existing bordered card renders as it does today, including
  `media-card-download-<path>`.
- `didUpdateWidget` re-download rules, `_downloadGeneration`, `allowPreview`
  and the `previewBuilder` test seam.

### D8. Surface card caption

In the ready state (`_ => (Icons.bolt_outlined, …, surface_status_ready)`),
`SurfaceCard` renders no `_StatusLine`, so no `surface-card-status` widget
exists. Streaming, waiting, answered, closed and notice lines keep their
keys. If no other caller uses the `surface_status_ready` string, delete it
from `app_en.arb`. Grep the code and the inspector before deleting.

### D9. `connecting` renders as normal (settled)

`ChatConnectionStatus.connecting` happens on first open (`_loading` with no
desktop gateway, or `DesktopConnectionState.connecting`). The mock defines
only connected, reconnecting and disconnected. Showing "Reconnecting" on
every chat open would be wrong, so `connecting` maps to `normal`: the
initial connect shows the normal header (chat name • project, normal mark)
and never `Reconnecting`, however long it takes. The user agreed. A
`chat-header` scenario and a widget test (task 3.1) cover it. The enum
moves from the deleted `chat_context_header.dart` to
`lib/core/models/chat_connection_status.dart`. The `label` field is dropped
if nothing else reads it.

### D10. Retired and migrated test keys

| Key / widget | Fate | Tests to update |
|---|---|---|
| `chat-model-chip` (app-bar `TextButton`) | Retired. The model entry point is `composer-model-pill` only | `test/chat_reattach_resync_test.dart:810` (assert the pill is disabled: Semantics `enabled: false` / `InkWell.onTap == null`); `test/chat_composer_test.dart:261` stays valid |
| `ChatContextHeader` widget | Deleted | `test/chat_context_header_test.dart` (delete, replaced by helper tests); `test/chat_surfaces_reopen_test.dart:176-178` (read `ChatTitleBlock.connection` instead); `test/goldens/threads_golden_test.dart` |
| `chat-coordinator-label` | Retired | `test/chat_coordinator_mode_test.dart` (assert absent; keep the menu-checked assertion) |
| `threads-strip`, `threads-strip-all`, `threads-strip-paused`, `thread-chip-<id>`, `ThreadsStrip` | Retired | `test/threads_strip_test.dart` (delete); `test/chat_threads_test.dart` (≈19 refs → `chat-title-block` / `thread-picker-row-<id>` / `thread-picker-manage`); `test/chat_thread_notifications_test.dart`; `test/goldens/threads_golden_test.dart` |
| `media-card-maximize` | Kept (now the floating expand button on HTML previews), and added to chromeless image cards | `test/media_artifact_card_test.dart` (update the position/ancestor assumptions) |
| `media-card-open-external` | Kept, moved to the fullscreen top bar (HTML and image viewers) | `test/media_artifact_card_test.dart` |
| `media-card-close-preview` | Kept on the HTML viewer; added to the image viewer's close button | `test/media_artifact_card_test.dart` |
| `media-card-download-<path>` | Kept for non-HTML, non-image cards and for HTML/image cards whose bytes or preview are not shown yet | `test/media_tags_test.dart` (PDF; unchanged); `test/media_artifact_card_test.dart` image group (no longer present once the image renders) |
| `surface-card-status` in the ready state | Absent | `test/surface_card_test.dart`, `test/surface_streaming_test.dart` ("Interactive card" → `findsNothing`) |
| New | `chat-title-block`, `chat-title-name`, `chat-title-project`, `chat-title-status`, `chat-thread-summary`, `chat-thread-summary-caret`, `thread-picker`, `thread-picker-row-<id>`, `thread-picker-footer`, `thread-picker-manage`, `media-card-preview-<path>`, `media-card-image-<path>`, `media-card-menu-download`, `media-card-menu-share`, `media-card-fullscreen-download` | — |

### D11. Spec sequencing with in-flight changes

`openspec validate` passes, but it reports (INFO) that archive would refuse
the `agent-threads`, `chat-artifacts` and `coordinator-mode` deltas until
their main specs exist. Archive order:

1. `inline-html-artifact-preview`: only 4.3, on-device QA, is open.
2. `fullscreen-artifact-canvas`: 4.3/4.4 device and release are open.
3. `coordinator-threads`: 6 tasks open. Its open task text refers to the
   strip. When it archives, the strip requirement lands and this change
   then REMOVES it.
4. `generative-ui-and-interactive-artifacts`: its
   `native-surface-catalog` delta here is ADDED-only, so order does not
   matter.
5. This change.

**Settled:** wait for those changes to archive in this order; do not fold
these deltas into them. The user kept this default. The beads epic for
this change records the same order.

### D12. Transcript text roles

In `MessageBubble._messageStyleSheet`:
- `p` switches from `bodyMedium` to `bodyLarge`, for both the user and
  the assistant branch.
- `em` and `strong` also switch to `bodyLarge`. They are the paragraph's
  inline variants. Left on `bodyMedium`, they would set an explicit 14sp
  inside a 16sp paragraph and render emphasized words smaller than the
  text around them.
- **Settled:** bold and italic follow the paragraph sizing (the user
  confirmed). "Unchanged markdown styles" means only h1–h3, `code`, `a`
  and `blockquote`; `p`, `em` and `strong` all move to `bodyLarge`.
- h1–h3, `code`, `a` and `blockquote` are unchanged.

### D13. Paused shows only in the Manage sheet (settled)

The strip's "Paused" chip is retired with the strip. Paused new threads
show only in the threads sheet reached from the picker's Manage, which
already says so. The title block (lines 1 and 2) and the picker footer
(`N of M slots · <connection>`) never show it. The user kept this default.

### D14. Download and Share stay two entries on one flow (settled)

The long-press menu and the fullscreen top bar each offer Download and
Share as separate entries, as approved in the mock. Both call
`_saveAndShare`, which opens the system share sheet (from which the user
can also save to Files). There is no separate save-to-device path, and
none is added here. The user kept this default.

In `ActivityRow` (`activity_row.dart:274`), the label switches from
`bodyLarge` to `bodyMedium`. The 48dp row height, the 20dp icon and the
spacing are unchanged. `ThreadScreen` inherits the change through
`MessageBubble`. Thread report and message cards (`thread_cards.dart:189`,
`323`) use `bodyMedium` for their own summary text. They are not message
bubbles and are left alone.

## Architecture

```
ChatScreen._buildChat
 ├─ AppBar(key: _appBarKey, toolbarHeight: fit-derived, bottom: none)
 │   └─ Row
 │       ├─ ChatMark(colors/motion ← headerConnectionOf(_chatConnectionStatus), busy)
 │       └─ ChatTitleBlock(chatName, project, connection,
 │             counts: _threads.headerCounts,          ← ListenableBuilder(threads)
 │             onTap: counts==null ? null : () => _threads.openPicker(top: appBarBottom))
 │                 └─ lib/core/utils/chat_header.dart (compose/fit/semantics, pure)
 ├─ body: Column(notifications, legacy notice, transcript Stack + floating ChatComposer)
 │                                   (no ThreadsStrip)      └─ model pill → ChatModelSheet
 └─ showThreadPicker (PopupRoute, scrim)
       ├─ row tap → ChatThreadsBinding.openThread → ThreadScreen.open
       └─ Manage  → showThreadsSheet (Pause new threads / Stop all)
```

## Security considerations

- The HTML preview sandbox is unchanged. File and content access stay off,
  there is no JavaScript interface, every top-level navigation is blocked,
  the CSP is injected, and the HTML loads via `loadHtmlString`. Only the
  Flutter chrome around the WebView changes. The fullscreen top bar is
  Flutter UI above the platform view, not page content.
- Download and share keep the existing `_saveAndShare` path, which
  re-downloads through the gateway `fs/download`, never from local disk.
  Chromeless image cards use the same path; no new file access.
- The thread picker shows only goals and metadata already shown by the
  strip and the sheet. No new data leaves the device.

## Risks / Trade-offs

- [A long-press inside the WebView may be consumed by the platform view] →
  Detect it on the card frame/padding too, add semantics custom actions,
  and keep download and share in the fullscreen bar. Verify on device. If
  the frame-only long-press is too small, add a transparent `Listener`
  with `HitTestBehavior.translucent` and a delayed long-press recognizer.
- [Measuring with `TextPainter` costs per build] → The app bar rebuilds
  rarely. Cache by (text, style, scale), or measure only inside
  `LayoutBuilder`.
- [Toolbar height changes when line 2 wraps make the transcript jump] →
  It wraps only on very narrow or large-text layouts. Height changes go
  through the existing end-alignment (`_startEndAlignment`) when
  `_stickToEnd`.
- [Coordinator mode on with no threads yet leaves no app-bar hint] →
  Accepted by decision 4. The menu item still shows the checked state.
- [Removing the "default" effort chip hides the effective effort when the
  chat has no override] → Accepted, since the sheet shows it (settled in
  D6).
- [Golden churn across many groups hides real regressions] → Regenerate
  one group at a time and eyeball the chat, threads and surfaces diffs
  against the mock before committing.

## Migration Plan

App-only, with no persisted data or wire changes. Rolling back means
reverting the commit. Retired widgets are deleted, not flagged, so nothing
needs cleanup later.

## Testing

See tasks.md. In summary:
- unit tests for every D1 helper;
- widget tests for the title block across the 3 connection states × 2
  thread states (threads / no threads) × the need/failed count variants;
- mark rendering with fixed-frame `settle()`, never `pumpAndSettle`, while
  reconnecting or busy;
- picker open, row tap, Manage, and scrim dismiss;
- the composer pill effort label;
- the chromeless HTML and image matrix: rounded clip, expand, long-press
  download/share, fullscreen top bar, and streaming vs final gating;
- the connection colour mapping against existing theme roles;
- the resolved font sizes for a message paragraph and an activity row;
- golden regeneration, `flutter analyze` and the full `flutter test`.

## Open Questions

None. The user answered every earlier question; each answer is recorded as
a settled decision:
- bold/italic follow the paragraph size → D12;
- no custom red, theme colours only → D5;
- paused only in the Manage sheet → D13;
- first connect shows the normal header → D9;
- image cards go chromeless too → D7;
- Download and Share stay two entries → D14;
- the "default" effort chip is not replaced → D6;
- archive order rather than in-place edits → D11.

## v7 revision: project on the second row

Shipped in `2.1.31-you.33` (bead `hmy-0kg`) from
`assets/chat-header-mock-v7.html`. It changes only the line layout; the
mark treatment, colours, picker and tap rules above are unchanged.

- **Line 1:** the chat name alone, so long titles get the whole row. While
  degraded it reads `<chat name> • Reconnecting|Disconnected`; the status
  word never truncates and the name ellipsizes (`fitTitleLine` with
  `statusWidth`).
- **Line 2 (always shown):** the project, or `Unassigned` (existing
  `unassigned` l10n key) when the chat has none, in the line-2 style. With
  threads it continues `• [hub icon] N threads • M need you • O failed ▾`.
  Without threads it is the project alone: no icon, no caret, no tap.
- **Fit order (`fitSummaryLine`):** drop the caret first, then the project
  (it ellipsizes down to `min(72, its width)`, as in the mock, before
  hiding together with its separator), then wrap the thread segments (`fitThreadLine`). Counts
  never truncate. Without threads the project ellipsizes and stays.
- **Keys:** `chat-title-project` (real project) or `chat-title-unassigned`
  on line two; `chat-title-line-two` wraps line two, and
  `chat-thread-summary` wraps it only when the chat has threads.
- **Semantics:** chat name, the status word when degraded, then
  `Project <name>` or `Unassigned`, then the thread counts and
  `Show threads`.

### you.34 follow-up: folder icon, no project separator

Requested directly by the user after you.33 shipped:

- A Material `Icons.folder_outlined` (16dp, `onSurfaceVariant`, 4dp gap,
  key `chat-title-project-icon`) leads the project label on line two, for
  `Unassigned` too. It hides together with the project in the fit ladder.
- No `•` between the project and the threads icon: a plain 12dp gap
  (`ChatTitleBlock.projectGroupGap`) separates the two groups. `•` still
  joins the thread counts. `fitSummaryLine` takes `projectIconWidth` and
  `projectGap` so both widths count toward the fit.

## Thread-status counters revision (you.40, bead `hmy-a5r`)

Approved mock: `assets/thread-status-header-v3.html` (copied verbatim). It
replaces only the thread part of line 2; line 1, the folder + project
group, the 12dp project gap, the caret, the single title tap target, the
thread picker and the chat mark's connection/busy treatment are unchanged.

- **Counters, in order:** Working (`CircularProgressIndicator`, stroke 2,
  `colorScheme.primary` — the running arc of the thread rows), Needs you
  (`Icons.help_outline`, `tokens.warning`), Failed (`Icons.error_outline`,
  `tokens.danger`), Finished (`Icons.check_circle_outline`,
  `tokens.success`; native `done` only). Glyphs are 16dp, then a 2dp gap and
  the count in `bodySmall` w600 `colorScheme.onSurface` with tabular
  figures; counters are 6dp apart. Zero counters are omitted. No words,
  `•`, slash/denominator, total or paused counter; no new state, colour
  token, glyph source or dependency; no gateway capability change.
- **Model:** `ThreadCounts` gains `running` and `done` (all optional but
  `total`); `threadCountsOf` puts each state in at most one counter, and
  queued/stopped count only toward `total`. `ThreadSummaryKind` is now
  `working, needsYou, failed, finished`; `threadSummarySegments` yields
  only non-zero counters in that order.
- **Caret-only:** when `total > 0` but no counter is visible (queued or
  stopped threads only), line 2 is `[folder] project ▾` and the block stays
  tappable; `fitSummaryLine(caretOnly: true)` keeps the caret and fits the
  project before it. An empty roster keeps line 2 as the project alone
  with no tap (unchanged).
- **Fit:** each segment passed to `fitSummaryLine` is one whole counter
  (glyph + gap + measured count); the ladder is unchanged (caret, then
  project, then wrap) but wraps only between whole counters, each built as
  one `Row`, so a glyph never parts from its count and counts never
  truncate. Covered at 320dp (3/1/1/5 and finished-only 10) and at 1.3x
  and 2.0x text.
- **Motion:** the Working arc spins (indeterminate); under
  `MediaQuery.disableAnimations` it is a still `value: 0.75` arc. The chat
  mark's existing busy-while-a-thread-runs morph (`hmy-km0`,
  `openspec/specs/chat-icons`) is untouched — nothing new moves onto it.
- **Semantics:** one node; the label lists `N working`, `N needs you`,
  `N failed`, `N finished` (`need you` above one; new `app_en.arb` keys `chat_header_working`,
  `chat_header_needs_you`, `chat_header_finished`; `chat_header_failed`
  kept; the unused `chat_header_threads_count`/`chat_header_need_you`
  removed) in visual order, then `Show threads`. Counters add no nodes or
  targets of their own.
- **Keys:** `chat-thread-counter-<working|needs-you|failed|finished>` with
  `-icon` and `-count` children; `chat-thread-counter-working-spinner` /
  `-static` on the arc.

