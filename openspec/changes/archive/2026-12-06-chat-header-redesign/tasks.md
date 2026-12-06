# Tasks

Branch: `feat/chat-header-redesign`. Beads: epic `hmy-7va`; section N is
`hmy-7va.N`, each blocked by the previous section. Visual source of truth:
`assets/chat-header-mock-v6.html` (layout and behaviour only; colours come
from the theme). Settled decisions (design.md; no open questions remain):
- no custom colours: connection states use `tokens.warning`,
  `tokens.danger` (= `colorScheme.error`), `colorScheme.onError` and
  `colorScheme.surface`; no new tokens, no `pubspec.yaml` change (D5);
- image artifact cards go chromeless like HTML previews (D7);
- `connecting` (first connect) renders the normal header, never
  `Reconnecting` (D9);
- archive order: in-flight changes first (D11);
- `em`/`strong` follow `p` to `bodyLarge` (D12);
- paused shows only in the Manage sheet (D13);
- download and share are two entries on one flow (D14).

Never run
`dart format test` on the whole directory. Format only the files you edit.
Tests that render a busy or reconnecting mark use `settle()` from
`test/support/animation_settle.dart`, never `pumpAndSettle`.

## 1. Pure header helpers, colour mapping and l10n

- [x] 1.1 Move `ChatConnectionStatus` from `lib/core/widgets/chat_context_header.dart` to `lib/core/models/chat_connection_status.dart` and update its imports in `chat_screen.dart` and tests. Verify with `flutter analyze` (no new issues).
- [x] 1.2 Create `lib/core/utils/chat_header.dart` with `HeaderConnection`, `headerConnectionOf`, `ThreadCounts`/`threadCountsOf`, `composeTitleLine`, `fitTitleLine` (`minProjectWidth` 56), `threadSummarySegments`, `fitThreadLine` (caret first, then wrap, no edge separators) and `titleBlockSemanticsLabel` (strings injected), per design D1. Verify with the new `test/chat_header_test.dart`, which must cover all of the following, then run `flutter test test/chat_header_test.dart`:
  - the `connecting`→normal mapping;
  - stopped and queued threads counting toward total only;
  - an unassigned chat having no separator;
  - the status word never shrinking;
  - the project hiding below 56px;
  - the caret dropping before a wrap;
  - wrap rows with no leading or trailing separator;
  - counts that are never dropped;
  - singular and plural labels, using `AppLocalizationsEn()`.
- [x] 1.3 Add `connectionMarkColors(HeaderConnection, ColorScheme, HermesTokens)` to `lib/core/utils/chat_header.dart` (design D5): `disconnected` → (`tokens.danger`, `scheme.onError`), `reconnecting` → (`tokens.warning`, `scheme.surface`), `normal` → null. Add no `HermesTokens` fields and no dependency. Verify with unit tests in `test/chat_header_test.dart`, for `hermesColorScheme(Brightness.light)` and `(Brightness.dark)` with `HermesTokens.fromScheme`:
  - each returned colour is identical to the named existing theme role;
  - `normal` returns null;
  - fill vs glyph contrast is at least 4.5:1 for both pairs in both brightnesses (if the warning/surface pair misses 4.5:1 on a seed, stop and report it rather than adding a token).
  Also verify `git diff --stat lib/core/theme pubspec.yaml pubspec.lock` shows no changes, and that the no-hardcoded-colors check stays green (`flutter test test/hardcoded_colors_lint_test.dart`).
- [x] 1.4 Add the l10n keys to `lib/l10n/app_en.arb` and run `flutter gen-l10n`. Verify `flutter analyze` is clean and the keys appear in `app_localizations_en.dart`. The keys:
  - `chat_header_threads_count` (plural: "1 thread" / "{count} threads");
  - `chat_header_need_you` ("{count} need you");
  - `chat_header_failed` ("{count} failed");
  - `chat_connection_reconnecting` ("Reconnecting") and `chat_connection_disconnected` ("Disconnected");
  - `chat_title_project` ("Project {name}");
  - `chat_title_show_threads` ("Show threads");
  - `thread_picker_manage` ("Manage");
  - `thread_picker_slots` ("{used} of {limit} slots");
  - `media_card_share` ("Share").

