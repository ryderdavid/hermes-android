# Tasks

Branch: `feat/hmy-sjz-thread-boundaries`. Bead: `hmy-sjz.4`. Visual source of
truth: `assets/kanban-in-chat-threads-v1.html` (layout and behaviour only;
colours come from the theme).

## 1. Gateway (hermes-agent `feat/chat-kanban-threads`)

- [x] 1.1 `chat_origin` written in `kanban_create`'s transaction from the dispatcher-injected session id
- [x] 1.2 `kanban.threads` / `kanban.thread.transcript` canonical reads with ownership, profile and board scope
- [x] 1.3 Real-wire and provenance tests with isolated boards

## 2. Android

- [x] 2.1 Wire models and probed client calls (`-32601` hides Kanban rows)
- [x] 2.2 Controller state: one row per card, refresh on bind, picker/sheet open and while unfinished
- [x] 2.3 Header Working count includes running cards once; queued/blocked count nowhere
- [x] 2.4 Picker and sheet rows with the Kanban badge; no Stop; Stop all excludes cards
- [x] 2.5 Read-only card view: update or block reason, transcript, collapsed run history
- [x] 2.6 Widget, controller and transport tests

## 3. Release blockers and review fixes (you.50 candidate)

- [x] 3.1 First card while the chat is open (`hmy-942`): a successful own-session `kanban_create` `tool.complete` (own stream or async copy, deduplicated by call id) re-reads the cards at once; a read in flight gets one follow-up; an unreadable outcome or a turn without tool frames reads once at the own turn's end; no read for failed or foreign creates and no empty-roster poll
- [x] 3.2 Honest run-history outcomes (`hmy-ceq`): Failed, Timed out, Returned to queue, Status unknown
- [x] 3.3 Running transcript re-read tied to card reads, not every controller notification (`hmy-qo5`)
