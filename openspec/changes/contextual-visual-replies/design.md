# Design

## Context

**Scope narrowed 2026-12-06.** This change now covers Open Design
briefings and decks only. `visual-reply-selection` and tasks 3.1, 4.5
and 5.4 moved to `surface-guardrails-and-baseline`; software UI mocks
belong to `mock-studio`; preview network isolation (R14) is decided by
`transcript-placement-and-streaming`. Decisions D1, D2, D12 and D13
below still explain the reply-form rules and are cited from there as
"cvr D1" and so on. Gateway code cites this change's D-numbers (for
example `ui_surfaces/guidance.py` cites D1, D2 and D5); they are kept
unchanged so those citations stay valid.

See proposal.md for motivation. Checked on 2026-11-29 in worktree
`/Users/ryder/Code/hermes-android-visual-replies`, branch
`docs/contextual-visual-replies`, based on `29836df9` (you.38). Line
numbers drift; the apply phase re-reads.

**What already exists in the app**

- Native surfaces: renderer ids `a2ui` and `canvas`
  (`lib/core/surfaces/surface_wire.dart:34-66`). Catalog components
  (`lib/core/surfaces/a2ui/hermes_v1.json`) include `Table`, `Diagram`,
  `Chart`, `OptionCompare`, `DecisionCard`, `StatusRow`; there is **no
  `Timeline` component**. Stale actions are already refused by the
  gateway with `stale_revision` (`surface_wire.dart:728`).
- HTML artifacts: a `MEDIA:` ref to `.html`/`.htm` renders in
  `MediaArtifactCard` (`lib/core/screens/chat_screen.dart:6630`) through
  `HtmlArtifactPreview` (`lib/core/widgets/html_artifact_preview.dart`):
  JavaScript on, no `addJavascriptInterface`, file/content access off,
  every navigation prevented, CSP injected
  (`lib/core/utils/html_artifact_preview.dart:45`), 5 MiB cap (`:20`),
  final messages only.
- The CSP allows `https:` scripts, styles, images, fonts and `connect-src`.
  A CDN-dependent artifact therefore renders online but not offline or
  after export. "Standalone" must be enforced at creation, not assumed.
- Light/dark: a document that opts in with
  `<meta name="hermes-color-scheme" content="adaptive">` gets
  `data-hermes-color-scheme` set from the app theme, updated in place
  (`utils/html_artifact_preview.dart:112` and the widget's
  `didChangeDependencies`). One-way, no bridge.
- Fullscreen: `_showFullscreenPreview` (`media_artifact_card.dart:278`) is a
  `Dialog.fullscreen` with its own toolbar (`:630`) and **no composer**.
  The actions sheet (`_showActionsSheet`, `:325`, opened by long press at
  `:484`/`:529`) holds Download and Share.
- Surface workspace: `SurfaceWorkspaceHost`
  (`lib/core/surfaces/workspace/surface_workspace.dart`) shows a surface
  large: below 840dp window width it covers the whole host with a close
  button; at or above it, chat and workspace sit side by side. It keeps
  the workspace subtree across fold, unfold and rotation.
- Composer dictation exists (`chat-composer` spec: voice dictation is
  preserved behaviour). No new voice system is needed.
- Open tasks in `generative-ui-and-interactive-artifacts`: 6.2 (React
  Flow on the Fold 8 by touch) and 11.7 (surfaces in
  `test/accessibility_guidelines_test.dart`, reduced motion). Its report
  (`docs/generative-ui-report.md:139`) records the Fold 8 session as
  **emulator only**. Its canvas export requirement is image export, not
  HTML.

**Open Design on this Mac**

Not found. No app under `/Applications`, no `open-design` entry in
`~/.hermes/config.yaml`, `~/.codex/config.toml` or `~/.claude.json`, and
`od` resolves to `/usr/bin/od` (the octal-dump tool that the Open Design
README warns about). Two different products answer to the name:

| | `nexu-io/open-design` (macOS app) | OpenDesign (`pages.undefined83.org/open-design`) |
|---|---|---|
| MCP | `od mcp` stdio, per README "read-only by default" | `od-mcp`, remote HTTP or stdio |
| Revisions | not documented in what was read | `od_list_revisions`, `od_capture_revision`; immutable, linear, idempotent `requestId` |
| Fit | needs confirmation that it can write and revise | matches "stable revision references" directly |