## 2. Mark connection treatment

- [x] 2.1 Add `colors` and `motion` (`none | morph | pulse`) to `ShapeMark`, plus a `_PulsingShapeMark` (an opacity loop from 1.0 to 0.55 over 1.6s), and pass both through `ChatMark` (design D3). `busy` maps to `morph`, and the idle path stays pixel-identical. Verify with `test/shape_mark_test.dart`:
  - an override fill is painted;
  - `pulse` builds a `FadeTransition`/opacity animation and no morph painter;
  - idle with no override matches the existing goldens (`flutter test test/goldens/expressive_golden_test.dart`, unchanged).
- [x] 2.2 In `_buildAppBarTitle`, choose the mark treatment from `headerConnectionOf(_chatConnectionStatus)`:
  - disconnected: `connectionMarkColors` → `tokens.danger`/`colorScheme.onError`, static, even while streaming;
  - reconnecting: `tokens.warning`/`colorScheme.surface`, morph, or pulse when `MediaQuery.disableAnimationsOf`;
  - normal: today's busy behaviour.
  Keep the busy turn-status semantics wrapper. Verify with a widget test (`test/chat_header_mark_test.dart`, run with fixed-frame `settle()`) covering:
  - connected: the normal fill, static;
  - connecting (first connect): the normal fill, identical to connected;
  - reconnecting: the `tokens.warning` fill and a running animation, and with `disableAnimations: true` a pulse and no morph;
  - disconnected: the `colorScheme.error` fill and `colorScheme.onError` glyph, static, with `_streaming` true;
  - a Home or Chats list mark for the same chat keeping its normal fill.

## 3. Title block

- [x] 3.1 Build `lib/core/widgets/chat_title_block.dart` (design D2):
  - `LayoutBuilder` + `TextPainter` measuring with the text scaler;
  - line 1 and line 2 styles and colours as in D2, with the threads icon always `colorScheme.primary`;
  - one `InkWell` (min height 52) and one `Semantics` node;
  - `onTap` null and no caret when `counts == null`;
  - keys: `chat-title-block`, `chat-title-name`, `chat-title-project`, `chat-title-status`, `chat-thread-summary`, `chat-thread-summary-caret`.

  Verify with a widget-test matrix in `test/chat_title_block_test.dart`: {connected, reconnecting, disconnected} × {no threads, threads with 0 need/0 failed, 1 need/0 failed, 0 need/2 failed, 1 need/1 failed}. Each case asserts:
  - the line 1 text, with project vs status word;
  - the status word colour (`tokens.warning` or `tokens.danger`), and the "failed" segment colour `tokens.danger`;
  - line 2 present or absent, with segment text and colours;
  - the threads icon colour equal to primary in all three connection states;
  - the caret presence;
  - the semantics label content and `button` flag;
  - that a tap with no threads does nothing.

  Add a screen-level case (in the 3.3 test file) for the first connect: with `_chatConnectionStatus` = `connecting` and a project set, `chat-title-project` shows the project, `chat-title-status` is absent and no "Reconnecting" text exists.
- [x] 3.2 Add narrow-width and 1.3×-text widget cases to `test/chat_title_block_test.dart`. Verify with `flutter test test/chat_title_block_test.dart`, asserting that:
  - at 280dp a long project ellipsizes and then hides with its separator before the name truncates;
  - "Disconnected" is never ellipsized;
  - line 2 drops the caret first, then wraps, with no `•` at a row edge;
  - the app bar is tall enough that nothing overflows (no `RenderFlex` overflow).
