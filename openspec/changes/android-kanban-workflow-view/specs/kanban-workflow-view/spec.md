# Spec Delta

## Purpose

Let a person follow a Hermes Kanban board's fan-out, scheduler dependencies,
attempts, handoffs and integration from an Android phone, read only, with
every displayed value traced to a structured source and readiness, evidence,
landing and issue closure kept distinct.

## ADDED Requirements

### Requirement: Separate sources of truth

The view SHALL show Kanban execution state (status, dependencies, attempts,
handoffs, links) only from the Kanban board's reads and Beads issue state
(scope, project dependencies, acceptance, closure) only from a structured
coordinator record. It SHALL NOT substitute chat Threads, a project's Beads
list or a cache for a missing board read, and SHALL NOT fabricate a Beads
link for a card that has none.

#### Scenario: Kanban-only and detached cards
- **WHEN** a card has no structured Beads link (an ordinary Kanban card or a detached multi-stage flow)
- **THEN** its Workflow shows its real dependencies and attempts and says it has no Beads link, without a placeholder issue, batch or lane

#### Scenario: A card started from a chat
- **WHEN** a card records that a chat created it
- **THEN** the chat is shown as origin only, never as a prerequisite or dependent

#### Scenario: Beads state is not readable
- **WHEN** the coordinator's issue record is not available to the phone
- **THEN** issue acceptance and closure read as not available here, never as open, closed or inferred from card status

### Requirement: Structured provenance only

Every relationship, role, link and evidence value SHALL come from a
structured field whose source the view can name (board read, task detail,
run record, event, coordinator record), or be labeled proposed, fixture-only
or unavailable. The view SHALL NOT parse summaries, comments or titles, and
SHALL NOT infer edges from link counts, roles from titles, readiness from
commits, acceptance from `done`, or closure from a landing.

#### Scenario: Evidence-like prose in a summary
- **WHEN** a run summary mentions a branch, SHA or passing tests but the run's structured record does not
- **THEN** the summary is displayed as prose and the handoff reads as incomplete

#### Scenario: Board counts exceed known edges
- **WHEN** the board reports more prerequisites for a card than the details read so far name
- **THEN** the view shows how many are not shown and draws no edge for them

### Requirement: Board selection is scoped

The focused card and the Workflow trail SHALL be keyed by connection, board
and task ID. Switching connection or board SHALL clear them; a refresh of the
same board SHALL keep them while the card still exists, and SHALL say so
when a focused card is no longer on the board.

#### Scenario: Refresh with stable IDs
- **WHEN** the same board is re-read and the focused card's ID is still present, with new attempts or a new status
- **THEN** focus, trail, expanded sections and Board lane stay as they were and the new values are shown

#### Scenario: Another board
- **WHEN** the connection or board changes while Workflow is open
- **THEN** no card or detail from the previous board is shown as the new board's

### Requirement: Board to Workflow navigation

Board SHALL remain the operational status view. A linked card's details
SHALL offer one action that opens Workflow focused on that card. Tapping a
related card SHALL refocus Workflow on it. Back SHALL return through the
visited cards and then to the Board with its lane, scroll and selection
unchanged.

#### Scenario: From a writer to its integrator and back
- **WHEN** a person opens Workflow from a writer card, taps the integration card it unlocks, then presses Back twice
- **THEN** Workflow returns to the writer, then the Board shows the writer's details as before

### Requirement: Cover layout

On a compact window the view SHALL be one scrolling column for the focused
card: readiness reason, Waiting on (open, then satisfied), Unlocks, peers
and earlier stages as expandable groups shown only when sourced, attempt
history and evidence. Every target SHALL be at least 48dp, and nothing SHALL
require pinch, drag or sideways scrolling.

#### Scenario: Waiting on two prerequisites
- **WHEN** the focused card waits on two open prerequisites and one done one
- **THEN** the column names both open prerequisites with their exact status first, then the satisfied one, each tappable