Which one is meant is review decision R1. Nothing was installed.

**Design references** (read 2026-11-29)

- OpenAI plugin UI guidelines: UI is optional and used "only when visual
  interaction improves the workflow"; inline cards: at most two actions,
  no deep navigation, no nested scrolling, "don't replicate ChatGPT
  features in a card"; fullscreen keeps the system composer; system
  colours and fonts; WCAG AA contrast, alt text, text resizing; narrow
  CSP.
- Google Design, Expressive research: 46 studies, more than 18,000
  participants; expressive design uses colour, shape, size, motion and
  containment to draw attention to what matters. The app already encodes
  its own Expressive kit (`expressive-components`); this change reuses it
  and adds no new expressive styling.
- Precedence: app specs first (`app-theming`, `expressive-components`,
  `chat-composer`, the approved chat header), then these references.

## Goals / Non-Goals

**Goals:**

- One rule set for reply form, carried by gateway prompt guidance and
  enforced by the absence of new app chrome.
- Durable artifacts that reuse the existing HTML preview and share flow.
- Conversational revision that needs no tap, with history never lost.
- Full view as a working view: the same composer, readable replies, and
  edits that update the open document in place, with Back returning to
  the same place in the chat.
- Deterministic export: identity, standalone and size checks are code in
  one named gateway helper, not prompt behaviour (D9).
- UI work that does not wait for the Open Design proof; durable briefing
  delivery gated on its own (D15).

**Non-Goals:**

- Tap-to-target section feedback (open scope, R2).
- A new surface renderer, a new WebView class, or any host bridge into
  artifact HTML.
- Replacing React Flow in the dedicated `canvas` renderer; tldraw (may be
  considered later, out of scope here).
- Editing artifacts on the phone.
- Installing or configuring Open Design; production gateway changes.

## Decisions

### D1. Reply form is a prompt rule, not an app switch

The gateway's `ui_surfaces` prompt section already says text is the
default. It is extended with the three-way rule from
`visual-reply-selection` and the request-only rule for artifacts. The app
adds no picker. *Alternative:* a per-chat "visual replies" toggle.
Rejected: new chrome, and the existing surfaces setting already turns
visuals off.

### D2. Hypothetical timelines use existing components

The timeline in the acceptance flow is drawn with `Table` or `Diagram`.
A dedicated `Timeline` component is not added; whether one is wanted is
R5. *Alternative:* add `Timeline` now. Deferred: it changes the catalog
hash shared with the gateway.

### D3. Artifacts travel as `MEDIA:` HTML files, one file per revision

The agent never writes artifact files itself. It calls the gateway export
helper (D9), which asks Open Design for a standalone export of the
revision, validates it, and writes it once to durable per-artifact
storage:

```
<HERMES_HOME>/artifacts/design/<project-id>/<artifact-id>/<slug>.r<N>.html
<HERMES_HOME>/artifacts/design/<project-id>/<artifact-id>/manifest.json
```

The agent returns the helper's path with `MEDIA:`. Each revision is its
own immutable file, so an earlier card can never show later bytes.

Storage and lifetime: the directory is outside `cache/`, `cache/scratch`,
`audio_cache` and every other pruned location, and is never auto-pruned
or rotated by the gateway. A revision file is written once and never
overwritten (the helper refuses an existing path). Removal is a manual
owner action only; nothing in this change deletes revision files. The
exact root is confirmed against the fork's `HERMES_HOME` layout at apply
(task 3.3); it must keep these properties.

*Alternative:* a new `design_artifact` surface renderer. Rejected for v1:
it modifies `ui-surfaces`, adds a wire contract, and duplicates the
preview.

### D4. Identity is in the `MEDIA:` path; the head meta repeats it

Identity is fixed by the helper and carried in two places:

1. **The `MEDIA:` path** (primary for history). The app parses
   `project-id`, `artifact-id` and `N` from the final three path segments
   (`…/design/<project-id>/<artifact-id>/<slug>.r<N>.html`). This needs no
   file bytes, so grouping, revision label, head/superseded state and the
   sibling list work from the transcript alone: after restart, offline,
   or when an older file was never downloaded to the phone.