- [x] 3.3 Wire `ChatTitleBlock` into `_buildAppBarTitle`, wrapped in `ListenableBuilder(threads)`. Then:
  - remove the `model_scope_label` subtitle, its loading indicator and the `chat-model-chip` `TextButton`;
  - set the `AppBar` key and `toolbarHeight` from the fit result;
  - delete the AppBar `bottom` (`ChatContextHeader`);
  - remove `_threads.buildStrip` from the body column.

  Verify with an updated chat-screen widget test (in `test/chat_threads_test.dart` or a new `test/chat_header_screen_test.dart`) asserting:
  - no `ChatContextHeader`, `ThreadsStrip` or `chat-model-chip` in the tree;
  - the transcript top equals the app bar bottom;
  - tapping `chat-title-block` does not open `ChatModelSheet`;
  - `flutter analyze` is clean.
- [x] 3.4 Delete `lib/core/widgets/chat_context_header.dart` and `test/chat_context_header_test.dart`. Then:
  - migrate `test/chat_surfaces_reopen_test.dart:176-178` to read `ChatTitleBlock.connection` (or the mapped `HeaderConnection`);
  - migrate `test/chat_reattach_resync_test.dart:810` to assert the composer pill is disabled during resync (Semantics `enabled == false` or the pill `InkWell.onTap == null`).

  Verify with `flutter test test/chat_surfaces_reopen_test.dart test/chat_reattach_resync_test.dart`.

## 4. Thread picker

- [x] 4.1 Build `lib/core/widgets/thread_picker.dart` (design D4) with `showThreadPicker`:
  - a `PopupRoute` with a scrim, a 28dp `surfaceContainerHigh` surface inset 8dp and anchored at the app bar bottom;
  - an emphasized enter motion, which is an instant fade under reduced motion;
  - live rows (`ThreadStateIcon`, `threadGoalLabel`, `threadMetaLine`, chevron, key `thread-picker-row-<id>`);
  - the footer `thread-picker-footer` ("<used> of <limit> slots · <connection>", slot part omitted when unknown);
  - the `thread-picker-manage` button;
  - `refreshStatus()` called on open.
- [x] 4.2 In `ChatThreadsBinding`, delete `buildStrip` and `buildAppBarLabel`. Add `headerCounts` (null unless `showsThreads && hasThreads`) and `openPicker(context, top:, connectionLabel:)`, wired to `openThread` and `showThreadsSheet`. Delete `lib/core/widgets/threads_strip.dart` and `test/threads_strip_test.dart`. Verify `flutter analyze` is clean and `grep -rn "ThreadsStrip\|buildStrip\|buildAppBarLabel" lib test` returns nothing (goldens are handled in 7.1).
- [x] 4.3 Add picker widget tests in `test/thread_picker_test.dart` (use `settle()`, since running rows spin). Verify with `flutter test test/thread_picker_test.dart`. The tests check:
  - tapping `chat-title-block` with 4 threads opens `thread-picker`, with the needs-you row first and rows showing "Needs you", "Running", "Failed", "Done" with tool counts;
  - the footer reads "2 of 3 slots · Home";
  - the footer omits slots when they are unknown;
  - tapping a row closes the picker and opens `ThreadScreen` for that id;
  - Manage closes the picker and opens the threads sheet, with Pause new threads and Stop all visible;
  - the scrim tap and back each dismiss it;
  - a chat with no threads opens nothing.
- [x] 4.4 Migrate `test/chat_threads_test.dart` (≈19 strip refs), `test/chat_thread_notifications_test.dart` and `test/chat_coordinator_mode_test.dart` (assert there is no `chat-coordinator-label` and the menu is still checked) to the title block and picker keys. Verify with `flutter test test/chat_threads_test.dart test/chat_thread_notifications_test.dart test/chat_coordinator_mode_test.dart`.

## 5. Composer pill as the only model entry point

- [x] 5.1 Confirm the composer pill renders `<model> · <effort>`, with the effort in `onSurfaceVariant`, opens `ChatModelSheet`, and is disabled under `modelBlocked`. No code change is expected beyond 3.3. Add a widget test in `test/chat_composer_test.dart`, asserting:
  - with effort `high` the pill text is "claude-opus-5-5 · High" and the effort `TextSpan` colour equals `colorScheme.onSurfaceVariant`;
  - with a null effort it shows the model only;
  - a tap opens the sheet;
  - the pill is disabled while streaming.
  Verify with `flutter test test/chat_composer_test.dart`.

