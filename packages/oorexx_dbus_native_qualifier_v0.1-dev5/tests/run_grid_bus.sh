#!/bin/sh
# Dedicated disposable session bus surrounds the actual Grid MI process.
set -eu
PKG=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
command -v dbus-run-session >/dev/null 2>&1 || { echo 'BLOCKED: dbus-run-session missing' >&2; exit 77; }
command -v timeout >/dev/null 2>&1 || { echo 'BLOCKED: timeout missing' >&2; exit 77; }
DBUS_GRID_SCENARIO=grid_private_bus.scn
DBUS_GRID_EXPECT='PASS B ANY bus-ok=3'
export DBUS_GRID_SCENARIO DBUS_GRID_EXPECT
# No caller/system DBus address accepted: creates disposable daemon for MI only.
timeout 90s dbus-run-session -- sh "$PKG/tests/run_grid.sh"
