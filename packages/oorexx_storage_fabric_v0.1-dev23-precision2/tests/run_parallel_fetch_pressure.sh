#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
: "${REXX_BIN:=rexx}"
: "${OP_PLANNER_ROOT:?Set OP_PLANNER_ROOT to Operational Degradation Planner dev5}"
: "${SERVICE_DESCRIPTOR_ROOT:?Set SERVICE_DESCRIPTOR_ROOT to Service Descriptors dev2}"
# Accepted Planner dev5 contains source; its opctl build product is not
# guaranteed to exist in a clean Autobuild checkout. Build the real backend
# from the pinned dependency in a private directory, never in the estate repo.
planner_work="$(mktemp -d)"
trap 'rm -rf "$planner_work"' EXIT
mkdir "$planner_work/planner"
cp -a "$OP_PLANNER_ROOT/Makefile" "$OP_PLANNER_ROOT/include" "$OP_PLANNER_ROOT/src" "$OP_PLANNER_ROOT/rexx" "$planner_work/planner/"
make -C "$planner_work/planner" -j2 bin/opctl
test -x "$planner_work/planner/bin/opctl"
export OP_PLANNER_ROOT="$planner_work/planner"
export REXX_PATH="$ROOT/src:$OP_PLANNER_ROOT/rexx:$SERVICE_DESCRIPTOR_ROOT/rexx${REXX_PATH:+:$REXX_PATH}"
cd "$ROOT/tests"
"$REXX_BIN" test_parallel_fetch_pressure.rex
