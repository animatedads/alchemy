#!/bin/sh
# Source-only acceptance. Neither native oracle nor any compiler is invoked.
set -eu
for t in test_c.rex io_test.rex debug_demo.rex allocation_test.rex audit_test.rex taint_test.rex bench_test.rex fault_test.rex journal_test.rex; do
  log=$(mktemp)
  if ! rexx "$t" > "$log" 2>&1; then cat "$log"; rm -f "$log"; exit 1; fi
  cat "$log"
  if grep -q '^FAIL' "$log"; then rm -f "$log"; exit 1; fi
  rm -f "$log"
done
python3 api_test.py
rexx journal_bench.rex
