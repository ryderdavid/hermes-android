# Proposal: as-built-backfill

## Why

Between 2026-11-01 and 2026-12-05 a lot of app behaviour shipped through Beads alone, with no
OpenSpec change. The main specs therefore no longer describe the app as it is. Since 2026-12-06
every bead close must cite a spec (`bd-spec-check`), so the specs need to catch up first.

## What Changes

This change writes down behaviour that already ships. It changes no app code. Every requirement
and scenario was checked against the code and tests on `feature/now-line` (c16610a2) and cites
the beads it comes from. Where a later bead changed the behaviour, the latest is described.

- **New capabilities**
  - `project-workspace`: the project screen's five bottom destinations, the Chats list style,
    on-demand search and filter, empty states, moving chats, and New project with an existing
    server folder.
  - `gateway-requests`: holding gateway requests until a chat can show them, the "Approval
    waiting" pill, notification taps that don't stack screens, MCP connection request cards,
    and the 120-second prompt-submit acknowledgement.
  - `app-settings`: the profile default model picker.
- **Changed capabilities**
  - `chat-composer`: the solid band behind the composer overlay; keyboard-inset guard scenarios.
  - `chat-transcript-presentation`: out-of-band wrapper stripping, code blocks, in-place text
    selection, the summarizing row, wide tables, wake turns without a status update.
  - `agent-threads`: thread header with its own mark and generated title, 5-line folded
    reports, slow-turning running marks, history-only threads, the thread composer card.
  - `thread-tray` (ADDED only, alongside the open change `thread-composer-tray`): "This round"
    and the current-action line.
  - `chat-header`: status word placement; line two updates when the project changes.
  - `assistant-reply-actions`: branching never creates a parent; retry keys survive uncertain
    outcomes.
  - `expressive-components`: the androidx loading-indicator values.
  - `fork-distribution`: the blue-on-blue launcher palette.

No **BREAKING** changes. No gateway changes.

The bead-by-bead triage, and behaviour found in code that contradicts a main spec, are in
`design.md`.

## Capabilities

### New Capabilities
- `project-workspace`
- `gateway-requests`
- `app-settings`

### Modified Capabilities
- `chat-composer`, `chat-transcript-presentation`, `agent-threads`, `thread-tray`,
  `chat-header`, `assistant-reply-actions`, `expressive-components`, `fork-distribution`
