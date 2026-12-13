#!/usr/bin/env bash
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
REPO_ROOT=${REPO_ROOT:?Alchemy Autobuild must provide REPO_ROOT}
REXX_BIN=${REXX_BIN:-rexx}
REXXC_BIN=${REXXC_BIN:-rexxc}
mode=${1:-direct}
version=$("$REXX_BIN" -v 2>&1)
printf '%s\n' "$version"
printf '%s\n' "$version" | grep -q '5.3.0 r13938' || { echo 'FAIL expected ooRexx 5.3.0 r13938'; exit 1; }
RUNTIME_BIN=$(dirname "$(command -v "$REXX_BIN")")
paths=(
  "$ROOT/src"
  "$ROOT/tests"
  "$ROOT/qualification/estate"
  "$REPO_ROOT/packages/brand_intervention_v0.2.1/src"
  "$REPO_ROOT/packages/brand_intervention_governance_v0.2/src"
  "$REPO_ROOT/packages/brand_intervention_effectiveness_v0.2/src"
  "$REPO_ROOT/packages/brand_journey_population_v0.3/src"
  "$REPO_ROOT/packages/brand_journey_v0.1/src"
  "$REPO_ROOT/packages/brand_interaction_effect_v0.6/src"
  "$REPO_ROOT/packages/alchemy_objects_v0.8/src"
  "$REPO_ROOT/packages/oorexx_crypto_v0.8.6/src"
  "$REPO_ROOT/packages/runtime_registry_v0.14/src"
  "$REPO_ROOT/packages/institutional_policy_v0.8/src"
  "$REPO_ROOT/packages/interaction_event_v0.3/src"
  "$REPO_ROOT/packages/structured_utterance_v0.3/src"
  "$RUNTIME_BIN"
)
for p in "${paths[@]}"; do test -d "$p" || { echo "FAIL missing REXX_PATH entry: $p"; exit 1; }; done
REXX_PATH=$(IFS=:; echo "${paths[*]}")
export REXX_PATH REXX_BIN REPO_ROOT
export PATH="$RUNTIME_BIN:$PATH"
export LD_LIBRARY_PATH="$REPO_ROOT/packages/oorexx_foreign_runtime_v0.22.6/build:$REPO_ROOT/packages/oorexx_crypto_v0.8.6/native${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
printf 'REXX_PATH=%s\n' "$REXX_PATH"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
if [[ "$mode" == estate ]]; then
  grid="$REPO_ROOT/packages/rexxos_grid_emulator_v0.1-dev20/bin/grid-emulator"
  test -f "$grid" || { echo 'FAIL missing accepted emulator dev20'; exit 1; }
  export GRID_WORK="$tmp" GRID_EVENTS="$tmp/events.log" GRID_CLOCK=VIRTUAL
  unset GRID_NEGATIVE_CONTROL GRID_GATE GRID_CONTROL_DIR GRID_CONTROL_PORT GRID_CONTROL_KEYS GRID_TIMEOUT GRID_GDB
  bash "$grid" "$ROOT/qualification/estate/brand.scn" --quiet 2>&1 | tee "$tmp/grid.txt"
  grep -qx 'GRID SCENARIO PASS' "$tmp/grid.txt"
  exit 0
fi
[[ "$mode" == direct ]] || { echo 'FAIL unknown qualification mode'; exit 2; }
while IFS= read -r -d '' f; do
  out="$tmp/$(printf '%s' "${f#$ROOT/}" | tr '/ ' '__').orx"
  "$REXXC_BIN" "$f" "$out" >/dev/null
  echo "PASS rexxc ${f#$ROOT/}"
done < <(find "$ROOT/src" "$ROOT/tests" "$ROOT/qualification/estate" -type f \( -name '*.cls' -o -name '*.rex' \) -print0 | sort -z)
cd "$ROOT/tests"
for t in \
  compile_smoke.rex \
  test_positive_projection.rex \
  test_unmanaged_positive_blocked.rex \
  test_non_positive_mappings.rex \
  test_kind_mismatch.rex \
  test_external_evidence_authority.rex \
  test_projection_snapshot.rex \
  test_fresh_handoff_verification.rex \
  test_no_change_handoff.rex \
  test_pause_handoff_verification.rex \
  autobuild_external_contracts.rex; do
  echo "== $t =="
  "$REXX_BIN" "$t"
done
"$REXX_BIN" "$ROOT/qualification/estate/test_probe.rex"
