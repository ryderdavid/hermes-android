# Tasks

The preview prototype (`lib/preview/kanban_workflow_preview.dart`) is a
design reference only. None of these production tasks is started by it.

## 1. Contracts and authenticated read

- [ ] 1.1 Agree the structured handoff and integration fields with the hermes-agent `beads-kanban-handoff` runbook owner (run metadata keys or an equivalent structured record) and record the final names in `design.md`. Verify with a link to the merged runbook section and a captured `GET /tasks/{id}` payload from the disposable pilot showing those keys on real runs.
- [ ] 1.2 Add a typed Android client for `GET /api/plugins/kanban/board?board=<slug>` and `GET /tasks/{id}?board=<slug>` behind the existing connection's authentication and plugin consent, mapping 401/403, 404 (task or board), network failure and unsupported plugin to distinct errors. Verify with unit tests over captured payloads (`flutter test test/kanban_workflow_source_test.dart`).
- [ ] 1.3 Prove the authenticated, consented read on a device against a disposable board, including a refused read, an archived board (404), a dropped connection and reconnect. Verify with a recorded device session and the screenshots attached to the review; label simulated results separately.

## 2. Scoped loading, caching and invalidation

- [ ] 2.1 Key focus, trail and cached details by connection, board slug and task ID; clear on scope change, keep on refresh while the ID exists, and announce a focused card that left the board. Verify with widget tests for refresh, board switch and missing focus.
- [ ] 2.2 Load the focus's details on focus, its dependents' details for peers, and earlier stages on request; invalidate on `latest_event_id` change or manual refresh; keep the last read with its age when a refresh fails. Verify with widget tests using a fake source that fails the second read.

## 3. Workflow view

- [ ] 3.1 Promote the prototype's cover list (readiness, Waiting on, Unlocks, peers, earlier stages, attempts, evidence) into `lib/core/` on the real source, reusing `KanbanBoardCardDetail`, `KanbanBoardCardTile` and `KanbanColumnMark`. Verify with widget tests for a fan-in of three, a multi-stage chain, independent roots and a Kanban-only card.
- [ ] 3.2 Promote the unfolded graph and detail panes with hinge-aware split and list fallback. Verify with goldens for flat, half-open fold and hinge, and a 200% text test with no overflow.
- [ ] 3.3 Board entry: add the Workflow action to linked cards' details and the route with trail-aware Back. Verify with a widget test: writer → integrator → Back → Back returns to the Board with lane and selection unchanged.
- [ ] 3.4 Readiness reasons from structured state only (intake hold event, open parents, ready, scheduled, triage, running, block kinds, review, changes requested, done, archived). Verify with model tests that a summary mentioning a SHA changes nothing.
- [ ] 3.5 Attempts and evidence with provenance, including assignee versus run profile and workspace refusal with no write. Verify with widget tests for retry after crash and a base mismatch.
- [ ] 3.6 Integration block and A2UI checkpoint summary with distinct unknown and failed states and no actions. Verify with a renderer test asserting no Button in the payload and matching native lines.

## 4. Accessibility, localization and gate

- [ ] 4.1 TalkBack order (focus, Waiting on, Unlocks, peers, attempts, evidence), node relation labels, 48dp targets and reduced motion. Verify with semantics tests and a TalkBack pass on a device, reported separately.
- [ ] 4.2 Translate every Workflow string into all `lib/l10n/app_*.arb` catalogs and run `flutter gen-l10n`. Verify with a catalog check that no Workflow key is missing.
- [ ] 4.3 Production navigation entry only after 1.3 and 2.2 pass; until then keep the preview entry only. Verify by review of the navigation diff against the recorded device proof.

## Workflow follow-up

- Archive only after the production tasks land and the device proof is reviewed; this change does not apply or archive the hermes-agent pilot.
