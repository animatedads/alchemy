#!/bin/sh
set -eu
PKG=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
: "${ALCHEMY_REPO_ROOT:?Autobuilder must provide the estate repository root}"
BASE="$ALCHEMY_REPO_ROOT/packages/nosqlserver_columnar_v0.93-dev6"
test -f "$BASE/src/NoSQLServer.cls"
test -f "$BASE/run_tests.sh"
REXX=${REXX_BIN:-rexx}
REXXC=${REXXC_BIN:-rexxc}
command -v "$REXX" >/dev/null
command -v "$REXXC" >/dev/null
# Qualify the accepted baseline first, including the Grid gate.
sh "$BASE/run_tests.sh"
export REXX_PATH="$PKG/src:$BASE/src:$ALCHEMY_REPO_ROOT/packages/alchemy_objects_v0.8/src:$ALCHEMY_REPO_ROOT/packages/oorexx_crypto_v0.8.6/src:$(dirname "$(command -v "$REXX")")${REXX_PATH:+:$REXX_PATH}"
for f in "$PKG/src/NoSQLServerColumnar.cls" "$PKG/tests/v093_columnar_sqlport_file_smoke.rex" "$PKG/tests/v093_columnar_sqlport_reopen.rex"; do
  "$REXXC" "$f" >/dev/null
done
ROOT=$(mktemp -d "${TMPDIR:-/tmp}/nosql-columnar-file.XXXXXX")
trap 'rm -rf "$ROOT"' EXIT
"$REXX" "$PKG/tests/v093_columnar_sqlport_file_smoke.rex" "$ROOT"
"$REXX" "$PKG/tests/v093_columnar_sqlport_reopen.rex" "$ROOT"
echo 'NOSQLSERVER COLUMNAR v0.93-dev7 FILE SQLPORT: PASS'
