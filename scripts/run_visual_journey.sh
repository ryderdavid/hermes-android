#!/usr/bin/env bash
# Starts scripts/visual_journey_gateway.py, runs test/visual_journey_live_gateway_test.dart against it,
# stops the harness and exits with the test's own exit code (written to <out>/exit-code too).
#
#   scripts/run_visual_journey.sh <out-dir> [--tool-search off|default] [--no-open-design] [--expect text-only]
#
# Env: HERMES_AGENT_SOURCE (gateway checkout, default ~/Code/hermes-gen60-gateway), JOURNEY_PYTHON
# (venv python, default ~/Code/hermes-gen60-testenv/bin/python), FLUTTER (default
# ~/development/flutter/bin/flutter), JOURNEY_PORT (default 18795), JOURNEY_TEST (test file).
set -u
OUT=${1:?out dir}; shift
mkdir -p "$OUT"
OUT=$(cd "$OUT" && pwd)
HARNESS_ARGS=() EXPECT=""
while [ $# -gt 0 ]; do
  case "$1" in
    --expect) EXPECT=$2; shift 2 ;;
    *) HARNESS_ARGS+=("$1"); shift ;;
  esac
done
ROOT=$(cd "$(dirname "$0")/.." && pwd)
PY=${JOURNEY_PYTHON:-$HOME/Code/hermes-gen60-testenv/bin/python}
FLUTTER=${FLUTTER:-$HOME/development/flutter/bin/flutter}
PORT=${JOURNEY_PORT:-18795}
TEST=${JOURNEY_TEST:-test/visual_journey_live_gateway_test.dart}
export HERMES_AGENT_SOURCE=${HERMES_AGENT_SOURCE:-$HOME/Code/hermes-gen60-gateway}
PROJECT=${JOURNEY_PROJECT:-hermes-gen60-journey-$(date +%Y%m%d%H%M%S)}

"$PY" "$ROOT/scripts/visual_journey_gateway.py" --port "$PORT" --home "$OUT/home" --project "$PROJECT" \
  ${HARNESS_ARGS[@]+"${HARNESS_ARGS[@]}"} >"$OUT/gateway.log" 2>&1 &
HARNESS=$!
trap 'kill $HARNESS 2>/dev/null; wait $HARNESS 2>/dev/null' EXIT
for _ in $(seq 1 60); do
  grep -q '^READY ' "$OUT/gateway.log" && break
  kill -0 $HARNESS 2>/dev/null || { echo "harness exited early"; cat "$OUT/gateway.log"; echo 97 >"$OUT/exit-code"; exit 97; }
  sleep 2
done
grep '^READY ' "$OUT/gateway.log" || { echo "harness never READY"; echo 98 >"$OUT/exit-code"; exit 98; }

cd "$ROOT"
HERMES_VISUAL_HARNESS_URL="http://127.0.0.1:$PORT" HERMES_VISUAL_HARNESS_EXPECT="$EXPECT" \
  "$FLUTTER" test "$TEST" -r expanded >"$OUT/flutter-test.log" 2>&1
CODE=$?
echo $CODE >"$OUT/exit-code"
curl -s "http://127.0.0.1:$PORT/harness/state" >"$OUT/harness-state.json" || true
curl -s "http://127.0.0.1:$PORT/harness/requests" >"$OUT/harness-requests.json" || true
grep -E '^\d\d:\d\d \+|^[0-9]{2}:[0-9]{2} \+' "$OUT/flutter-test.log" | tail -3
echo "EXIT=$CODE (flutter test) out=$OUT"
exit $CODE
