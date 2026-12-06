# Spec Delta

## MODIFIED Requirements

### Requirement: In-bubble preview pane has a minimum height (supersedes the 16:10-only sizing)
A mounted HTML preview SHALL use a 9:8 width-to-height ratio with a 240dp height floor, capped at 40% of the safe window height. The cap SHALL take precedence over the floor. The 24dp clip, width, expand affordance and non-HTML sizing SHALL be unchanged.

#### Scenario: HTML artifact in a final message
- **WHEN** an assistant message contains a standalone `MEDIA:/path/to/mockup.html`, is final, and the safe window permits it
- **THEN** a 332dp-wide preview is about 295dp tall with 24dp corners and no filename/download/share row

#### Scenario: Short or landscape window
- **WHEN** the available safe window is too short for the calculated height
- **THEN** the cap wins, even when the resulting height is less than 240dp, and expand remains reachable

### Requirement: The preview offers a fullscreen canvas mode
The expand action SHALL open the same sandboxed HTML with pinch zoom enabled. Close, filename, Download and Share SHALL live in a separate compact Material toolbar aligned to the safe area above the document viewport. The toolbar SHALL NOT cover or intercept the document's controls. System Back SHALL dismiss the viewer.

#### Scenario: User maximizes a board artifact
- **WHEN** the user expands an HTML preview
- **THEN** the file controls are readable, the page starts below the toolbar, pinch zoom changes its scale, and Back or Close restores the chat position

#### Scenario: Sandbox still holds in fullscreen
- **WHEN** a fullscreen artifact attempts `file://` access, top-level navigation, or a non-HTTPS resource fetch not permitted by its sandbox
- **THEN** the attempt is blocked as in the inline HTML card

## ADDED Requirements

### Requirement: Opted-in previews follow effective app appearance
A real adaptive opt-in in the document head SHALL let inline and fullscreen HTML adopt the app's effective light or dark appearance on initial paint and on theme changes without a reload. Unopted content and sandbox restrictions SHALL be unchanged.

#### Scenario: App setting disagrees with the system
- **WHEN** a preview opts in and Hermes switches to the opposite color scheme while the document is open
- **THEN** the view uses the Hermes scheme without losing its state and without enabling a page-to-native bridge

#### Scenario: False or missing opt-in
- **WHEN** apparent opt-in markup occurs only in a comment, script, raw text, or outside the document head
- **THEN** the host does not apply the adaptive treatment
