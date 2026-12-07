#!/usr/bin/env bash
set -euo pipefail
here=$(cd "$(dirname "$0")/.." && pwd)
: "${REPO_ROOT:?estate Git checkout root required}"
root=$(mktemp -d)
trap 'rm -rf -- "$root"' EXIT
# Existing provider only; no substitute engine and no file fallback.
provider="$REPO_ROOT/packages/oorexx_rexxsql_backend_v0.1.1"
selector="$REPO_ROOT/packages/oorexx_native_database_backends_v0.3.2"
bash "$provider/tools/build_rexxsql.sh" "$root/lib"
export LD_LIBRARY_PATH="$root/lib:${LD_LIBRARY_PATH:-}"
export REXX_PATH="$provider/src:$selector/src:$here/src:$here/vendor/nosql:$here/vendor/notnotes:${REXX_PATH:-}"
export MININOTES_DB_BACKEND=rexxsql-sqlite
cd "$here"
rexx tests/test_rexxsql_adapter_live.rex
echo NOTNOTES_NATIVE_SQL_GATE_PASS
