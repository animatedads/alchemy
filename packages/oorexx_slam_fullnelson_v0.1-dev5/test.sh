#!/bin/sh
set -eu
cd "$(dirname "$0")"
export REXX_PATH="$PWD${REXX_PATH:+:$REXX_PATH}"
cat grid/NelsonScanJob.adapter FullNelson.cls | cmp - grid/NelsonScanJob.cls
rexx tests/test_text.rex
rexx tests/test_segments.rex
rexx tests/test_grid_contract.rex
rexx tests/test_topology.rex
rexx tests/test_patterns.rex
rexx tests/test_markings.rex
rexx tests/test_intelligence.rex
