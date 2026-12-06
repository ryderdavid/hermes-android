## MODIFIED Requirements

### Requirement: Compact worker header
The thread view SHALL use a compact two-line header in the main chat
header's type hierarchy (approved mock
`mockups/thread-view-expressive-v2.html`, Proposed layout, with the thread's
own mark from canvas artboard 10): the thread's own 40 dp mark first, turning
slowly while the thread runs; on line one the thread's generated title, or
its goal when it has no title; on line two the parent chat's name behind a
branch glyph, then the thread's actual state word with its state mark (the
Expressive loading mark while running, a still shape under reduced motion).
The header SHALL be one accessible element naming the title, "Thread of
<chat>" and the state. There SHALL be no metadata strip under the header.
The parent name SHALL ellipsize, then drop, before the state word does.
Sources for the mark and title: hmy-gz1l.14.

#### Scenario: Running worker header
- **WHEN** the user opens a running thread
- **THEN** the header shows the goal, then the parent chat name and "Running" with the Expressive mark

#### Scenario: Generated title and mark
- **WHEN** the user opens a running thread whose gateway record has the generated title "Check CI matrix"
- **THEN** the header starts with the thread's own mark, turning slowly, line one reads "Check CI matrix", and a screen reader hears "Check CI matrix, Thread of <chat>, Running"

#### Scenario: Narrow screen with large text
- **WHEN** a thread with a long goal and a long parent name is shown on a narrow screen with large text
- **THEN** the goal and parent ellipsize and the state word stays fully visible

#### Scenario: Transcript scrolled under the worker header
- **WHEN** the worker transcript is scrolled away from its start
- **THEN** a paint-only fade, the same 24dp ramp as the main chat header's, sits directly under the worker header and grows with the distance scrolled, and it is absent at the start of the transcript and for a transcript that does not scroll

### Requirement: Worker completion previews are native bounded Markdown cards
Worker completion reports SHALL keep native card styling, result and status metadata, and available Open/Continue actions. They SHALL render a bounded, selectable Markdown preview of at most 5 lines that does not fetch remote images or activate links. The full report SHALL remain available through its existing full-report or copy path, and inline in the card through a disclosure whenever the preview hides part of it. In a cut preview, a reference-style link whose definition lies beyond the cut SHALL show as its plain label, never as raw Markdown. Sources for the 5-line preview: hmy-iid2.2; for references beyond the cut: hmy-0qc.

#### Scenario: Worker completes with styled output
- **WHEN** a worker reports with emphasis, code, lists, and links
- **THEN** the summary is formatted in the card without raw Markdown delimiters, automatic resource loads, or active links

#### Scenario: Worker produces a long report
- **WHEN** a report exceeds the preview budget
- **THEN** Markdown work is bounded before parsing, truncation preserves a well-formed head and a 5-line fade, and the fade clips correctly even outside a selection surface

#### Scenario: Reference defined beyond the cut
- **WHEN** a long report's visible head contains `[the log][1]` and the `[1]:` definition falls after the preview budget
- **THEN** the preview shows "the log" as plain inert text, a reference defined in the head still renders as a link label, and the full report and its copy are unchanged

### Requirement: A clipped worker report expands in place
When a worker report preview hides content, whether cut before parsing or wrapped past 5 lines at the card's width, the card SHALL offer an accessible Show full report button with exposed expanded state and a 48dp target. Expanding SHALL render the whole report as selectable, inert Markdown in the transcript without fade or bound; Show less SHALL restore the preview. Reports with no thread ID SHALL be included. Sources for the 5-line bound: hmy-iid2.2.

#### Scenario: A long report without a thread ID
- **WHEN** a report over the preview budget arrives with no thread ID and the user taps Show full report
- **THEN** the whole report, including its last line, renders selectable in the card without a fade, links and images stay inert, and Show less restores the faded 5-line preview

#### Scenario: A report clipped only by width
- **WHEN** a report within the source budget wraps past 5 lines on a narrow screen but fits on a wide one
- **THEN** only the narrow layout fades and offers the disclosure

### Requirement: Running worker rows show an Expressive loading indicator
Running thread rows SHALL show the thread's own mark turning slowly (one turn every 6 seconds) without changing row geometry, with no rail, worm or squiggle beside them. The Running label SHALL remain visible; the mark SHALL be still under reduced motion and when the row's card is folded. Other thread statuses SHALL keep still marks. Sources: hmy-iid2.1 (artboard 28).

#### Scenario: Running and completed workers
- **WHEN** a running row is shown next to a completed row, including with reduced motion enabled
- **THEN** only the running row's mark turns (still under reduced motion), the label and tap action remain, and the completed row does not animate

## ADDED Requirements

### Requirement: Thread reports start folded
Thread reports delivered to the parent chat SHALL start folded. Several reports from one turn SHALL show as one line: "N thread reports" with their outcome mix (for example "all done" or "1 done, 1 failed"), a state bar and the longest run time; tapping it SHALL list the threads one line each, and tapping a thread SHALL show its tools and time, the 5-line preview, and Open thread and Continue. A single report SHALL be its goal on one line, opening straight to its summary. What the user opened SHALL stay open when the card scrolls away and is rebuilt. Sources: hmy-iid2.2 (artboard 30).

#### Scenario: Three reports in one turn
- **WHEN** a turn delivers three thread reports, all done
- **THEN** one line reads "3 thread reports · all done" with a state bar, and tapping it lists the three threads

#### Scenario: Scrolling away and back
- **WHEN** the user opens one thread in a batch, scrolls the card off screen, and scrolls back
- **THEN** the same thread is still open

### Requirement: Threads that finished elsewhere are listed
The chat's thread list SHALL include threads that finished while this device was not watching, from the gateway's record of finished workers, without overriding state the device saw itself. Opening such a thread SHALL load its stored transcript through the child session the gateway recorded, and SHALL label the transcript unavailable, with Retry, when no session is known. The list SHALL be read again when the app resumes. Sources: hmy-7djd.

#### Scenario: Worker finished while the chat was closed
- **WHEN** a thread finished while the app was closed and the user opens the chat
- **THEN** the thread appears as finished in the Threads sheet without opening its report first, and opening it shows its stored transcript

### Requirement: Thread composer uses the floating card
The thread view's steer and follow-up input SHALL use the same floating composer card, field and send button as the main chat, without attachments, dictation or the model pill. A running thread SHALL show "Steer this thread…", a Stop control and a Steer send button enabled only with text. A finished thread the gateway can continue SHALL show "Send a follow-up…" with a Continue thread button; a finished thread that cannot be continued SHALL show no field. Sources: hmy-3hi.

#### Scenario: Running thread
- **WHEN** the user opens a running thread
- **THEN** the bottom of the view is the same rounded floating card as the main chat, with the steer hint, Stop and Steer

#### Scenario: Finished thread that can continue
- **WHEN** the user opens a finished thread the gateway can continue
- **THEN** the card offers "Send a follow-up…" and a round Continue thread button
