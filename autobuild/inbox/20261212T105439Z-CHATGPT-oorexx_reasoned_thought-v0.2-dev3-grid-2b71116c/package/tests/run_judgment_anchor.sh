#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
# Canonical v0.2-dev2 also carries the public JudgmentReasoningLedger in corpus/.
REXX_BIN=${REXX_BIN:-rexx}
REXX_PATH="$ROOT/src:$ROOT/corpus/mah_egypt/src" "$REXX_BIN" "$ROOT/tests/test_judgment_anchor.rex"
REXX_PATH="$ROOT/src" "$REXX_BIN" "$ROOT/tests/test_grid_job_contract.rex"
REXX_PATH="$ROOT/src" "$REXX_BIN" "$ROOT/tests/test_grid_fixture.rex" "$ROOT"
