#!/bin/sh
# The whole Boston Crab test suite. Autobuild runs a shorter selection (integration.json),
# by Tom Dyer's rule that a component's Autobuild tests must not hog the line.
# Run this in the workspace before every submission and put its result in the README.
# Use:  sh tests/full_suite.sh <alchemy repository root> [test name ...]
# Architecture: Tom Dyer. Code: Claude (Sonnet 5.6).
REPO=$(cd "$1" 2>/dev/null && pwd) || { echo "use: sh tests/full_suite.sh <alchemy repository root> [test name ...]"; exit 2; }
shift
PKG=$(cd "$(dirname "$0")/.." && pwd)
cd "$PKG" || exit 2
export ALCHEMY_REPO_ROOT="$REPO"
export RT_SRC="$REPO/packages/oorexx_reasoned_thought_v0.1/src"
export LD_LIBRARY_PATH="$REPO/packages/oorexx_foreign_runtime_v0.22.6/build:$REPO/packages/oorexx_crypto_v0.8.6/native:/usr/local/lib:/usr/lib"
export REXX_PATH="$PKG:$PKG/wordnet:$REPO/packages/oorexx_reasoned_thought_v0.1/src:$REPO/packages/structured_utterance_v0.3/src:$REPO/packages/alchemy_objects_v0.8/src:$REPO/packages/oorexx_crypto_v0.8.6/src:$REPO/packages/runtime_reference_v0.4/src:$REPO/packages/oorexx_foreign_runtime_v0.22.6/rexx:$REPO/packages/oorexx_logging_v0.7/src:$REPO/packages/oorexx_storage_fabric_v0.1-dev23-precision2/src:$REPO/packages/wire_ui_server_v0.17/src"
WANT=" $* "
RUN=0; FAILED=0
one() {
  name=$1; limit=$2; shift 2
  if [ "$WANT" != "  " ]; then case "$WANT" in *" $name "*) ;; *) return ;; esac; fi
  RUN=$((RUN+1)); start=$(date +%s); log=$(mktemp)
  if timeout "$limit" "$@" > "$log" 2>&1; then verdict=PASS; else verdict=FAIL; FAILED=$((FAILED+1)); fi
  echo "$verdict $name $(( $(date +%s) - start ))s $(tail -n 1 "$log" | cut -c1-150)"
  if [ $verdict = FAIL ]; then echo "  (whole output: $log)"; else rm -f "$log"; fi
}
one rexx-pitfalls 120 sh tests/check_pitfalls.sh
one pitfall-checker 60 rexx tests/check_checker.rex
one module-version 60 rexx tests/check_module_version.rex
one manifest 60 sha256sum -c --quiet MANIFEST.sha256
one wn-map 60 sh tests/check_wn_map.sh
one before-import 120 sh tests/check_before_import.sh
one uk-forms 120 sh tests/check_uk_forms.sh
one stories 900 sh tests/run_stories.sh
one gloss-scramble 1200 sh tests/run_scramble.sh
one testimony-cases 600 sh testimony_cases/run.sh
one qa-cases 600 sh qa_cases/run.sh
one order-cases 600 sh orders/run.sh
one claims 240 sh tests/check_claims.sh
one observations 300 sh tests/check_observations.sh
one constructions 300 rexx tests/check_constructions.rex
one kinds 60 sh tests/check_kinds.sh
one names 60 sh tests/check_names.sh
one shares 90 sh tests/check_shares.sh
one money 90 sh tests/check_money.sh
one each 90 sh tests/check_each.sh
one suppose 90 sh tests/check_suppose.sh
one underway 90 sh tests/check_underway.sh
one prose 900 sh tests/check_prose.sh
one given 90 sh tests/check_given.sh
one reading 600 sh tests/check_reading.sh
one transcript 60 rexx transcripts/check_transcript.rex
one grid-job 300 sh tests/check_grid_job.sh
one grid-scenario 1200 sh tests/check_grid_scenario.sh
one grid-service 1200 sh tests/check_grid_service.sh
one mcp-broker 300 rexx tests/check_mcp.rex
one presubmit-gate 180 sh tests/check_presubmit_gate.sh
echo "tests $RUN fails $FAILED"
[ $FAILED -eq 0 ] && [ $RUN -gt 0 ]
