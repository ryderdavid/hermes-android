# Tasks

Tags: [app] is `hermes-material` (beads prefix `hmy-`), [gateway] is
`hermes-agent` (beads prefix `hermes-agent-`). Beads are filed when the
owner approves this change. Closing a bead cites
"spec: gemini-chat-routes". Device-only checks carry `needs-device-check`.
Completes `surface-mcp-bridge` tasks 1.3 and 1.8; unblocks
`hermes-agent-dc5.23` (Step 0 on Antigravity), which stays its own bead.

## 1. Gateway: Antigravity as a chat model

- [ ] 1.1 [gateway] Provider profile `antigravity` (aliases
  `antigravity-acp`, `agy`; `api_mode: antigravity_acp`; `acp://agy`;
  `local=False`) and its inventory row with Subscription and Experimental
  labels and an unavailable reason (GR1, GR18). Verify with inventory
  tests for the row, its labels and its reasons (not installed, not signed
  in), and locality tests for both providers through `runtime_is_local`.
- [ ] 1.2 [gateway] Model list from the no-prompt probe, cached per `agy`
  path and version, refreshed by picker refresh; thinking levels from
  `thought_level` (GR10). Verify against the recorded 1.5.21 handshake and
  that the probe never sends `session/prompt`.
- [ ] 1.3 [gateway] Model resolution: a bare Antigravity id never resolves
  to `gemini` and the reverse; an id on both is ambiguous (GR1). Verify
  with resolution tests for `/model gemini-4-neon` with and without a
  provider.
- [ ] 1.4 [gateway] `_make_agent` attaches a chat `AntigravityWorker`
  (`subagent_id=None`, `chat_session_key`, chat workspace, delegation
  launch settings) for provider `antigravity`; `fallback_model` and
  compression are not used; auxiliary tasks never resolve to it (GR2,
  GR5). Verify a chat turn runs through `run_antigravity_acp_turn` with
  `tests/fixtures/fake_agy_acp.py`, and a title request uses the auxiliary
  model.

## 2. Gateway: the chat's ACP session

- [ ] 2.1 [gateway] Billing guard (GR12): no credential, no
  `authenticate`, no `gemini-api-key`, Google variables stripped; refuse
  if `agy` reports an API-key sign-in. Record whether `agy` reports its
  sign-in method at all in design.md. Verify an environment test with
  `GEMINI_API_KEY` set and a fake handshake reporting a key sign-in.
- [ ] 2.2 [gateway] Chat holder and idle map keyed by session key;
  `park_idle` parks chat workers; close on idle timeout (1800 s default),
  chat close or delete, provider switch, gateway stop; chat cap 3 with
  longest-idle eviction that skips busy sessions (GR3). Verify with tests
  for each close reason, for a reconnect leaving the timer alone, and for
  eviction order.
- [ ] 2.3 [gateway] Interrupt keeps the session when `agy` ends the turn
  within the cancel timeout; only a forced kill closes it (GR5). Verify
  both paths with the fake `agy`.
- [ ] 2.4 [gateway] Store the ACP session id in the session row; resume
  only for `VERIFIED_RESUME_VERSIONS` (empty); otherwise re-seed with the
  bounded, labelled history and post the fresh-session line (GR4). Verify
  re-seed text limits, card `fallback_text`, and no replayed rows on a
  load.
- [ ] 2.5 [gateway] Live smoke on the Mac with the real `agy`: does
  `session/resume` restore the conversation? If yes, add the version to
  `VERIFIED_RESUME_VERSIONS` and record it in `docs/releases`.

## 3. Gateway: turns, approvals and failures

- [ ] 3.1 [gateway] Turn mapping per the GR5 table, including the
  `max_tokens`, `refusal` and model-switch warnings, and text-only
  attachments with a note. Verify with projector tests over recorded
  updates.
- [ ] 3.2 [gateway] Approvals (GR6): set `mode` to `default`, refuse
  another mode; chat-scoped approval card with once / deny; the chat's own
  approval setting when no one can answer. Verify an edit request raises
  the chat's card, and deny reaches `agy` as rejected.
- [ ] 3.3 [gateway] Failure messages and Retry / Change model actions for
  every GR11 row; quota from turn errors and `agy` log lines. Record a
  real quota or capacity error from `agy` as a fixture when one occurs.
  Verify each row with the fake `agy`.

## 4. Gateway: Hermes tools over the bridge

- [ ] 4.1 [gateway] Chat-scope tool set (GR7): skills (read), memory,
  `session_search`, `delegate_task`, the card tools under viewer rules;
  server name `hermes` for chat scope. Verify `tools/list` contents with
  and without a surface viewer, and that no terminal, file, web, browser,
  code, computer-use, messaging or cron tool is listed.
- [ ] 4.2 [gateway] Run each call in the chat's approval context; never
  pre-approved or unattended (GR7). Verify that a handler which raises an
  approval shows the chat's card and waits, and that a denial returns the
  native text.
