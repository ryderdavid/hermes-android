# Spec Delta

## Purpose

Durable, revisable design artifacts produced on the owner's Mac and
delivered to the phone as sandboxed standalone HTML, revised by plain
conversation, with every earlier revision preserved.

## ADDED Requirements

### Requirement: Design artifacts are briefings and decks, not software mocks
Design artifacts SHALL be used for durable briefings, decks and similar
standalone documents the owner asks for. When the owner is designing the
interface of software they plan to build and the mock tools are
available, the agent SHALL use the mock tools (capability `mock-studio`)
and SHALL NOT produce the mock as a design artifact. When the mock tools
are not available, the agent SHALL say so in text and MAY offer a design
artifact as a picture of the idea, labelled as not the source of truth.

#### Scenario: Briefing request
- **WHEN** the owner asks for a one-page briefing about a trip plan
- **THEN** the agent produces a design artifact through Open Design

#### Scenario: App screen request with mock tools present
- **WHEN** the owner asks to mock up the threads screen of an app they
  are building, and `mock_render` is available
- **THEN** the agent uses `mock_render` and no design artifact is made

#### Scenario: App screen request without mock tools
- **WHEN** the same request arrives and the mock tools are not available
- **THEN** the agent says the mock tools are not available, and any
  design artifact it offers is labelled as a picture of the idea, not
  the source of truth


### Requirement: Artifacts have stable references
Every durable artifact revision SHALL carry a stable project reference,
artifact reference and revision reference that stay the same across
history reload, reconnect, app restart and gateway restart. The gateway
export helper SHALL fix these references; the model SHALL NOT choose the
revision number.

#### Scenario: History reload
- **WHEN** the owner reopens a chat that contains a briefing revision
- **THEN** the card identifies the same project, artifact and revision as when it was first delivered

#### Scenario: Gateway restart
- **WHEN** the gateway restarts between revision 1 and the owner's next change request
- **THEN** the next revision is numbered 2 and is based on the same Open Design revision that revision 1 referred to

### Requirement: References follow fixed identity rules
Project and artifact ids SHALL consist of letters, digits, `_` and `-`,
at most 64 characters, and the revision number SHALL be a positive
integer. A file whose references do not match these rules, or whose
path and head references disagree, SHALL be shown as an ordinary HTML
card.

#### Scenario: Malformed reference
- **WHEN** an HTML file's path or head reference does not match the identity rules, or the two disagree
- **THEN** the card is shown as an ordinary HTML card with no revision label or superseded state

### Requirement: Artifacts are produced on the Mac
Durable artifacts SHALL be created and revised through the Open Design
MCP on the owner's Mac. The phone SHALL NOT generate or edit artifact
content itself.

#### Scenario: Briefing request
- **WHEN** the owner asks for a one-page briefing
- **THEN** the agent creates it in Open Design on the Mac and the phone receives the result

### Requirement: A gateway export helper validates every revision file
Every revision file SHALL be produced by the named gateway helper
`design_artifact_export`, not written by the model. The helper SHALL
inject the artifact reference and colour-scheme opt-in, and SHALL reject
any file that references an outside resource (`http:`, `https:` or
protocol-relative URLs in markup or CSS) or is larger than 5 MiB.

#### Scenario: CDN-linked export
- **WHEN** Open Design's export loads a font or script from a CDN
- **THEN** the helper rejects it, no revision is announced, and the owner is told in text

#### Scenario: Self-contained export
- **WHEN** the export inlines all its resources and is under 5 MiB
- **THEN** the helper writes the file with its reference meta and the agent delivers it

### Requirement: Revision files are written once
The helper SHALL write each revision file atomically and SHALL NOT
overwrite an existing revision file. A rejected or failed export SHALL
leave no file and no history entry.

#### Scenario: Export fails midway
- **WHEN** an export is rejected or interrupted
- **THEN** no partial file exists, the history has no entry for it, and the next successful export takes the next revision number

### Requirement: Revision files are stored durably
Revision files SHALL be stored in a per-artifact directory under the
Hermes home that is outside every cache, scratch or other auto-pruned
location. The gateway SHALL NOT auto-prune, rotate or overwrite revision
files; removal SHALL be a manual owner action only.

#### Scenario: Scratch cleanup
- **WHEN** the gateway's scratch and cache directories are pruned
- **THEN** every revision file of every artifact is still present and viewable

### Requirement: Delivery is a standalone sandboxed document
Each revision SHALL reach the phone as one self-contained HTML document
and SHALL be shown in the existing sandboxed preview: no host bridge, no
file access, navigation blocked, the app's injected content policy.

