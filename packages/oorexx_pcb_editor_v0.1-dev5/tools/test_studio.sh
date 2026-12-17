#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
: "${ESTATE_PACKAGES:=}"
: "${PLANNER_ROOT:=$ESTATE_PACKAGES/oorexx_pcb_planner_v0.1-dev7}"
: "${STUDIO_ROOT:=$ESTATE_PACKAGES/oorexx_oodialog_designer_v0.62}"
test -f "$PLANNER_ROOT/src/PCBPlanner.cls"
test -f "$STUDIO_ROOT/src/OodPluginViews.cls"
export REXX_PATH="$ROOT/src:$ROOT/plugins/pcb:$PLANNER_ROOT/src:$STUDIO_ROOT/src"
for t in view plugin surface; do
  "${REXX_BIN:-rexx}" "$ROOT/tests/$t.rex"
done
