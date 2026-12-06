# Review decisions

Owner decisions, settled and open. Each open item has a proposed default
or says what it blocks, so planning could continue; no open item is
approved until the owner says so.

## Settled

- **Revision targeting (2026-11-29, owner: "I would expect to say it").**
  Conversational revision is the first-prototype path: say (existing
  dictation) or type "soften the headline" while viewing a briefing; it
  binds to the displayed revision with no tap; the original is kept; the
  agent asks only if the target is ambiguous. No new voice system.
- **R4. Composer in full view (2026-11-29, owner confirmed after the
  Claude Design and ChatGPT mock reviews).** Full-view visuals keep the
  same composer. The owner never has to close full view to speak or
  type. The composer in full view is the existing composer widget, not
  a new control, and Send keeps full view open. This replaces the old
  default "close full view to speak", which no longer applies anywhere
  in this packet (design D5, D11; spec "Full view keeps the existing
  composer", "Native surfaces render inline and expanded"; tasks 5.3,
  5.4).
- **R11. Replies in full view (2026-11-29, owner approved).** After a
  send from full view, the reply appears above the composer only when a
  reply is available; before that there is no empty strip or
  placeholder. It is the actual, readable reply text, not a teaser,
  summary or "new reply" chip. The same message and reply appear once in
  the transcript, as one conversation, not as a separate thread. A
  question or thanks never edits the document (design D11; spec
  "Replies are readable in full view"; task 5.3). Its exact size and
  styling are reviewed at G1.
