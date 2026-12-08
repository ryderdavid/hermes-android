# Spec Delta

## MODIFIED Requirements

### Requirement: Line two names the project
The title block SHALL always show a second line that starts with a scope pill: a small, fully rounded tag drawn from colour roles. A chat in a project SHALL show the project name in a tonal pill. A quick chat SHALL show a neutral pill reading `Quick chat`; any other chat without a project SHALL show the same neutral pill reading `Unassigned`. The pill SHALL NOT carry a folder icon and SHALL NOT add a tap target. While the chat is being bound to its project, the pill SHALL show the project name, without any "binding" text, and its container SHALL breathe (a gentle fade and draw-in of the fill, the label unchanged); under reduced motion it SHALL hold still. Line two SHALL be the pill alone, with no thread counters, no caret and no separator, whether or not the chat has threads. When it does not fit, the project name SHALL ellipsize inside the pill and stay visible. When the chat's project assignment changes on the server while the chat is open, line two SHALL update in place, without leaving the chat. Sources for the in-place update: hmy-s90m.

#### Scenario: Quick chat
- **WHEN** a quick chat is open
- **THEN** line two shows a neutral pill reading "Quick chat", with no folder icon and no "Unassigned"

#### Scenario: Unassigned chat
- **WHEN** a chat with no project that is not a quick chat is open
- **THEN** line two shows a neutral pill reading "Unassigned" in the spot the project would take

#### Scenario: Bound chat
- **WHEN** a chat in the project "Hermes Android" is open
- **THEN** line two shows "Hermes Android" in a tonal pill (secondary container), at rest

#### Scenario: Binding
- **WHEN** a new chat is waiting for the gateway to bind it to the project "Hermes Android" and animations are on
- **THEN** line two shows the "Hermes Android" pill, its fill breathing while the label stays at full strength, and no " · binding" text appears
- **AND** once the gateway acknowledges the scope, the fill returns to rest on the effects spring and the pill stays

#### Scenario: Binding with reduced motion
- **WHEN** the same chat is binding and the platform asks for reduced motion
- **THEN** the pill shows "Hermes Android" at rest and nothing animates

#### Scenario: Chat without threads
- **WHEN** the chat has no threads, or the gateway cannot list threads
- **THEN** line two shows only the scope pill, with no thread counters, no caret and no separator

#### Scenario: Assigned while open
- **WHEN** an unassigned chat is open and the agent assigns it to the project "Hermes Android" (the gateway's `session.info` for this session carries the new project, or a `projects.changed` event arrives)
- **THEN** the pill changes from "Unassigned" to "Hermes Android" without reopening the chat, and a `session.info` for another session or one without a project changes nothing

#### Scenario: Missed update
- **WHEN** the assignment changed while the chat was disconnected
- **THEN** the reconnect reads the stored assignment and line two shows it

#### Scenario: Pill text contrast
- **WHEN** the pill is drawn in light, dark or pure black, with the blue seed or Hermes gold
- **THEN** its label measures at least 4.5:1 against its fill, against the app bar under it, and against the fill at the bottom of a breath

### Requirement: Title block accessibility
The title block SHALL expose one semantics node whose label includes the chat name, the connection state when degraded, and the chat's scope: the project ("Project <name>"), "Quick chat" or "Unassigned", and "Binding to <name>" while the chat is being bound to its project. It SHALL NOT announce thread counts and SHALL NOT be announced as a button. Colour SHALL NOT be the only carrier of connection status or of the binding state.

#### Scenario: Screen reader with threads while reconnecting
- **WHEN** a screen reader focuses the title block of a chat with running threads while reconnecting
- **THEN** it announces the chat name, "Reconnecting" and the project, with no thread counts, and does not announce it as a button

#### Scenario: Screen reader without threads
- **WHEN** a screen reader focuses the title block of a chat with no threads while connected
- **THEN** it announces the chat name and project, and does not announce it as a button

#### Scenario: Screen reader while binding
- **WHEN** TalkBack focuses the title block of a chat being bound to "Hermes Android"
- **THEN** it announces the chat name and "Binding to Hermes Android"

#### Scenario: Screen reader in a quick chat
- **WHEN** TalkBack focuses the title block of a quick chat
- **THEN** it announces the chat name and "Quick chat"
