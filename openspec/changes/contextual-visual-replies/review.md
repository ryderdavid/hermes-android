# Review decisions

Owner decisions this proposal does not settle. Each has a proposed
default so planning could continue; none is approved until the owner says
so.

## Settled

- **Revision targeting (2026-11-29, owner: "I would expect to say it").**
  Conversational revision is the first-prototype path: say (existing
  dictation) or type "soften the headline" while viewing a briefing; it
  binds to the displayed revision with no tap; the original is kept; the
  agent asks only if the target is ambiguous. No new voice system.

## Fable review reconciliation (2026-11-29)

Applied within the settled decision above; no UX decision or gate
changed.

- **Context is a referent.** The `[viewing artifact]` line names what is
  on screen, not an intent to revise. Thanks, questions and unrelated
  messages create no revision; unrelated ones do not mention the artifact
  (design D5; spec "The displayed revision is a referent, not a change
  request"; task 3.2).
- **Older-revision edits.** A change aimed at a non-head revision counts
  as ambiguous: the agent says which revision is latest and asks before
  creating anything. Starting from the older one yields a new head that
  records its base and says newer changes are excluded. Task 1.2 probes
  whether the backend supports this (design D6, D10; spec "Editing an
  older revision never silently displaces newer changes", "A revision
  started from an older one is a new head"; tasks 1.2, 3.4).
- **Export helper and storage.** A named gateway tool,
  `design_artifact_export`, fixes identity, checks standalone and size,
  and writes immutable files to durable per-artifact storage that is
  never auto-pruned. The app derives history from `MEDIA:` paths, not
  file bytes. Gateway work is no longer prompt-only (design D3, D4, D7,
  D9, Migration Plan; spec requirements "Artifacts have stable
  references", "References follow fixed identity rules", "A gateway
  export helper validates every revision file", "Revision files are
  written once", "Revision files are stored durably", "History does not
  depend on downloaded files"; tasks 3.3, 4.1, 4.2, 6.2).

## Release gates (all required before any device release)

- **G1.** Realistic phone-width (360dp, 412dp) light and dark mock review,
  approved by the owner (tasks 2.1–2.2).
- **G2.** Large text (largest system scale), TalkBack, reduced motion
  (task 6.1).
- **G3.** Stale actions and history across reload, reconnect, restart
  (task 6.2).
- **G4.** Export compatibility on device. **Not yet proven** (task 7.2).

## Open

- **R1. Which Open Design.** `nexu-io/open-design` macOS app (`od mcp`,
  README says read-only by default) or OpenDesign (`od-mcp` with
  `od_capture_revision` / `od_list_revisions`)? Neither is installed or
  configured on this Mac. Blocks group 2 onward.
- **R2. Section feedback scope.** Is whole-artifact conversational
  revision enough, or is tap-a-section feedback wanted later? Default:
  whole-artifact only; section targeting is **not approved** and not
  planned. Adding it would need a channel out of the no-bridge preview.
- **R3. Reference transport.** Default: identity in the helper-written
  `MEDIA:` path, repeated in HTML head meta (no gateway contract change).
  Head meta alone would require the app to fetch or cache every revision
  file to derive history; the path and `display_metadata` do not.
  Alternative: gateway `display_metadata` on the tool row (needed if
  revisions made outside the chat should be listed).
- **R4. Composer over fullscreen.** Default: no; close fullscreen, then
  speak or type. Alternative (OpenAI pattern): keep the composer visible in
  fullscreen. That is new chrome and needs owner approval.
- **R5. Timeline component.** Default: `Table`/`Diagram`. Alternative: a
  catalog `Timeline` component.
- **R6. Offering artifacts.** May the agent offer ("Want this as a
  one-pager?") in text, or must the owner ask unprompted? Default: offer
  in text allowed, create only on a yes.
- **R7. Superseded presentation.** Exact label, and whether superseded
  cards collapse their preview. Default: keep the preview, add a label.
  Decided at the mock review (gate G1).
