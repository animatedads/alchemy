#!/bin/sh
# The engine's tests. Needs only this package on REXX_PATH; Foreign Runtime is optional.
set -e
cd "$(dirname "$0")/.."
REXX="${REXX:-rexx}"
export REXX_PATH="$PWD/src${REXX_PATH:+:$REXX_PATH}"
for t in rexxmas laugh round4 round5 collections round6 modules platform round7_core round7_typed round7_regexp round7_platform round7_extra round7_unicode perf security hostseam standard release later scopes classes json text second intl unicode node; do
  "$REXX" tests/test_$t.rex
done
"$REXX" js.rex examples/christmas.js > /dev/null
echo "PASS engine: all suites"