- **In-place edit in full view (2026-11-29, owner approved; settles the
  open part of R10).** A requested edit updates the document displayed
  in full view in place to the new revision. The edit changes only what
  was asked for; earlier revisions are kept unchanged and stay reachable
  from their transcript cards. The older-revision safeguards (D10) still
  apply first: if the displayed revision is not the head, the agent asks
  before creating anything. Interpretation recorded: "in place" applies
  to full view; in the transcript, the earlier card stays unchanged and
  marked superseded, and the new revision arrives as a new card in the
  reply (design D11, D14; spec "A requested edit updates full view in
  place"; task 5.5).
- **R8. Referent snapshot at input start (2026-11-29, owner approved).**
  The visible subject (artifact revision or native surface) is fixed
  when typing or dictation of a draft begins, not when Send is pressed.
  Scrolling or a newly arrived revision during input does not change it.
  With a native comparison expanded over a briefing, the subject is the
  comparison; a hidden briefing is never the referent (design D5; spec
  "The referent is fixed when input begins"; task 5.1).
- **R10. Back restores the chat (2026-11-29, owner approved).** Leaving
  full view (system Back or the existing close) returns the transcript to
  the place it was at before full view opened. The draft is kept; focus
  is restored as appropriate (composer focus kept if the composer had it,
  otherwise focus returns to the card or surface that opened full view)
  (design D11; spec "Back restores the chat"; task 5.6).
- **R12 device conditions (2026-11-29, owner approved as test
  scenarios).** Full view is tested for fold and unfold, the on-screen
  keyboard, TalkBack and large text (spec "Full view holds up under
  device conditions"; tasks 6.1, 6.3). G2 now covers these in full view.
  Which host (existing dialog or `SurfaceWorkspaceHost`) stays an
  apply-time choice (R12 below).
- **R13. UI handoff is not blocked by the Open Design proof (2026-11-29,
  owner approved).** Mocks, app UI work and UI review (groups 2, 4, 5, 6)
  proceed with fixture revision files that follow D4's path rules. They
  do not wait for R1 or for proof that Open Design can create, revise and
  export standalone HTML (task 1.2). Durable briefing delivery is gated
  separately (gate G5; tasks 1.2, 3.3, 3.4, 7.1, 7.2).
- **Visual contents are visible without taps (2026-11-29, owner
  confirmed).** A visual reply shows its content in the transcript
  without the owner having to tap, expand or open anything first. Expand
  and full view are optional (design D12; spec "Visual content is
  visible without a tap"; task 4.5).
- **Rich cards are native A2UI, inline and expanded (2026-11-29, owner
  confirmed).** Rich chat cards and visualizations are native A2UI
  surfaces from the existing catalog, rendered inline in the transcript
  and in the expanded (full) view, with content visible without taps
  (design D13; spec "Native surfaces render inline and expanded"; task
  5.4).
- **Dedicated Canvas stays React Flow (2026-11-29, owner confirmed).**
  The dedicated, editable `canvas` renderer remains React Flow. tldraw
  is a possible future change only; it is out of scope here (design D8,
  D13; spec "The dedicated canvas stays React Flow"; task 5.4).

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

## Design feedback received (2026-11-29), not yet approved

Two design reviews were received: a Claude Design canvas (12 artboards,
annotations n1–n12) and a ChatGPT review packet (`DESIGN-REVIEW.md`,
which labels its own table "Proposed decisions (not approvals)"). Both
are HTML/browser mocks, not Flutter or device evidence, and neither
counts as gate G1. Only the behaviours under "Settled" above were
confirmed by the owner; the mocks' visual fidelity (layout, sizes,
labels, colours, copy) is not approved. Everything else from those
reviews is recorded below as an open item; none is approved.

## Release gates

**Aligned 2026-11-30 (owner's delivery rule).** Earlier wording made
G1–G3 prerequisites of "any device release"; that contradicted the
owner's rule for hands-on builds and is replaced:

- **Before delivery (automated, agent-run):** `flutter analyze`, full
  `flutter test`, release identity test, signer fingerprint, version
  code above the installed build, and release ancestry (the build keeps
  every fix already on the phone).
- **After delivery (manual, owner-run on the Fold8):** G1–G3 below, and
  the real briefing flow including export (G4, G5) once the backend
  exists. An agent never marks a manual check passed. Each defect found
  becomes a bead and is fixed in a follow-up build.
- G4 and G5 still gate *enabling durable briefing delivery*; they do not
  block the UI handoff (R13). Fixture tests do not count toward G4/G5.

- **G1.** Realistic phone-width (360dp, 412dp) light and dark mock review,
  approved by the owner (tasks 2.1–2.2). The received Claude Design and
  ChatGPT mocks are inputs to this review, not its approval.
- **G2.** Large text (largest system scale), TalkBack, reduced motion,
  including full view with the composer, plus fold/unfold and the
  on-screen keyboard in full view (tasks 6.1, 6.3).
- **G3.** Stale actions and history across reload, reconnect, restart
  (task 6.2).
- **G4.** Export compatibility on device. **Not yet proven** (task 7.2).
- **G5.** Durable briefing delivery: the chosen Open Design (R1) proven
  able to create, revise and export standalone HTML (task 1.2), the
  `design_artifact_export` helper passing its tests (task 3.3), and the
  end-to-end flow on a real phone (task 7.1). **Not yet proven.**

## Open

- **R1. Which Open Design.** `nexu-io/open-design` macOS app (`od mcp`,
  README says read-only by default) or OpenDesign (`od-mcp` with
  `od_capture_revision` / `od_list_revisions`)? Neither is installed or
  configured on this Mac. Blocks durable briefing delivery (G5: tasks
  1.2, 3.3, 3.4, 7.1, 7.2). Does not block the UI handoff (R13).
- **R2. Section feedback scope.** Is whole-artifact conversational
  revision enough, or is tap-a-section feedback wanted later? Default:
  whole-artifact only; section targeting is **not approved** and not
  planned. Adding it would need a channel out of the no-bridge preview.
  Both design reviews also defer tap-to-target.
- **R3. Reference transport.** Default: identity in the helper-written
  `MEDIA:` path, repeated in HTML head meta (no gateway contract change).
  Head meta alone would require the app to fetch or cache every revision
  file to derive history; the path and `display_metadata` do not.
  Alternative: gateway `display_metadata` on the tool row (needed if
  revisions made outside the chat should be listed).
- **R5. Timeline component.** Default: `Table`/`Diagram`. Alternative: a
  catalog `Timeline` component. The ChatGPT review proposes the default.
- **R6. Offering artifacts.** May the agent offer ("Want this as a
  one-pager?") in text, or must the owner ask unprompted? Default: offer
  in text allowed, create only on a yes. The ChatGPT review proposes the
  default.
- **R7. Superseded presentation.** Exact label, and whether superseded
  cards collapse their preview. Both reviews suggest collapsing
  superseded revisions to a compact row and giving only the head a live
  preview (Claude n3/n4; ChatGPT R7). Default unchanged until the owner
  decides at G1: keep the preview, add a label. Any collapse must stay
  consistent with the settled "visible without taps" decision, at least
  for the head; whether that decision also covers superseded revisions
  is part of R7. Also open here (reviewer suggestions): at most two
  inline actions and no footer on a card (Claude n2), and one caption
  line under a chromeless card (Claude n3).
- **R9. Visible referent before send (reviewer suggestion).** A
  composer label such as "About r3" after returning from full view,
  cleared after one send or on dismiss and never set by scrolling alone
  (Claude n8); an older revision announcing "You're on r1. r3 is the
  latest." before the owner speaks (Claude n9); a contextual composer
  placeholder such as "Change or ask about r2…" (Claude mocks). Default:
  not built until approved; any of these would need a chrome check
  against the "no new composer control" rule.
- **R12. Full-view host (apply-time choice made 2026-11-30, owner to
  confirm at Fold8 acceptance).** Built on `SurfaceWorkspaceHost` for
  both artifacts and expanded A2UI surfaces: it already keeps its subtree
  across fold, unfold and rotation, and at or above 840dp the chat (with
  its composer) sits beside it. Below 840dp the host shows the chat's
  composer under the full view. Reversible if the owner prefers the
  dialog. Original item follows.
- **R12 (original). Full-view host (reviewer suggestion).** Whether full view
  extends `SurfaceWorkspaceHost` (840dp split breakpoint, keeps its
  subtree across fold) as the ChatGPT review suggests, or keeps the
  existing fullscreen dialog. Default: decided at apply with the owner;
  either host must pass the approved device scenarios (fold, keyboard,
  TalkBack, large text).
- **R14. Network isolation for standalone artifacts (reviewer
  suggestion).** Consider a narrower content policy for durable
  standalone artifacts in addition to the helper's standalone check.
  Default: no sandbox or CSP change (design, Security considerations).
  **Decided 2026-12-06 elsewhere:** `transcript-placement-and-streaming`
  sets `connect-src 'none'` for every HTML preview and shows a poster
  inline, live only when expanded.
