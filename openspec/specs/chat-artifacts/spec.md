# chat-artifacts Specification

## Purpose
How gateway-delivered `MEDIA:` artifacts are rendered in chat: file cards for all deliverable types, and a sandboxed live HTML preview pane for HTML artifacts, so agent-generated prototypes are reviewable inline on the phone.

## Requirements

### Requirement: HTML media refs render an inline sandboxed preview
When a standalone `MEDIA:` reference resolves to a path with extension `html` or `htm` (case-insensitive) and the preview mounts, the artifact SHALL render as a chromeless preview: the sandboxed WebView in a rounded surface (the 24dp extra-large corner) with no filename header, no border and no download/share row, and one floating expand button overlaid at its top-right corner. When the preview does not mount (streaming, oversize, download failure), the plain file card SHALL show. Raster images SHALL render as a chromeless inline image (see "Raster image refs render as a chromeless inline image"). All other extensions SHALL keep the download/share card.

#### Scenario: HTML artifact in a final message
- **WHEN** an assistant message contains a standalone `MEDIA:/path/to/mockup.html` and the message is final
- **THEN** the transcript shows the live rendered preview as a rounded surface with a single expand button, and no filename, border or download/share row around it

#### Scenario: Non-HTML artifact
- **WHEN** a standalone `MEDIA:` ref ends in `.png`, `.pdf`, `.svg`, etc.
- **THEN** no HTML preview mounts: a raster image renders as a chromeless inline image, and any other type as a file row with the filename and a download button

#### Scenario: Artifact that is neither HTML nor a raster image
- **WHEN** a standalone `MEDIA:` ref ends in `.pdf`, `.svg`, `.zip`, etc.
- **THEN** the card renders exactly as before this change, as a file row with the filename and a download button

#### Scenario: Raster image artifact
- **WHEN** a standalone `MEDIA:` ref ends in `.png` and the message is final
- **THEN** the image renders as a chromeless rounded surface, not inside a bordered file card

#### Scenario: Preview not mounted
- **WHEN** an HTML ref's message is still streaming or its file is larger than 5 MiB
- **THEN** the plain file card with filename and download is shown instead of the chromeless preview

### Requirement: The preview WebView runs with the sandbox settings
The preview WebView SHALL run with JavaScript enabled but file access disabled, SHALL NOT expose any `JavascriptInterface` to the page, SHALL block all top-level navigations via a `NavigationDelegate`, and SHALL load the HTML via `loadHtmlString` with an opaque base URL (no `file://` or host origin).

#### Scenario: Artifact tries to reach local files or navigate away
- **WHEN** the rendered HTML attempts `file://` access or a top-level navigation to an external URL
- **THEN** the attempt is blocked by the WebView settings and the NavigationDelegate respectively

### Requirement: A strict CSP is injected into the served document
The served document SHALL contain a CSP meta tag with `default-src 'none'`, `script-src 'unsafe-inline' https:`, `style-src 'unsafe-inline' https:`, `img-src`/`font-src` `data: blob: https:`, `connect-src https:`, `form-action 'none'`, and `base-uri 'none'`.

#### Scenario: Artifact tries to exfiltrate or post a form
- **WHEN** the rendered HTML issues a fetch to a non-https endpoint or submits a form
- **THEN** the injected CSP blocks it

### Requirement: Previews mount only for settled, size-capped files
The inline preview SHALL mount only when the containing message is final (not mid-stream) and the downloaded file is at most 5 MiB. Larger files or streaming messages SHALL show the plain card; when the message completes, the preview MAY appear without a re-download.

#### Scenario: Oversize artifact
- **WHEN** an HTML ref downloads to more than 5 MiB
- **THEN** the card shows the file row with download/share and no WebView

#### Scenario: Streaming message
- **WHEN** a `MEDIA:` html ref is still streaming (path may grow)
- **THEN** no WebView is mounted until the message is final

### Requirement: Preview lifecycle follows the ref
When the card's ref path changes (streaming growth, list recycling), any loaded preview SHALL be torn down and re-rendered from the new bytes; stale bytes SHALL NOT be displayed under a new filename.

#### Scenario: Recycled card
- **WHEN** a `MediaArtifactCard` is re-pointed at a different path
- **THEN** the previous preview content is cleared before the new bytes render

