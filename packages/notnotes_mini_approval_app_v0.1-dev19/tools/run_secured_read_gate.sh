#!/usr/bin/env bash
set -euo pipefail
here=$(cd "$(dirname "$0")/.." && pwd)
: "${REPO_ROOT:?estate Git checkout root required}"
root=$(mktemp -d)
trap 'rm -rf -- "$root"' EXIT
export MININOTES_DB_ROOT="$root/store"
export MININOTES_DB_BACKEND=file
cd "$here"
# Canonical security dependencies precede historical vendored classes.
export REXX_PATH="${REXX_PATH:-}:$here/src:$here/vendor/notnotes:$here/vendor/nosql:$here/vendor/cliui/rexx:$here/vendor/pdf/src:$here/vendor/spreadsheet:$here/vendor/instrumentation:$here/vendor/time/src:$here/vendor/connect"
rexx "$REPO_ROOT/packages/alchemy_secured_dispatch_v0.1-dev3/tests/with_crypto_provider.rex" tests/test_secured_notnotes_read.rex benchmark
