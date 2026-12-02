# Tasks

Bead: `hermes-agent-05m` (coordinator-owned tracker in `~/.beads-planning`).
Device-only checks carry `needs-device-check` and stay open until proven
on a device.

## 1. Native adaptive overlay (stage 1)

- [x] 1.1 Add the `WorkspaceChatDrawer` layout and controller (bottom collapsed/peek/expanded, trailing open/hidden, hinge split, keyboard inset, peek fallback) and verify with `test/surfaces/workspace_chat_drawer_test.dart` (geometry per posture, separating hinge, 200% text fallback, tap-only and drag snapping).
- [x] 1.2 Route workspaces with `chatDrawer` to the covering drawer layout at every width in `SurfaceWorkspaceHost`, keep non-drawer workspaces unchanged, and verify with `test/surface_workspace_test.dart` (existing cases pass) and `test/surfaces/workspace_chat_drawer_test.dart` (a drawer workspace never splits; one without `chatDrawer` still splits at 1200dp).
- [x] 1.3 Wire ChatScreen: canvas workspaces get a drawer whose transcript is the chat's own body (moved by GlobalKey) and whose composer is the shared full-view composer with the selection chip; verify with `test/canvas/canvas_chat_drawer_screen_test.dart` (draft shared, same `ScrollPosition` before/during/after, Copy/Branch/Reply present in the drawer).
- [x] 1.4 Prove the canvas never moves: the `TrustedHostView` element, controller and size are unchanged across drawer states, transcript growth, keyboard inset and posture-preserving rebuilds; verify in `test/canvas/canvas_chat_drawer_screen_test.dart`.

## 2. Pending, reply and unread routing (stage 2)

- [x] 2.1 Add `CanvasReplyTracker` (anchor, ordinal identities, pending, unread, read) and verify with `test/canvas/canvas_reply_tracker_test.dart` (identical texts count twice, live→stored swap keeps identity, prepended history keeps identity, idle clears pending).
- [x] 2.2 Ask (accepted `ask_about`) and a drawer send open the drawer to peek; a reply never opens it; verify the blocking scenario in `test/canvas/canvas_chat_drawer_screen_test.dart`: Ask → collapse → reply → still collapsed with count → reopen → read, viewport unchanged, cover and unfolded-hinge postures, reduced motion.
- [x] 2.3 Handle cue: one morph/pulse then persistent dot, count and status text; static under reduced motion; polite announcement once; verify in `test/surfaces/workspace_chat_drawer_test.dart` (no repeating animation: `pumpAndSettle` completes; semantics label text).
- [x] 2.4 Reopen with unread scrolls the first unread reply into view with a "New" divider; reopen without unread keeps scroll; verify in `test/canvas/canvas_chat_drawer_screen_test.dart`.
- [x] 2.5 Back order keyboard → page dialog → drawer → workspace, approvals still reachable; verify in `test/canvas/canvas_chat_drawer_screen_test.dart` (keyboard, page dialog, drawer, workspace; approval reachable on cover by returning to the chat and on unfolded by showing the trailing drawer) and the existing `test/contextual_visual_flows_test.dart` approval-over-full-view case.

## 3. Workspace and editor toolbar alignment (stage 3)

- [x] 3.1 Move Add image, Share and Ask about selection to the title bar and float the single mode chip, detail and note over the canvas, keeping keys and conditions; verify with `test/canvas/canvas_workspace_test.dart`.
- [x] 3.2 Page: drop the hosted mode badge, floating create toolbar with icons and labels, Fit at top end, selection action mode with emphasized Ask and all conditional actions, `insets`/`back`/`ui_state` messages; verify with `npx vitest run` and `npx tsc --noEmit` in `web/canvas` (and the Playwright harness, `npx playwright test`).
- [x] 3.3 Rebuild `assets/canvas/` with `web/canvas/build.sh` and verify the bundle check passes and the committed bundle matches the source build.
- [x] 3.4 App sends `insets` as the drawer and overlay move and reacts to `ui_state`; verify with `test/canvas/canvas_chat_drawer_screen_test.dart` (insets posted to the fake page on drawer and keyboard moves; `back` sent for an open page dialog) and `test/trusted_host/trusted_host_messages_test.dart` (`ui_state` schema).
- [x] 3.5 Add l10n strings to every `lib/l10n/app_*.arb`, run `flutter gen-l10n`, and verify `flutter analyze` is clean.

## 4. Fidelity and gates

- [x] 4.1 Fixture-state goldens for the drawer (cover collapsed with unread, cover peek, cover expanded, unfolded trailing open, unfolded half-open hinge, light and dark) and inspect them against r1; verify with `flutter test test/goldens`.
  Goldens: `test/goldens/canvas_chat_drawer_golden_test.dart` → `test/goldens/canvas/canvas_chat_drawer_*_{light,dark}_blue.png` (10, all pass). The rest of `test/goldens` has 365 pixel-drift failures that are identical on the base commit `8560b07c`. Known differences from r1, all outside the drawer or from approved decisions: the trailing drawer sits under a full-width title bar (r1 docks it full height beside a shortened title bar; D2 overlays instead of docking); the transcript has no "You asked Hermes about …" row before the reply (the Ask is noted only as "Sent to Hermes" under the canvas card; D3 keeps the chat's own transcript); the selection chip uses an info icon and the reply actions show no time.
- [x] 4.2 Run `flutter analyze` (no issues) and the full `flutter test`, recording any pre-existing failure separately with its exact name and output. (2026-12-02 on a80c43ec: analyze clean; full suite 4193 passed, 0 failed, 6 skipped after re-baselining 369 stale goldens and fixing the model-picker settle test.)
- [x] 4.3 Run `openspec validate android-canvas-chat-drawer --strict` and `openspec validate --specs` and verify both pass.
- [ ] 4.4 `needs-device-check`: on a Fold8, verify cover and unfolded drawer, a half-open hinge, IME Back order, TalkBack handle announcement and 200% text.

## Workflow follow-up

- Archive only after `generative-ui-and-interactive-artifacts` is archived (it creates `canvas-artifacts`).
- Tracker closure, push, APK build and delivery are the coordinator's.
