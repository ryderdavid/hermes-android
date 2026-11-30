# Spec Delta

## Purpose

Make common actions and the time of a completed assistant reply available next to that reply.

## ADDED Requirements

### Requirement: Subtle actions and timestamp below completed replies
Completed assistant replies SHALL show accessible Copy, Branch in new chat and Search the web actions beside a localized timestamp below the reply. The timestamp SHALL be time only for the device-local current day and date plus time for earlier days; an absent timestamp SHALL not be fabricated.

#### Scenario: Footer aligns with reply prose
- **WHEN** a completed assistant reply is shown in comfortable or compact density
- **THEN** the first visible action icon shares the prose column's left edge and the buttons keep separate 48 dp tap targets

#### Scenario: Footer stays attached to its reply
- **WHEN** a completed assistant reply with a footer is followed by another transcript item
- **THEN** the painted action icons and timestamp sit closer to the reply's last line than to the next item, the icons are drawn closer together than their separate, non-overlapping 48 dp targets, no target overlaps the reply's selectable text, and the reply with its footer is no taller than before the change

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

### Requirement: Web search uses an explicit query
Search the web SHALL let the user enter or review an editable search query before opening an HTTPS web search. It SHALL not automatically transmit the reply, transcript, or selection when opened or dismissed.

#### Scenario: Open, cancel, and submit search
- **WHEN** the user opens Search the web, then either cancels or explicitly submits a query
- **THEN** cancel sends nothing; submission opens only the approved, URL-encoded query, with no extra transcript content
