# Tasks

Planning only until the owner starts apply. Groups 2 onward wait on the
review decisions they name in `review.md`.

## 1. Review decisions and prerequisites

- [ ] 1.1 Get owner answers to R1–R7 in `review.md` and record each with
  its date. Verify with `review.md` showing no item under "Open" without
  an answer or an explicit deferral.
- [ ] 1.2 With the owner's chosen Open Design (R1) already set up by the
  owner, confirm read-only that its MCP can create a project, write a
  file, capture and list revisions, and export standalone HTML. Also
  probe non-head revision (D10): with r1 and r2 present, can a revision
  be created from r1, and if not, can r1's content be captured as a new
  revision? Record what number Open Design's own list gives the result.
  Verify with a transcript of the tool list, one capture/list round trip
  and the non-head probe saved under `docs/mockups/visual-replies/`; if
  neither non-head path works, record that D10's "say so and offer the
  head" branch is the only one built.
- [ ] 1.3 Record the base SHAs of the app and gateway worktrees and their
  baseline checks. Verify with `flutter analyze && flutter test` output
  and the gateway's test command output noted in the task log.

## 2. Phone-width mocks and design review (gate G1)

- [ ] 2.1 Draw HTML mocks at 360dp and 412dp width, light and dark, of
  the acceptance flow: text reply, timeline surface, briefing r1 card,
  r2 card with r1 superseded, actions sheet with siblings, fullscreen.
  Use the app's real tokens and the existing card. Verify with files
  under `docs/mockups/visual-replies/` and screenshots of every state.
- [ ] 2.2 Owner review of the mocks, including R7. Verify with the
  approved version recorded in `review.md`.

## 3. Gateway reply-form and revision guidance (cross-repo)

- [ ] 3.1 Extend the `ui_surfaces` prompt section with the text-first,
  surface-for-decisions and artifact-on-request rules. Verify with prompt
  fixture tests covering the slip, timeline, briefing and simple-fact
  cases.
- [ ] 3.2 Add guidance that `[viewing artifact]` context is a referent
  (D5): the agent first decides whether the message is a change request;
  only then is the displayed revision the target, with the only artifact
  used otherwise and a question when several exist. Verify with fixtures:
  displayed head → revision; "thanks" → no revision; question about the
  artifact → answer, no revision; unrelated question → no revision and no
  mention of the artifact; single artifact none displayed → revision;
  two artifacts none displayed → asks.
- [ ] 3.3 Add the `design_artifact_export` tool (D9, proposed
  `tools/design_artifact_export.py`) and its durable storage root (D3),
  confirmed against the fork's `HERMES_HOME` layout and outside every
  pruned directory. Verify with helper tests: rejects CDN-linked,
  protocol-relative, CSS `@import`/`url()`, oversized (>5 MiB after
  injection) and bad-id exports with no file or manifest entry left;
  accepts a self-contained export and injects both meta tags; refuses to
  overwrite an existing revision path; next `N` is correct after a
  gateway restart (manifest reload); a prompt fixture shows the agent
  reports a rejection in text and announces no revision.
- [ ] 3.4 Add non-head guidance (D10). Verify with fixtures: viewing r1
  with r2 present → states r2 is latest and asks, creates nothing;
  "go back to r1 and…" → r3 with `parent_n=1` and reply says r2's changes
  are not included; "apply it to the latest" → revision of r2, no
  question; backend unable to branch → text explanation and offer to
  apply to r2.

## 4. App: artifact reference and revision card

- [ ] 4.1 Parse artifact identity from the `MEDIA:` path (D4) and the
  `hermes-artifact` meta as plain text beside the colour-scheme opt-in.
  Verify with unit tests: path valid, non-matching and traversal
  attempts; meta valid, missing, malformed, oversized, markup-injected
  and disagreeing with the path (→ ordinary card).
- [ ] 4.2 Show the revision number on the card and "Superseded" for every
  revision that is not the head (highest `N`) of the same artifact in the
  chat, derived from paths only. Verify with widget tests in
  `test/media_artifact_card_test.dart`, including an r3 with
  `parent_n=1` making r2 superseded.
- [ ] 4.3 List sibling revisions in the existing actions sheet; choosing
  one scrolls to its card. Verify with a widget test and no new widget in
  the app bar, header or composer (golden comparison of a chat with and
  without artifacts).
- [ ] 4.4 New strings in every `lib/l10n/app_*.arb`. Verify with
  `flutter gen-l10n`, `flutter analyze` and
  `tools/check_no_hardcoded_colors.sh`.

## 5. App: displayed revision and conversational revision

- [ ] 5.1 Track the displayed revision (fullscreen first, then most
  visible card). Verify with widget tests that scroll between two
  revisions and open fullscreen.
- [ ] 5.2 Attach the labelled `[viewing artifact]` context to the next
  typed or dictated message, references only. Verify with a test on the
  submitted payload and that no artifact content is included.

## 6. Accessibility, motion and stale state (gates G2, G3)

- [ ] 6.1 TalkBack labels for title, revision and superseded state;
  200% font scale without clipping; no animation under reduced motion.
  Verify with additions to `test/accessibility_guidelines_test.dart` and
  `test/surface_reduced_motion_test.dart` passing, plus a TalkBack pass on
  a real phone recorded in the task log.
- [ ] 6.2 Stale actions and history: a stale surface action shows a
  visible refusal; superseded cards stay correct after history reload,
  reconnect and app restart. Verify with widget tests (including restart
  with network off and the r1 file never downloaded: label, superseded
  state and siblings still correct; an unfetchable file shows the
  unavailable state with its own revision number) and a device check of
  the same offline restart.

## 7. Acceptance flow and release gates

- [ ] 7.1 Run on a real phone against the staging gateway: project slip
  (text) → hypothetical timeline (surface) → one-page briefing (r1) →
  "soften the headline" spoken and typed (r2, r1 intact). Verify with a
  screen recording under `docs/mockups/visual-replies/` and Open Design's
  revision list showing r1 unchanged.
- [ ] 7.2 Gate G4, export: share r1 and r2 to Chrome and Files on the
  phone and open them offline. Verify with screenshots. Until done, the
  release notes state export is not proven on device.
- [ ] 7.3 Confirm gates G1–G4 are met before any device release. Verify
  with each gate's evidence linked in `review.md`.

## Workflow follow-up

- Archive `generative-ui-and-interactive-artifacts`,
  `inline-html-artifact-preview` and `fullscreen-artifact-canvas` before
  this change (design.md, Archive order).
