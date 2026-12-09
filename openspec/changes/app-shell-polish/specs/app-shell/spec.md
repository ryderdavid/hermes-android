# Spec Delta

## Purpose

How the workspace shell is framed: headers, the Home dock, tab motion, the unfolded layout and
the project screen. Owner decision 2026-12-09.

## ADDED Requirements

### Requirement: Shared main-tab header
Every main tab (Home, Chats, Projects, Activity, More) SHALL use one header: the tab title
left-aligned in the emphasized headline style, then that tab's actions, then the server avatar.
Main tabs SHALL NOT show a back arrow. The avatar SHALL open a menu listing the saved servers
(the current one marked) and Settings.

#### Scenario: Same header on two tabs
- **WHEN** the user switches from Home to More
- **THEN** both show their title on the left and the same server avatar on the right, and neither shows a back arrow

#### Scenario: Switch server
- **WHEN** the user taps the avatar and picks another server
- **THEN** the workspace for that server opens

### Requirement: Home dock
Home SHALL show recent chats as one segmented list and, above the navigation bar, a dock with a
composer field taking most of the width and a round search button. Tapping the composer SHALL
start a new chat with the keyboard up. Tapping search SHALL open a bottom sheet over the lower
part of the screen with a focused search field that filters chats and projects as the user
types. Home SHALL NOT show a floating action button.

#### Scenario: Start a chat from Home
- **WHEN** the user taps "Ask Hermes" on Home
- **THEN** a new chat opens with its composer focused

#### Scenario: Search from Home
- **WHEN** the user taps the search button and types part of a chat title
- **THEN** a sheet over the lower half lists the matching chats and projects

### Requirement: Shared-axis tab transition
Switching main tabs SHALL slide the incoming page in horizontally from the side of the selected
tab with a fade, finishing within 300ms, and SHALL switch without motion when the platform asks
to reduce animations. Panes SHALL keep their state across switches.

#### Scenario: Move right
- **WHEN** the user moves from Home to Projects
- **THEN** Projects slides in from the right

### Requirement: Plain user copy
User-facing text SHALL NOT contain implementation notes (gateway contracts, server indexes).
Project rows SHALL NOT show server folder paths.

#### Scenario: Unavailable More entry
- **WHEN** a More entry is not available on this server
- **THEN** it is hidden or says it is not available yet, without naming gateway internals

### Requirement: Unfolded layout
At widths of 720dp and over, the navigation rail SHALL run the full height at the leading edge
and each pane SHALL draw its header beside it. At 840dp and over, Home and Chats SHALL show the
list and the open chat side by side, keeping the rail visible. Chat message text SHALL be capped at 720dp wide.

#### Scenario: Open a chat unfolded
- **WHEN** the user opens a chat from Chats on the unfolded screen
- **THEN** the chat shows beside the list and the rail stays visible

### Requirement: Project screen framing
The project screen SHALL use the shared header pattern (title, actions) without a second large
title, SHALL use a rail instead of a bottom bar at 720dp and over, and its chat rows SHALL end in
the same overflow menu as on Chats. Its Activity destination SHALL use the main Activity icon.

#### Scenario: Project unfolded
- **WHEN** a project opens on the unfolded screen
- **THEN** its sections are on a rail, not a bottom bar
