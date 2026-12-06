## ADDED Requirements

### Requirement: Arriving content never moves the line being read
The chat SHALL follow new content to the bottom only while the reader is
already at the bottom. When the reader has scrolled up, content that
arrives or grows anywhere in the transcript SHALL NOT move the line they
are reading. The app SHALL anchor the view to the item being read (for
example with a `CustomScrollView` centered on the newest item), because
Flutter has no built-in scroll anchoring.

#### Scenario: Reading earlier text while a card streams
- **WHEN** the reader has scrolled up to a paragraph and a surface above
  it grows while streaming
- **THEN** the paragraph stays at the same place on screen

#### Scenario: Reader at the bottom
- **WHEN** the reader is at the bottom and a reply streams in
- **THEN** the chat keeps following the newest text

#### Scenario: Reader scrolled up when a reply arrives
- **WHEN** the reader is scrolled up and a new reply arrives below
- **THEN** the view does not move, and the existing way back to the
  newest message stays available
