# chat-icons Specification

## Purpose
How chats are marked in lists and their app bar: the Letter, On device or By Hermes topic icons, the stable shape and tone each chat gets, and the hidden session Hermes labels titles in.
## Requirements
### Requirement: Chat icon modes
The Appearance page SHALL offer a Chat icons choice of Letter, On device or By Hermes. Letter SHALL be the default and SHALL draw chats as before.

#### Scenario: Switching to On device
- **WHEN** the user chooses On device
- **THEN** each chat whose title matches a topic shows that topic's icon inside its shape, with no network request

### Requirement: Stable shapes per chat
With icons on and Mixed shapes enabled, each chat SHALL be drawn in one of nine expressive shapes and one of three tones derived from its id, the same on every screen and across restarts.

#### Scenario: Same chat, same shape
- **WHEN** a chat appears on Home, in Chats and in its app bar
- **THEN** all three show the same shape, tone and icon

### Requirement: Busy marks animate their background only
While a chat's turn is running, or while at least one of the chat's threads is running, its mark in the chat app bar SHALL morph and spin its background through the expressive loading shape sequence while the inner icon or letter stays still; no separate spinner SHALL appear in the app bar corner. When the main chat is idle and no thread is running, the mark SHALL be the static shape. Connection state keeps precedence: disconnected over reconnecting over busy over normal, and reduced motion is honoured as before. Only the chat's own turn announces a responding status on the mark.

#### Scenario: Turn running
- **WHEN** Hermes is working on the chat's turn
- **THEN** the app-bar session mark's background animates through the shape sequence, the inner icon is unchanged, and the app bar actions show only the chat menu

#### Scenario: Turn settles
- **WHEN** the turn finishes or fails
- **THEN** the mark returns to its static shape

#### Scenario: A thread runs while the chat is idle
- **WHEN** the main chat has no turn running and one of its threads is running
- **THEN** the app-bar mark animates through the shape sequence
- **AND** it returns to its static shape once no thread is running and the chat is still idle

### Requirement: Hermes picks icons from a vocabulary
In By Hermes mode the app SHALL send chat titles, and nothing else, in batches to a hidden daily session, and SHALL accept only icon names from its vocabulary. Until a label arrives, the on-device match SHALL be shown.

#### Scenario: Unknown icon name
- **WHEN** Hermes answers with a name not in the vocabulary
- **THEN** the chat keeps its on-device icon

### Requirement: Hidden labelling sessions
Sessions whose id or lineage root starts with `hermes-android-chat-icons-` SHALL NOT appear in any session list, archive or search result in the app.

#### Scenario: Labelling chat listed by the gateway
- **WHEN** the gateway lists the hidden labelling session
- **THEN** Home, Chats and search do not show it

