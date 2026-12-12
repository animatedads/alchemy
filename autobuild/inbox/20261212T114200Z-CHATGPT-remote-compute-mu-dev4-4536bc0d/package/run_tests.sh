#!/bin/sh
set -eu
[ -n "${REXX_PATH:-}" ] || REXX_PATH="$(pwd)/src"; export REXX_PATH
command -v rexx >/dev/null 2>&1 || { echo 'FAIL estate ooRexx interpreter missing' >&2; exit 2; }
version="$(rexx -v)"
printf '%s\n' "$version" | grep -q 'r13938' || { echo 'FAIL requires qualified ooRexx r13938, not a different 5.3.0 runtime' >&2; exit 2; }
rexx tests/test_front.rex
rexx tests/test_mesh.rex
rexx tests/test_controller.rex
rexx tests/test_grid_probe.rex
python3 -m unittest discover -s tests -v