### Requirement: Unfolded layout and fallback

When the window is wide enough, the view SHALL show a focused graph beside
the focused card's details, with panes clear of any separating hinge. The
graph SHALL fall back to the cover list when its pane is too narrow or text
is enlarged, and a person SHALL be able to choose the list at any width.

#### Scenario: Fan-in across a half-open fold
- **WHEN** an integration card with three prerequisites is focused on an unfolded screen with a half-open vertical fold
- **THEN** the graph sits on one side, details on the other, and no node or detail crosses the fold

#### Scenario: Large text
- **WHEN** text is scaled to 200% on an unfolded screen
- **THEN** the relationships render as the accessible list without clipping or overflow

### Requirement: Arbitrary DAG presentation

The graph SHALL work for any acyclic structure: independent roots, more than
two prerequisites, multi-stage chains and shared dependents. Edges SHALL
point from prerequisite to dependent, upstream above and downstream below
the focus. Links between other cards SHALL look secondary. The view SHALL
show a bounded neighbourhood of the focus, not a whole-board graph.

#### Scenario: Multi-stage chain
- **WHEN** the focused card's prerequisite itself has a prerequisite
- **THEN** the earlier stage is available on request, above the prerequisite, with its own arrow, and loading it does not move the focus

#### Scenario: Shared dependent
- **WHEN** the focused card and another card both feed one dependent whose details were read
- **THEN** the other card appears beside the focus as a peer with a secondary arrow into that dependent

### Requirement: Readiness reasons beside the card

For the focused card the view SHALL state one readiness reason from
structured state: held at intake, waiting on named prerequisites, ready and
not yet claimed (with the reason only when one is reported), scheduled,
triage, running, blocked by kind (dependency, needs input, capability,
transient), in review, changes requested, done or archived.

#### Scenario: Held versus waiting
- **WHEN** one card is blocked by its intake hold and another is waiting on an open prerequisite
- **THEN** the first reads as held at intake and the second names the prerequisite and its status

#### Scenario: Exceptional open prerequisite
- **WHEN** a prerequisite is blocked, crashed or timed out
- **THEN** it shows that state as reported and is never presented as finished

### Requirement: Readiness, evidence, landing and closure stay distinct

The view SHALL show separately: scheduler readiness; each prerequisite's
reported handoff (branch, base SHA, result SHA, changed paths, check
outcomes, attempt); combined verification; guarded landing; publication or
deployment only when recorded; and Beads issue acceptance or closure, which
only the coordinator records. Unknown SHALL read differently from failed.

#### Scenario: Schedulable but not evidence-ready
- **WHEN** an integration card is ready because both prerequisites are done but one handoff lacks check outcomes
- **THEN** it reads as ready to schedule and its evidence names the missing field for that prerequisite

#### Scenario: Archived without a handoff
- **WHEN** a prerequisite is archived with no completed handoff
- **THEN** it reads as satisfying the scheduler and as providing no handoff evidence

#### Scenario: Verified and closed
- **WHEN** the integration record shows accepted inputs, a combined commit with passing checks and a guarded landing, and the coordinator record shows the issue accepted
- **THEN** each of those appears as its own line with its source; no line is implied by another

### Requirement: Attempts on one card

Every attempt of a card SHALL be listed under the same card ID in start
order, with its outcome, profile, times, error and evidence, and the active
attempt marked. When the assignee differs from the profile a run used, both
SHALL be shown. A workspace or base check refusal SHALL say no write was
recorded.

#### Scenario: Retry after a crash
- **WHEN** a card's first attempt crashed and a second attempt is running
- **THEN** both attempts appear under the same card ID, the first with its crash reason and time and the second as active

#### Scenario: Wrong workspace
- **WHEN** an attempt ended because its workspace base did not match the expected base
- **THEN** the attempt shows expected and observed base and that no write was recorded

### Requirement: Interrupted intake

