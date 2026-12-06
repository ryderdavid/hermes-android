## ADDED Requirements

### Requirement: Tool activity communicates purpose before mechanism
Each individual tool activity row SHALL show a concise purpose followed by its localized friendly tool name in muted parentheses. The existing layout, status, ordering, grouping, and tap-to-details behavior SHALL remain intact. Details SHALL show the exact tool identifier, available relevant redacted inputs and receipt, and authoritative execution state. Presentation SHALL distinguish a lookup from a write and an attempt from a confirmed result.

#### Scenario: Tracker lookup and filing
- **WHEN** a tool searches for an existing issue and a later call files one
- **THEN** the lookup reads as a search, the filing reads as a filing action, and successful creation is only reported when confirmed

#### Scenario: Read a runbook or examine a screenshot
- **WHEN** Hermes opens a saved skill or inspects an image
- **THEN** the row uses the open-book or image-magnifier icon respectively, describes the action rather than the internal function, and makes the exact tool identifier available on tap

### Requirement: Stable action labels and icons
Known actions SHALL use deterministic categories. Ambiguous calls MAY use a validated category from the same bounded enrichment that writes the purpose. An absent or invalid category SHALL fall back to the existing tool-class icon. Enrichment SHALL NOT delay execution or the main reply, use unredacted inputs, or change the receipt. A chosen label and category SHALL be replayable by call identity without recomputation.

#### Scenario: Enrichment arrives and the chat reopens
- **WHEN** a default row is shown and a valid enriched label later arrives for the same call
- **THEN** one row stays in its original position and the same chosen label and icon appear after reopening

#### Scenario: Fast route unavailable or category invalid
- **WHEN** the fast route times out, is disabled, or returns invalid output
- **THEN** the tool proceeds normally and the row keeps an honest fallback with details available
