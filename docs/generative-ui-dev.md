# Generative UI: test gateway and debug app

How to run the generative UI work (`openspec/changes/generative-ui-and-interactive-artifacts/`)
without touching production.

## What runs where

| | Production | Test |
|---|---|---|
| Gateway code | `~/.hermes/hermes-agent`, branch `release` at a release tag | `~/Code/hermes-agent-staging`, a detached checkout of the gateway feature branch |
| Home | `~/.hermes` | `~/.hermes-staging` |
| Dashboard (chat socket) | `100.110.97.44:9119` | `100.110.97.44:9129` |
| API server (chat list, history) | port 8642 | `100.110.97.44:8652` |
| Started by | launchd | by hand, two scripts |
| App | Hermes (`com.ryderdavid.hermes_you`) | Hermes Dev (`com.ryderdavid.hermes_you.dev`), installs beside it |

## Start the test gateway

Two processes, as in production:

```bash
~/.hermes-staging/start.sh            # dashboard, port 9129
~/.hermes-staging/start-gateway.sh    # gateway + API server, port 8652
```

Both run in the foreground. Stop with Ctrl+C. To run a newer gateway
commit, move the test checkout and restart both:

```bash
git -C ~/Code/hermes-agent-staging fetch origin
git -C ~/Code/hermes-agent-staging checkout --detach origin/feat/generative-ui-and-interactive-artifacts
```

**The scripts set `HERMES_GATEWAY_LOCK_DIR` to a folder inside the test
home. Never start a second gateway on this Mac without that.** The host
lock and rendezvous record are otherwise shared by every Hermes home of
the same macOS user: a second backend is refused, and one code path can
try to reclaim the host from an owner it thinks is orphaned. Production
runs under launchd, which is what that check looks for.

Likewise, `scripts/run-in-hermes-env` in the gateway repo does not
isolate the home. Before any ad-hoc command there, set a scratch home:

```bash
export HERMES_HOME="$(mktemp -d)"
```

## Credentials

Everything in `~/.hermes-staging` is for testing only.

- `TEST-LOGIN.txt`: the throwaway dashboard username and password, and
  the two addresses.
- `.env`: the test API server key (`API_SERVER_KEY`, generated) and the
  owner's OpenRouter key (placed from the HomeAgentic 1Password vault).
  Never print, log or commit this file.

Deleting `~/.hermes-staging` removes the test gateway, its chats and its
login. It does not affect production.

## Connect the debug app

```bash
flutter build apk --debug
adb -s <device> install -r build/app/outputs/flutter-apk/app-debug.apk
```

In Hermes Dev, on the root "Hermes" screen (back arrow from Home), choose
Add Connection:

| Field | Value |
|---|---|
| Host | `100.110.97.44` |
| Port | `8652` |
| API key | `API_SERVER_KEY` from `~/.hermes-staging/.env` |
| Dashboard port | `9129` |
| Dashboard username and password | from `TEST-LOGIN.txt` |
| Desktop Gateway URL | `http://100.110.97.44:9129` |

Then turn on Settings, "Let Hermes show interactive cards", and force-stop
and reopen the app so the new capability is sent.

## Smoke test without a phone

```bash
cd ~/Code/hermes-agent-staging
HERMES_HOME=~/.hermes-staging scripts/run-in-hermes-env python3 ~/.hermes-staging/smoke.py
```

It signs in, asks a real model for a card, and reads the card back over
the socket and over the API server's history endpoint.

The full live check (ten checks: cards, follow-ups, a blocking form, the
canvas, live cards, a restart, scoping, a second provider) is
`tools/genui/ui_surfaces_live_smoke.py` in this repo. Run it the same
way; it restarts the test gateway once. It reads the test login and test
API key from `~/.hermes-staging` and prints neither.

## Emulator

`Nacre_Fold` is a foldable emulator. If it is already running, start a
second, read-only instance; nothing done there is saved:

```bash
~/Library/Android/sdk/emulator/emulator -avd Nacre_Fold -read-only -no-snapshot -no-window -port 5556 &
adb -s emulator-5556 shell cmd device_state state 0   # fold
adb -s emulator-5556 shell cmd device_state state 2   # unfold
```
