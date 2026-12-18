#!/bin/sh
# Estate-oriented r13938 native qualification, read-only fixture.
set -eu
HERE=$(cd "$(dirname "$0")/.." && pwd)
REXX_BIN=${OO_REXX_BIN:-rexx}
command -v "$REXX_BIN" >/dev/null 2>&1 || { echo "FAIL ooRexx executable not found: $REXX_BIN" >&2; exit 2; }
REXX_EXECUTABLE=$(command -v "$REXX_BIN")
REXX_BINDIR=$(cd "$(dirname "$REXX_EXECUTABLE")" && pwd)
REXX_VERSION=$("$REXX_BIN" -v 2>&1) || { echo 'FAIL ooRexx version probe failed' >&2; exit 2; }
printf '%s\n' "$REXX_VERSION" | grep 'r13938' >/dev/null || {
  echo "FAIL expected estate ooRexx r13938; got: $(printf '%s\n' "$REXX_VERSION" | head -n 1)" >&2
  exit 2
}
cd "$HERE"
BASE_REXX_PATH="${REXX_PATH:-$REXX_BINDIR}"
export REXX_PATH="$HERE/src:$BASE_REXX_PATH"
for t in test_mailbox.rex test_knowledge.rex test_ssc_deployment_page.rex; do
  "$REXX_BIN" "tests/$t"
done
# Deliberately isolated HTML unit fixture. This is not production HTTPS.
export REXX_PATH="$HERE/tests/fixtures/http_unit_only:$HERE/src:$BASE_REXX_PATH"
for t in test_sphere_index_gap.rex test_web_ui.rex test_ssc_web_deployment.rex; do
  "$REXX_BIN" "tests/$t"
done
printf '%s\n' 'PASS Operator Desk dev8 native r13938 source/HTML fixture gates'
