# Consolidate the Android chat feedback round

## Why

The chat feedback round left tested patches on separate branches and five UI comparisons in chat rather than in the app. Bring the changes together without losing the worker composer, inline selection, or code-block improvements already included in `v2.1.31-you.36`.

## What Changes

- Show process completions as Hermes activity, not user messages; finish native worker-report cards with bounded formatted Markdown. Keep the active header in sync with generated and externally renamed titles.
- Add subtle Copy, Branch in new chat, and Reply actions beside a local-time timestamp below completed assistant replies; Reply quotes that exact reply above the composer draft (it replaced an earlier Search the web action).
- Tighten tool-call rows, crop user-sent image thumbnails into squircles, and use the Material 3 Expressive loading indicator in running worker rows.
- Keep Send/Steer and Voice fixed in the main composer, with a separate Stop left of Voice while busy.
- Give inline HTML previews a little more height; reserve a separate, theme-matched toolbar above fullscreen HTML. Bring in the tested adaptive light/dark preview and the native Material review icon.

## Capabilities

### New Capabilities

- `chat-transcript-presentation`: tool rows, machine notices and user image presentation.
- `assistant-reply-actions`: reply-local actions, branch-at-reply, and localized timestamps.
- `chat-title-synchronization`: session-scoped header updates from live and resumed history.

### Modified Capabilities

- `agent-threads`: native report surfaces and worker-row running indicator, extending the in-flight `coordinator-threads` spec.
- `chat-composer`: stable trailing Send/Steer and separate Stop.
- `app-theming`: preserve the transcript text roles while changing tool-row density only.
- `chat-artifacts`: bounded preview geometry, fullscreen layout and appearance, extending the in-flight artifact and chat-header specs.

## Impact

Android transcript, chat and worker UI, artifact WebView host, session events, localized strings, and visual/behavioral tests. Honor the existing session title protocol; any missing gateway-side title propagation or exact branch boundary support is a separately verified companion slice, not a broad protocol redesign. No change to steering attachments, the overflow menu, or assistant image attachments. No publishing, gateway deployment, or phone installation is part of implementation.
