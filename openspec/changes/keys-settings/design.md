# Design

## Context

- Keys live in `~/.hermes/.env` and are referenced from `config.yaml` (`headers:` with
  `${VAR}` for URL MCP servers, `env:` for stdio servers, provider settings).
- hermes-agent-e0r added Connect mode to `secrets.onepassword`: env names map to `op://` refs
  resolved at gateway start through the local Connect server, with the token read from an
  owner-only file. Resolved values are never cached on disk and are stripped from agent shell
  commands.
- The HomeAgentic vault's Connect token can create and update items (README of
  `~/Code/HomeAgentic/onepassword-mcp`, corrected 2026-12-08).
- Hermes already has an MCP OAuth flow (`hermes mcp login`, `tools/mcp_oauth*.py`).
- Mock (approved by Ryder 2026-12-08): https://claude.ai/artifact/FCESJ6jueN7CcCmGETncYL
  (artboards 1 Keys, 2 Fastmail key, 3 Replace key).

## Goals / Non-Goals

Goals: one place to see and fix every credential; no hand-edited files; keys never readable back;
1Password as the single store.

Non-goals: a general secrets manager; managing keys for other machines; storing keys on the phone.

## Decisions

### D1. The gateway keeps keys; clients only edit
The gateway is what uses keys and must work while the phone is off. A client sends a key once;
the gateway stores it. Keeping keys on the phone and pushing them at gateway start was rejected:
the gateway would lose them whenever the phone is away.

### D2. Credential slots are derived, not declared twice
A slot is derived from configuration the gateway already reads:
- a URL MCP server whose `headers` reference `${NAME}` → slot `NAME`, kind `key`;
- a stdio MCP server's `env` entries that look like credentials → slot per name, kind `key`;
- an MCP server with `auth: oauth` → slot kind `sign_in`;
- provider keys Hermes knows (e.g. Gemini route key ref, ElevenLabs) → slot kind `key`.
A slot carries: id, display name, owner (server or provider), kind, status, last four characters
(keys only), source (`1password` | `dotenv` | `missing`), last used, last checked, last error class.
Plugins may add slots through the published plugin API (one call), never by core imports.

### D3. Status comes from real use plus an explicit test
- `working`: the last use or test succeeded.
- `failing`: the last use or test got an auth error (HTTP 401/403, provider auth error); the error
  class, not the message body, is kept.
- `missing`: no value from any source.
- `needs_sign_in`: OAuth slot without a valid token.
- `set_untested`: a value exists and nothing has used it yet.
"Test now" runs the cheapest real call for that owner (MCP: `initialize` + `tools/list`; providers:
their existing health probe).

### D4. Writes go to 1Password, then the mapping, then a reload
Saving a key: create or update the vault item (title = `hermes_<ENV_VAR>`, e.g. `hermes_YNAB_API_KEY`, so the vault shows the item is Hermes's (owner decision 2026-12-08; ownership is still the tag and field, not the title), one concealed field
`credential`, tags `hermes`, slot id), then set `secrets.onepassword.env[NAME] = op://…`, then
re-resolve that one name in the running gateway and reconnect only its owner. No full gateway
restart. If any step fails, nothing earlier is left half-applied: a new item that could not be
mapped is deleted; an updated item keeps its previous field value as the item's history in 1Password.

### D5. Write-only on the wire and at rest
- `keys.set` takes the value; no RPC returns a value. Responses carry `last4` only.
- Values never appear in logs, audit lines, transcripts, crash reports or the model's context.
- The value is held in memory only for the duration of the write.
- After a pasted key is saved (or the sheet is closed), the app clears the clipboard if it still
  holds that key.

### D6. Confirmation
`keys.set`, `keys.replace` and `keys.move_to_1password` require a confirmation proof: the app
requests a fresh biometric (BiometricPrompt, strong class, no device-credential fallback by
default) and attaches a one-time nonce from `keys.challenge`; the gateway rejects a reused or
expired (60 s) nonce. Hermes.app uses the macOS local authentication prompt the same way.
`keys.remove` asks for confirmation in a dialog only; it unmaps the slot and keeps the vault item.

### D7. Transport
Over the existing authenticated gateway session (Tailscale + ws ticket). No new listener or port.
Remote peers are already capped per IP (hermes-agent-7z9).

### D8. Existing `.env` keys
Listed with source `dotenv` and the row text "Set in .env"; the detail page offers
"Move to 1Password", which copies the value into a new item, maps it, verifies the owner still
works, and only then removes the line from `.env`. Never automatic.

## Material Expressive conformance

- Screens use `LargeHeader`, `SettingsGroup` segmented groups and `TonalIcon`, as in
  `mcp_apps_settings_screen.dart`.
- "Needs attention" uses the error container role, not a custom red.
- Add/replace is an M3 modal bottom sheet; the key field is a filled text field with
  `obscureText`, a Paste button and no "show" toggle.
- Status icons: check (primary) for working, warning (error) for failing; status is never
  colour-only (always text).
- No hardcoded colours; strings in every `app_*.arb`.
- Deviation to record: none expected.

## Risks / Trade-offs

- **The Connect token can write the whole vault.** The gateway gains write use of it. Mitigation:
  writes are limited to items tagged `hermes` that the gateway created, enforced in code.
- **A bad key replaces a good one.** Mitigation: "Test" runs after save; on failure the sheet says
  so and offers "Restore previous key" (from the item's previous value) for 10 minutes.
- **Plugins declaring slots** widen the plugin API by one call.

## Resolved Questions (Ryder, 2026-12-08)

1. Reveal or copy a stored key: never; replace only.
2. Removing a key: dialog only, no biometric. Remove unmaps the slot and keeps the vault item, so
   nothing is lost and the key can be restored.
3. Last four characters: shown in list rows and on the detail screen.
4. Web dashboard: later, as its own small change on the same RPCs; it needs a second-factor
   design because it has no biometric prompt.
