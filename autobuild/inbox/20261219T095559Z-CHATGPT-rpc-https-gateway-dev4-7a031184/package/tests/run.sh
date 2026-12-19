#!/bin/sh
# ooRexx r13938+ estate/Autobuild deterministic, source-only unit test.
set -eu
PACKAGE_ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
REXX=${OOREXX_REXX_BIN:-rexx}
: "${OOREXX_RPC_CORE_SRC:=${REPO_ROOT:?REPO_ROOT required unless OOREXX_RPC_CORE_SRC is set}/packages/oorexx_rpc_portfolio_v0.1-dev1/components/oorexx_rpc_service_core_v0.1-dev1/src}"
: "${OOREXX_JSON_RPC_SRC:=${REPO_ROOT:?REPO_ROOT required unless OOREXX_JSON_RPC_SRC is set}/packages/oorexx_rpc_portfolio_v0.1-dev1/components/oorexx_json_rpc_fabric_v0.1-dev3/src}"
for source_dir in "$OOREXX_RPC_CORE_SRC" "$OOREXX_JSON_RPC_SRC"; do
  if [ ! -d "$source_dir" ]; then echo "FAIL missing exact package root $source_dir" >&2; exit 3; fi
done
if ! command -v "$REXX" >/dev/null 2>&1; then
  echo "FAIL ooRexx interpreter not available: $REXX" >&2
  exit 3
fi
version=$($REXX -v 2>&1 | sed -n '1p')
echo "Runtime: $version"
revision=$(printf '%s\n' "$version" | sed -n 's/.* r\([0-9][0-9]*\).*/\1/p')
minimum=${OOREXX_TEST_MIN_REVISION:-13762}
if [ -z "$revision" ] || [ "$revision" -lt "$minimum" ]; then
  echo "FAIL ooRexx revision $revision below declared test floor r$minimum" >&2
  exit 3
fi
if [ "$revision" -lt 13938 ]; then
  echo "COMPATIBILITY PROBE on ooRexx r$revision (estate target r13938 separately executed)"
else
  echo "ESTATE TARGET compatible interpreter r$revision"
fi
# A fixture shadows ONLY the HTTPS request shape for isolated invocation tests.
# It is never included in production exports; actual TLS/LDAP tests run separately.
export REXX_PATH="$PACKAGE_ROOT/tests/fixtures:$PACKAGE_ROOT/src:$OOREXX_RPC_CORE_SRC:$OOREXX_JSON_RPC_SRC${OOREXX_RUNTIME_BIN_DIR:+:$OOREXX_RUNTIME_BIN_DIR}${REXX_PATH:+:$REXX_PATH}"
"$REXX" "$PACKAGE_ROOT/tests/test_gateway.rex"