- [ ] 4.3 [gateway] `delegate_task` through the bridge in background mode,
  threads owned by the chat, reports as hidden turns into the same ACP
  session (GR9). Verify the MCP call returns within 5 s and the report
  reaches the session.
- [ ] 4.4 [gateway] MCP instructions with the tool split (GR8) and the
  guidance for the offered tools. Verify a fixture of the instructions.
- [ ] 4.5 [gateway] Update `docs/ui-surfaces.md` §7c (chat scope now
  live, tool set) and write `docs/gemini-routes.md` (both routes, limits
  of `agy`'s own permissions, budget, key handling).

## 5. Gateway: the metered Gemini API route

- [ ] 5.1 [gateway] Opt-in gate (GR13): `providers.gemini.enabled` false
  by default; unavailable row with its reason; environment keys do not
  enable it. Verify inventory and selection tests with the key set and
  the route off.
- [ ] 5.2 [gateway] 1Password Connect key resolver (GR14): reference only
  in config; Connect HTTP client; memory only; redaction; refuse
  `model.save_key` for `gemini` while a reference is set; re-read once on
  401/403. Verify with a fake Connect server, and a test that greps every
  file the gateway wrote and its logs for the key and finds nothing.
- [ ] 5.3 [gateway] Per-call ledger in the session database with tokens
  and estimated cost from the Google rate card, for chats, threads and
  auxiliary calls (GR15). Verify rows for a two-call turn.
- [ ] 5.4 [gateway] Budget check before each call, 80% notice, Stop and
  Fall back, lift on raise or new month (GR15). Verify each case,
  including that no HTTP request is made once stopped.
- [ ] 5.8 [gateway] Where the metered route may be used (GR13a):
  `providers.gemini.allow.{chat,delegation,background}` (defaults true,
  false, false), enforced at chat model selection, delegation launch
  (including inherited models) and auxiliary resolution; refusals name
  the switch; `auto` never selects gemini. Exposed through
  `gemini.routes.get/set`. Verify with tests for each scenario in the
  gemini-api-route spec.
- [ ] 5.5 [gateway] Coordinator mode by default for new route-B chats;
  threads use the configured delegation route (GR16). Verify a delegated
  thread with no route named adds no ledger row.
- [x] 5.6 [gateway] Measure whether Gemini API tool calls arrive in pieces
  (one logged `ui_render` per model tried) and add the row to the
  `surface-streaming` provider table (GR17).
- [ ] 5.7 [gateway] `gemini.routes.get`, `gemini.routes.set`,
  `gemini.key.test`, `gemini.usage.get` and their `/api/gemini/...`
  mirror (GR19). Verify that no response carries a key and that `set`
  refuses a key value.

## 6. App

- [x] 6.1 Material Expressive conformance plan for the Gemini page, route
  chips, budget meter and segmented button against
  `openspec/changes/material-expressive-default/specs/material-expressive-design/spec.md`,
  before any UI code.
- [x] 6.2 [app] Gemini settings page and its Model-section entry (GR20,
  `gemini-route-settings`). Verify with widget tests for each status, the
  switch without a reference, the Test result, the meter at 0%, 80% and
  100%, and goldens light and dark.
- [x] 6.6 [app] "Use the Gemini API for" switches on the Gemini page
  (GR13a, GR20), disabled while the route is off. Verify with widget
  tests and goldens.
- [x] 6.3 [app] Model sheet route labels, unavailable rows and the budget
  line (`chat-model-sheet` delta). Verify with widget tests and a golden.
- [x] 6.4 [app] Chat error rows with Retry and Change model; the
  fresh-session and budget notices. Verify with widget tests.
- [x] 6.5 [app] Strings in all eleven `app_*.arb` catalogues and
  `flutter gen-l10n`. Verify `flutter analyze`, `flutter test` and
  `tools/check_no_hardcoded_colors.sh`.

## 7. Acceptance

- [ ] 7.1 [gateway] End-to-end with the fake `agy`: pick Antigravity, two
  turns in one session, a card, a tap reaching the same session, an
  interrupt that keeps the session, idle close, re-seed after restart.
- [ ] 7.2 `needs-device-check`: on the Fold8, an Antigravity
  `gemini-4-neon` chat answers, draws a comparison card, and a tap on it
  reaches the same session (also closes `surface-mcp-bridge` 1.8).
- [ ] 7.3 `needs-device-check`: on the Fold8, an Antigravity file edit
  shows the approval card; deny leaves the file unchanged.
- [ ] 7.4 `needs-device-check`: on the Fold8, with the Gemini API turned
  on and a small test budget, a chat orchestrates one delegated thread,
  Settings shows the spend and tokens, and reaching the budget stops (or
  falls back, per the choice) with the expected message.
- [ ] 7.5 `needs-device-check`: on the Fold8, the Gemini page and model
  sheet labels read correctly folded and unfolded, light and dark, with
  TalkBack.

## 8. Close-out

- [ ] 8.1 `openspec validate gemini-chat-routes --strict` passes.
