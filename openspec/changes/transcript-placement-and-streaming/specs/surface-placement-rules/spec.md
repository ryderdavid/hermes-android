# Spec Delta

## Purpose

Defines where visual content may live in the Android app so that the chat
always scrolls, WebViews cost almost nothing while idle, and state
survives posture changes and process death. The gesture rules are G1–G5
and the WebView rules are W1–W5, numbered as in Report 3 §05. Tier names
(T1 trusted page, T2 model code, T3 third-party code) are defined by
`surface-trust-tiers`.

## ADDED Requirements

### Requirement: G1 Nothing inline takes 2D drags
A surface shown inline in the chat list SHALL NOT respond to two-axis
drags, pan or zoom. Inline surfaces SHALL be posters or one-axis
controls. Pan and zoom SHALL be available only in the expanded view or
the workspace.

#### Scenario: Diagonal drag across an inline diagram
- **WHEN** the owner drags diagonally across an inline Diagram that is
  larger than its box
- **THEN** the chat scrolls and the diagram does not pan

#### Scenario: Pan in the expanded view
- **WHEN** the owner expands the same Diagram and drags on it
- **THEN** the diagram pans and zooms

### Requirement: G2 One-axis controls work inline
Inline controls that move along one axis, such as a slider or a
horizontally scrolling table, SHALL keep working inline. A horizontal
drag on them SHALL go to the control and a vertical drag SHALL go to the
chat.

#### Scenario: Slider inside a card
- **WHEN** the owner drags a card's slider sideways
- **THEN** the slider moves and the chat does not scroll

#### Scenario: Vertical drag starting on the slider
- **WHEN** the owner drags up starting on the same slider
- **THEN** the chat scrolls and the slider value is unchanged

### Requirement: G3 Eager gesture recognizers only in the workspace
A view that claims every gesture that starts on it, such as the
trusted-host platform view with an eager recognizer, SHALL appear only in
the expanded view or the workspace, never inside a scrolling list. A
debug build SHALL fail an assertion when such a view has a scrolling
ancestor.

#### Scenario: Trusted host placed in a list
- **WHEN** a debug build mounts a `TrustedHostView` inside a `Scrollable`
- **THEN** an assertion fails naming the view and the rule

#### Scenario: Trusted host in the workspace
- **WHEN** the canvas opens in the workspace
- **THEN** the trusted-host view receives drags and pinches directly

### Requirement: G4 Surfaces stay clear of the back gesture
Horizontal drag targets inside surfaces SHALL be inset by the system
gesture insets, so a drag that starts at a screen edge stays the system
back gesture.

#### Scenario: Swipe from the edge over a slider
- **WHEN** the owner swipes in from the left screen edge where a slider
  reaches the edge
- **THEN** the system back gesture runs and the slider does not move

### Requirement: G5 Targeting is a mode, not a tap
Where a surface's own controls answer taps (a mock in MockStudio, an
HTML document in the expanded view), choosing an element to point the
agent at SHALL be a separate mode: Comment mode in MockStudio, a Target
toggle or a long-press elsewhere. A plain tap SHALL keep its meaning
inside the content.

#### Scenario: Tap a mock button
- **WHEN** Comment mode is off and the owner taps a button in a mock
- **THEN** the mock's own button behaviour runs and nothing is selected

#### Scenario: Comment on an element
- **WHEN** Comment mode is on and the owner taps the same button
- **THEN** a comment box opens for that element and the button's own
  behaviour does not run

### Requirement: W1 No live WebViews in the chat list
The chat list SHALL hold no live WebView. HTML and other web-rendered
content SHALL appear inline as a static poster and go live only when
expanded. At most one live HTML preview SHALL exist at a time, and only
while it is on screen. An idle chat list SHALL have zero live WebViews
once any closed workspace's 60-second grace (W3) has ended.

