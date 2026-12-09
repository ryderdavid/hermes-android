## ADDED Requirements

### Requirement: Home dock uses the composer's parts
Home's dock SHALL be built from the chat composer's own frame (margins and navigation reserve)
and surface (colour, outline, corner and shadow), as a pill for "Ask Hermes" and a circle for
search, so it cannot drift from the composer.

#### Scenario: Dock matches the composer
- **WHEN** the composer's surface styling changes
- **THEN** Home's dock pill and search button change with it
