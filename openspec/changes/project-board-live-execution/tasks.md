# Tasks

Branches: hermes-android `feature/project-board-live`; hermes-agent `local/epic-runner`.
Beads: app epic `hmy-cc3m` (tasks 2.x = hmy-cc3m.1-9); gateway epic `hermes-agent-7wa` (tasks 1.x = 7wa.1-5).
Visual source of truth: https://claude.ai/artifact/8CrzVFurfL9wDjoCsxoUsY (layout and behaviour;
colours from the theme).

## 1. Gateway reads (hermes-agent)

- [ ] 1.1 `projects.beads`: port the earlier handler, summary rows (D2), cap and `truncated`, tests against real `bd` output
- [ ] 1.2 `projects.beads.issue`: one issue in full (D3), tests
- [ ] 1.3 `epic_runs.live`: run-to-project mapping (D4), phases from `issue_phase`, route and calls, tests on isolated boards
- [ ] 1.4 `epic_runs.card`: the journey (D5), `not_reported` sections, tests
- [ ] 1.5 Contracts generated; all four answer -32601 on older Hermes through the probe; deploy

## 2. App (hermes-android)

- [ ] 2.1 Data layer: typed models and a source for the four reads, probe and unknown-method state, cursor ordering
- [ ] 2.2 Board: cover list with filter chips and unfolded columns, Board entry in project mode
- [ ] 2.3 Live tiles: turning mark, tint, wave, phase line, reduced motion, one controller per screen
- [ ] 2.4 Run strip and run filter
- [ ] 2.5 Issue sheet: Now panel, acceptance with evidence, folded text, dependency chips
- [ ] 2.6 Execution journey
- [ ] 2.7 Trust states: stale with age and Retry, not available, no Beads, not reported
- [ ] 2.8 l10n in every catalogue, widget tests, goldens (cover and unfolded, light and dark)
- [ ] 2.9 Device build, tag, install; device check