#### Scenario: Offline view
- **WHEN** the phone has no network after a revision was delivered
- **THEN** the revision still renders completely, because it needs no outside resources

#### Scenario: Script tries to reach the app
- **WHEN** artifact script looks for a host interface or navigates away
- **THEN** no host interface exists and the navigation is refused

### Requirement: Conversational revision binds to the displayed revision
When the owner says or types a change request (for example "soften the
headline") while an artifact revision is displayed, the request SHALL
apply to that displayed revision without requiring a tap or selection.
Speech uses the composer's existing dictation. If the displayed revision
is not the head, the newer-changes rule below SHALL apply first.

#### Scenario: Revise headline
- **WHEN** revision 1 of a briefing is displayed and the owner says "soften the headline"
- **THEN** a revision 2 is created from revision 1 with a softened headline and the rest of the document unchanged, and delivered as a new card

### Requirement: The referent is fixed when input begins
The app SHALL capture the visible subject (the artifact revision or
native surface open in full view; otherwise the one most visible in the
transcript; otherwise none) when the owner begins a draft by typing or
starting dictation, and SHALL attach that snapshot, references only, to
the message when it is sent. Scrolling, opening or closing full view, or
a newly arrived revision while the draft is in progress SHALL NOT change
the snapshot. Content covered by full view SHALL NOT be the referent.

#### Scenario: Scroll during dictation
- **WHEN** the owner starts dictating while revision 2 is the most visible card, then scrolls so revision 1 is most visible before sending
- **THEN** the message carries revision 2 as its referent

#### Scenario: Expanded comparison over a briefing
- **WHEN** a native comparison is open in full view over a chat whose most visible card is a briefing, and the owner starts typing "drop the third option"
- **THEN** the message carries the comparison as its referent, the briefing is not attached, and no briefing revision is created

### Requirement: The referent stays out of the owner's words
The attached references are context for the agent, not the owner's
words: they SHALL NOT appear in the message bubble, an edit, the
conversation export or the chat list preview. Text the owner typed that
resembles them (anywhere but the trailing block, or with fields the app
never writes) SHALL be kept.

#### Scenario: Referent kept out of secondary text
- **WHEN** the owner sends "thanks" with revision 2 as its referent and later exports the chat or views the chat list
- **THEN** the export's message reads "thanks" and the list preview shows "thanks", with no referent block, even when the gateway cut the preview inside it

### Requirement: Full view keeps the existing composer
While an artifact revision is open in full view, the chat's existing
composer SHALL be available there with its existing typing and dictation.
The owner SHALL NOT need to close full view to type or speak. The
revision open in full view SHALL be the displayed revision for a message
sent from it, and sending SHALL NOT close full view.

#### Scenario: Dictate in full view
- **WHEN** revision 1 (the head) is open in full view and the owner dictates "soften the headline" with the composer shown there
- **THEN** the request binds to revision 1 without closing full view or tapping a target, revision 2 is created, and full view stays open

#### Scenario: Thanks in full view
- **WHEN** revision 1 is open in full view and the owner types "thanks" with the composer shown there
- **THEN** no revision is created, full view stays open, and the document shown does not change

#### Scenario: Older revision in full view
- **WHEN** revision 1 is open in full view while revision 2 exists and the owner says "soften the headline"
- **THEN** the newer-changes rule applies: the agent says revision 2 is the latest, asks which base to use, and creates nothing until answered, and the question is readable in full view

#### Scenario: Approval raised from full view
- **WHEN** a message sent from full view leads to an approval request while full view covers the chat
- **THEN** the chat returns as on Back, with the draft kept, and shows the approval card in its transcript position; beside the chat, full view stays open

#### Scenario: Connection request raised under full view
- **WHEN** an answerable connection request arrives while full view covers the chat
- **THEN** the chat returns as on Back, with the draft kept, and shows the connection card in its transcript position; a settled or already-shown request does not close full view, and beside the chat full view stays open

### Requirement: Replies are readable in full view
After the owner sends from full view, the reply text SHALL appear above
the composer in full view only once it is available, with nothing added
before then. It SHALL be the actual reply text, readable in full, not a
teaser, summary or notice of a new reply. The message and its reply
SHALL each appear once in the transcript, in order, as part of the same
conversation. A question, thanks or unrelated message SHALL NOT edit the
document shown.

#### Scenario: Waiting for the reply
- **WHEN** the owner has sent a message from full view and no reply text has arrived yet
- **THEN** nothing is shown above the composer for it: no empty strip and no placeholder

#### Scenario: Question answered in full view
- **WHEN** revision 1 is open in full view and the owner asks "what does it say about the Q3 budget?"
- **THEN** the full answer text appears above the composer in full view, no revision is created, and the document shown does not change

#### Scenario: One conversation in the transcript
- **WHEN** the owner leaves full view after asking a question there
- **THEN** the transcript shows that question and its reply once each, in order with the rest of the chat, and no separate thread exists

### Requirement: Each full-view message gets its own reply
Each message sent from full view SHALL be matched to its own row in the
transcript, so a repeated identical message never shows an earlier
message's reply, and resending a rejected message counts once.

#### Scenario: Identical messages
- **WHEN** the owner sends "thanks" twice from full view before the first reply arrives
- **THEN** each reply is attributed to its own message, and the text above the composer is the second message's reply once it arrives

### Requirement: A requested edit updates full view in place
When a change request whose referent is the revision open in full view
produces a new revision, and full view still shows that revision when it
arrives, full view SHALL switch in place to the new revision. The new
revision SHALL change only what the request targets. Earlier revisions
SHALL stay unchanged and reachable from their transcript cards, and the
newer-changes rule SHALL apply before anything is created from a
revision that is not the head.

#### Scenario: Edit swaps in place
- **WHEN** revision 1 (the head) is open in full view and the owner says "soften the headline"
- **THEN** full view shows revision 2 in place with only the headline changed, and after Back the revision 1 card is unchanged and marked superseded

#### Scenario: Older revision chosen as base
- **WHEN** revision 1 is open in full view while revision 2 exists, the owner asks for a change, and answers "start from revision 1"
- **THEN** revision 3 is created from revision 1, full view shows revision 3 in place, and revision 2 stays viewable as superseded

#### Scenario: Owner left before the revision arrived
- **WHEN** the owner closes full view before the requested revision arrives
- **THEN** the new revision arrives as a card in the transcript and nothing else changes

### Requirement: Back restores the chat
Leaving full view with system Back or the existing close SHALL return the
transcript to the scroll position it had when full view opened, SHALL
keep the composer's draft and its referent snapshot, and SHALL restore
focus to the composer if it had focus in full view, otherwise to the card
or surface that opened full view.

#### Scenario: Back with a draft
- **WHEN** the owner opens revision 2 from mid-transcript, types part of a message in full view, and presses Back
- **THEN** the transcript is at the same place as before, the draft is unchanged, and the composer keeps focus

#### Scenario: Back with no draft
- **WHEN** the owner opens revision 2 from its card, sends nothing, and presses Back
- **THEN** the transcript is at the same place as before and accessibility focus is on the revision 2 card

### Requirement: Full view holds up under device conditions
Full view with the composer SHALL remain usable across fold and unfold,
with the on-screen keyboard open, with TalkBack on, and at the largest
font scale.

#### Scenario: Fold or unfold in full view
- **WHEN** the device is folded or unfolded while a revision is open in full view with a draft in progress
- **THEN** full view stays open on the same revision, and the draft and its referent snapshot are unchanged

#### Scenario: Keyboard open in full view
- **WHEN** the on-screen keyboard opens while a revision and a reply are shown in full view
- **THEN** the composer stays visible above the keyboard and the document and reply remain reachable by scrolling

### Requirement: The displayed revision is a referent, not a change request
The displayed-revision context SHALL only tell the agent what is on
screen. The agent SHALL decide from the message itself whether it is a
change request, and SHALL create a revision only for a change request.
For any other message it SHALL create no revision, and for a message
unrelated to the artifact it SHALL NOT mention the artifact.

#### Scenario: Thanks while viewing
- **WHEN** revision 1 is displayed and the owner says "thanks, looks good"
- **THEN** the agent replies in text and creates no revision

#### Scenario: Question about the artifact
- **WHEN** revision 1 is displayed and the owner asks "what does it say about the Q3 budget?"
- **THEN** the agent answers from revision 1 and creates no revision

#### Scenario: Unrelated message while viewing
- **WHEN** revision 1 is displayed and the owner asks "what's the weather on Friday?"
- **THEN** the agent answers the question, creates no revision, and does not mention the artifact

### Requirement: Editing an older revision never silently displaces newer changes
A change request that targets a revision other than the head SHALL NOT
create anything until the owner has chosen whether to apply it to the
head or to start from the older revision, unless the message already
says which.

#### Scenario: Viewing an older revision
- **WHEN** the owner is viewing revision 1 while revision 2 exists and says "soften the headline"
- **THEN** the agent says revision 2 is the latest, asks whether to apply the change to revision 2 or start from revision 1, and creates nothing until answered

#### Scenario: Message already names the base
- **WHEN** the owner, viewing revision 1 while revision 2 exists, says "apply that to the latest"
- **THEN** the change is applied to revision 2 without a question

### Requirement: A revision started from an older one is a new head
A revision started from an older revision SHALL become the new head,
SHALL record which revision it was based on, and its reply SHALL state
that the newer revision's changes are not included. The newer revision
SHALL stay in history, viewable. If the backend cannot start from an
older revision, the agent SHALL say so and offer to apply the change to
the head.

#### Scenario: Owner chooses the older base
- **WHEN** the owner answers "start from revision 1"
- **THEN** revision 3 is created from revision 1's content, becomes the head, the reply says revision 2's changes are not included, and revision 2 stays viewable as superseded

#### Scenario: Linear backend cannot branch
- **WHEN** the owner chooses revision 1 as the base and Open Design can neither revise from it nor capture its content as a new revision
- **THEN** the agent says so in text, creates nothing, and offers to apply the change to revision 2

### Requirement: The agent asks only when the target is ambiguous
The agent SHALL ask about the target only when it cannot be determined
from the displayed revision, or when the target is not the
head (the newer-changes rule above). It SHALL NOT ask when the displayed
revision is the head or, with none displayed, when the chat has exactly
one artifact.

#### Scenario: Two artifacts, none displayed
- **WHEN** the chat has two different artifacts, neither is displayed, and the owner says "soften the headline"
- **THEN** the agent asks in text which artifact to revise and creates nothing until answered

### Requirement: Revisions preserve earlier versions
Revising SHALL create a new revision and SHALL NOT change or delete any
earlier revision. Earlier revisions SHALL stay viewable and exportable.

#### Scenario: Original intact
- **WHEN** revision 2 is delivered
- **THEN** the revision 1 card still shows the original headline, unchanged

### Requirement: Superseded revisions are labelled
A revision card SHALL show its revision number. The head is the revision
with the highest number; every other revision in the history SHALL be
marked superseded and SHALL give access to the other revisions through
the card's existing actions sheet.

#### Scenario: Older card in history
- **WHEN** the owner scrolls back to the revision 1 card after revision 2 exists
- **THEN** it is marked superseded and its actions sheet lists revision 2

### Requirement: History does not depend on downloaded files
The app SHALL derive each card's revision number, head or superseded
state and sibling list from the transcript's file references alone,
without fetching or caching any revision file's contents.

#### Scenario: Restart offline with older file never loaded
- **WHEN** the app restarts with no network and the revision 1 file was never downloaded to the phone
- **THEN** the revision 1 card still shows its number, is marked superseded, and its actions sheet lists revision 2

The transcript itself comes from the gateway: the app keeps no local
copy of chat lists or transcripts, so "no network" here means no route to
the revision files (never downloaded, unreachable, or the phone offline
for them) while the transcript is loaded. A cold start with no route to
the gateway opens no chat; offline transcript storage is not part of this
change.

#### Scenario: File unavailable
- **WHEN** a revision file cannot be fetched
- **THEN** the card shows the existing unavailable state with its correct revision number, never another revision's content

### Requirement: Stale actions are refused visibly
An action on a superseded revision or a stale surface SHALL either act on
the revision it names or be refused with a visible explanation. It SHALL
NOT silently act on a different revision.

#### Scenario: Old surface action
- **WHEN** the owner taps an action on a surface whose revision is stale
- **THEN** the app shows that the surface changed and does not send the action

### Requirement: Artifact failure falls back to text
If Open Design is unreachable or a revision cannot be created or
delivered, the agent SHALL say so in text, SHALL NOT deliver a partial
artifact, and SHALL leave earlier revisions unchanged.

#### Scenario: Mac service down
- **WHEN** Open Design is not reachable during a revision request
- **THEN** the reply explains the failure in text and the latest good revision stays the latest

### Requirement: Artifacts are accessible
Artifact cards and their controls SHALL meet the app's accessibility
guidelines at large font scales, SHALL be announced meaningfully by
TalkBack including revision and superseded state, and SHALL show no
animation when reduced motion is on.

#### Scenario: TalkBack on a superseded card
- **WHEN** TalkBack focuses a superseded revision card
- **THEN** it announces the artifact title, the revision number and that it is superseded

#### Scenario: Full view with composer
- **WHEN** TalkBack is on, or the font scale is at its largest, and a revision is open in full view
- **THEN** the document, any reply text, the composer and the close control are each reachable and announced, and none is clipped

#### Scenario: Large text
- **WHEN** the system font scale is at its largest
- **THEN** the card's label, revision and actions remain readable and reachable without clipping

### Requirement: Artifacts can be exported
Each revision SHALL be exportable as its standalone HTML file through the
app's existing share flow.

#### Scenario: Share a revision
- **WHEN** the owner shares revision 2
- **THEN** the share sheet receives that revision's HTML file, named with its revision
