# Proposal

## Why

Every plugin, MCP server and provider that needs a key is set up by hand today: a variable in
`~/.hermes/.env`, a `headers:` or `env:` block in `config.yaml`, and sometimes an item in
1Password. Each one is a one-off. On 2026-12-08 the Fastmail MCP server failed with HTTP 401 for
days because its key sat under `env:` (passed only to stdio servers) instead of `headers:`, and
nothing in any Hermes interface showed which key was missing, rejected or misplaced.

Keys in `.env` also reach places they should not: before hermes-agent-e0r, `MCP_*_API_KEY`
values were inherited by the agent's shell commands.

## What changes

- **One list of credential slots.** The gateway derives, from configuration it already has, every
  key or sign-in that a plugin, MCP server or provider needs, and reports each slot's status:
  missing, set and working, set but failing, or needs a sign-in.
- **Settings › Keys** in the app (and the same page in Hermes.app): the list grouped by
  "Needs attention", "Plugins and MCP servers" and "Model and voice providers", a detail page per
  slot, and a sheet to add or replace a key. Mock:
  https://claude.ai/artifact/FCESJ6jueN7CcCmGETncYL
- **Write-only keys.** A key is pasted once and sent to the gateway. No client can read it back;
  the interface shows only its status, last four characters and when it was last used.
- **1Password is the store.** The gateway writes each key as an item in the HomeAgentic vault
  through the local Connect server and maps it at startup with the Connect token-file mode built
  in hermes-agent-e0r. No key is written to `.env` or `config.yaml`.
- **Confirmation for changes.** Saving or replacing a key needs a fresh biometric confirmation on
  the phone (or the OS confirmation on the Mac).
- **Sign-ins** for OAuth MCP servers start from the same page and run the gateway's existing
  OAuth flow.

## Out of scope

- Revealing or copying a stored key (see Open Questions in design.md).
- Sharing one socket across app screens (hmy-ke0f).
- Migrating every existing `.env` key in one step: existing keys are listed as "set (in .env)"
  with a "Move to 1Password" action; moving is per key.

## Impact

- [gateway] new credential-slot registry and `keys.*` RPC methods; writes to 1Password through
  Connect; reuses `secrets.onepassword` Connect mode (hermes-agent-e0r).
- [app] new Settings › Keys screens; biometric confirmation.
- [desktop] the same page in Hermes.app.
- Depends on: hermes-agent-e0r (deployed first).
