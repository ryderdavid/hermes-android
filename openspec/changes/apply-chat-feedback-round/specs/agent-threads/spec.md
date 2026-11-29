# Spec Delta

## ADDED Requirements

### Requirement: Worker completion previews are native bounded Markdown cards
Worker completion reports SHALL keep native card styling, result and status metadata, and available Open/Continue actions. They SHALL render a bounded, selectable Markdown preview that does not fetch remote images or activate links. The full report SHALL remain available through its existing full-report or copy path.

#### Scenario: Worker completes with styled output
- **WHEN** a worker reports with emphasis, code, lists, and links
- **THEN** the summary is formatted in the card without raw Markdown delimiters, automatic resource loads, or active links

#### Scenario: Worker produces a long report
- **WHEN** a report exceeds the preview budget
- **THEN** Markdown work is bounded before parsing, truncation preserves a well-formed head and the 16-line fade, and the fade clips correctly even outside a selection surface

### Requirement: Running worker rows show an Expressive loading indicator
Running worker rows in the chat's started-workers card SHALL show a Material 3 Expressive morphing loading mark without changing row geometry. The Running label SHALL remain visible; the mark SHALL be static under reduced motion. Other worker statuses SHALL keep their icons.

#### Scenario: Running and completed workers
- **WHEN** a running row is shown next to a completed row, including with reduced motion enabled
- **THEN** only the running row has the new mark, the label and tap action remain, and the completed row does not animate
