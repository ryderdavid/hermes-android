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

This is a planning-only proposal. Preferences the owner has not settled
are listed in `review.md` as review decisions, not as decisions.

## What Changes

- **Contextual reply form.** Text stays the default. A native A2UI surface
  (existing `ui_render` and Hermes catalog) is used only when it helps a
  decision, a comparison or a relationship, and is always paired with text.
  A durable artifact is created only when the owner asks for a durable
  output.
- **Durable design artifacts on the Mac.** Requested durable outputs are
  produced through the Open Design MCP on the owner's Mac. Each has a
  stable project, artifact and revision reference fixed by a gateway
  export helper (`design_artifact_export`), which also checks that the
  file is standalone and under 5 MiB and stores every revision durably
  outside cache and scratch, never auto-pruned.
- **Delivery as standalone HTML.** The phone receives each revision as one
  self-contained HTML file through the existing `MEDIA:` path and shows it
  in the existing sandboxed preview card (no host bridge, injected CSP,
  fullscreen via the existing Expand). No new renderer, tab, header or
  composer control. No tldraw.
- **Conversational revision (confirmed first-prototype path).** While a
  briefing is displayed, the owner says (existing composer dictation) or
  types "soften the headline". The request binds to the displayed revision
  without a tap. A new revision is created and delivered; the original
  stays intact and reachable. The agent asks only when the target is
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
  scope in `review.md`), any new voice system, tldraw, new app chrome,
  installing or configuring Open Design, and gateway production changes.
- **Release gates** (all required before any device release): realistic
  phone-width light and dark mock review approved by the owner; large
  text, TalkBack and reduced motion; stale actions and history; on-device
  export compatibility, which is **not yet proven**.

No **BREAKING** changes. A client or gateway without these pieces sees
ordinary text and ordinary HTML file cards.

## Capabilities

### New Capabilities

- `visual-reply-selection`: how a reply's form is chosen (text, native
  surface, durable artifact), the text pairing rule, and the no-new-chrome
  rule.
- `design-artifacts`: durable, revisable artifacts produced on the Mac:
  stable references, standalone sandboxed delivery, conversational
  revision bound to the displayed revision, preserved history, failure
  behaviour, accessibility and export.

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
  revision; attach it as labelled context to the next turn), l10n keys in
  every `lib/l10n/app_*.arb`, tests under `test/`.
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