### Requirement: Download and share remain available
Every artifact SHALL keep a way to download and share the raw file. Artifact cards that are neither HTML nor raster images SHALL keep their download/share action on the card. For a chromeless HTML preview or a chromeless inline image, the filename, download and share SHALL be offered in the fullscreen view's top bar and in a menu opened by long-pressing the surface. Download and Share SHALL be two separate entries, both using the existing share flow.

#### Scenario: User wants the raw file
- **WHEN** the user shares an HTML artifact whose preview is showing, from the fullscreen top bar or the long-press menu
- **THEN** the file is shared exactly as before, with MIME `text/html`

#### Scenario: User wants the raw file from fullscreen
- **WHEN** the user opens an HTML preview fullscreen and taps share in its top bar
- **THEN** the file is shared exactly as before, with MIME `text/html`

#### Scenario: Long-press on the preview
- **WHEN** the user long-presses a chromeless HTML preview in the transcript
- **THEN** a menu shows the filename with Download and Share actions, and choosing Share shares the file with MIME `text/html`

#### Scenario: Long-press on an inline image
- **WHEN** the user long-presses a chromeless inline image `chart.png` in the transcript
- **THEN** a menu shows "chart.png" with Download and Share actions, and choosing Share shares the file with MIME `image/png`

#### Scenario: PDF card unchanged
- **WHEN** a standalone `MEDIA:` ref ends in `.pdf`
- **THEN** its card still shows the filename and a download button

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

### Requirement: Preview controls are labeled for accessibility
The floating expand button on a chromeless HTML preview or inline image SHALL carry the `media_card_maximize` tooltip. The fullscreen top bar's close, download and share actions, in both the HTML and the image viewer, SHALL carry tooltips from the l10n catalog (`media_card_close_preview`, `media_card_download`, `media_card_share`). The long-press menu SHALL be reachable through accessibility actions on the surface.

#### Scenario: TalkBack user explores the card
- **WHEN** an assistive service reads a chromeless HTML preview
- **THEN** it announces the expand button as "Maximize preview" and offers the download and share actions as custom actions, and in fullscreen announces "Close preview", download and share

#### Scenario: TalkBack user explores an inline image
- **WHEN** an assistive service reads a chromeless inline image
- **THEN** it announces the expand button as "Maximize preview" and offers the download and share actions as custom actions

### Requirement: Raster image refs render as a chromeless inline image
When a standalone `MEDIA:` ref is a raster image (png, jpg, jpeg, gif, webp, bmp, tiff) and its bytes have downloaded, the image SHALL render in the transcript as a chromeless surface: no filename header, no border and no download row, clipped to the same 24dp rounded corners as the chromeless HTML preview, with one floating expand button at its top-right corner. Until the bytes are available, the plain file card SHALL show.

#### Scenario: Image in a final message
- **WHEN** an assistant message is final and contains a standalone `MEDIA:/out/chart.png`
- **THEN** the image downloads without a tap and renders with rounded 24dp corners and a single expand button, and no filename, border or download button is attached to it

#### Scenario: Image in a streaming message
- **WHEN** a `MEDIA:` image ref is in a message that is still streaming
- **THEN** nothing is downloaded and the plain file card shows, exactly as before this change

#### Scenario: Image download fails
- **WHEN** a final message's image ref fails to download
- **THEN** the plain file card shows with its error and download button

### Requirement: Inline images open the fullscreen viewer
Tapping a chromeless inline image or its expand button SHALL open the existing fullscreen image viewer, with pinch-zoom unchanged. The viewer SHALL have a top bar with close, the filename, and download and share actions, and SHALL be dismissible with system back.

#### Scenario: Expand an image
- **WHEN** the user taps the expand button on an inline image `chart.png`
- **THEN** the fullscreen viewer opens with "chart.png", download, share and close in its top bar, and close or system back returns to the chat

#### Scenario: Tap the image itself
- **WHEN** the user taps the inline image outside the expand button
- **THEN** the same fullscreen viewer opens

### Requirement: Opted-in previews follow effective app appearance
A real adaptive opt-in in the document head SHALL let inline and fullscreen HTML adopt the app's effective light or dark appearance on initial paint and on theme changes without a reload. Unopted content and sandbox restrictions SHALL be unchanged.

#### Scenario: App setting disagrees with the system
- **WHEN** a preview opts in and Hermes switches to the opposite color scheme while the document is open
- **THEN** the view uses the Hermes scheme without losing its state and without enabling a page-to-native bridge

#### Scenario: False or missing opt-in
- **WHEN** apparent opt-in markup occurs only in a comment, script, raw text, or outside the document head
- **THEN** the host does not apply the adaptive treatment