2. **The document head** (for the standalone file and title). The helper
   injects
`<meta name="hermes-artifact" content="project=<id>;artifact=<id>;revision=<id>;n=<N>;title=<text>">`
   (plus `parent=<N>` when D10 applies) and the `hermes-color-scheme`
   adaptive opt-in. The app reads it with the same parser path as the
   colour-scheme opt-in, and only these literal fields are used. If the
   meta disagrees with the path, the card is shown as an ordinary HTML
   card with no revision state.

Fixed identity rules (enforced by the helper, re-checked by the app):
ids match `[A-Za-z0-9_-]{1,64}`; `slug` matches `[a-z0-9-]{1,48}`; `N`
is a positive integer assigned by the helper from the manifest, never by
the model; `title` is plain text, at most 120 characters. A path that
does not match is an ordinary HTML card.

Head meta alone would require the app to fetch or cache every revision
file to derive history; the path does not, and gateway `display_metadata`
would not. The transport choice stays R3.

### D5. The visible subject is a referent, fixed when input begins

The app tracks one visible subject per chat, in this order: the artifact
revision or native surface open in full view (expanded view); otherwise
the artifact card or native surface most visible in the transcript
viewport; otherwise none. Anything covered by full view is not visible
and is never the subject: with a native comparison expanded over a
briefing, the subject is the comparison and the briefing is not
attached. "Displayed revision" below means the subject when it is an
artifact revision.

Snapshot (owner decision R8): the subject is captured when the owner
begins a draft, at the first typed character or when dictation starts,
and is held until that draft is sent or cleared. Scrolling, opening or
closing full view, or a newly arrived revision during input does not
change it. A draft started with nothing visible carries no referent.

When the owner sends, the app adds a short labelled context line (same
pattern as the existing `[surface action]` follow-up header) naming the
snapshotted subject: for an artifact, project, artifact, revision number
and whether it is the head (`[viewing artifact]`); for a native surface,
its surface id and revision (`[viewing surface]`). A native-surface
referent never causes an artifact revision.

The line says what is on screen. It does not say the owner wants a
change. The agent first decides from the message alone whether it is a
change request:

- **Change request** ("soften the headline"): the displayed revision is
  the target. With no displayed revision, the agent uses the only artifact
  in the chat, or asks if there are several. If the target is not the
  head, D10 applies.
- **Question about the artifact** ("what does it say about Q3?"): answered
  from that revision. No revision is created.
- **Thanks or acknowledgement** ("thanks", "looks good"): ordinary reply.
  No revision is created.
- **Unrelated** ("what's the weather Friday?"): answered as if no context
  were attached. No revision, and no mention of the artifact.

This is the most common message after a delivery, so the negative cases
have their own fixtures (task 3.2).

Full view keeps the existing composer (owner decision R4, D11). While a
revision or surface is open in full view it is the visible subject, and a
message typed or dictated there carries it as the referent. The owner
never closes full view to speak.

### D6. History and head are derived in the app from paths

Two terms, used consistently:

- **History:** every revision of one artifact known in the chat, ordered
  by `N`. All stay viewable and exportable.
- **Head:** the revision with the highest `N`. Because the helper assigns
  `N` monotonically from the manifest, the head is always the most
  recently created revision, including one created from an older base
  (D10). Every other revision is "Superseded".

Within a chat the app groups artifact cards by the path's
`project-id/artifact-id`. Superseded cards list sibling revisions in the
existing actions sheet; opening a sibling scrolls to its card. A revision
made from an older base shows "based on r<parent>" in its sheet (from the
meta when the file is loaded; the reply text always states it). No
gateway query is needed, and no file bytes are needed for label, head or
siblings. A revision created outside this chat is not listed (risk below).

### D7. Failure is text

Open Design errors and helper rejections become a text reply. A revision
is announced only after the helper returns success (D9): the file exists
at its final path, passed the identity, standalone and size checks, and
the manifest records it. A failed export leaves no file and no manifest
entry.

### D8. No tldraw, no bridge

Artifacts stay in the no-bridge preview. Section targeting through
Open Design pinned comments (`od_get_comments` in the OpenDesign tool
list) would need a channel from the HTML to the app and is out of scope
with R2. The dedicated `canvas` renderer stays React Flow (owner
decision); tldraw may be considered later in a separate change.

