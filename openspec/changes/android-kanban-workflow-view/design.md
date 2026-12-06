# Design

## Context

See `proposal.md` for motivation. Current state on branch
`design/android-kanban-workflow` (base `f0162733`, plus the uncommitted
landscape patch):

- `lib/core/screens/kanban_board_screen.dart` — `KanbanBoardScreen`: cover
  list, list-detail, unfolded landscape status columns with a hinge-aware
  detail sheet; `KanbanBoardCardTile`, `KanbanBoardCardDetail`,
  `KanbanColumnMark`, label helpers; `KanbanBoardSummaryModule` draws an
  A2UI summary with the real renderer.
- `lib/core/models/kanban_board.dart` — parses `GET /board` columns; no
  links, runs or events.
- `lib/core/services/kanban_board_source.dart` — `KanbanBoardSource`, only
  `SyntheticKanbanBoardSource` exists; no Android client for the board.
- `lib/preview/kanban_board_preview.dart` — preview entry, not in app
  navigation.

Source of truth (read only): hermes-agent `0c0989ce`,
`openspec/changes/beads-kanban-handoff/` (requirements R1–R4 below), and the
dashboard plugin and `kanban_db` on that snapshot.

### Contract facts observed on `0c0989ce`

- `GET /board` (`plugin_api.get_board`): per task the `Task` dataclass
  fields plus `age`, `latest_summary` (200-char preview),
  `current_run_started_at`, `link_counts {parents, children}`,
  `comment_count`, `progress`, `warnings`/`diagnostics`; top level
  `columns`, `tenants`, `assignees`, `latest_event_id`, `now`. Archived cards
  only with `include_archived`.
- `GET /tasks/{id}` (`get_task`): `task` (full summary), `comments`,
  `events` (`kind`, `payload`, `run_id`, `created_at`), `attachments`,
  `links {parents, children}`, `link_tasks [{id, title, status}]`,
  `child_results`, `runs` (`id`, `profile`, `step_key`, `status`,
  `outcome`, `started_at`, `ended_at`, `summary`, `metadata`, `error`, plus
  claim/worker fields the view does not show). 404 for an unknown task or
  board, 404 for an archived board.
- Scheduler: `_parents_satisfied` / `unsatisfied_parents` treat `done` and
  `archived` parents as satisfied. A `dependency` block goes to `todo` with
  a `dependency_wait` event (`{reason: parent_not_done, parent}`), not to
  `blocked`. Intake hold is `initial_status=blocked`, recorded as a
  `blocked` event `{reason: initial_status}`; `unblock_task` re-gates on
  parents (`todo` or `ready`).
- Handoff passing: `complete_task(summary, metadata)` stores both on the
  closing run; `build_worker_context` → `_ctx_parent_results` includes only
  parents whose status is `done` (newest `completed` run). An archived
  parent releases the child but passes no handoff.
- Run outcomes seen: `completed`, `blocked`, `crashed`, `timed_out`,
  `reclaimed`, `spawn_failed`, `gave_up`, `stale`, `review_requested`,
  `changes_requested`, `scheduled`.
- PR exact-head: with `completion_contract` set, completion records a
  `pr_acceptance` event `{ok, classification, head_sha, pr_url, checks}`.

### Available fields vs contract gaps

| Need in the view | Source on `0c0989ce` | Status |
|---|---|---|
| Status, priority, assignee, block kind | `GET /board` task | Available |
| Prerequisite/dependent counts | `link_counts` | Available — counts only, never edges |
| Event cursor, server clock | `latest_event_id`, `now` | Available |
| Active run, failures | `current_run_id`, `current_run_started_at`, `consecutive_failures`, `last_failure_error` | Available |
| Direct edges | `GET /tasks/{id}` `links` | Available |
| Linked card title/status (incl. archived) | `link_tasks` | Available |
| Attempts | `runs[]`, `GET /runs/{id}` | Available |
| Intake hold, dependency wait, promotion, claim, crash | `events[]` kinds `blocked{reason}`, `dependency_wait`, `promoted`, `unblocked`, `claimed`, `crashed`, `timed_out`, `reclaimed` | Available |
| Dispatch-pending reason | `rate_limited` / `spawn_failed` events where emitted | Partial |
| Workspace kind, path, branch | task `workspace_kind`, `workspace_path`, `branch_name` | Available (host path; display only) |
| Handoff evidence: branch, base SHA, result SHA, changed paths, checks | `runs[].metadata` is free-form (docs example `changed_files`) | **Gap** — proposed keys below |
| Batch pin, destination ref and expected SHA | Beads issue record (coordinator) | **Gap** — not readable on Android |
| Integration role, lane, batch, issue link | Beads lane map; card body / idempotency key | **Gap** — not structured on the board |
| Accepted inputs, combined SHA/checks, conflict, destination observed, landing | integration run metadata | **Gap** — proposed keys |
| PR exact head | `pr_acceptance` event | Available when a contract is set |
| Publication / deployment | none | Unavailable unless recorded |
| Issue acceptance / closure | Beads (coordinator) | **Gap** — coordinator record, not readable |
| Authenticated phone read | dashboard REST on :9119 | **Unverified** — production gate |

