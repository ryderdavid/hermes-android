# Proposal

## Why

A chat that launches Kanban jobs loses sight of them: they run on the board,
and the chat's Threads list only shows delegated subagents. The user approved
a mock (`assets/kanban-in-chat-threads-v1.html`) that projects only the
Kanban jobs a chat explicitly launched into the existing Threads surfaces,
read only, with no new header icon, counter or board.

Tracking: bead `hmy-sjz.4` (epic `hmy-sjz`). Gateway side: hermes-agent fork
branch `feat/chat-kanban-threads` (`kanban.threads`,
`kanban.thread.transcript`, `chat_origin` provenance).

## What Changes

- The gateway records a durable, chat-scoped origin when a chat's own agent
  creates a Kanban card, and serves the linked cards and their worker
  transcripts read-only to that chat's viewers.
- The thread picker and the Threads sheet list linked cards with a small
  Kanban badge, title, real status and latest update or block reason.
- A running linked card counts once in the existing Working counter with the
  shared Expressive mark; queued, blocked and in-review cards are listed but
  counted in no counter.
- A read-only card view shows the update or block reason, the worker's
  transcript when available and a collapsed run history. No Steer, Stop or
  composer; Stop all and Pause never reach a card.
- A card the open chat's own turn creates appears without a reopen: the
  successful `kanban_create` tool completion (the gateway has no Kanban event)
  triggers a bounded, coalesced card read, with the own turn's end as the
  fallback when tool frames are off or unreadable (`hmy-942`).

## Impact

- Android: `thread_wire.dart`, `ws_client.dart`, `desktop_gateway_client.dart`,
  `agent_threads_controller.dart`, `chat_threads_binding.dart`,
  `thread_picker.dart`, `threads_sheet.dart`, new `kanban_thread_row.dart` and
  `kanban_thread_screen.dart`, l10n.
- Older gateways answer `kanban.threads` with unknown-method; the app then
  shows no Kanban rows and changes nothing else.
