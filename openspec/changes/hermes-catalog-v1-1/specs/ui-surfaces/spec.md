## ADDED Requirements

### Requirement: Quantitative components without provenance are refused
When the shared catalog is Hermes version 1.1 or later, the gateway
SHALL refuse any `Chart`, `Metric` or `Sparkline` that lacks
`provenance`, `unit` or `as_of`, and SHALL return the error as the tool
result in the same way as a missing `fallback_text`.

#### Scenario: Chart without provenance
- **WHEN** the viewer advertises catalog version 1.1 and the agent submits
  a `Chart` with no `provenance`
- **THEN** the gateway refuses it, nothing is sent to the app, and the
  tool result names the missing field

#### Scenario: Viewer on version 1 only
- **WHEN** the only attached viewer advertises catalog version 1 and the
  agent submits a `Metric` with no `as_of`
- **THEN** the gateway validates against version 1 and accepts it
