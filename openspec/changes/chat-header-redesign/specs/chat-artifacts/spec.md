# Spec Delta

## MODIFIED Requirements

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
When a standalone `MEDIA:` reference resolves to a path with extension `html` or `htm` (case-insensitive) and the preview mounts, the in-bubble pane SHALL be at least 240 logical pixels tall (aspect 16:11 with a minimum-height floor), clipped to 24dp rounded corners. All other extensions SHALL keep their own sizing.

#### Scenario: HTML artifact in a final message
- **WHEN** an assistant message contains a standalone `MEDIA:/path/to/mockup.html` and the message is final
- **THEN** the chromeless preview pane is at least 240dp tall with 24dp rounded corners, and no filename/download/share row is attached to it

### Requirement: The preview offers a fullscreen canvas mode
The chromeless preview's floating expand button SHALL open the same artifact in a fullscreen in-app surface using the same sandboxed WebView configuration, with WebView zoom enabled (`enableZoom(true)`, no on-screen zoom controls) so pan/pinch gestures operate on canvas-type content. The fullscreen surface SHALL have a top bar with a close affordance, the filename, and download and share actions, and SHALL be dismissible with system back.

#### Scenario: User expands a board artifact
- **WHEN** the user taps the expand button on an HTML preview
- **THEN** a fullscreen sandboxed preview opens with the filename, download, share and close in its top bar; pinch-zoom changes the page scale; tapping close or system back dismisses it and returns to the chat with scroll position intact

#### Scenario: Sandbox still holds in fullscreen
- **WHEN** the fullscreen preview is open and the artifact attempts `file://` access, a top-level navigation, or a non-https fetch
- **THEN** the attempt is blocked exactly as in the in-bubble preview (file access off, NavigationDelegate, injected CSP)

### Requirement: Preview controls are labeled for accessibility
The floating expand button on a chromeless HTML preview or inline image SHALL carry the `media_card_maximize` tooltip. The fullscreen top bar's close, download and share actions, in both the HTML and the image viewer, SHALL carry tooltips from the l10n catalog (`media_card_close_preview`, `media_card_download`, `media_card_share`). The long-press menu SHALL be reachable through accessibility actions on the surface.

#### Scenario: TalkBack user explores the preview
- **WHEN** an assistive service reads a chromeless HTML preview
- **THEN** it announces the expand button as "Maximize preview" and offers the download and share actions as custom actions, and in fullscreen announces "Close preview", download and share

#### Scenario: TalkBack user explores an inline image
- **WHEN** an assistive service reads a chromeless inline image
- **THEN** it announces the expand button as "Maximize preview" and offers the download and share actions as custom actions

## ADDED Requirements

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
