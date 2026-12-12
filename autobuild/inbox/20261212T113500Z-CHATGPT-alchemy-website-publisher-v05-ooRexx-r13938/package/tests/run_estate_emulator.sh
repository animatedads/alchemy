#!/bin/sh
# Grid dev17 consumer gate, needs accepted RTO/Queue/Storage/Time/crypto closure.
set -eu
PKG=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
: "$REPO_ROOT"
EMULATOR="$REPO_ROOT/packages/rexxos_grid_emulator_v0.1-dev17"
SITE_ROOT="$REPO_ROOT/packages/rasenfalcon_delivery_v0.4.5/website"
CRYPTO_ROOT="$REPO_ROOT/packages/oorexx_crypto_v0.8.6/src"
[ -x "$EMULATOR/bin/grid-emulator" ] || { echo 'NO_GRID_EMULATOR';exit 2; }
[ -f "$SITE_ROOT/content/site.json" ] || { echo 'NO_SITE_ROOT';exit 2; }
TEMP=$(mktemp -d)
trap 'rm -rf "$TEMP"' EXIT HUP INT TERM
export REXX_PATH="$PKG/native:$CRYPTO_ROOT:$EMULATOR/examples:$(printenv REXX_PATH || true)"
export PUBLISHER_FIXTURE="$TEMP/candidate.json"
REXX=$(printenv REXX_BIN || echo rexx)
"$REXX" "$PKG/tests/make_fixture.rex" "$SITE_ROOT" "$PUBLISHER_FIXTURE"
export GRID_EVENTS="$TEMP/grid-events.log" GRID_WORK="$TEMP/grid-work"
mkdir -p "$GRID_WORK"
"$EMULATOR/bin/grid-emulator" "$PKG/tests/estate_emulator.scn" --quiet >"$TEMP/run.log" 2>&1 || { cat "$TEMP/run.log";exit 1; }
grep -q '^GRID SCENARIO PASS$' "$TEMP/run.log" || { cat "$TEMP/run.log";exit 1; }
echo 'PASS real RexxOS Grid emulator Publisher scenario'
