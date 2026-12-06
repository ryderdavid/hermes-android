# Proposal

## Why

Hermes can now answer with native A2UI cards and show sandboxed HTML
artifacts (`generative-ui-and-interactive-artifacts`,
`inline-html-artifact-preview`, `fullscreen-artifact-canvas`), but nothing
says when each form is right, and there is no durable, revisable output.
A request like "make me a one-page briefing" ends as prose or a one-off
HTML file that cannot be revised without losing the original. The owner
wants text by default, a native visual only when it makes a decision or a
relationship clearer, and a real design artifact only when asked for one:
kept on the Mac, delivered to the phone, and revised by simply saying what
to change.

Client apply started 2026-11-30 (see tasks.md for the delivery order).
Preferences the owner has not settled are listed in `review.md` as
review decisions, not as decisions.

## Scope narrowed (2026-12-06)

This change now covers durable briefings and decks made through Open
Design, and nothing else. Two parts moved out when the Intelligent UI
plan was split into changes:

- The `visual-reply-selection` capability (how a reply's form is
  chosen) moved to `surface-guardrails-and-baseline`, together with
  tasks 3.1, 4.5 and 5.4. That change extends it with the L0 to L5
  escalation ladder and a fourth form, software UI mocks.
- Software UI mocks for apps the owner plans to build belong to
  `mock-studio` (scriptless HTML fragments, bundled platform token
  packs, `data-mid` patches). Open Design artifacts are not the source
  of truth for software the owner will implement.
- Review item R14 (network isolation for standalone artifacts) is now
  decided by `transcript-placement-and-streaming`: every HTML preview,
  including design artifacts, runs with `connect-src 'none'`, shows a
  static poster inline and runs live only when expanded. Design
  artifacts are already standalone, so nothing they need is lost.

## What Changes

- **Contextual reply form.** Text stays the default. A native A2UI surface
  (existing `ui_render` and Hermes catalog) is used only when it helps a
  decision, a comparison or a relationship, and is always paired with text.
  A durable artifact is created only when the owner asks for a durable
  output.
- **Visuals readable in place (owner confirmed).** A visual reply shows
  its content in the transcript without a tap. Rich chat cards and
  visualizations are native A2UI surfaces, rendered inline and in the
  expanded (full) view. The dedicated, editable `canvas` renderer stays
  React Flow; tldraw is a possible future change only.
- **Durable design artifacts on the Mac.** Requested durable outputs are
  produced through the Open Design MCP on the owner's Mac. Each has a
  stable project, artifact and revision reference fixed by a gateway
  export helper (`design_artifact_export`), which also checks that the
  file is standalone and under 5 MiB and stores every revision durably
  outside cache and scratch, never auto-pruned.
- **Delivery as standalone HTML.** The phone receives each revision as one
  self-contained HTML file through the existing `MEDIA:` path and shows it
  in the existing sandboxed preview card (no host bridge, injected CSP,
  full view via the existing Expand). No new renderer, tab, header or
  composer control. No tldraw.
- **Full view is a working view (owner confirmed, R4, R8, R10, R11).**
  Full view of an artifact or an expanded native surface keeps the
  existing composer, so the owner speaks or types while looking at the
  visual and never closes full view to speak; Send keeps full view open.
  It is the same composer widget, not a new control. The reply appears
  above the composer only once it is available, as the actual readable
  reply, not a teaser, and the exchange stays one conversation in the
  transcript. The visible subject is fixed when typing or dictation
  begins (an expanded comparison, never a briefing hidden behind it).
  Back returns the chat to where it was, with the draft and focus kept
  as appropriate.
- **Conversational revision (confirmed first-prototype path).** While a
  briefing is displayed, the owner says (existing composer dictation) or
  types "soften the headline". The request binds to the displayed revision
  without a tap. A new revision changing only what was asked is created
  and delivered, and in full view it replaces the displayed document in
  place; the original stays intact and reachable. The agent asks only
  when the target is
  ambiguous. The displayed revision is only a referent: thanks, questions
  and unrelated messages create no revision. A change aimed at an older
  revision while a newer one exists is treated as ambiguous, so newer
  changes are never silently dropped.
- **Revision history in the transcript.** Earlier revision cards stay as
  they were, marked as superseded, with access to other revisions through
  the card's existing actions sheet. History is derived from the file
  references in the transcript, so it holds after restart and offline
  without downloading older files.
