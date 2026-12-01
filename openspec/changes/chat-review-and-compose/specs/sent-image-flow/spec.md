# Spec Delta

## ADDED Requirements

### Requirement: Wrapping sent image thumbnails
Each contiguous run of images in a sent user message SHALL be laid out left to right within the bubble's content width, in attachment order, starting a new row only when the next thumbnail does not fit. Thumbnails SHALL keep their existing size, crop, anchor and corner radius, and SHALL never shrink, reorder, overflow or scroll sideways.

#### Scenario: Caption and two images
- **WHEN** a sent message has a caption followed by two images that fit side by side
- **THEN** both thumbnails share one row beneath the caption

#### Scenario: Overflow
- **WHEN** a third image does not fit on the row
- **THEN** it starts a new row at the leading edge, with every thumbnail at its usual size and in attachment order

#### Scenario: Single image
- **WHEN** a sent message has one image
- **THEN** it looks as it did before this change

#### Scenario: Text between images
- **WHEN** text sits between two groups of images in one message
- **THEN** each group wraps on its own, in place, and the text stays between them

### Requirement: Thumbnail spacing
A run of thumbnails SHALL sit 12 dp below a preceding caption or text, with 8 dp between thumbnails and between rows.

#### Scenario: Caption clearance
- **WHEN** a caption precedes two thumbnails
- **THEN** the gap between the caption and the thumbnails is larger than the gap between the two thumbnails

### Requirement: Thumbnail behaviour kept
Thumbnails in a run SHALL keep their individual behaviour: tap opens that image's uncropped original, long press opens the message actions, and each image remains its own labelled button for accessibility. Raster and gateway-path user images SHALL both take part. Assistant media and composer attachment drafts SHALL be unchanged.

#### Scenario: Opening one image of three
- **WHEN** the user taps the second thumbnail in a wrapped run
- **THEN** the viewer opens that image uncropped

#### Scenario: Restored history
- **WHEN** a chat with a three-image message is reopened at a narrow and then a wide width
- **THEN** the thumbnails wrap to the available width each time, in the same order
