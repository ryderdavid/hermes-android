# Review notes

- **Archive order:** `generative-ui-and-interactive-artifacts` first,
  because it creates `canvas-artifacts`, then this change. Until then,
  `openspec validate android-canvas-chat-drawer --strict` reports INFO
  "Archive would refuse this delta … target spec does not exist" for
  `specs/canvas-artifacts/spec.md`. This is expected.
- **Overlap checked, not edited:** `contextual-visual-replies` (artifact
  full view, D11 footer, approval-over-full-view rule) and
  `fullscreen-artifact-canvas` (sandboxed HTML fullscreen) keep their
  requirements. The drawer replaces the full-view footer only for canvas
  workspaces.
- **Approved source:** `assets/canvas-chat-drawer.r1.html`, sha256
  `7e63f41326b7e9630d9163fe9db021664795f2745d36efcc4ea85435c7ec2d65`
  (Open Design `hermes-canvas-chat-drawer`, revision
  `63ac1bb4-5993-404c-9875-2fbfdf158cd2`). Unchanged copy.
- **Tracker:** bead `hermes-agent-05m` in the coordinator's
  `~/.beads-planning`. This branch writes no tracker entries.
