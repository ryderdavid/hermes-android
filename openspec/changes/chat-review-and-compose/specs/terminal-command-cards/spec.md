# Spec Delta

## ADDED Requirements

### Requirement: Inline approval card
Each live gateway approval request SHALL appear as one native card in the chat transcript, after the newest item present when it arrived, instead of a modal sheet. The card SHALL show the tool (or thread) that asked, the gateway's description, the complete command, and the decision controls. The chat SHALL stay scrollable and usable while the card waits.

#### Scenario: Script approval while reading
- **WHEN** Hermes asks to run an R script while the user is reading the chat
- **THEN** a card titled for the terminal appears at the end of the transcript with the description, the full script and the offered choices, and no sheet or dialog covers the chat

#### Scenario: Replayed request
- **WHEN** the gateway replays an open request with the same request id after a reconnect
- **THEN** the existing card is reused and no second card appears

#### Scenario: Thread-raised request
- **WHEN** a thread raises an approval request
- **THEN** the card appears in the parent chat and names the thread

### Requirement: Gateway-supplied choices only
The card SHALL offer exactly the choices the gateway supplied, after the existing safety filter (Always is removed when it is not permitted or the request is smart-denied, and Deny is always present), with the narrowest grant first. Always allow SHALL keep its two-step confirmation.

#### Scenario: Three choices offered
- **WHEN** the gateway offers once, session and deny
- **THEN** the card shows Allow once, Allow for session and Deny, and no Always allow

#### Scenario: Confirming Always allow
- **WHEN** the gateway offers always and the user taps Always allow
- **THEN** the card asks for confirmation in place, and only a second tap sends `always`

### Requirement: No automatic decisions
The app SHALL send an approval choice only when the user explicitly taps a choice on a live card or a notification action. Scrolling, leaving the chat, system Back, backgrounding, reconnecting, a replay, expiry, withdrawal and restoring a card SHALL send nothing.

#### Scenario: Back with a pending card
- **WHEN** a card is waiting and the user presses system Back
- **THEN** the app navigates as usual, no choice (deny included) is sent, and reopening the chat while the request is still open shows the live card again

#### Scenario: Reopened chat
- **WHEN** a chat with an answered card is reopened
- **THEN** nothing is sent and the card is read-only

### Requirement: Decisions bound to the live request
A choice SHALL be sent only for the request the card represents, and only while that request is the chat's active approval, the response generation is current, it has not been cancelled, and no answer for it is in flight or acknowledged. Controls SHALL disable while sending; a failed send SHALL re-enable them and show the error inside the card.

#### Scenario: Stale card after a newer request
- **WHEN** an older card is still on screen and a newer request becomes the active approval for the session
- **THEN** the older card offers no controls and cannot answer the newer request

#### Scenario: Send fails
- **WHEN** the gateway connection drops while a choice is sending
- **THEN** the card shows the error, the choices become available again, and no outcome is shown

### Requirement: Outcome replaces controls in place
Once the gateway accepts a choice, the decision controls SHALL be replaced in the same slot by a read-only outcome naming the granted scope or the denial. The card's size and position SHALL not change and it SHALL have no Dismiss control. Outcome wording SHALL describe permission only, never execution.

#### Scenario: Approved once
- **WHEN** the user taps Allow once and the gateway accepts it
- **THEN** the buttons' slot shows "Approved once" at the same card height, and the card does not say the command ran or succeeded

#### Scenario: Denied
- **WHEN** the user taps Deny and the gateway accepts it
- **THEN** the slot shows "Denied" and no controls remain

### Requirement: Expired or withdrawn requests
When the gateway ends a request before this card's choice is acknowledged, the card SHALL become inert and SHALL never send a choice for it. It SHALL say "not approved" only when the gateway's reason shows no answer was committed (`timeout`, `interrupted`, `shutdown`, `session_closed`).

#### Scenario: Request expires
- **WHEN** a request expires before the user answers
- **THEN** the slot shows "Expired — not approved" and tapping where the buttons were does nothing

### Requirement: Truthful outcomes across devices
A request another surface answered (`resolved`) SHALL read as answered elsewhere without naming a choice. Any other or ambiguous ending SHALL read as unknown, never as approved or not approved.

#### Scenario: Answered on another device
- **WHEN** another device or client answers the request and the gateway sends `request.cancel` with reason `resolved`
- **THEN** the slot shows "Answered elsewhere — choice not known here", never "not approved" or an approval, and a reopened chat shows the same