Proposed `runs[].metadata` keys (fixture-only until the pilot runbook
adopts them; the view never reads them from prose): `handoff.branch`,
`handoff.base_sha`, `handoff.result_sha`, `handoff.changed_paths[]`,
`handoff.checks[{name, outcome}]`, `workspace_check{expected_base,
observed_base, wrote}`, `integration{inputs[{task_id, run_id, sha,
accepted, reason}], combined_sha, checks[], conflict, destination{ref,
expected_sha, observed_sha}, landing{outcome, sha}}`. Proposed coordinator
record: `issue`, `batch`, `lanes{key: card_id}`, `role`, `pin`,
`links_verified`, `recovery[]`, `acceptance{state, revision}`.

## Goals / Non-Goals

**Goals:**
- One native flow for both postures, reusing the board's tiles, marks,
  detail widget, tokens and shapes; existing Board behavior and goldens
  unchanged.
- A focused, bounded neighbourhood per card that works for any DAG.
- Every value traceable to a named structured source or explicitly labeled.

**Non-Goals:**
- Any write, release, retry, merge, land or close control.
- A scheduler, graph service, commit watcher, merge queue, status mirror or
  approval bypass; a whole-board graph; HTML, WebView or React Flow.
- Reading Beads, SQLite, tool arguments or a shell from the phone.
- Claiming the pilot ran or any device behavior.

## Decisions

### D1. Workflow is a pushed route over the Board
Board stays mounted beneath a Workflow route; the route owns a focus trail.
Back pops the trail, then the route, so the Board's own Back handling
(detail open on cover) never fires while Workflow is on top, and lane,
scroll and selection survive. *Rejected:* an `IndexedStack` view switch —
both `PopScope`s share one route and Back would clear the hidden Board's
selection.

### D2. Two null-default seams on the Board
`KanbanBoardScreen.detailExtras(task)` adds content under a card's details
(the Workflow entry); `KanbanBoardScreen.reloadWhen` re-reads the source on
a signal (refresh/invalidation without a new source, so selection is kept).
`KanbanBoardCardDetail.extras` is the slot both use. Unset, the board is
unchanged. *Rejected:* forking the board into the preview (drift) or a
general plugin framework (scope).

### D3. Tap refocuses, in every layout
Tapping a related card refocuses Workflow and pushes the trail, on cover and
unfolded alike, so folding never changes what a tap did or where Back goes.
The unfolded detail pane always shows the focus.

### D4. Edges only from task detail; neighbourhood on demand
Board counts only list linked cards and size the "not shown" note. Focus
details load on focus; dependents' details load to find peers; an earlier
stage loads when requested. Each read is keyed by scope and task ID and
cached for the read generation; refresh invalidates the cache and reloads
what is shown. *Rejected:* walking the whole board (cost, giant graph).

### D5. Vertical focused graph
Rows top to bottom: earlier stage, Waiting on, focus with peers, Unlocks.
A row that fits sits on one line with curved arrows; a longer row stacks
in one column beside a rail that carries its arrows, so no arrow runs
behind a node (any fan-in width). Arrows run from prerequisite to
dependent, solid when they touch the focus, dashed between other cards.
Fixed node height per text scale keeps geometry deterministic; the pane
scrolls to centre the focus when the graph's shape changes, and the
earlier-stage toggle stays pinned with the pane header. Below a minimum
pane width or above 130% text the list is shown instead; a List/Graph
toggle is otherwise always available. *Rejected:* wrapping rows (arrows
crossed nodes in the first captures), left-to-right lanes (do not fit one
hinge side) and free canvas (pinch/drag).

