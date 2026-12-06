# chat-title-synchronization Specification

## Purpose
Keep a chat's title consistent with its saved gateway title while the chat is open or restored.

## Requirements

### Requirement: Active chat title follows its saved session
The open chat header SHALL apply nonempty title updates for its own stored session, including automatic names and external renames. Resuming or reconnecting SHALL reconcile the header with the authoritative stored title without requiring navigation or a restart.

#### Scenario: Automatic naming and external rename
- **WHEN** an unnamed session gains a title or the same session is renamed externally while open
- **THEN** the open header reflects the new title on supported live transports without reopening the chat

#### Scenario: Resume, rebind, and unrelated events
- **WHEN** a chat reconnects, resumes, or receives an event for another session or an empty title
- **THEN** an authoritative title for the bound session is used and unrelated, empty, or stale events do not replace it

#### Scenario: Older gateway supplies no title
- **WHEN** a gateway does not send title data
- **THEN** the current title remains usable and the in-app rename flow still works
