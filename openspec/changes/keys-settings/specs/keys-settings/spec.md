# Spec Delta

## Purpose

Defines how Hermes lists, stores, tests and changes the keys and sign-ins its plugins, MCP
servers and providers need, from one Settings › Keys page, with 1Password as the store and no
key ever readable back.

## ADDED Requirements

### Requirement: The gateway lists every credential slot
The gateway SHALL report one slot for each key or sign-in a configured plugin, MCP server or
provider needs, derived from its existing configuration, with the slot's status and source.

#### Scenario: URL MCP server with a header key
- **WHEN** an MCP server is configured with `headers: Authorization: Bearer ${MCP_FASTMAIL_API_KEY}`
- **THEN** `keys.list` includes a slot `MCP_FASTMAIL_API_KEY` owned by that server, kind `key`

#### Scenario: Missing value
- **WHEN** a slot's name has no value from 1Password or `.env`
- **THEN** its status is `missing` and the app row reads "No key" with an Add action

#### Scenario: OAuth server
- **WHEN** an MCP server uses OAuth and has no valid token
- **THEN** its slot is kind `sign_in`, status `needs_sign_in`, and the row offers Sign in

### Requirement: Status reflects real use
The gateway SHALL mark a slot `failing` when its owner's last call or test got an authentication
error, `working` when the last call or test succeeded, and SHALL record when it was last used and
last checked.

#### Scenario: Rejected key
- **WHEN** the Fastmail server answers HTTP 401
- **THEN** the slot is `failing`, it appears under "Needs attention", and the row says the key was
  rejected and when

#### Scenario: Test now
- **WHEN** the owner presses Test now on a key slot
- **THEN** the gateway makes the cheapest real call for that owner and updates the status

### Requirement: Keys are write-only
No gateway method, log, audit line, transcript, crash report or model context SHALL contain a
stored key's value. Clients SHALL see only the last four characters.

#### Scenario: Reading a slot
- **WHEN** a client calls `keys.list` or `keys.get`
- **THEN** each key slot carries `last4` and no value

#### Scenario: Shell command
- **WHEN** the agent runs `env` in a shell command
- **THEN** no slot's value appears in its output

### Requirement: Keys are stored in 1Password
Saving a key SHALL create or update an item in the HomeAgentic vault through the local Connect
server, map the slot's name to that item, and apply it to the running gateway without a full
restart. The gateway SHALL NOT write keys to `.env` or `config.yaml`, and SHALL only change vault
items it created and tagged `hermes`.

#### Scenario: Save a new key
- **WHEN** the owner saves a key for a missing slot
- **THEN** a vault item exists for it, the slot is mapped, the owner reconnects, and the status
  updates after a test

#### Scenario: Partial failure
- **WHEN** the item is created but mapping fails
- **THEN** the item is deleted and the slot keeps its previous state

#### Scenario: Remove a key
- **WHEN** the owner removes a key and confirms the dialog
- **THEN** the slot's mapping is removed and its owner reconnects without it, the vault item is
  kept (so the key can be restored), and the slot shows as missing

### Requirement: Changes need fresh confirmation
Saving, replacing or moving a key SHALL require a fresh biometric (phone) or OS (Mac) confirmation
bound to a one-time gateway nonce that expires after 60 seconds.

#### Scenario: Reused nonce
- **WHEN** a `keys.set` call carries a nonce that was already used or is older than 60 seconds
- **THEN** the gateway refuses it and stores nothing

### Requirement: The Keys page
The app and Hermes.app SHALL offer Settings › Keys with the slots grouped as "Needs attention",
"Plugins and MCP servers" and "Model and voice providers", a detail page per slot (status, last
four characters, when added and from which device, where stored, Replace key, Test now, Remove
key) and a bottom sheet to add or replace a key, as in the approved mock.

#### Scenario: Replace a key
- **WHEN** the owner pastes a new key, presses Save and confirms with a fingerprint
- **THEN** the sheet shows saving and testing, then "Key saved" with the new last four characters
  and a reminder to revoke the old key at the provider

#### Scenario: Key field
- **WHEN** a key is pasted
- **THEN** the field shows it obscured with no way to reveal it

### Requirement: Existing .env keys can be moved
A slot whose value comes from `.env` SHALL show "Set in .env" and offer "Move to 1Password", which
copies the value into a vault item, maps it, confirms the owner still works, and only then removes
the line from `.env`.

#### Scenario: Move fails the check
- **WHEN** the owner fails its check after the move
- **THEN** the `.env` line is kept, the mapping is removed, and the page says the move was undone
