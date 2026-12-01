#!/usr/bin/env bash
# Test-only: restart the harness gateway on a finished run's home and run test/visual_journey_restart_test.dart.
#   scripts/run_restart_check.sh <finished-run-out-dir> <restart-out-dir> [harness args, e.g. --cold-start --od-start-delay 6]
set -u
RUN=$(cd "${1:?finished run dir}" && pwd); shift
OUT=${1:?restart out dir}; shift
mkdir -p "$OUT"; OUT=$(cd "$OUT" && pwd)
ROOT=$(cd "$(dirname "$0")/.." && pwd)
PY=${JOURNEY_PYTHON:-$HOME/Code/hermes-gen60-testenv/bin/python}
FLUTTER=${FLUTTER:-$HOME/development/flutter/bin/flutter}
PORT=${JOURNEY_PORT:-18798}
PROJECT=$(sed -n 's/.*PROJECT=\([^ ]*\).*/\1/p' "$RUN/gateway.log" | head -1)
SHAS=$(cd "$RUN/home/artifacts/design" && for f in */*/*.r[0-9]*.html; do
  n=$(echo "$f" | sed 's/.*\.r\([0-9]*\)\.html/\1/'); echo "$n=$(shasum -a 256 "$f" | cut -d' ' -f1)"; done | paste -sd, -)
echo "$SHAS" >"$OUT/expected-shas.txt"
"$PY" "$ROOT/scripts/visual_journey_gateway.py" --port "$PORT" --home "$RUN/home" --project "$PROJECT" "$@" \
  >"$OUT/gateway.log" 2>&1 &
HARNESS=$!
trap 'kill $HARNESS 2>/dev/null; wait $HARNESS 2>/dev/null' EXIT
for _ in $(seq 1 60); do grep -q '^READY ' "$OUT/gateway.log" && break; sleep 2; done
grep '^READY ' "$OUT/gateway.log" || { echo 98 >"$OUT/exit-code"; exit 98; }
cd "$ROOT"
HERMES_VISUAL_HARNESS_URL="http://127.0.0.1:$PORT" HERMES_VISUAL_EXPECTED_SHAS="$SHAS" \
  "$FLUTTER" test test/visual_journey_restart_test.dart -r expanded >"$OUT/flutter-test.log" 2>&1
CODE=$?
echo $CODE >"$OUT/exit-code"
curl -s "http://127.0.0.1:$PORT/harness/state" >"$OUT/harness-state.json" || true
tail -3 "$OUT/flutter-test.log"
echo "EXIT=$CODE (flutter test) out=$OUT"
exit $CODE
