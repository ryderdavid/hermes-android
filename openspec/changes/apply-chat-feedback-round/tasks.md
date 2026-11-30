# Tasks

## 1. Baseline, notice rendering, and provenance

- [x] 1.1 Port the rounded review icon checkpoint and keep the raw review identity intact. Verify with `flutter test test/gateway_insight_test.dart` and the 48dp/semantics assertions.
- [x] 1.2 Adapt the process-completion patch onto the integration base; verify ownership, live/reopen, exports, ordering, dedupe, and the actual gateway discriminator. Verify with `test/chat_process_complete_test.dart`, `test/chat_display_items_test.dart`, `test/connection_manager_test.dart`, and `test/thread_screen_test.dart`.

## 2. Worker cards and status marks

- [x] 2.1 Port the native report card and bounded Markdown/fade fixes, preserving report access. Verify with `test/thread_cards_markdown_test.dart`, `test/thread_markdown_preview_test.dart`, and `test/chat_threads_test.dart`.
- [x] 2.2 Implement the scoped running indicator with unchanged layout and a reduced-motion fallback. Verify against the saved mock, running/done/failed and reduced-motion widget tests, and `test/goldens/threads_golden_test.dart`.
- [x] 2.3 Expand a clipped worker report in place (hmy-bhy): Show full report / Show less only when the source is cut or the rendered head wraps past 16 lines; whole selectable inert Markdown when expanded, bounded parsing when collapsed, id-less reports included. Verify with `test/thread_cards_markdown_test.dart` (sentinel, width-driven, short, multi-entry, actions, collapse scroll) and `test/thread_markdown_preview_test.dart`.

## 3. Tool density and user photo previews

- [x] 3.1 Apply the 40dp tool-only density in the individual and grouped variants. Verify with activity-row widget tests for actual non-overlapping hit bounds, text scale, semantics and opening details; update affected goldens.
- [x] 3.2 Add scoped squircle cropping and uncropped image viewing to user-authored chat attachments. Verify with portrait/landscape/square, live/reopened, mixed-caption selection, tap/long-press and unchanged assistant-media tests; update representative goldens.
- [x] 3.3 Give Hermes review notices (memory and self-improvement) the compact 40dp tool-row height so they repeat the tool-row pitch next to each other and to tool rows (hmy-xov); background-task and process-completion notices keep 48dp. Verify with live and reopened `ChatScreen` geometry, glyph, semantics and detail-tap tests in `test/chat_activity_rows_test.dart`, plus `test/activity_row_test.dart` and `test/gateway_insight_test.dart`.

## 4. Session title wire and header

- [x] 4.1 Reconcile auto-title, resume and externally renamed title delivery across supported gateway transports, with owning-session identity and dedupe. Verify with focused gateway watcher/owner/session tests using real DB writes where appropriate.
- [x] 4.2 Apply stored-key titles in the Android active chat without disturbing user rename or restore behavior. Verify with Android channel, generated-title, external-rename, reconnect, and wrong-session tests.

## 5. Assistant reply actions

- [x] 5.1 Implement completed-reply footer, Copy and device-local timestamps; verify day/zone and locale boundaries, large text, missing timestamp and streaming exclusions in Flutter tests.
- [x] 5.2 Connect exact branch-at-reply to a verified authoritative boundary; add compatible gateway negotiation only if necessary. Verify with tests for mid-history branching including hidden/tool rows, older gateways, error and retry without creating wrong or duplicate branches.
- [x] 5.3 Add an explicit, editable Search the web flow; verify cancel, escape and approved HTTPS query encoding with fake external navigation, and verify no automatic transcript disclosure. (Superseded by 5.5: Reply replaced Search the web.)
- [x] 5.4 Apply the approved Midpoint footer spacing (`assets/reply-footer-spacing-v2.html`, hmy-kpp): glyphs 13 dp below the reply's last line, painted every 43 dp, time 27 dp after the last glyph, more space below the footer than above. Verify with geometry tests against the preceding prose and following item in both densities, hidden Branch, missing time, large text and narrow width, plus the real chat screen.
- [x] 5.5 Replace Search the web with Reply in place (`assets/reply-to-message-v4.html`, hmy-sjz.2): Copy, Branch, Reply icons painted every 41 dp in separate 48 dp targets, time 33 dp after Reply; Reply quotes the exact tapped reply above the draft, Send carries it as a labelled blockquote in the prompt text, and sent/reopened bubbles show it apart from the user's words. Verify the older-of-two selection and exact payload, sent and reopened rendering, switch/remove keeping draft, attachments and focus, rejected/regenerated/edited sends, a new chat, narrow/large-text/keyboard fit and ordinary prompts in `test/chat_reply_quote_test.dart`, and footer geometry in `test/reply_footer_test.dart`.
- [x] 5.6 Draw Reply as the approved rounded, constant-stroke line arrow (`assets/reply-arrow-comparison-v1.html`, hmy-0zx): Lucide reply paths natively painted, nominal 2-unit stroke on a 24-unit grid in the existing 18 dp box, same position, 48 dp target, tint, selection and right-to-left mirroring; Copy and Branch unchanged. Verify path, stroke, pixel, tint and LTR/RTL geometry tests in `test/reply_footer_test.dart`, plus `test/chat_reply_quote_test.dart` and `test/chat_reply_branch_test.dart`.

## 6. Main composer controls

- [x] 6.1 Separate Stop from the fixed Send/Steer and Voice slots while preserving the existing turn mode, attachments and draft. Verify with regular/compact composer widgets for idle/busy × draft, exact slot alignment, keyboard/focus and correct callbacks; run `test/chat_composer_keyboard_test.dart` and update composer goldens.

## 7. HTML preview sizing, fullscreen and appearance

- [x] 7.1 Bring in the verified adaptive preview checkpoint and test opt-ins and sandbox behavior in both viewers. Verify with `test/html_artifact_preview_test.dart` and `test/html_artifact_preview_appearance_test.dart`.
- [x] 7.2 Apply the bounded height and create a separate tonal toolbar in fullscreen HTML. Verify against the mock in narrow/short/landscape layouts, inset and text-scale tests, no-overlap rects and file actions in media-card tests; update the necessary media goldens. Leave raster viewer unchanged.

## 8. Integrated verification

- [x] 8.1 Review every requirement against its code and passing tests and address regressions at the integrated head. Verify with strict change validation, main-spec validation, offline pub resolution, `flutter analyze`, full `flutter test`, relevant gateway tests, color guard, and `git diff --check`. Report local checkpoint hashes, device-only checks not performed, and any predecessor-spec sync blocker.

## Workflow follow-up

- After verification, reconcile the predecessor capabilities named in `design.md` before sync/archive; never archive unrelated unfinished work just to remove a validation warning.
- Treat gateway deployment, signed APK delivery and device installation as separate operations.
