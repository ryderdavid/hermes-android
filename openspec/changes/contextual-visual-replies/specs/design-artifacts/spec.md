# Spec Delta

## Purpose

Durable, revisable design artifacts produced on the owner's Mac and
delivered to the phone as sandboxed standalone HTML, revised by plain
conversation, with every earlier revision preserved.

## ADDED Requirements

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
- **THEN** a revision 2 is created from revision 1 with a softened headline and delivered as a new card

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

#### Scenario: Large text
- **WHEN** the system font scale is at its largest
- **THEN** the card's label, revision and actions remain readable and reachable without clipping

### Requirement: Artifacts can be exported
Each revision SHALL be exportable as its standalone HTML file through the
app's existing share flow.

#### Scenario: Share a revision
- **WHEN** the owner shares revision 2
- **THEN** the share sheet receives that revision's HTML file, named with its revision
