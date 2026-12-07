#!/usr/bin/env bash
# Builds the MockStudio page and packs into assets/mock_studio/ at the
# repository root (see CONTRACT.md).
#
#   ./build.sh            install from the lockfile, type-check, test, build, check
#   ./build.sh --quick    skip the install and the tests
#
# The output is committed (the app ships it as an asset, and the gateway's
# poster worker loads a copy of it). Fixed file names, no timestamps.
set -euo pipefail
cd "$(dirname "$0")"

if [ -x "$HOME/.local/bin/node" ]; then PATH="$HOME/.local/bin:$PATH"; fi
node_major="$(node -p 'process.versions.node.split(".")[0]')"
if [ "$node_major" -lt 22 ]; then echo "Node 22 or newer is needed (found $(node -v))" >&2; exit 1; fi

quick=0
[ "${1:-}" = "--quick" ] && quick=1

if [ "$quick" -eq 0 ]; then npm ci --no-audit --no-fund; fi
npx tsc --noEmit
if [ "$quick" -eq 0 ]; then npx vitest run; fi
node scripts/build.mjs
node scripts/check-bundle.mjs
