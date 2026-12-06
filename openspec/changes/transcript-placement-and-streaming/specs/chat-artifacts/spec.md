## MODIFIED Requirements

### Requirement: HTML media refs render an inline sandboxed preview
When a standalone `MEDIA:` reference resolves to an `html` or `htm` file
(case-insensitive) and the preview mounts, the artifact SHALL render as a
chromeless poster of the document's first screen in a rounded 24dp
surface, with one floating expand button at its top-right corner and no
filename header, border or download/share row. Tapping the poster or the
button SHALL open the live document. Refs that do not mount, or are not
HTML, SHALL follow "An HTML ref that does not mount shows the plain file
card".

#### Scenario: HTML artifact in a final message
- **WHEN** an assistant message contains a standalone `MEDIA:/path/to/mockup.html` and the message is final
- **THEN** the transcript shows a poster of the rendered document as a rounded surface with a single expand button, no filename, border or download/share row around it, and no live WebView

#### Scenario: Tap the poster
- **WHEN** the owner taps the poster of an HTML artifact
- **THEN** the live document opens in the expanded view

#### Scenario: Preview not mounted
- **WHEN** an HTML ref's message is still streaming or its file is larger than 5 MiB
- **THEN** the plain file card with filename and download is shown instead of the chromeless preview

#### Scenario: Non-HTML artifact
- **WHEN** a standalone `MEDIA:` ref ends in `.png`, `.pdf`, `.svg`, etc.
- **THEN** no HTML preview mounts: a raster image renders as a chromeless inline image, and any other type as a file row with the filename and a download button

#### Scenario: Artifact that is neither HTML nor a raster image
- **WHEN** a standalone `MEDIA:` ref ends in `.pdf`, `.svg`, `.zip`, etc.
- **THEN** the card renders exactly as before this change, as a file row with the filename and a download button

#### Scenario: Raster image artifact
- **WHEN** a standalone `MEDIA:` ref ends in `.png` and the message is final
- **THEN** the image renders as a chromeless rounded surface, not inside a bordered file card

### Requirement: A strict CSP is injected into the served document
The served document SHALL contain a CSP meta tag with `default-src 'none'`, `script-src 'unsafe-inline'`, `style-src 'unsafe-inline'`, `img-src data: blob:`, `font-src data:`, `media-src data: blob:`, `connect-src 'none'`, `frame-src 'none'`, `worker-src 'none'`, `form-action 'none'` and `base-uri 'none'`. No directive SHALL allow `https:` or any other network scheme.

#### Scenario: Artifact tries to exfiltrate or post a form
- **WHEN** the rendered HTML issues a fetch to any endpoint, including an `https:` one, or submits a form
- **THEN** the injected CSP blocks it

#### Scenario: Artifact loads a remote script
- **WHEN** the rendered HTML includes `<script src="https://cdn.example/lib.js">`
- **THEN** the script is blocked and inline scripts in the document still run

### Requirement: Previews mount only for settled, size-capped files
The inline poster SHALL be captured only when the containing message is final (not mid-stream) and the downloaded file is at most 5 MiB. Larger files or streaming messages SHALL show the plain card; when the message completes, the poster MAY appear without a re-download.

#### Scenario: Oversize artifact
- **WHEN** an HTML ref downloads to more than 5 MiB
- **THEN** the card shows the file row with download/share and no WebView

#### Scenario: Streaming message
- **WHEN** a `MEDIA:` html ref is still streaming (path may grow)
- **THEN** no WebView is created, for capture or display, until the message is final

### Requirement: Preview lifecycle follows the ref
When the card's ref path changes (streaming growth, list recycling), any shown poster or live view SHALL be cleared and re-rendered from the new bytes; stale bytes or a stale poster SHALL NOT be displayed under a new filename. A live view SHALL be destroyed when the expanded view closes, when the app goes to the background, and when the system reports memory pressure.

#### Scenario: Recycled card
- **WHEN** a `MediaArtifactCard` is re-pointed at a different path
- **THEN** the previous poster is cleared before the new document's poster shows

#### Scenario: Background with an artifact expanded
- **WHEN** the owner switches away from Hermes with an HTML artifact expanded
- **THEN** its WebView is destroyed, and returning reopens the expanded view with a fresh load

### Requirement: In-bubble preview pane has a minimum height (supersedes the 16:10-only sizing)
An inline HTML poster SHALL use a 9:8 width-to-height ratio with a 240dp height floor, capped at 40% of the safe window height. The cap SHALL take precedence over the floor. The poster SHALL be captured at this size, and its space SHALL be reserved at this size before the poster is ready. The 24dp clip, width, expand affordance and non-HTML sizing SHALL be unchanged.

