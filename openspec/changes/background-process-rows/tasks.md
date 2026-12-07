# Tasks

## 1. Display model

- [x] 1.1 `isProcessCompleteRow` in `message_content.dart`, excluded from `isToolResultMessage`; `processCompleteItemForUserRow` and `ChatProcessCompleteItem` in `chat_display_items.dart`. `buildChatDisplayItems` classifies the row before any text check, puts the item in the turn's opening slot and clears the retry prompt, so an empty or tool-like report still opens its own turn. Verify with `flutter test test/chat_display_items_test.dart` (group "background process completion").
- [x] 1.2 The report is the stored string exactly, or structured content as plain text; `conversationExportText` writes only the title. Verify with the same group (report and export tests).

## 2. Rendering

- [x] 2.1 `ProcessCompleteRow` plus the `process` detail sheet, which says no report text was stored for an empty report; wire them into `chat_screen.dart` and `thread_screen.dart`; give the item a list id; the thread task skips the row. Verify with `flutter test test/chat_process_complete_test.dart test/thread_screen_test.dart`.
- [x] 2.2 Offer Regenerate only for a reply with a non-empty `_retry_prompt`. Verify with `flutter test test/chat_process_complete_test.dart` (Regenerate tests).
- [x] 2.3 Add the l10n keys to every catalogue and run `flutter gen-l10n`. Verify with `flutter analyze`.

## 3. Live completion

- [x] 3.1 `DesktopGatewayClient.isProcessStatusEvent` passes process status lines to the chat. Verify with `flutter test test/connection_manager_test.dart` ("a finished background process status reaches the chat").
- [x] 3.2 `ChatScreen` tracks the wake turn (status, then a `message.start` outside its own turn) and runs the debounced history refresh when it ends, with or without threads. Verify with `flutter test test/chat_process_complete_test.dart` (no-thread live test and own-turn test).
- [x] 3.3 A wake that starts right after the own turn's terminal frame, while the chat is still settling that turn, still counts (`_noteOwnTurnFrame`: own `turn_id`s, then frame order), and a read that falls due while the chat is busy waits for it to settle. Verify with `flutter test test/chat_process_complete_test.dart` (group "a wake that starts while the own turn is still settling").

## 4. Verify and deliver

- [x] 4.1 Run `flutter analyze` and the full `flutter test`. Verify that both exit 0.
- [x] 4.2 Run `openspec validate background-process-rows --strict`. Verify that it passes.
- [ ] 4.3 Commit, release and install only after the owner approves. Then check on device that a reopened chat with a finished background process shows the row and not a "You" bubble, and that a live completion in a chat with no threads appears without reopening.
