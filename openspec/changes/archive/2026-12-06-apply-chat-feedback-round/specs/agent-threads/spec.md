# Spec Delta

## ADDED Requirements

### Requirement: Worker completion previews are native bounded Markdown cards
Worker completion reports SHALL keep native card styling, result and status metadata, and available Open/Continue actions. They SHALL render a bounded, selectable Markdown preview that does not fetch remote images or activate links. The full report SHALL remain available through its existing full-report or copy path, and inline in the card through a disclosure whenever the preview hides part of it.

#### Scenario: Worker completes with styled output
- **WHEN** a worker reports with emphasis, code, lists, and links
- **THEN** the summary is formatted in the card without raw Markdown delimiters, automatic resource loads, or active links

#### Scenario: Worker produces a long report
- **WHEN** a report exceeds the preview budget
- **THEN** Markdown work is bounded before parsing, truncation preserves a well-formed head and the 16-line fade, and the fade clips correctly even outside a selection surface

### Requirement: A clipped worker report expands in place
When a worker report preview hides content, whether cut before parsing or wrapped past 16 lines at the card's width, the card SHALL offer an accessible Show full report button with exposed expanded state and a 48dp target. Expanding SHALL render the whole report as selectable, inert Markdown in the transcript without fade or bound; Show less SHALL restore the preview. Reports with no thread ID SHALL be included.

#### Scenario: A long report without a thread ID
- **WHEN** a report over the preview budget arrives with no thread ID and the user taps Show full report
- **THEN** the whole report, including its last line, renders selectable in the card without a fade, links and images stay inert, and Show less restores the faded 16-line preview

#### Scenario: A report clipped only by width
- **WHEN** a report within the source budget wraps past 16 lines on a narrow screen but fits on a wide one
- **THEN** only the narrow layout fades and offers the disclosure

### Requirement: Report disclosure stays lazy and conditional
Short reports SHALL show neither fade nor disclosure. Collapsed reports SHALL keep bounded parsing, and only an expanded entry SHALL parse its whole report. Open, Continue and Select all SHALL keep their behavior.

#### Scenario: A short report
- **WHEN** a report fits the preview
- **THEN** the card shows neither a fade nor a disclosure

#### Scenario: Several reports in one card
- **WHEN** a multi-thread report has two long entries and the user expands the first
- **THEN** only that entry renders unbounded, the other stays a bounded preview, and Open and Continue still address the expanded entry

### Requirement: Running worker rows show an Expressive loading indicator
Running worker rows in the chat's started-workers card SHALL show a Material 3 Expressive morphing loading mark without changing row geometry. The Running label SHALL remain visible; the mark SHALL be static under reduced motion. Other worker statuses SHALL keep their icons.

#### Scenario: Running and completed workers
- **WHEN** a running row is shown next to a completed row, including with reduced motion enabled
- **THEN** only the running row has the new mark, the label and tap action remain, and the completed row does not animate