## 6. Chromeless cards and text roles

- [x] 6.1 `SurfaceCard`: render no `_StatusLine` in the ready state (design D8), and delete `surface_status_ready` if no caller remains. Update `test/surface_card_test.dart` and `test/surface_streaming_test.dart` to expect no "Interactive card" in the ready state while the waiting, answered and streaming status lines still show. Verify with `flutter test test/surface_card_test.dart test/surface_streaming_test.dart`.
- [x] 6.2 `MediaArtifactCard`: build the chromeless paths (design D7) for both the mounted HTML preview and a downloaded raster image. Shared:
  - a `ClipRRect(borderRadius: BorderRadius.circular(HermesRadius.xl))` (24dp) with no outer border container, header row or `ListTile`; the HTML preview's literal radius 8 goes away;
  - one floating `media-card-maximize` `IconButton.filledTonal` at top 8 / right 8;
  - a long-press sheet with the filename, `media-card-menu-download` and `media-card-menu-share`;
  - semantics custom actions for download and share.

  HTML: keyed `media-card-preview-<path>`, same 240dp floor and 16:11 aspect. Image: keyed `media-card-image-<path>`, the existing `Image.memory(fit: BoxFit.cover, cacheWidth: 1080)`, tap and expand both open `_showImagePreview`. Keep the bordered card for unmounted HTML, images without bytes (streaming, downloading, failed) and every other extension. Leave the sandbox, `html_artifact_preview.dart` gating, `_maybeStartPreviewDownload` (images auto-download only when `allowPreview`), `cacheWidth` and the `didUpdateWidget` re-download logic untouched. Verify with `git diff --stat lib/core/utils/html_artifact_preview.dart lib/core/widgets/html_artifact_preview.dart` (expect no changes) and `git diff lib/core/widgets/media_artifact_card.dart | grep -n "cacheWidth\|_maybeStartPreviewDownload\|allowPreview"` showing no removed or altered lines for them.