### D6. Four ladders, never collapsed
Scheduler readiness, reported handoff, integration/landing, and issue
closure are separate lines with separate sources. Evidence states:
reported, incomplete (missing fields named), checks failed, base differs
from the batch pin, none (archived, or open), unknown (unreadable). The
phone compares two structured values only for display; it never authorizes
anything.

### D7. A2UI for the checkpoint summary only
The integration checkpoint list (scheduler, inputs, combined, landing,
publication, closure) is an A2UI `Column` of `StatusRow`s drawn by
`A2uiSurfaceRenderer` in `SurfaceCard`, with no Button and a source
caption; the native sections hold the specifics.

### D8. Future writes are separate, owned elsewhere
Later actions keep their authoritative owner and preconditions and are not
part of this capability: release/unblock — coordinator, after both-side
link check; retry/reclaim — Kanban dispatcher or operator, card-scoped;
accept handoff and integrate — integration card's worker, exact commits in
a separate checkout; guarded landing — integrator with expected-old-value
update on the agreed ref; issue acceptance/closure — coordinator against
current Beads criteria. Any future Android control needs its own change,
consent and server-side authorization.

## Traceability to `beads-kanban-dispatch`

| Pilot requirement | Where it shows | Source / status |
|---|---|---|
| R1 Explicit issue-to-job handoff (Beads owns scope/resolution; Kanban owns dispatch/deps/attempts) | Workflow "Beads batch" block on linked cards; "No Beads link" on Kanban-only and detached flows; chat origin is not an edge; closure line separate | Batch/issue: coordinator record — **gap, fixture-only**. Deps/attempts: task detail — available |
| R2 Single intake owner, recoverable registration | Readiness "Held at intake"; batch block coordinator, both-side link check, recovery note; same card IDs across steps; released cards keep attempts | Hold: `blocked{reason: initial_status}` event — available. Coordinator, link check, recovery — **gap, fixture-only** |
| R3 Verified lane handoffs (distinct worktree, pinned base, branch/commit/paths/checks) | Attempts list per card; workspace check refusal (expected/observed, no write); handoff evidence block with provenance (run ID) | Runs: available. Handoff and workspace-check keys — **gap, proposed metadata** |
| R4 Integration and issue resolution separate | Integration block: inputs, combined SHA/checks, conflict, destination expected/observed, landing, publication, closure; A2UI checkpoint summary; archived-without-handoff and missing evidence explicit even when Ready/Done | Scheduler: available. Integration keys — **gap, proposed**. Closure — **gap, coordinator record**. PR exact head — `pr_acceptance`, available |

Prototype walkthrough steps (`KanbanWorkflowStep`) map to the pilot's
replays: `intakeHeld`, `intakeRecovered` (R2 lost create response),
`integratorWaiting`, `writersRunning` (R3 workspace refusal + crash + retry
on one card), `parentsDone`, `missingHandoff`, `archivedParent` (R4),
`partialRead`, `integrationRunning`, `combinedFailed`, `targetMoved`,
`verified`.

## Risks / Trade-offs

- [Proposed metadata keys never adopted] → Evidence lines read "not
  reported" on live data; tasks keep the key contract as a hermes-agent
  runbook dependency rather than inventing it in Android.
- [Host workspace paths are sensitive] → Show the reported branch and the
  worktree's last path segment only; full path behind an explicit detail
  view in a later change, never a shell.
- [Detail fan-out cost on large boards] → Load only the focus, its direct
  links' dependents and requested stages; cache per read generation.
- [Graph legibility at narrow widths] → Deterministic node sizing, list
  fallback, List/Graph toggle.
- [The prototype's strings are English only] → Translation is a production
  task before any navigation entry.

## Migration Plan

None for this round: preview-only files and null-default seams. Production
lands behind the gate in `tasks.md`; rollback is removing the preview entry
and seams.

## Open Questions

- Whether the pilot runbook will standardize the proposed `handoff.*` and
  `integration.*` run-metadata keys or a structured comment; the view only
  needs one structured source.
- Where an Android client should read the coordinator record (if ever):
  a gateway RPC returning the scoped record, never direct Beads access.
