# Review assets: Workflow prototype (synthetic, preview only)

Nothing here is live data, device evidence, or proof the
`beads-kanban-handoff` pilot ran.

## Replay the walkthrough

```bash
flutter run -t lib/preview/kanban_workflow_preview.dart
flutter run -t lib/preview/kanban_workflow_preview.dart \
    --dart-define=KANBAN_WORKFLOW_STEP=targetMoved
```

The chip at the bottom left of the preview frame picks a step or fails every
read. A step change refreshes the same board, so card IDs, the Board's lane
and selection, and the Workflow's focus and trail carry over.

| Step | Open | Shows |
|---|---|---|
| `intakeHeld` | any lane card | three held cards; codex link not yet on the issue |
| `intakeRecovered` | codex | same card id adopted after a lost create response |
| `integratorWaiting` | integrator | released first; Waiting on two held writers |
| `writersRunning` | codex | workspace refusal (no write), crash, active retry on one id |
| `parentsDone` | integrator | ready; both handoffs reported |
| `missingHandoff` | integrator | ready, but codex handoff missing checks |
| `archivedParent` | integrator | archived codex satisfies scheduling, no handoff |
| `partialRead` | integrator | codex details refused; evidence unknown |
| `integrationRunning` | integrator | separate checkout, nothing recorded yet |
| `combinedFailed` | integrator | combined test fails; landing not attempted |
| `targetMoved` | integrator | destination expected vs observed; landing refused |
| `verified` | integrator | landed on unchanged destination; coordinator accepted |

`Assemble the sample status report` is a Kanban-only flow (no Beads link):
three independent roots, a two-stage chain and a fan-in of three.
`Draft sample reply notes` records a chat origin (not a dependency).

## A2UI checkpoint payload

`integration-checkpoints-a2ui.json` is the exact payload the prototype
renders for the integration card at `targetMoved`, drawn by the app's
`A2uiSurfaceRenderer` in `SurfaceCard`. It is a `Column` with a source
caption and six `StatusRow`s (scheduler, handoffs, combined, landing,
publication, issue), with no Button, input or action.
`test/kanban_workflow_preview_test.dart` fails if the rendered payload and
this file differ (regenerate with `UPDATE_KANBAN_WORKFLOW_ASSET=1`).