- **Out of scope:** tap-to-target section feedback (not approved; open
  scope in `review.md`), any new voice system, tldraw (possible later,
  not in this change), replacing React Flow in the dedicated canvas, new
  app chrome, installing or configuring Open Design, and gateway
  production changes.
- **Reviewer suggestions not yet approved** (from the Claude Design and
  ChatGPT reviews): a visible referent label or contextual composer
  placeholder (R9), collapsing superseded previews and card action or
  caption limits (R7), the full-view host (R12), and network isolation
  for standalone artifacts (R14). Each is an open item in `review.md`,
  not a decision. The mocks' visual fidelity is not approved.
- **UI handoff is separate from durable delivery (owner confirmed,
  R13).** App UI work proceeds on fixture revision files and does not
  wait for proof that Open Design can create, revise and export
  standalone HTML. Durable briefing delivery is gated on that proof
  separately.
- **Release gates (aligned 2026-11-30 with the owner's delivery rule).**
  *Before an APK is delivered to the owner's Fold8:* only automated
  checks: `flutter analyze`, the full `flutter test` suite (fixture-based
  widget and unit tests for this change), release identity, signer
  fingerprint, version code above the installed build, and release
  ancestry (no installed fix dropped). *After delivery, on the Fold8:* the
  owner's manual acceptance: realistic phone-width light and dark review
  (G1), large text, TalkBack, reduced motion, fold/unfold and the keyboard
  in full view (G2), stale actions and history (G3), and the real
  briefing flow including export (G4, G5). Manual checks are never marked
  passed by an agent; every defect found is tracked as a bead and fixed
  in a follow-up build. Durable briefing delivery is not enabled until G4
  and G5 pass on a delivered build against the real Open Design backend
  and gateway helper; fixtures never stand in for that integration.

No **BREAKING** changes. A client or gateway without these pieces sees
ordinary text and ordinary HTML file cards.

## Capabilities

### New Capabilities

- `visual-reply-selection`: moved to `surface-guardrails-and-baseline`
  on 2026-12-06 (see "Scope narrowed").
- `design-artifacts`: durable, revisable artifacts produced on the Mac:
  stable references, standalone sandboxed delivery, conversational
  revision bound to the referent snapshotted at input start (including
  from full view with the existing composer, readable replies, in-place
  update and Back), preserved history, failure behaviour, accessibility
  and device conditions, and export.

### Modified Capabilities

None. The related capabilities (`ui-surfaces`, `native-surface-catalog`,
`chat-artifacts`) exist only in unarchived changes; this change adds new
capabilities beside them and does not modify their requirements. See
design.md, Archive order.

## Impact

- **App** (`hermes-android`): `lib/core/widgets/media_artifact_card.dart`
  (revision label, superseded state, revisions in the actions sheet),
  artifact identity parsed from the `MEDIA:` path,
  `lib/core/utils/html_artifact_preview.dart` (read the artifact reference
  from the document head, alongside the existing `hermes-color-scheme`
  opt-in), `lib/core/screens/chat_screen.dart` (track the displayed
  subject and snapshot it at input start; attach it as labelled context
  to the sent turn), the full
  view (`media_artifact_card.dart` `_showFullscreenPreview`, today a
  `Dialog.fullscreen` with no composer, and/or
  `lib/core/surfaces/workspace/surface_workspace.dart`; which one is an
  apply-time choice, R12) so it hosts the existing composer, reply text
  and in-place swap and restores the chat on Back, l10n keys in every
  `lib/l10n/app_*.arb`, tests under `test/`.
- **Gateway** (`~/Code/hermes-agent` fork, cross-repo): prompt guidance
  for reply form selection, referent handling and older-revision
  questions; a new `design_artifact_export` tool with durable
  per-artifact storage under the Hermes home. No new wire method is
  planned (review decision R3).
- **Mac:** an Open Design MCP server registered with the Mac Hermes. Not
  present on this Mac today (see design.md, Context); setting it up is a
  prerequisite, not part of this change.
- **References:** OpenAI plugin UI guidelines
  (<https://developers.openai.com/plugins/concepts/ui-guidelines>) and
  Google Design, "Expressive Design: Google's UX Research"
  (<https://design.google/library/expressive-material-design-google-research>).
  The app's existing design (`app-theming`, `expressive-components`,
  `chat-composer` specs) takes precedence over both.
