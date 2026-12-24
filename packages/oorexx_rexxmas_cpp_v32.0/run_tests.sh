#!/bin/sh
# Rexxmas C++ interpreter v32.0: the asserts, the gate cases, the whole programs.
# tests/open holds programs that are known not to pass yet; they are not run here.
set -e
cd "$(dirname "$0")"
REXX="${REXX:-rexx}"
"$REXX" test_cpp.rex
"$REXX" tests/run_cases.rex "$PWD/tests/gate_cases" "$PWD/tests/prelude.h"
"$REXX" tests/run_kept.rex "$PWD/tests/programs"
"$REXX" tests/crypto_check.rex