#### Scenario: HTML artifact in a final message
- **WHEN** an assistant message contains a standalone `MEDIA:/path/to/mockup.html`, is final, and the safe window permits it
- **THEN** a 332dp-wide poster is about 295dp tall with 24dp corners and no filename/download/share row

#### Scenario: Short or landscape window
- **WHEN** the available safe window is too short for the calculated height
- **THEN** the cap wins, even when the resulting height is less than 240dp, and expand remains reachable

#### Scenario: Poster not ready yet
- **WHEN** a final message's HTML artifact is still being captured
- **THEN** its full poster height is already reserved, and the transcript does not move when the poster appears

### Requirement: The preview offers a fullscreen canvas mode
The expand action SHALL open the live sandboxed HTML with pinch zoom enabled. This SHALL be the only place an HTML artifact runs live, and at most one such live view SHALL exist at a time. Close, filename, Download and Share SHALL live in a separate compact Material toolbar aligned to the safe area above the document viewport. The toolbar SHALL NOT cover or intercept the document's controls. System Back SHALL dismiss the viewer and destroy its WebView.

#### Scenario: User maximizes a board artifact
- **WHEN** the user expands an HTML preview
- **THEN** the file controls are readable, the page starts below the toolbar, pinch zoom changes its scale, and Back or Close restores the chat position

#### Scenario: Sandbox still holds in fullscreen
- **WHEN** a fullscreen artifact attempts `file://` access, top-level navigation, or any network fetch
- **THEN** the attempt is blocked as in the inline HTML card

#### Scenario: Close the viewer
- **WHEN** the user closes the fullscreen viewer
- **THEN** its WebView is destroyed and the transcript shows the poster again

### Requirement: Opted-in previews follow effective app appearance
A real adaptive opt-in in the document head SHALL let the poster and the fullscreen HTML adopt the app's effective light or dark appearance. The live view SHALL follow theme changes without a reload. The poster SHALL be captured in the effective appearance, and a theme change SHALL show the poster for the new appearance, capturing it if it is not cached. Unopted content and sandbox restrictions SHALL be unchanged.

#### Scenario: App setting disagrees with the system
- **WHEN** a preview opts in and Hermes switches to the opposite color scheme while the document is open in the fullscreen view
- **THEN** the view uses the Hermes scheme without losing its state and without enabling a page-to-native bridge

#### Scenario: Theme change with posters in the transcript
- **WHEN** an opted-in artifact's poster is showing and Hermes switches from light to dark
- **THEN** the transcript shows the dark poster, captured once if it was not already cached

#### Scenario: False or missing opt-in
- **WHEN** apparent opt-in markup occurs only in a comment, script, raw text, or outside the document head
- **THEN** the host does not apply the adaptive treatment

## ADDED Requirements

### Requirement: An HTML ref that does not mount shows the plain file card
When an HTML preview does not mount (message still streaming, file over the size cap, download failure, or poster capture failure), the plain file card SHALL show, and expanding it SHALL still open the live document where the file is available. Raster images SHALL render as a chromeless inline image (see "Raster image refs render as a chromeless inline image"). All other extensions SHALL keep the download/share card.

#### Scenario: Poster capture fails
- **WHEN** the offscreen capture of an HTML artifact fails or times out
- **THEN** the plain file card shows, and expanding it still opens the live document

#### Scenario: Download fails
- **WHEN** an HTML ref's file cannot be downloaded
- **THEN** the plain file card shows with its retry, and no WebView is created

### Requirement: Every view of an HTML artifact uses the same policy and has no WebRTC
The CSP above SHALL apply to the offscreen poster capture, the expanded view and the fullscreen view alike. A script that removes the WebRTC constructors SHALL run before any script in the document.

#### Scenario: Artifact opens a WebRTC connection
- **WHEN** the rendered HTML calls `new RTCPeerConnection()`
- **THEN** the constructor is not available

#### Scenario: Fullscreen view of the same artifact
- **WHEN** the owner opens an HTML artifact in fullscreen and it issues a fetch to an `https:` endpoint
- **THEN** the fetch is blocked, exactly as in the expanded view

### Requirement: Posters are captured once, one at a time, and cached
The app SHALL capture a poster once per document in an offscreen WebView with the same sandbox settings and CSP as the live view, SHALL run at most one capture at a time, and SHALL destroy the capture WebView as soon as the poster is taken. Posters SHALL be cached by the document's content hash, the width it was drawn at and the appearance (light or dark), and a cached poster SHALL be reused without a new capture.

#### Scenario: Reopening a chat
- **WHEN** the owner reopens a chat whose HTML artifacts already have cached posters
- **THEN** the posters show from the cache and no WebView is created

#### Scenario: Several artifacts at once
- **WHEN** a final message carries three HTML artifacts with no cached posters
- **THEN** they are captured one after another and at most one capture WebView exists at any time
