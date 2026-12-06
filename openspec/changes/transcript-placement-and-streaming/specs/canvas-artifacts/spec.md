## ADDED Requirements

### Requirement: The workspace platform view is moved, not recreated
The workspace host SHALL keep one position in the widget tree across the
switch between full screen (below 840dp) and the split pane (840dp and
above), or carry a `GlobalKey`, so its platform view is moved rather
than destroyed and recreated.

#### Scenario: Unfold keeps the page alive
- **WHEN** the owner unfolds the device with a canvas open full screen
- **THEN** the canvas moves into the split pane without its page
  reloading

### Requirement: The workspace WebView is disposable
When the app goes to the background or the system reports memory
pressure, the workspace WebView SHALL be destroyed. On return, the
workspace SHALL reload the document from the gateway and the selection
and viewport from the controller.

#### Scenario: Memory pressure
- **WHEN** the system reports memory pressure while the owner is away
  from Hermes, and the owner returns
- **THEN** the canvas reloads with the same document, selection and
  viewport
