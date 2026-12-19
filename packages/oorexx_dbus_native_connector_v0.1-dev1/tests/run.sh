#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
export REXX_PATH="$ROOT/upstream:$ROOT/examples${REXX_PATH:+:$REXX_PATH}"
export LD_LIBRARY_PATH="$ROOT/.build${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
REXX_BIN=${REXX_BIN:-rexx}
case "${1:-load}" in
  load) timeout 20s "$REXX_BIN" "$ROOT/tests/load.rex" ;;
  session) command -v dbus-run-session >/dev/null 2>&1 || exit 77
    timeout 30s dbus-run-session -- "$REXX_BIN" "$ROOT/tests/private_session.rex" ;;
  *) exit 2 ;;
esac