#### Scenario: Scroll past ten HTML artifacts
- **WHEN** the owner scrolls a chat with ten HTML artifacts
- **THEN** each shows a poster and no WebView is created

#### Scenario: Expand one artifact
- **WHEN** the owner expands one of them
- **THEN** exactly one live WebView exists, and it is destroyed when the
  expanded view closes

### Requirement: W2 WebViews warm up off the UI thread, just in time
The app SHALL use androidx.webkit 1.17.x or later and, where supported,
start the WebView provider with `WebViewCompat.startUpWebView` when a
workspace-capable surface first becomes visible, not at app launch.
Where the call is unsupported, the app SHALL fall back to ordinary
creation.

#### Scenario: First canvas preview scrolls into view
- **WHEN** the first canvas preview of the session becomes visible
- **THEN** WebView start-up begins in the background before the owner
  taps it

#### Scenario: App launch
- **WHEN** the app starts and no workspace-capable surface is visible
- **THEN** no WebView start-up runs

### Requirement: W3 Reuse within a tier, never across tiers
T1 renderers (canvas, mock, Vega-Lite) SHALL share one Hermes host page
instance that routes by renderer. When the workspace closes, that
instance SHALL stay alive for at most 60 seconds and then be destroyed;
backgrounding the app or trim memory SHALL destroy it at once. A T2
preview SHALL never reuse a
T1 instance, and a T1 instance SHALL never load T2 content. A T3 view
SHALL always get a fresh instance and a full teardown.

#### Scenario: Canvas then mock within a minute
- **WHEN** the owner closes a canvas and opens a mock within 60 seconds
- **THEN** the same T1 host instance renders the mock, with no page load

#### Scenario: Reopen after the grace
- **WHEN** the owner reopens a workspace more than 60 seconds after
  closing it
- **THEN** a fresh T1 host instance loads, and no WebView was alive in
  between

#### Scenario: HTML artifact after a canvas
- **WHEN** the owner closes a canvas and expands an HTML artifact
- **THEN** the artifact runs in a separate WebView, not in the T1 host

### Requirement: W4 Storage is partitioned per tier
Where the device's WebView supports multiple profiles, T1, T2 and T3
WebViews SHALL each use a separate profile. The existing
delete-on-load-and-teardown step SHALL remain in every tier.

#### Scenario: Profiles supported
- **WHEN** the WebView reports multi-profile support
- **THEN** a T2 preview and the T1 host use different profiles and
  neither can read the other's storage

#### Scenario: Profiles unsupported
- **WHEN** the WebView does not support multiple profiles
- **THEN** each tier still clears its storage on load and on teardown

### Requirement: W5 Workspace WebViews are disposable
The app SHALL destroy workspace WebViews when it moves to the background
and when the system reports memory pressure. Reopening SHALL reload from
the gateway's document and the controller's view state, so only time is
lost.

#### Scenario: Background with a canvas open
- **WHEN** the owner switches away from Hermes with a canvas open
- **THEN** the canvas WebView is destroyed

#### Scenario: Return to the canvas
- **WHEN** the owner returns to Hermes
- **THEN** the canvas reloads with the same document, selection and
  viewport

### Requirement: Each kind of state has one owner
The gateway SHALL own surface documents, revisions, canvas documents and
open questions. The Dart controller SHALL own view state: scroll anchor,
expanded surface, viewport, selection and the displayed revision used as
a referent. A device store SHALL own local edits not yet sent. A WebView
SHALL own no state that cannot be rebuilt from those three.

#### Scenario: Process death with a briefing in full view
- **WHEN** the system kills Hermes while revision r2 of a briefing is in
  full view, and the owner reopens the app
- **THEN** the chat returns to the same place with r2 as the displayed
  revision, and "soften the headline" binds to r2

#### Scenario: WebView renderer crash
- **WHEN** a workspace WebView's renderer process dies
- **THEN** the workspace reloads from the gateway document and the
  controller's view state, and no owner edit already sent is lost
