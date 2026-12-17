#!/bin/sh
# Run actual estate Grid emulator scenario, not a local mock.
set -eu
PKG=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
REPO=${ALCHEMY_REPO_ROOT:-${REPO_ROOT:-}}
if [ -z "$REPO" ]; then
  echo 'BLOCKED: ALCHEMY_REPO_ROOT or REPO_ROOT required for estate emulator' >&2
  exit 77
fi
GRID="$REPO/packages/rexxos_grid_emulator_v0.1-dev18"
if [ ! -f "$GRID/bin/grid-emulator" ]; then
  echo "BLOCKED: Grid emulator dev18 missing at $GRID" >&2
  exit 77
fi
# Standalone test already compiles the extension. Verify it is present.
if [ ! -f "$PKG/.build/libdbusqual.so" ]; then
  echo 'BLOCKED: build ABI fixture first via run_tests.sh' >&2
  exit 77
fi
REXX_PATH="$PKG/src${REXX_PATH:+:$REXX_PATH}"
LD_LIBRARY_PATH="$PKG/.build${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
export REXX_PATH LD_LIBRARY_PATH
WORK=$(mktemp -d "${TMPDIR:-/tmp}/dbus-grid.XXXXXX")
trap 'rm -rf "$WORK"' EXIT HUP INT TERM
export GRID_WORK="$WORK" GRID_EVENTS="$WORK/events.log"
set +e
"$GRID/bin/grid-emulator" "$PKG/examples/${DBUS_GRID_SCENARIO:-grid_native_abi.scn}" --quiet >"$WORK/out.txt" 2>&1
rc=$?
set -e
cat "$WORK/out.txt"
# Preserve bounded emulator event diagnostics in Autobuilder stdout on failure.
if [ "$rc" -ne 0 ]; then
  echo "== Grid event evidence (last 80 lines)"
  if [ -f "$GRID_EVENTS" ]; then tail -80 "$GRID_EVENTS"; else echo "NO GRID_EVENTS GENERATED"; fi
fi
if [ "$rc" -ne 0 ]; then
  echo "FAIL: actual Grid emulator returned $rc" >&2
  exit "$rc"
fi
if ! grep -q '^GRID SCENARIO PASS$' "$WORK/out.txt"; then
  echo 'FAIL: Grid emulator did not emit exact pass evidence' >&2
  exit 1
fi
if ! grep -q "${DBUS_GRID_EXPECT:-PASS D ANY sum=3}" "$WORK/out.txt"; then
  echo 'FAIL: native ooRexx Grid job result not observed' >&2
  exit 1
fi
echo 'PASS real Grid emulator MI job with native ooRexx ABI marker'
