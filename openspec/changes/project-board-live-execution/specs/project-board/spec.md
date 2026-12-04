# Spec Delta

## ADDED Requirements

### Requirement: Project board from the project's Beads
In project mode the app SHALL offer a Board that shows the active project's Beads issues, read through the Hermes gateway (`projects.beads`), grouped by status: In progress, Ready, Blocked and Done. The app SHALL NOT read Beads or any database directly, and SHALL NOT show sample or cached issues from another project.

#### Scenario: Board content
- **WHEN** the project has a `.beads` folder with issues
- **THEN** each open issue appears once, under its status, with its ID, type, priority and title, and Done shows its count until chosen

#### Scenario: Ready versus blocked
- **WHEN** an open issue has an open prerequisite
- **THEN** it appears under Blocked with "Waiting on" its prerequisite count, and under Ready otherwise

#### Scenario: No Beads
- **WHEN** the project folder has no `.beads`
- **THEN** the Board says the project has no Beads and lists nothing

#### Scenario: Older Hermes
- **WHEN** the gateway answers `projects.beads` with unknown-method
- **THEN** the Board says it is not available on this Hermes yet, is not asked again on that connection, and shows no issues

### Requirement: Live issues
An issue that has a card in a running epic run for this project SHALL be marked live on the Board and in its sheet. Only live issues SHALL animate. The live line SHALL show the phase Hermes reports for that issue (`epic_runs.live`), never a phase the app infers.

#### Scenario: Live card
- **WHEN** an issue's card is running, handed off, verifying or landing
- **THEN** its tile shows the turning mark, the tinted container, the wave along its foot and one line with the phase, the route and the attempt

#### Scenario: Needs you
- **WHEN** Hermes reports the issue parked or blocked
- **THEN** the tile stops moving and shows "Needs you" with Hermes's reason

#### Scenario: Reduced motion
- **WHEN** the system disables animations
- **THEN** no mark turns and no wave drifts, and the phase line still shows

#### Scenario: Never backwards
- **WHEN** a refresh answers with an older event cursor than the one shown
- **THEN** the board keeps what it shows

### Requirement: Issue sheet
Opening an issue SHALL show, in order: its identity (ID, type, priority, status, labels), a Now panel while it is live, its acceptance criteria, then its description, design and notes folded to three lines, its dependencies as chips, and its details. Acceptance criteria SHALL show as met only when the run's handoff evidence names them, with the evidence's source.

#### Scenario: Now panel
- **WHEN** the issue is live
- **THEN** a Now panel shows the phase, the route and the elapsed time, and opens the execution view

#### Scenario: Evidence
- **WHEN** a handoff recorded evidence for a criterion
- **THEN** that criterion shows met, with the evidence's source under it, and the others show "No evidence yet"

### Requirement: Execution journey
The execution view SHALL show one card's journey: Picked up, Worked, Handed off, Verifying, Landed and Closed in Beads, from `epic_runs.card`. Every attempt SHALL be listed, failed ones included. Picked up, handed off, landed and closed SHALL stay separate; no step SHALL show done because a later one did.

#### Scenario: Not recorded
- **WHEN** Hermes recorded nothing for a step
- **THEN** the step reads "Not reported", never blank and never done

#### Scenario: Landed but not closed
- **WHEN** the issue's work is integrated and the Beads issue is still open
- **THEN** Landed is done and Closed in Beads is pending

### Requirement: Trustworthy refresh
The Board SHALL refresh every 15 seconds while it is on screen and a live card is showing, on pull-to-refresh and on returning to the app, and SHALL NOT poll in the background. A failed refresh SHALL keep the last board visible with its age.

#### Scenario: Reconnecting
- **WHEN** a refresh fails
- **THEN** the board stays, and a notice says how old it is and that it is reconnecting, with Retry
