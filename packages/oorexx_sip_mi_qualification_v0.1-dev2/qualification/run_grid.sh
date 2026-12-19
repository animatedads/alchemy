#!/usr/bin/env bash
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
: "${ALCHEMY_REPO_ROOT:?Autobuild repository root required}"
: "${OOREXX_ROOT:=/usr/local}"
export REPO_ROOT="$ALCHEMY_REPO_ROOT"
export REXX_BIN="$OOREXX_ROOT/bin/rexx"
export PATH="$OOREXX_ROOT/bin:$PATH"
export LD_LIBRARY_PATH="$OOREXX_ROOT/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
GRID="$REPO_ROOT/packages/rexxos_grid_emulator_v0.1-dev62/bin/grid-emulator"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cp "$ROOT/examples/"* "$work/"
export GRID_CLOCK=VIRTUAL
export GRID_SEED=42
unset GRID_NEGATIVE_CONTROL GRID_GATE GRID_REPLAY GRID_INPUTS GRID_CONTROL_DIR
bash "$GRID" "$work/sip_intent.scn" >"$work/virtual.log" 2>&1 || { cat "$work/virtual.log"; exit 1; }
cat "$work/virtual.log"
grep -Fq 'GRID SCENARIO PASS' "$work/virtual.log"
grep -Fq 'crypto provider foreign.openssl.crypto' "$work/virtual.log"
export GRID_CLOCK=REAL
{ echo 'MODE processes'; cat "$work/sip_intent.scn"; } > "$work/sip_intent_processes.scn"
bash "$GRID" "$work/sip_intent_processes.scn" >"$work/processes.log" 2>&1 || { cat "$work/processes.log"; exit 1; }
cat "$work/processes.log"
grep -Fq 'GRID SCENARIO PASS' "$work/processes.log"
grep -Fq 'crypto provider foreign.openssl.crypto' "$work/processes.log"
echo 'PASS SIP intent grid qualification (Grid dev62; virtual and process modes; no live SIP sockets)'
