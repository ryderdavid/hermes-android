# Proposal: project board with live execution

## Why

In project mode the app has no view of the project's plan. A developer can't see the project's
Beads issues from the phone, and can't watch an epic run deliver them except through `/epic status`
text in a chat. Two earlier efforts stopped short: a read-only Beads tab (hmy-6p9.2, never merged,
gateway method never installed) and a Kanban execution board on synthetic data only
(`feat/hermes-kanban-board`, `design/android-kanban-workflow`).

Ryder signed off on one design on 2026-12-04 (canvas "Hermes Android: project board and live
execution", https://claude.ai/artifact/8CrzVFurfL9wDjoCsxoUsY): one board, two depths. The project
board shows the plan; an issue that a running epic run is working on comes alive on that board and
opens into its execution journey.

## What Changes

- **Project board** (project mode only): the active project's Beads issues grouped by status
  (In progress, Ready, Blocked, Done), perles-style, read through the Hermes gateway. Cover screen: one
  list with status filter chips. Unfolded: columns on one pane, the issue sheet on the other, clear of
  the hinge.
- **Live issues**: an issue with a card in a running epic run is the only thing on the board that
  moves. Its mark becomes the turning scalloped shape, its card takes a tinted container, the wave
  from the reading bar runs along its foot, and one line names the phase from Hermes
  (`issue_phases`): Queued, Working, Handed off, Verifying, Landing, Landed, Needs you. Reduced motion:
  nothing turns or drifts; the phase line stays.
- **Run strip**: a running epic run for this project shows a strip above the board ("3 of 6 done ·
  2 being worked on"); it filters the board to the run's issues.
- **Issue sheet**: what the issue is, whether anyone is on it (a Now panel, live issues only, opening
  Execution), and what done means: the acceptance criteria, ticked one by one by the run's handoff
  evidence, each naming its source. Description, design and notes fold to three lines; dependencies
  are chips that open their issue.
- **Execution view**: one card's journey down the screen: Picked up, Worked (every attempt, failed
  ones too), Handed off, Verifying, Landed, Closed in Beads. Picked up, handed off, landed and closed
  stay separate truths; a commit is never shown as closed.
- **Trust states**: a stale board stays visible with its age while it reconnects; an older Hermes
  without the reads says "not available on this Hermes yet" (never sample data); a project with no
  `.beads` says so; any value Hermes did not record reads "Not reported".
- **Gateway reads** (hermes-agent, read-only, profile-scoped, probed with -32601 fallback):
  `projects.beads`, `projects.beads.issue`, `epic_runs.live`, `epic_runs.card`.

Read-only in this change. Moving issues between statuses from the phone is hmy-6p9.3.

## Capabilities

### New Capabilities

- `project-board`: the project's Beads issues on a status board, live epic-run issues highlighted,
  an issue sheet and an execution journey, all read-only.

## Impact

- hermes-agent: four read methods in `tui_gateway`, their contracts and tests. No writes, no new
  tables. `epic_runs.live` and `epic_runs.card` reuse `kanban_run_issue_status.issue_phases` and the
  epic-run tables, so the phone and `/epic status` always agree.
- hermes-android: a Board entry in project mode, new screens built from existing pieces (board tiles,
  the wavy indicator, the expressive shapes, pill notices, worker transcripts), l10n in every catalogue,
  widget tests and goldens.
- Supersedes the synthetic-only Workflow preview (`android-kanban-workflow-view`) for epic runs; its
  four-truths rule and its trust states carry over.
