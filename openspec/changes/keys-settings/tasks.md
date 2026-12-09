# Tasks

Repos: [gateway] is `hermes-agent` (beads prefix `hermes-agent-`), [app] is `hermes-material`
(beads prefix `hmy-`), [desktop] is Hermes.app in hermes-agent `apps/desktop`. Closing a bead cites
this change ("spec: keys-settings"). Depends on hermes-agent-e0r being deployed.

## 1. Gateway: slots and status

- [x] 1.1 [gateway] Credential-slot registry derived from config (D2): URL MCP `headers` refs,
  stdio MCP credential `env` names, OAuth servers, known provider keys; plugin API call to add a
  slot. Verify with config fixtures for each kind.
- [x] 1.2 [gateway] Status tracking (D3): record auth failures and successes from MCP calls and
  provider calls by slot; `last_used`, `last_checked`, error class. Verify a 401 marks `failing`.
- [x] 1.3 [gateway] `keys.list`, `keys.get`, `keys.test` RPCs (no values ever). Verify a response
  never carries a value (test scans every field).

## 2. Gateway: writes

- [x] 2.1 [gateway] Connect item writer limited to items tagged `hermes` that the gateway created;
  create, update, delete. Verify a write to an untagged item is refused.
- [x] 2.2 [gateway] `keys.challenge` nonce (60 s, one use) and `keys.set` / `keys.remove` (D4, D6):
  write item, map name, re-resolve one name, reconnect its owner; roll back on failure. Verify the
  partial-failure scenario and a reused nonce.
- [x] 2.3 [gateway] `keys.move_to_1password` (D8). Verify the failed-check scenario keeps `.env`.
- [x] 2.4 [gateway] OAuth `keys.sign_in` starting the existing MCP OAuth flow and reporting back.

## 3. App

- [x] 3.1 [app] Settings › Keys list screen per the mock (artboard 1), using LargeHeader,
  SettingsGroup and TonalIcon; goldens light and dark.
- [x] 3.2 [app] Slot detail screen (artboard 2). Goldens light and dark.
- [x] 3.3 [app] Add/replace bottom sheet with obscured field, Paste, biometric confirmation and the
  saving → saved states (artboard 3); "Restore previous key" on a failed test. Widget tests for
  each state.
- [x] 3.4 [app] Sign in action for OAuth slots.
- [x] 3.5 [app] "Move to 1Password" action for keys still in `.env` (D8), calling
  `keys.move_to_1password` with biometric confirmation; shows the undone state on a failed check.
- [x] 3.6 [app] Strong-class biometric enforced natively (BIOMETRIC_STRONG; no weak face unlock);
  "Restore previous key" also on the detail page within 10 minutes; clipboard cleared after a
  pasted key is saved (D5, D6).

## 4. Desktop

- [x] 4.1 [desktop] Keys page in Hermes.app with macOS local authentication for changes.

## 5. Acceptance

- [x] 5.1 Move the Fastmail key from `.env` to 1Password through the Keys page on the Fold8; the
  server keeps working and the `.env` line is gone. (Ryder eyes-on.)
- [ ] 5.2 Replace a key from Hermes.app and confirm the owner reconnects without a gateway restart.