### D9. Gateway export helper `design_artifact_export`

A small gateway tool in the fork (proposed `tools/design_artifact_export.py`,
tool name `design_artifact_export`) owns every deterministic step. The
agent calls it with `project_id`, `artifact_id`, Open Design
`revision_id`, `slug`, `title` and optional `parent_n`. It:

1. Validates ids, slug and title against D4's rules.
2. Fetches the standalone HTML export of that Open Design revision.
3. Standalone check: rejects any `http:`/`https:`/protocol-relative `//`
   reference in `src`, `href` (except in-page `#` anchors), `srcset`,
   `poster`, CSS `url()` and `@import`, and any `<base>`,
   `<link rel=preload|prefetch|stylesheet>` or `<iframe>` with an outside
   source.
4. Size check: final bytes (after injection) at most 5 MiB, matching the
   app's preview cap.
5. Injects `hermes-artifact` and `hermes-color-scheme` meta, replacing any
   existing tags with those names.
6. Assigns `N` = highest manifest `N` + 1, writes the file atomically
   (temp file in the same directory, then rename; refuses an existing
   path), then appends `{n, revision_id, parent_n, sha256, bytes,
   created_at}` to `manifest.json`.
7. Returns `{path, n, head: true}` or a structured error the agent reports
   as text.

The manifest also lets the gateway resolve the app's context line
(`project/artifact/N`) to the Open Design `revision_id` after a gateway
restart, with no dependence on the phone's copy of the HTML.

*Alternative:* prompt-only guidance that the model edits HTML and checks
it. Rejected: it would skip the check or the meta often enough to break
identity and gate G3.

### D10. Editing a non-head revision never silently displaces newer work

When a change request targets a revision that is not the head (the owner
is viewing r1 while r2 exists), the agent does not create anything yet.
It says r2 is the latest and asks whether to apply the change to r2 or to
start again from r1. It skips the question only when the message already
says which ("go back to r1 and…", "apply it to the latest").

- **Apply to head:** an ordinary revision of r2.
- **Start from r1:** if Open Design can revise from a non-head revision
  (probed in task 1.2), it does so; if it is strictly linear, the agent
  captures r1's content as the base and then applies the change. Either
  way the result is a new head (r3) with `parent_n=1`, and the reply says
  "based on r1; r2's changes are not included". r2 stays in history,
  superseded and viewable.
- If the backend can do neither, the agent says so in text and offers to
  apply the change to r2.

Task 1.2 records which branch the chosen Open Design supports and what
number its own revision list gives the new revision; Hermes `N` stays the
helper's monotonic number either way.

### D11. Full view keeps the composer, shows replies, and Back returns

Full view of an artifact revision, and the expanded view of a native
surface (D13), show the chat's existing composer: the same widget with
its existing dictation and send, not a second composer or a new control.
The owner can type or dictate while looking at the visual. Sending does
not close full view. The no-new-chrome rule still holds: full view adds
no control beyond the existing composer and the existing close; the
reply text below is content, not a control.

**Replies (owner decision R11).** After a send from full view, the reply
appears above the composer only once reply text is available; until
then nothing is added (no empty strip, no placeholder). It is the actual
reply text, readable in full view (scrollable within its area when
long), not a teaser, summary or "new reply" chip. This includes the
answer to a question about the visual and the agent's older-revision
question (D10). The message and its reply are one conversation: each
appears once in the transcript, in order, exactly as if sent from the
chat, with no separate thread. A question, thanks or unrelated message
never edits the document. The reply area must not hide the composer or
the whole document; its size and styling are reviewed at G1.

**Back (owner decision R10).** System Back or the existing close leaves
full view and returns the transcript to the scroll position it had when
full view opened. The composer keeps its draft (text typed or dictated
so far) and the draft's referent snapshot (D5). Focus is restored as
appropriate: if the composer had focus in full view it keeps it;
otherwise accessibility focus returns to the card or surface that opened
full view.

**Device conditions (owner-approved test scenarios).** Fold and unfold
keep full view open on the same revision with the draft and snapshot
intact. With the on-screen keyboard up, the composer stays visible and
the document and any reply stay reachable by scrolling. TalkBack reaches
and announces the document, the reply, the composer and the close; at
the largest font scale none is clipped. Which host provides this (the
existing dialog or `SurfaceWorkspaceHost`) stays R12, an apply-time
choice; either must pass these scenarios.

