#!/bin/sh
# Rexxmas C++ interpreter v42.20: the asserts, the gate cases, the small cases, the whole programs, the C corpus.
# tests/open holds programs that are known not to pass yet; they are not run here.
set -e
cd "$(dirname "$0")"
REXX="${REXX:-rexx}"
"$REXX" test_cpp.rex
"$REXX" tests/run_cases.rex "$PWD/tests/gate_cases" "$PWD/tests/prelude.h"
"$REXX" tests/run_cases.rex "$PWD/tests/small" "$PWD/tests/prelude.h"
"$REXX" tests/recorded.rex
"$REXX" tests/run_kept.rex "$PWD/tests/programs"
"$REXX" tests/run_kept.rex "$PWD/tests/programs_v33"
# The three large folders of whole programs take 44 of every 100 seconds of this run. Autobuild runs one
# package at a time, so they run only with CPP_FULL=1: before every submission, by the one who submits.
if [ "$CPP_FULL" = 1 ]; then
"$REXX" tests/run_kept.rex "$PWD/tests/programs_v34"
"$REXX" tests/run_kept.rex "$PWD/tests/programs_v35"
"$REXX" tests/run_kept.rex "$PWD/tests/programs_v36"
else echo "whole programs v34, v35, v36 (201 programs): not run here, set CPP_FULL=1; they were run before this version was submitted"
fi
"$REXX" tests/run_kept.rex "$PWD/tests/programs_v38"
"$REXX" tests/run_kept.rex "$PWD/tests/programs_v41"
"$REXX" tests/run_kept.rex "$PWD/tests/programs_v42"
if [ -n "$C_CORPUS" ]; then "$REXX" tests/corpus.rex "$C_CORPUS"; else echo "C corpus: C_CORPUS is not set - not run"; fi
"$REXX" tests/dialect_check.rex
"$REXX" tests/crypto_check.rex
"$REXX" tests/unset_check.rex
"$REXX" tests/clock_check.rex
if "$REXX" tests/has_connector.rex; then "$REXX" tests/connector_check.rex; else echo "connector: oorexx_rexxmas_connector and oorexx_rexxmas_connector_openssl are not on REXX_PATH - not run"; fi
"$REXX" tests/width_check.rex