For a card in a coordinator batch, the view SHALL show the structured batch
record when available: issue, batch, lane, coordinator, both-side link
check, and any recovery note. Recovery SHALL be shown on the same card IDs;
the view SHALL NOT suggest re-creating or resetting a card.

#### Scenario: Lost create response
- **WHEN** a card was created but its ID was recorded on the issue only after recovery
- **THEN** the card stays held until the link is checked on both sides and its ID never changes

#### Scenario: Release already started
- **WHEN** intake resumes after one linked card has already run
- **THEN** that card's attempts are shown unchanged and only still-held cards read as held

### Requirement: Integration outcome detail

An integration card SHALL show its accepted inputs (exact commits), combined
commit and checks, any conflict, and on a landing attempt the destination's
expected and observed revision. A moved destination or failed check SHALL
leave the inputs' handoffs visible. A PR exact-head receipt, when recorded,
SHALL read as distinct from the combined result.

#### Scenario: Destination moved
- **WHEN** the integration record shows the destination's observed revision differs from the expected one
- **THEN** landing reads as refused, expected and observed are both shown, and the issue is not shown as closed

#### Scenario: Combined check fails
- **WHEN** the combined revision's required check fails
- **THEN** combined verification reads as failed, landing as not attempted, and each prerequisite's handoff stays visible

### Requirement: Partial and failed reads

Each card's details SHALL load on demand and SHALL distinguish loading,
loaded, not found, permission denied, failed with Retry, and unavailable
from an empty board or an empty group. A failed read for one card SHALL
leave the rest of the view usable, and its evidence SHALL read as unknown.

#### Scenario: One prerequisite cannot be read
- **WHEN** the focused card's details load but one prerequisite's details are refused
- **THEN** that prerequisite shows its status from the focused card's links, says it could not be read, and its evidence reads as unknown

### Requirement: Stale reads and reconnect

When a refresh fails after a successful read, the view SHALL keep the last
read visible, label it with its age, and keep focus and trail. A recovered
connection SHALL re-read the board and the focused card before replacing
what is shown.

#### Scenario: Refresh fails
- **WHEN** a refresh fails while Workflow is open
- **THEN** the previous values stay with an older-read label and nothing reads as live

### Requirement: Read-only boundary

The view SHALL offer only viewing and navigation. It SHALL NOT create, move,
release, claim, unblock, retry, land, merge, close or delete anything, and
SHALL NOT show a disabled stand-in for such an action. It SHALL NOT render
raw tool arguments, secrets, direct database contents or a shell.

#### Scenario: Integration evidence complete
- **WHEN** every evidence line for an integration reads as reported
- **THEN** no merge, land, accept or close control appears; the owner of each later decision is named in text

### Requirement: Accessible structure

Status SHALL be conveyed by text and shape as well as color. TalkBack SHALL
read the focused card first, then Waiting on, Unlocks, peers, attempts and
evidence, and each graph node SHALL announce its relation to the focus.
Reduced motion SHALL remove animated transitions without hiding state.

#### Scenario: Graph node announcement
- **WHEN** TalkBack reaches a prerequisite node in the graph
- **THEN** it announces the relation, title, status and evidence state, and activating it refocuses the view

### Requirement: Bounded A2UI evidence summary

An evidence summary MAY be drawn with the app's allowlisted native A2UI
renderer. It SHALL hold no buttons or inputs, carry a source caption, and
match the native detail it summarizes.

#### Scenario: Summary payload
- **WHEN** the integration card's summary is rendered
- **THEN** the real renderer draws one status row per checkpoint and the payload contains no action

### Requirement: Production gate

Live data SHALL NOT replace the synthetic preview, and no production
navigation entry SHALL exist, until an authenticated, consented Android read
of the intended board's list and task details is verified on a device,
including stale and reconnect behavior and the handling of refused reads.

#### Scenario: Gate not met
- **WHEN** the authenticated read or its reconnect proof is missing
- **THEN** Workflow is reachable only from the preview entry and labels every value as synthetic
