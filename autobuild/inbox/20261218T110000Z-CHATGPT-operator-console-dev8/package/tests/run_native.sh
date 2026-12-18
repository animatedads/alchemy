#!/bin/sh
# Estate-oriented r13938 native qualification, read-only fixture.
set -eu
HERE=$(cd "$(dirname "$0")/.." && pwd)
command -v rexx >/dev/null 2>&1 || { echo 'FAIL native ooRexx missing' >&2; exit 2; }
rexx -v | grep 'r13938' >/dev/null || { echo 'FAIL expected estate ooRexx r13938' >&2; exit 2; }
cd "$HERE"
BASE_REXX_PATH="${REXX_PATH:-}"
export REXX_PATH="$HERE/src:$BASE_REXX_PATH"
for t in test_mailbox.rex test_knowledge.rex test_ssc_deployment_page.rex test_ssc_package_reply.rex; do
  rexx "tests/$t"
done
# Deliberately isolated HTML unit fixture. This is not production HTTPS.
export REXX_PATH="$HERE/tests/fixtures/http_unit_only:$HERE/src:$BASE_REXX_PATH"
for t in test_sphere_index_gap.rex test_web_ui.rex test_ssc_web_deployment.rex; do
  rexx "tests/$t"
done
printf '%s\n' 'PASS Operator Desk dev8 native r13938 source/HTML fixture gates'
