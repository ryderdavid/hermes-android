# Tasks

## 1. Baseline, notice rendering, and provenance

- [x] 1.1 Port the rounded review icon checkpoint and keep the raw review identity intact. Verify with `flutter test test/gateway_insight_test.dart` and the 48dp/semantics assertions.
- [ ] 1.2 Adapt the process-completion patch onto the integration base; verify ownership, live/reopen, exports, ordering, dedupe, and the actual gateway discriminator. Verify with `test/chat_process_complete_test.dart`, `test/chat_display_items_test.dart`, `test/connection_manager_test.dart`, and `test/thread_screen_test.dart`.

## 2. Worker cards and status marks

- [ ] 2.1 Port the native report card and bounded Markdown/fade fixes, preserving report access. Verify with `test/thread_cards_markdown_test.dart`, `test/thread_markdown_preview_test.dart`, and `test/chat_threads_test.dart`.
- [ ] 2.2 Implement the scoped running indicator with unchanged layout and a reduced-motion fallback. Verify against the saved mock, running/done/failed and reduced-motion widget tests, and `test/goldens/threads_golden_test.dart`.

## 3. Tool density and user photo previews

- [ ] 3.1 Apply the 40dp tool-only density in the individual and grouped variants. Verify with activity-row widget tests for actual non-overlapping hit bounds, text scale, semantics and opening details; update affected goldens.
- [ ] 3.2 Add scoped squircle cropping and uncropped image viewing to user-authored chat attachments. Verify with portrait/landscape/square, live/reopened, mixed-caption selection, tap/long-press and unchanged assistant-media tests; update representative goldens.

## 4. Session title wire and header

- [ ] 4.1 Reconcile auto-title, resume and externally renamed title delivery across supported gateway transports, with owning-session identity and dedupe. Verify with focused gateway watcher/owner/session tests using real DB writes where appropriate.
- [ ] 4.2 Apply stored-key titles in the Android active chat without disturbing user rename or restore behavior. Verify with Android channel, generated-title, external-rename, reconnect, and wrong-session tests.

## 5. Assistant reply actions

- [ ] 5.1 Implement completed-reply footer, Copy and device-local timestamps; verify day/zone and locale boundaries, large text, missing timestamp and streaming exclusions in Flutter tests.
- [ ] 5.2 Connect exact branch-at-reply to a verified authoritative boundary; add compatible gateway negotiation only if necessary. Verify with tests for mid-history branching including hidden/tool rows, older gateways, error and retry without creating wrong or duplicate branches.
- [ ] 5.3 Add an explicit, editable Search the web flow; verify cancel, escape and approved HTTPS query encoding with fake external navigation, and verify no automatic transcript disclosure.

## 6. Main composer controls

- [ ] 6.1 Separate Stop from the fixed Send/Steer and Voice slots while preserving the existing turn mode, attachments and draft. Verify with regular/compact composer widgets for idle/busy × draft, exact slot alignment, keyboard/focus and correct callbacks; run `test/chat_composer_keyboard_test.dart` and update composer goldens.

## 7. HTML preview sizing, fullscreen and appearance

- [ ] 7.1 Bring in the verified adaptive preview checkpoint and test opt-ins and sandbox behavior in both viewers. Verify with `test/html_artifact_preview_test.dart` and `test/html_artifact_preview_appearance_test.dart`.
- [ ] 7.2 Apply the bounded height and create a separate tonal toolbar in fullscreen HTML. Verify against the mock in narrow/short/landscape layouts, inset and text-scale tests, no-overlap rects and file actions in media-card tests; update the necessary media goldens. Leave raster viewer unchanged.

## 8. Integrated verification

- [ ] 8.1 Review every requirement against its code and passing tests and address regressions at the integrated head. Verify with strict change validation, main-spec validation, offline pub resolution, `flutter analyze`, full `flutter test`, relevant gateway tests, color guard, and `git diff --check`. Report local checkpoint hashes, device-only checks not performed, and any predecessor-spec sync blocker.

## Workflow follow-up

- After verification, reconcile the predecessor capabilities named in `design.md` before sync/archive; never archive unrelated unfinished work just to remove a validation warning.
- Treat gateway deployment, signed APK delivery and device installation as separate operations.