Still open (`review.md`): a visible referent label or contextual
placeholder (R9).

### D12. Visual content is visible without a tap (owner decision)

A native surface shows its content inline in the transcript. The head
revision of an artifact shows its document preview inline in the
existing card. Expand and full view are optional ways to see more; no
content is hidden behind a tap that the inline view cannot show at all.
How superseded revisions are presented (collapsed row or preview) stays
R7.

### D13. Native A2UI inline and expanded; canvas stays React Flow

Rich chat cards and visualizations are native A2UI surfaces from the
existing Hermes catalog (owner decision). Each renders inline in the
transcript and can be opened in the expanded view, which keeps the
composer, its replies and Back behaviour (D11); in both its content is
visible without a tap (D12). No new catalog component is added (R5
stays open). The dedicated, editable `canvas` renderer remains React
Flow and is not changed; tldraw is a possible future change only.

### D14. A requested edit updates full view in place (owner decision)

When a change request sent with an artifact revision as the referent
produces a new revision, and full view is still showing that revision
when the new one arrives, full view switches in place to the new
revision, which becomes the visible subject for the next draft. The new
revision changes only what the request targets; the rest of the
document stays as it was. Earlier revisions are never changed: their
files are immutable (D3) and their transcript cards stay unchanged and
superseded (D6), reachable after Back through the transcript and the
card's actions sheet. In the transcript the new revision arrives as a
new card in the reply, as in D3; transcript cards are not swapped.

Older-version safeguards still come first: if the referent is not the
head, D10 asks before anything is created, and its question appears as
the reply in full view (D11). A revision created after the owner's
answer (for example r3 based on r1) then replaces the view in place.
Questions, thanks and unrelated messages create no revision, so the view
does not change. If the owner left full view or opened another subject
before the revision arrived, nothing is swapped.

### D15. UI handoff and durable delivery are gated separately

(Owner decision R13.) The UI work (mocks, groups 4–6) uses fixture
revision files that follow D4's path and meta rules, so it does not wait
for R1 or for proof that Open Design can create, revise and export
standalone HTML (task 1.2). Durable briefing delivery, meaning the agent
creating and revising real briefings through Open Design and the
helper, stays behind gate G5 (tasks 1.2, 3.3, 7.1) and export gate G4
(task 7.2). Until both pass, a request for a durable briefing is
answered in text.

## Architecture

```
owner (types or dictates) ──► composer ──► prompt.submit
                                   + referent snapshotted at input start
                                     ([viewing artifact] / [viewing surface], D5)
gateway agent ──► change request? (D5)  no ─► ordinary reply
              ──► non-head target? ask (D10)
              ──► Open Design MCP (Mac): create / revise / capture revision
              ──► design_artifact_export (D9): fetch, check, inject, write
                    <HERMES_HOME>/artifacts/design/<p>/<a>/<slug>.rN.html
                    + manifest.json
              ──► reply text + MEDIA:<path>
app ──► MediaArtifactCard ──► HtmlArtifactPreview (sandbox unchanged)
     ├─ parses MEDIA path ─► revision label, head/superseded, siblings
     ├─ reads hermes-artifact meta (when loaded) ─► title, parent, cross-check
     └─ full view: same composer, reply above it, in-place swap (D11, D14)
```

## Security considerations

- Artifact HTML is untrusted. The meta fields are parsed as plain text and
  shown as text; nothing in them is executed or used as a URL.
- Path segments are validated against D4's patterns by both helper and
  app, so ids cannot traverse directories or inject markup.
- The context line sends only references, never artifact content.
- No change to the preview sandbox or CSP.
- Open Design credentials stay on the Mac, outside notes and the app.

## Testing

- Unit: path parsing (valid, non-matching, traversal attempts), meta
  parsing (valid, missing, malformed, oversized, injected markup,
  disagreeing with path), grouping and head/superseded logic,
  visible-subject tracking and the input-start snapshot.