- [x] 6.3 Fullscreen views: add one shared top bar over the black canvas in both `_showFullscreenPreview` (HTML) and `_showImagePreview` (image) with close (`media-card-close-preview`; the image viewer's close button gains this key), the filename, download (`media-card-fullscreen-download`) and share (`media-card-open-external`, tooltip `media_card_share`). Both actions call `_saveAndShare`; the image viewer keeps `InteractiveViewer(maxScale: 8)`. Verified by the 6.4 tests.
- [x] 6.4 Extend `test/media_artifact_card_test.dart` (wrap cards in a ~320dp `SizedBox`; inject `previewBuilder`). Verify with `flutter test test/media_artifact_card_test.dart test/media_tags_test.dart test/html_artifact_preview_test.dart`. The tests cover:
  - the unchanged gating matrix: final+small HTML gives the chromeless preview; streaming, oversize, non-HTML and path change give the bordered card or a reset;
  - the chromeless preview has no filename text, no `media-card-download-<path>` and no border decoration, and has exactly one `media-card-maximize`;
  - tapping expand opens the fullscreen dialog with the stub, the filename, download, share and close, and close or back dismisses it;
  - a long-press shows the filename with Download and Share, and Share calls the share flow with MIME `text/html`;
  - PDF and SVG cards still show `media-card-download-<path>` and their border.

  Image group (extend the existing `image refs` group; 1×1 PNG fixture):
  - final message (`allowPreview: true`): auto-downloads, renders `media-card-image-<path>` under a `ClipRRect` whose `borderRadius` equals `BorderRadius.circular(HermesRadius.xl)`, with exactly one `media-card-maximize`, no filename text, no `media-card-download-<path>` and no bordered `BoxDecoration`;
  - the existing `cacheWidth` assertion (`ResizeImage`) still holds;
  - tapping `media-card-maximize`, and separately tapping the image, opens the fullscreen viewer with the filename, `media-card-fullscreen-download`, `media-card-open-external` and `media-card-close-preview`; close and back dismiss it;
  - a long-press shows "chart.png" with `media-card-menu-download` and `media-card-menu-share`, and Share calls the share flow with MIME `image/png`;
  - streaming (`allowPreview: false`): no download is requested and the bordered card with `media-card-download-<path>` shows (existing test stays green);
  - a failed download shows the bordered card with the error.
- [x] 6.5 Text roles (design D12), then a widget test in `test/transcript_text_roles_test.dart`. Changes:
  - in `MessageBubble._messageStyleSheet`, switch `p`, `em` and `strong` from `bodyMedium` to `bodyLarge` for user and assistant (bold and italic follow the paragraph, D12), leaving only h1–h3, code, links and blockquote unchanged;
  - in `ActivityRow`, switch the label from `bodyLarge` to `bodyMedium`, keeping the 48dp height;
  - first confirm `bodyLarge` is not overridden in `lib/core/theme/hermes_theme.dart` (only `_m3` sets `bodyMedium`; `applyTo` sets colours only).

  The test, under `hermesTheme`, asserts:
  - an assistant and a user `MessageBubble` paragraph resolve to `fontSize` 16 and `height` 24/16;
  - bold and italic words inside a paragraph resolve to `fontSize` 16, for user and assistant;
  - a `ThreadScreen` bubble paragraph resolves to 16;
  - an `ActivityRow` label resolves to `fontSize` 14 and `height` 20/14, and the row's rendered height is 48;
  - an h2 and inline code keep their previous resolved sizes.

  Verify with `flutter test test/transcript_text_roles_test.dart test/activity_row_test.dart test/chat_activity_rows_test.dart test/thread_screen_test.dart`.

## 7. Goldens and integration

- [x] 7.1 Replace the `threads/threads_strip_*` golden test in `test/goldens/threads_golden_test.dart` with two groups across the existing variant matrix:
  - `threads/chat_title_block_*`: connected with need+failed, reconnecting, disconnected, and no threads;
  - `threads/thread_picker_*`.
  Remove the `ChatContextHeader` and `ThreadsStrip` usages there, and delete the orphaned `threads_strip_*.png` files. Verify with `flutter test test/goldens/threads_golden_test.dart` after 7.2.
- [x] 7.2 Regenerate goldens with `flutter test --update-goldens test/goldens` (exit code preserved), then review each changed PNG against the mock before keeping it. Verify with `git status test/goldens` listing only the expected groups and a second plain `flutter test test/goldens` passing. Affected groups:
  - `screens/chat_*` (header, text roles);
  - `screens/approval_sheet_*` and `screens/approval_sheet_thread_*` (chat behind the sheet);
  - `threads/threads_sheet_*`, `threads/thread_view_*` (bubble text), `threads/thread_report_card_*` and `threads/thread_message_card_*` (if bubble or row text appears), plus the new `threads/chat_title_block_*` and `threads/thread_picker_*`;
  - `activity/activity_rows_*` and `activity/activity_*_sheet_*`;
  - `composer/*` (`idle`, `typing`, `multiline`, `streaming`, `attachments`);
  - `surfaces/a2ui_*`, `surfaces/surface_card_*`, `surfaces/catalog_*` and `pure_black/surfaces_*` (caption removed);
  - `canvas/*` and `states/*` only if their diff is explained by this change.

  No existing golden renders `MediaArtifactCard` (`grep -rln "MediaArtifactCard\|MEDIA:" test/goldens` is empty today), so 7.3 adds one.
- [x] 7.3 Add `test/goldens/media_card_golden_test.dart` using the existing golden harness and variant matrix, with an `artifacts/media_card_*` group: chromeless image (PNG fixture), chromeless HTML (stub `previewBuilder`), streaming image (bordered card) and a PDF download card. Verify with `flutter test --update-goldens test/goldens/media_card_golden_test.dart`, a review of the PNGs (rounded 24dp corners, single expand button, no frame on the chromeless ones), then a plain `flutter test test/goldens/media_card_golden_test.dart` passing.
- [x] 7.4 Run `flutter analyze` and confirm it reports no issues.
- [x] 7.5 Run the full `flutter test` (exit code preserved, not piped through `tail`) and confirm it is green.
- [x] 7.6 Check that the retired keys and strings are gone. Verify that `grep -rn "chat-model-chip\|chat-coordinator-label\|threads-strip\|ChatContextHeader\|model_scope_label\|Interactive card" lib test` returns nothing, except any l10n entries deliberately kept for other callers, which must be listed in the commit message.

## 8. Spec sync

- [x] 8.1 Re-run `openspec validate chat-header-redesign` and `openspec validate --specs`. Confirm the delta still matches shipped behaviour, and update any scenario the implementation had to adjust. Verify that both commands pass.
- [x] 8.2 Record the archive order from design D11 (inline-html-artifact-preview → fullscreen-artifact-canvas → coordinator-threads → this change) in the change's final review note. Edit the `chat-model-sheet` Purpose line in `openspec/specs/chat-model-sheet/spec.md` so it no longer says the sheet opens "from … the chat app bar". Verify with `openspec validate --specs` passing and `grep -n "app bar" openspec/specs/chat-model-sheet/spec.md` returning nothing.

## 9. v7 revision: project on line two (hmy-0kg)

- [x] 9.1 Copy the approved mock to `assets/chat-header-mock-v7.html`; record the layout change in design.md ("v7 revision") and the spec delta.
- [x] 9.2 `chat_header.dart`: line one is the name plus status (`composeTitleLine` without a project, `fitTitleLine(statusWidth:)`), `headerProjectName`, `fitSummaryLine` (caret, then project, then wrap), and semantics that always name the project or `Unassigned`. Verify with `test/chat_header_test.dart`.
- [x] 9.3 `ChatTitleBlock`: project or `Unassigned` leads line two, then the threads summary; no threads leaves the project alone. Verify with `test/chat_title_block_test.dart` (rect checks: project below the name, hub icon right of the project on the same line; fit order).
- [x] 9.4 Regenerate the affected goldens, run `flutter analyze` and the full suite, and validate the specs.

## 10. you.34 follow-up: folder icon before the project, no project separator

- [x] 10.1 `fitSummaryLine(projectIconWidth:, projectGap:)`; `ChatTitleBlock` leads line two with `Icons.folder_outlined` (also for `Unassigned`) and replaces the project `•` with a 12dp gap. Verify with `test/chat_header_test.dart` and `test/chat_title_block_test.dart` (folder left of the label; hub icon 12dp after the project; no `•` before the hub icon).
- [x] 10.2 Spec delta and design note updated; goldens regenerated; full suite green.

## 11. you.40: four thread-status counters on line two (hmy-a5r)

- [x] 11.1 Copy the approved mock to `assets/thread-status-header-v3.html`; record the revision in design.md and modify the spec delta's line-two, motion, fit, tap and accessibility requirements.
- [x] 11.2 Tests first: `test/chat_header_test.dart` (counting, order, zero omission, queued/stopped, caret-only fit, semantics order), `test/chat_title_block_test.dart` (glyphs/colours, neutral counts, caret-only, empty roster, single 48dp target + semantics tap, 320dp fit for 3/1/1/5 and 10, 1.3x/2.0x text, reduced-motion static arc, live updates) and `test/chat_threads_test.dart` (live roster transitions, stopped thread not counted but in the picker, tapping a counter opens the picker); confirmed failing before the code change.
- [x] 11.3 `chat_header.dart` + `ChatTitleBlock`: counters replace the hub icon and worded counts; `app_en.arb` keys and `flutter gen-l10n`.
- [x] 11.4 Focused golden updates (`test/goldens/thread_counters_golden_test.dart` light/dark at 320dp; the `threads_golden_test.dart` cases that draw the chat header), `flutter analyze`, full `flutter test`, `openspec validate chat-header-redesign` and `openspec validate --specs`.

## Workflow follow-up

- After the in-flight changes archive (design D11): `/openspec-archive-change chat-header-redesign` and `/openspec-sync-specs`.
- Update the `hermes-android-chat-rendering` skill's rule 13. It still says "workers" and a hub icon carrying connection; the shipped design uses "threads" with connection on the ChatMark.
