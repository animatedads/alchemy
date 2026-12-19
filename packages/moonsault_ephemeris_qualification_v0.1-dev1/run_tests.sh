#!/usr/bin/env bash
set -euo pipefail
: "${ALCHEMY_REPO_ROOT:?required}"
source_root="$ALCHEMY_REPO_ROOT/packages/oorexx_moonsault_v0.1/src"
test -f "$source_root/MoonsaultEphemeris.cls"
export REXX_PATH="$source_root${REXX_PATH:+:$REXX_PATH}"
rexx tests/test_input_validation.rex
rexx "$ALCHEMY_REPO_ROOT/packages/oorexx_moonsault_v0.1/tests/test_ephemeris.rex"
