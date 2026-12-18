#!/usr/bin/env bash
# Fail-closed, self-contained Alchemy Autobuild / estate-emulator qualification.
# No network, no root, no Git mutation, no Queue Fabric, no server processes.
set -euo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
cd "$ROOT"
if [[ -n "${OO_ROOT:-}" ]]; then
    export PATH="$OO_ROOT/bin:$PATH"
    export LD_LIBRARY_PATH="$OO_ROOT/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
fi
REXX_BIN="${REXX_BIN:-$(command -v rexx || true)}"
if [[ ! -x "$REXX_BIN" ]]; then
    printf 'FAIL missing ooRexx interpreter; set REXX_BIN/OO_ROOT for estate r13938\n' >&2
    exit 69
fi
export REXX_PATH="$ROOT${OO_ROOT:+:$OO_ROOT/bin}${REXX_PATH:+:$REXX_PATH}"
printf 'ESTATE_MODE=offline; native_rexx=%s\n' "$REXX_BIN"
"$REXX_BIN" -v | head -n 3
"$REXX_BIN" "$ROOT/tests/test_service_native.rex"
"$REXX_BIN" "$ROOT/tests/test_estate_job_native.rex"
python3 -m unittest discover -s "$ROOT/tests" -p 'test_plan42*.py' -v
python3 -m py_compile tools/plan42_bridge.py tools/plan42c.py tools/plan42_rx2cpp_plan.py tools/plan42_rx2cpp_inventory.py tools/plan42_rx2cpp_upstream_audit.py
printf 'PASS estate Plan42 ooRexx facade + bridge + integrity tests\n'
