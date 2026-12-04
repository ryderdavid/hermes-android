# Proposal

## Why

The Android Kanban board (synthetic preview, `KanbanBoardScreen`) shows status
columns only. That cannot explain a Beads-to-Kanban handoff: which cards a job
is waiting on, what it unlocks, why a schedulable card is still not
evidence-ready, how many attempts one card took, and whether integration,
landing and issue closure actually happened. The hermes-agent change
`beads-kanban-handoff` (proposal, design, tasks and the
`beads-kanban-dispatch` spec, all six pilot tasks still unchecked) defines
that workflow; Android needs a read-only way to follow it on a cover screen
and an unfolded screen without inventing data the board does not report.

This change is a companion design. It does not claim the pilot ran, and it
does not authorize wiring live data, applying the pilot, or shipping.

## What Changes

- Add a **Workflow** view of the same board cards beside the existing status
  Board. From any linked card's details, one tap opens Workflow focused on
  that card; Back returns through the cards visited, then to the Board with
  its lane, scroll and selection unchanged.
- On a cover screen, Workflow is one scrolling column for the focused card:
  its readiness reason, **Waiting on** (open and satisfied prerequisites),
  **Unlocks**, peers that feed the same dependent (only when a dependent's
  details were read), earlier stages on request, attempt history, and
  handoff or integration evidence. No pinch, drag or sideways scroll.
- On an unfolded screen, Workflow shows a focused graph (earlier stage,
  prerequisites, focus and peers, dependents) with arrows from prerequisite
  to dependent, beside the card's details. Panes stay clear of a separating
  hinge; narrow panes and large text fall back to the list.
- Keep four things visibly separate for each card: scheduler readiness,
  reported handoff evidence, integration and landing outcomes, and Beads
  issue acceptance or closure. `done`, `archived`, a commit or a landing is
  never shown as any of the others.
- Show every attempt of one card under the same card ID (retry, crash,
  workspace check refusal), with the assignee and the profile each run
  actually used when they differ.
- Read structured fields only. Edges come from task-detail links, never from
  board counts; roles, links and evidence come from structured sources or
  are labeled proposed, fixture-only or unavailable. Free text is displayed,
  never parsed.
- Distinguish loading, empty, not found, permission denied, failed and
  unavailable reads per card, and keep a stale read visible with its age
  while a refresh fails.
- Use the app's native A2UI renderer for one bounded, action-free evidence
  summary; Flutter owns navigation, the graph and the list.
- Ship nothing in this round beyond a preview-only prototype on synthetic
  data (`lib/preview/kanban_workflow_preview.dart`). Production work is the
  unchecked task list, gated on an authenticated, consented Android read of
  the intended board and its reconnect behavior.

## Capabilities

### New Capabilities

- `kanban-workflow-view`: a read-only Android view of a Kanban board's
  dependency structure, attempts and evidence for a focused card, adaptive
  across cover and unfolded postures, with readiness, evidence, landing and
  closure kept distinct and every value traced to its source.

### Modified Capabilities

None. The board itself has no published spec yet; this change adds its
Workflow companion without changing existing requirements.

## Impact

- **Preview prototype (this round):** `lib/preview/kanban_workflow_preview.dart`
  and `lib/preview/kanban_workflow/` (fixture models, fixture walkthrough,
  views, A2UI payload). Two null-default seams on the existing board,
  `KanbanBoardScreen.detailExtras` and `KanbanBoardScreen.reloadWhen`, and
  `KanbanBoardCardDetail.extras`; with them unset the board renders exactly
  as before (original goldens unchanged). New English strings in
  `lib/l10n/app_en.arb` (other catalogs untranslated, as for the board).
- **Tests:** `test/kanban_workflow_preview_test.dart`,
  `test/goldens/kanban_workflow_golden_test.dart` and
  `test/goldens/kanban_workflow/*.png`.
- **Contracts read (no change requested):** dashboard plugin
  `GET /api/plugins/kanban/board`, `GET /tasks/{id}`, `GET /runs/{id}` on
  hermes-agent `0c0989ce`. Handoff, integration, role, batch and closure
  fields are not canonical there; they are listed as contract gaps in
  `design.md`, not assumed.
- **Untouched:** the hermes-agent pilot change, `chat-kanban-threads`,
  gateway, providers, backend, trackers. No production navigation entry, no
  live read, no write control.
