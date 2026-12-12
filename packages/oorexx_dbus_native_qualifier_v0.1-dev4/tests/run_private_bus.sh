#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
REXX_BIN=${REXX_BIN:-rexx}
for command in dbus-run-session timeout; do
  command -v "$command" >/dev/null 2>&1 || { echo "BLOCKED: $command missing" >&2; exit 77; }
done
[ -f "$ROOT/.build/libdbusqual.so" ] || { echo 'BLOCKED: build native fixture first' >&2; exit 77; }
LD_LIBRARY_PATH="$ROOT/.build${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
REXX_PATH="$ROOT/src${REXX_PATH:+:$REXX_PATH}"
export LD_LIBRARY_PATH REXX_PATH
timeout 12s dbus-run-session -- "$REXX_BIN" "$ROOT/tests/test_private_bus.rex"
timeout 12s dbus-run-session -- "$REXX_BIN" "$ROOT/tests/test_grid_bus_job.rex"
DBUS_SESSION_BUS_ADDRESS='unix:path=/nonexistent/oo-rexx-dbus-qualification' \
  timeout 8s "$REXX_BIN" "$ROOT/tests/test_private_bus_negative.rex"
