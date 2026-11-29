# Spec Delta

## MODIFIED Requirements

### Requirement: Busy marks animate their background only
While a chat's turn is running, its mark in the chat app bar SHALL morph and spin its background through the expressive loading shape sequence while the inner icon or letter stays still; no separate spinner SHALL appear in the app bar corner. When idle, the mark SHALL be the static shape. While the gateway connection is degraded, the connection treatment of the app-bar mark SHALL take precedence over the busy treatment.

#### Scenario: Turn running
- **WHEN** Hermes is working on the chat's turn
- **THEN** the app-bar session mark's background animates through the shape sequence, the inner icon is unchanged, and the app bar actions show only the chat menu

#### Scenario: Turn settles
- **WHEN** the turn finishes or fails
- **THEN** the mark returns to its static shape

#### Scenario: Connection drops mid-turn
- **WHEN** a turn is running and the connection becomes disconnected
- **THEN** the app-bar mark shows the static disconnected treatment, not the busy morph

## ADDED Requirements

### Requirement: App-bar mark carries the connection state
The chat app-bar mark SHALL show the gateway connection state; the first connect on chat open counts as connected. Connected: normal colours. Reconnecting: the theme's warning colour as fill, a contrasting theme glyph colour, and a morphing background. Disconnected: the theme's error colour as fill, the on-error colour for the glyph, static. The mark's shape and inner icon or letter SHALL NOT change.

#### Scenario: Connected
- **WHEN** the chat's connection is healthy and no turn is running
- **THEN** the app-bar mark has its normal fill and is static

#### Scenario: Reconnecting
- **WHEN** the connection is reconnecting
- **THEN** the mark's background is the theme's warning colour and morphs, and the glyph is in a contrasting theme colour and still

#### Scenario: Disconnected
- **WHEN** the connection is disconnected
- **THEN** the mark's background is the theme's error colour, the glyph is the theme's on-error colour, and nothing animates

#### Scenario: First connect
- **WHEN** a chat has just opened and its first connection to the gateway is still in progress
- **THEN** the app-bar mark shows the connected treatment, not the reconnecting one

#### Scenario: Lists are unaffected
- **WHEN** the connection is degraded
- **THEN** marks for the same chat on Home and in Chats keep their normal colours

### Requirement: Connection colours come from the theme
The app-bar mark's connection colours and the title block's connection and thread-status colours SHALL come from existing theme roles (the warning status colour, the error colour and its on-error pair, the surface colour). They SHALL NOT use new colour tokens or hard-coded colours.

#### Scenario: Disconnected in a dark theme
- **WHEN** a dark theme is active and the connection is disconnected
- **THEN** the mark fill equals the theme's error colour and the glyph equals its on-error colour

#### Scenario: Reconnecting in a light theme
- **WHEN** a light theme is active and the connection is reconnecting
- **THEN** the mark fill equals the theme's warning status colour and the glyph equals the theme's surface colour

### Requirement: Reduced motion for the reconnecting mark
When the platform requests reduced motion, the reconnecting app-bar mark SHALL pulse its opacity instead of morphing its shape.

#### Scenario: Animations disabled
- **WHEN** system animations are turned off and the connection is reconnecting
- **THEN** the app-bar mark keeps its static shape in the warning fill and fades in and out instead of morphing
