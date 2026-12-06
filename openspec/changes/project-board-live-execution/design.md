# Design

Visual source of truth: the signed-off canvas (proposal). Colours come from the theme, never from
the canvas's hex values.

## Context

- Hermes projects: the app already knows the active project's server `project_id` (project mode).
- Beads: each project folder may hold `.beads`; `bd list --json` / `bd show --json` read it. An
  earlier handler (`hermes-android` `wip/project-beads-tab` and Codex worktree 5435,
  `tools/hermes_gateway/project_beads.py`) resolves the project's primary folder in the served
  profile, refuses caller paths, scrubs `BEADS_*`, honours worktree redirects and bounds output.
  It is the starting point for `projects.beads`.
- Epic runs: `epic_runs` (repo, status), `epic_run_requirements` (issue → card), the Kanban `tasks`
  and `task_runs`, `epic_run_handoffs` (summary, evidence, changed paths), `epic_run_actions`
  (integrate, PR), `epic_run_attempt_routes` (route per attempt). `kanban_run_issue_status.issue_phase`
  gives each issue's phase with detail and attempt; `kanban_epic_run_chat.chat_status` gives run-level
  counts. Both are what `/epic status` prints.

## Decisions

### D1. Four reads, all read-only, all probed

| Method | Params | Answers |
|---|---|---|
| `projects.beads` | `id` | `beads_present`, `read_at`, `issues[]` summary rows, `truncated` |
| `projects.beads.issue` | `id`, `issue_id` | one issue in full |
| `epic_runs.live` | `id` (the project) | active runs for this project, and a card per live issue |
| `epic_runs.card` | `id`, `run_id`, `issue_id` | that card's journey |

Every method is profile-scoped, takes no filesystem path or command from the caller, and answers
-32601 on an older Hermes. The app probes once per connection and shows "Not available on this
Hermes yet" on -32601.

### D2. Summary row (board)

`{id, title, status, priority, issue_type, labels[], assignee, waiting_on: int, unlocks: int,
updated_at}`. `status` is Beads's own (`open`, `in_progress`, `blocked`, `closed`, `deferred`); the app
groups `open` with no open prerequisite as Ready and `open` with one as Blocked (`waiting_on > 0`),
exactly as `bd ready` does. Closed issues are counted, listed only when Done is chosen.

### D3. Issue detail

The row plus `description`, `design`, `acceptance_criteria` (Beads's text, split by the server into
items only where it is a Markdown list; otherwise one item), `notes`, `created_at`, `closed_at`,
`waiting_on[]` and `unlocks[]` as `{id, title, status}`, `comment_count`. Text is displayed, never
parsed for meaning by the app.

### D4. Live cards

`epic_runs.live` maps a run to the project when the run's `repo` resolves to the project's primary
folder (realpath equality; worktrees of the same repository by `git rev-parse --git-common-dir`).
Per run: `{run_id, epic_id, status, done, total, live, width_limit}`. Per issue with a card:
`{run_id, issue_id, task_id, phase, phase_label, detail, attempt, live, needs_you,
route: {provider, model}, attempt_started_at}` (model calls per attempt are not recorded, so they are
not reported; the live line shows elapsed time instead) where `phase` is the stable key of `issue_phase`'s phase
(waiting, running, handed_off, verifying, accepted, integrating, integrated, done, parked, blocked,
dropped, in_review). The app maps keys to its seven display phases; an unknown key shows its label
without motion. `cursor` is the board's `latest_event_id`.

### D5. Card journey

`epic_runs.card` returns sections, each with `state` = done | active | pending | not_reported:
`picked_up {at, route, base_sha}`, `attempts[] {n, outcome, started_at, ended_at, calls}`,
`handoff {at, handoff_id, summary, criteria[] {text, evidence, source}, changed_paths}`,
`verification {checks[] {name, outcome}}`, `landing {sha, pr_url}`, `closed_in_beads {at}`.
A section the tables do not hold is `not_reported`, never omitted, so a blank can't read as done.

### D6. Live updates

The app re-reads the board and `epic_runs.live` every 15 s while the board is on screen and a live
card is showing, on pull-to-refresh and on returning to the app; never in the background. (The app
receives no `kanban.run` events today; event-driven refresh is a follow-up.) A reply older than the one
shown (lower `cursor`) is dropped, so a card never steps back a phase on screen. A failed refresh
keeps the last board with its age ("Board from 3 min ago · reconnecting").

### D7. Build from existing pieces

Board tiles and columns from `KanbanBoardScreen` (cover list, unfolded columns, hinge-aware pane),
the wave from `WavyProgressIndicator`, the scalloped mark from the expressive shapes, notices from
`appNotices`. The live tint is `primaryContainer` blended toward the surface; the mark is `ShapeMark` in its busy
(morph) motion, the M3 Expressive loading shape the chat already uses, and the wave is
`WavyProgressIndicator`. Both stop when animations are disabled.

## Risks

- `bd` on the service PATH and its JSON shape: pinned by the handler's tests against real `bd`
  output; malformed output is an error state, never a partial board.
- Run-to-project mapping: a run whose repo matches no project shows nowhere (no guessing); its status
  stays reachable through `/epic status`.
- Large boards: the server caps rows (500) and says `truncated`; the app says so above the list.

## Non-goals

Writes of any kind, a whole-board dependency graph, cross-project aggregation, reading Beads or the
Kanban database from the phone directly.
