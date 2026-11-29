# Spec Delta

## MODIFIED Requirements

### Requirement: Per-chat coordinator toggle
The chat actions menu SHALL offer a Coordinator mode toggle with a one-line
explanation. The setting SHALL be stored per chat, SHALL survive app
restarts, and SHALL be included in configuration backup and restore. New
chats SHALL start with the mode off unless the user has turned on the
"new chats use coordinator mode" default. The app bar SHALL NOT show a
Coordinator label; the chat's threads appear on the title block's second
line once they exist.

#### Scenario: Turning it on
- **WHEN** the user turns on Coordinator mode in a chat
- **THEN** the menu item shows as checked, no Coordinator label is added to the app bar, and the next prompt in that chat is sent in coordinator mode

#### Scenario: Persisted across restarts
- **WHEN** the app is restarted and the user reopens a chat that had Coordinator mode on
- **THEN** the mode is still on

#### Scenario: Default for new chats
- **WHEN** the user has turned on the default and starts a new chat
- **THEN** the new chat starts in coordinator mode