#### Scenario: Resolved while this card's answer is in flight
- **WHEN** `resolved` arrives while this card is sending a choice
- **THEN** a successful acknowledgement shows that choice, and a failed send shows "Ended — outcome unknown here" instead of offering the choices again

#### Scenario: Unknown ending
- **WHEN** the gateway ends the request with a reason this build does not know
- **THEN** the slot shows "Ended — outcome unknown here"

### Requirement: Exact original source
The card SHALL keep the command exactly as received from the gateway, without trimming, and always show it complete. Copy original SHALL copy that exact text. The card SHALL never present the formatted view as the text being authorized.

#### Scenario: Copying a formatted script
- **WHEN** the formatted view is shown and the user taps Copy original
- **THEN** the clipboard holds the received command byte for byte, including leading and trailing whitespace

### Requirement: Readable original view
The Original view SHALL show the exact text at the regular code size without soft wrapping, scrolling horizontally inside the code block only. The card SHALL not offer a generic soft-wrap control. Original SHALL be available even when a formatted view exists.

#### Scenario: Long unformattable line
- **WHEN** a shell command has a 200-column line and no formatter applies
- **THEN** only the Original view is offered, the code block scrolls sideways at readable size, and the card and transcript do not scroll sideways

### Requirement: Safe language-aware formatted view
A formatted view SHALL be offered only for a supported language (Python and R) detected from an unambiguous form. It SHALL change only line breaks inside open brackets and wrapping of whole-line comments, and only after verifying identical tokens and indentation. Anything unverified SHALL fall back to the Original view.

#### Scenario: Python script
- **WHEN** a quoted heredoc passes a Python script with long bracketed calls to `python3`
- **THEN** a "Python formatted" view is the default, long calls break at legal points inside brackets, and the shell wrapper lines stay verbatim

#### Scenario: R script
- **WHEN** the command runs an R script through `Rscript` with a long `aggregate(...)` call
- **THEN** an "R formatted" view breaks the call inside its parentheses, and the Original view shows the source unchanged

#### Scenario: Strings, directives and continuations kept
- **WHEN** a long line contains a string literal, a trailing directive comment such as `# noqa`, or a backslash continuation
- **THEN** the string, the directive and the continuation are never split or moved, and a line with no legal break stays intact

#### Scenario: Mixed, unknown or unsafe source
- **WHEN** the language is unknown or mixed, the heredoc is unquoted, or verification fails
- **THEN** only the Original view is offered

### Requirement: Local, non-executing highlighting
Syntax highlighting and formatting SHALL run locally and SHALL never execute, import or transmit the submitted code. Highlighting SHALL cover at least shell, Python and R, and over the existing size limit the code SHALL show plain but complete.

#### Scenario: Very long script
- **WHEN** the command exceeds the highlighting size limit
- **THEN** the complete code is shown plain and Copy original still copies all of it

### Requirement: Safe approval history
On acknowledgement, expiry or withdrawal the chat SHALL keep a device-local record for redrawing a read-only card on reopen. The record SHALL never contain the command text. A restored card SHALL never become actionable unless a live request with the same id arrives in that chat. It SHALL not imply the record syncs to other devices.

#### Scenario: Reopening after approval
- **WHEN** the user reopens a chat whose card was approved for the session
- **THEN** the card shows the tool, description, language and line count with "Approved for this session" and no controls, and the stored record has no command text

### Requirement: Approval notifications open the card
A background approval notification SHALL keep its current trigger, content limits and explicit Approve and Deny actions. A notification answer SHALL pass the same live-request checks and update the card's outcome once acknowledged. Tapping the notification body SHALL open that chat at the card without opening any other prompt.

#### Scenario: Body tap
- **WHEN** the user taps an approval notification's body
- **THEN** the named chat opens scrolled to the live card and no sheet or dialog appears

#### Scenario: Body tap after later messages
- **WHEN** later messages pushed the card out of view, or the chat is already open, and the user taps the notification body
- **THEN** the transcript scrolls to that card (found by request key, or by the gateway's approval id after a reconnect re-keyed it), the card keeps its live controls, and nothing is sent

#### Scenario: Deny from the notification
- **WHEN** the user taps Deny on the notification and the gateway accepts it
- **THEN** opening the chat shows the card with "Denied" in its decision slot

### Requirement: Other prompts not blocked
A waiting approval card SHALL not delay clarify, sudo or secret prompts, which SHALL keep their existing presentation.

#### Scenario: Clarify while a card waits
- **WHEN** a thread's clarify request arrives while a card is waiting in the same chat
- **THEN** the clarify prompt is presented as before without waiting for the card
