#!/bin/sh
# Alchemy Autobuild: strict real NoSQLServer / columnar / Grid emulator checks.
# No stand-ins may appear on the real-stack REXX_PATH.
set -eu
PKG=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
: "${ALCHEMY_REPO_ROOT:?Autobuilder must provide the estate repository root}"
REPO=$ALCHEMY_REPO_ROOT
test -f "$PKG/src/NoSQLServer.cls" || { echo "FAIL missing real NoSQLServer"; exit 2; }
test -f "$PKG/src/NoSQLServerColumnar.cls" || { echo "FAIL missing columnar source"; exit 2; }
test -f "$REPO/packages/alchemy_objects_v0.8/src/AlchemyObject.cls" || { echo "FAIL missing estate Alchemy Objects v0.8"; exit 2; }
test -f "$REPO/packages/oorexx_crypto_v0.8.6/src/crypto.cls" || { echo "FAIL missing estate Crypto v0.8.6"; exit 2; }
REXX=${REXX_BIN:-rexx}
REXXC=${REXXC_BIN:-rexxc}
command -v "$REXX" >/dev/null 2>&1 || { echo "FAIL rexx not installed"; exit 2; }
command -v "$REXXC" >/dev/null 2>&1 || { echo "FAIL rexxc not installed"; exit 2; }
REXX_DIR=$(dirname "$(command -v "$REXX")")
export REXX_PATH="$PKG/src:$PKG/tests:$REPO/packages/alchemy_objects_v0.8/src:$REPO/packages/oorexx_crypto_v0.8.6/src:$REXX_DIR${REXX_PATH:+:$REXX_PATH}"
export REPO_ROOT="$REPO"
echo "== interpreter"
"$REXX" -v | head -4
echo "== real class compilation"
for f in "$PKG/src/NoSQLServer.cls" "$PKG/src/NoSQLServerColumnar.cls" "$PKG/tests/v093_columnar_smoke.rex" "$PKG/tests/v093_columnar_segment_layout_smoke.rex" "$PKG/tests/v093_columnar_dictionary_smoke.rex" "$PKG/tests/v093_columnar_engine_contract_smoke.rex" "$PKG/tests/v093_columnar_sqlport_stage_smoke.rex" "$PKG/estate/ColumnarJob.cls"; do
  "$REXXC" "$f" > /dev/null
  echo "PASS compile: ${f#$PKG/}"
done
echo "== standalone codec/layout tests with real classes (no standins)"
(cd "$PKG/tests"; "$REXX" v093_columnar_segment_layout_smoke.rex)
echo "== adaptive dictionary codec and corrupt-segment tests"
(cd "$PKG/tests"; "$REXX" v093_columnar_dictionary_smoke.rex)
echo "== SQL engine contract (queryPatternLog after columnar WHERE)"
(cd "$PKG/tests"; "$REXX" v093_columnar_engine_contract_smoke.rex)
echo "== SQLPort stage completeness and validation"
(cd "$PKG/tests"; "$REXX" v093_columnar_sqlport_stage_smoke.rex)
echo "== public NoSQLServerSQL interface and rollback"
(cd "$PKG/tests"; "$REXX" v093_columnar_smoke.rex)
echo "== estate JOB codec contract"
export REXX_PATH="$PKG/estate:$REXX_PATH"
(cd "$PKG/estate"; "$REXX" test_job.rex)
echo "== fail-closed Grid scenario positional/grant validation"
python3 "$PKG/estate/validate_scenario.py" "$PKG/estate/columnar.scn"
python3 "$PKG/estate/test_scenario_contract.py"
"$REXXC" "$PKG/estate/test_job_grammar.rex" >/dev/null
"$REXX" "$PKG/estate/test_job_grammar.rex" "$PKG/estate/columnar.scn"
echo "== real estate emulator, UK residency and forced MI failover"
GRID="$REPO/packages/rexxos_grid_emulator_v0.1-dev17/bin/grid-emulator"
test -f "$GRID" || { echo "FAIL Grid emulator dev17 missing"; exit 2; }
WORK=$(mktemp -d "${TMPDIR:-/tmp}/nosql-columnar-grid.XXXXXX")
trap 'rm -rf "$WORK"' EXIT
export GRID_WORK="$WORK"
export GRID_EVENTS="$WORK/events.log"
(cd "$PKG/estate"; bash "$GRID" "$PKG/estate/columnar.scn" --quiet > "$WORK/grid.log" 2>&1) || { tail -100 "$WORK/grid.log"; exit 1; }
tail -25 "$WORK/grid.log"
grep -Fx 'GRID SCENARIO PASS' "$WORK/grid.log" >/dev/null || { echo "FAIL Grid did not PASS"; exit 1; }
echo 'NOSQLSERVER COLUMNAR v0.93-dev6 ESTATE AUTOBUILD: PASS'