- Widget: revision label, superseded state, actions-sheet siblings,
  TalkBack labels, 200% text scale, reduced motion, light and dark;
  full view and expanded native surface show the existing composer;
  sending from full view keeps it open; reply appears above the composer
  only when available, as full text, and once in the transcript; edit
  swaps full view in place while questions and thanks do not; Back
  restores scroll, draft and focus; snapshot holds through scrolling and
  new revisions; expanded comparison over a briefing is the referent;
  inline content renders with no tap.
- Device conditions in full view: fold and unfold, on-screen keyboard,
  TalkBack and largest font scale (tasks 6.1, 6.3).
- Restart and offline: after app restart with only the transcript (older
  revision files never downloaded, network off), cards still show
  revision, head/superseded and siblings; a missing file shows the
  existing unavailable state, not a wrong revision.
- Gateway: prompt fixtures for the three reply forms; referent fixtures
  (change, question, thanks, unrelated); non-head fixtures (asks; explicit
  "go back to r1"; explicit "latest"); ambiguity.
- Helper: rejects CDN-linked, protocol-relative, CSS `@import`, oversized
  and bad-id exports; accepts a self-contained one; refuses overwrite;
  numbering survives a gateway restart (manifest reload); a failed export
  leaves no file or manifest entry.
- Device (manual acceptance by the owner on the delivered Fold8 build,
  after the automated checks and delivery): UI pass with fixture
  revisions (G2); durable acceptance flow with Open Design (G5), export
  into Chrome and Files (G4), and history after app restart offline
  (G3). Defects become beads fixed in a follow-up build.

## Archive order

This change adds new capabilities only and validates on its own. It
depends at runtime on `generative-ui-and-interactive-artifacts`
(`ui-surfaces`, `native-surface-catalog`) and on
`inline-html-artifact-preview` / `fullscreen-artifact-canvas`
(`chat-artifacts`). Archive those first so the specs it builds on exist.
`generative-ui-and-interactive-artifacts` was archived on 2026-12-06.
`visual-reply-selection` is no longer part of this change; archive
`surface-guardrails-and-baseline` in whichever order suits, since the two
changes now add different capabilities.

## Risks / Trade-offs

- [Open Design product unconfirmed; one candidate documents read-only
  MCP] → R1 and task 1.2 before any durable delivery work (G5); UI work
  proceeds on fixtures (D15).
- [Backend revisions are linear; revising r1 after r2 could drop r2's
  changes] → D10 asks first, records `parent_n`, states it in the reply;
  task 1.2 probes non-head support.
- [Context line read as a revision request on every message] → D5 treats
  it as a referent; negative fixtures.
- [Agent creates artifacts unprompted or draws too often] → prompt rule,
  gateway fixtures, owner review.
- [CDN assets break offline/export] → standalone check in the helper (D9).
- [Revision files lost to cleanup] → durable storage outside pruned
  directories, never auto-pruned (D3).
- [Older revision file not on the phone after restart] → history derived
  from paths, not bytes (D4, D6).
- [Viewport-based "visible" guess is wrong] → reply states which
  revision it used; full view takes priority; covered items never count;
  snapshot at input start; ambiguity asks.
- [Composer, reply or keyboard covers the document in full view] → reply
  area bounded and scrollable, sized at G1; device scenarios (fold,
  keyboard, TalkBack, large text) in G2.
- [In-place swap hides the revision the owner was reading] → swap only
  for the owner's own change request, earlier revisions unchanged and
  reachable from the transcript; no swap after the owner moved on.
- [A revision arrives during a new draft, so the snapshot names a
  now-superseded revision] → D10 asks before creating anything.
- [Collapsing superseded previews conflicts with visible-without-tap] →
  R7 decided by the owner at G1; the head always shows content inline.
- [Revisions made in another chat or on the Mac are not listed] →
  accepted for v1; listed in R3 alternatives.
- [Export on device unproven] → release gate, not assumed.

## Migration Plan

App reads an optional path pattern and meta tag; old files render as
before. App UI ships and is tested on fixture revisions (D15). Gateway
changes are prompt guidance plus the new
`design_artifact_export` tool and its storage directory, on the fork's
feature branch and an isolated staging home. No wire method changes.
Rollback: revert the branch; files already written stay readable as
ordinary HTML cards.

## Open Questions

None that change the plan beyond the review decisions in `review.md`.
