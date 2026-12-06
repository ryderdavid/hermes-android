# assistant-reply-actions Specification

## Purpose
Make common actions and the time of a completed assistant reply available next to that reply.

## Requirements

### Requirement: Subtle actions and timestamp below completed replies
Completed assistant replies SHALL show accessible Copy, Branch in new chat and Reply actions, in that order and as icons without visible text labels but with localized accessible names, beside a localized timestamp below the reply. The timestamp SHALL be time only for the device-local current day and date plus time for earlier days; an absent timestamp SHALL not be fabricated.

#### Scenario: Footer aligns with reply prose
- **WHEN** a completed assistant reply is shown in comfortable or compact density
- **THEN** the first visible action icon shares the prose column's left edge and the buttons keep separate 48 dp tap targets

#### Scenario: Footer stays attached to its reply
- **WHEN** a completed assistant reply with a footer is followed by another transcript item
- **THEN** the painted action icons and timestamp sit closer to the reply's last line than to the next item, the icons are drawn about 41 dp apart (closer together than their separate, non-overlapping 48 dp targets), the timestamp starts further after the last icon than the gap between icons, no target overlaps the reply's selectable text, and the reply with its footer is no taller than before the change

#### Scenario: Reply glyph matches Copy and Branch
- **WHEN** a completed reply shows its footer (mock: `assets/reply-arrow-comparison-v1.html`)
- **THEN** Reply is drawn as a rounded, constant-stroke line arrow (the Lucide reply paths on a 24-unit grid with a nominal 2-unit stroke, 1.5 dp at the 18 dp size) instead of the filled, tapered Material arrow, in the same 18 dp box and position inside its own 48 dp target, muted like Copy and Branch or primary when selected, mirrored in right-to-left text, with Copy, Branch, tooltip, accessible name and tap unchanged

#### Scenario: Recent and older replies
- **WHEN** the transcript contains a reply from today and one from an earlier local date
- **THEN** their footers display the appropriate formats and the actions remain reachable with large text or narrow width

#### Scenario: Copy and streaming
- **WHEN** the user presses Copy on a completed reply
- **THEN** the existing copy behavior copies that reply; partial streaming replies do not present premature actions

### Requirement: Branch from a specific reply
Branch in new chat SHALL create and open a new chat that includes the selected reply and only the history through that reply. It SHALL leave the source intact and SHALL not fall back to branching later history when an exact boundary is unavailable.

#### Scenario: Branch from the middle of history
- **WHEN** the user branches at an older reply and the gateway accepts that boundary
- **THEN** the new conversation opens with that boundary and excludes all later turns

#### Scenario: Exact boundary unavailable
- **WHEN** an older gateway or unmapped reply cannot support exact branching
- **THEN** the client gives an understandable unavailable or error state, without creating a wrong branch

### Requirement: Reply to a specific reply
Reply SHALL quote the exact text of the completed reply whose footer was tapped, including an older reply, into the composer without sending (mock: `assets/reply-to-message-v4.html`). Send SHALL carry the whole quote ahead of the user's words in the existing prompt text, as a labelled Markdown blockquote, with no new wire field. Sent and reopened messages SHALL show the quote apart from the user's words; ordinary prompts SHALL be sent unchanged.

#### Scenario: Quote an older reply
- **WHEN** the transcript has several completed replies and the user taps Reply on an older one while a draft is in progress
- **THEN** the composer shows that reply's text, bounded to a short preview, in a tonal bubble with a straight primary bar inset inside it, the draft and attachments are unchanged, the Reply of that reply shows as selected, and nothing is sent

#### Scenario: Switch or remove the quote
- **WHEN** the user taps Reply on another reply, or removes the quote
- **THEN** the quote switches or disappears while the draft, attachments and the focused field are kept

#### Scenario: Send a reply
- **WHEN** the user presses Send with a quote and a draft
- **THEN** the sent prompt is the quote header, the exact quoted text as a blockquote and the user's words; the quote leaves the composer; and the sent bubble, live and after reopening, shows the quote above the user's words without the raw quote

#### Scenario: Look-alike text
- **WHEN** a user message only mentions the header or contains its own blockquote
- **THEN** it is sent and drawn exactly as written, with no quote

#### Scenario: Rejected, retried and edited sends
- **WHEN** a quoted send is rejected before it reaches the gateway, a quoted prompt is regenerated, or a quoted message is edited
- **THEN** a rejected send gives back the draft and its quote unless the user picked another quote meanwhile; Regenerate resends the stored prompt with its own quote and leaves the composer's quote alone; Edit puts the words in the draft and the quote above it; the raw quote never appears in the draft, and a different chat never inherits the quote
