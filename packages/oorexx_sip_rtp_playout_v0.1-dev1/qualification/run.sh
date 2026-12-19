#!/usr/bin/env bash
set -euo pipefail
here="$(cd "$(dirname "$0")/.." && pwd)"
: "${ALCHEMY_REPO_ROOT:?estate checkout required}"
dep="$ALCHEMY_REPO_ROOT/packages/oorexx_rtp_playout_v0.1-dev1"
test "$(git hash-object "$dep/src/RtpPlayout.cls")" = "ff4c4aa24770c3e57180caa6492d0c3f11686eec"
export REXX_PATH="$here/src:$dep/src${REXX_PATH:+:$REXX_PATH}"
"${REXX_BIN:-rexx}" -v
"${REXX_BIN:-rexx}" "$here/tests/adapter.rex"
