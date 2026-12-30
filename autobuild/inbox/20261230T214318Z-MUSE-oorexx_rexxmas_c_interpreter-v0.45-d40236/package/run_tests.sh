#!/bin/sh
# Source-only acceptance. Neither native oracle nor any compiler is invoked.
set -eu
for t in test_c.rex io_test.rex debug_demo.rex allocation_test.rex audit_test.rex taint_test.rex bench_test.rex fault_test.rex journal_test.rex recipe_test.rex argv_test.rex stdlib_test.rex vfile_test.rex file_history_test.rex integer_headers_test.rex dialect_test.rex aix_dialect_test.rex char_scan_test.rex aix32_test.rex aggregate_format_test.rex struct_decl_test.rex pp_test.rex library_bridge_test.rex control_decl_test.rex connector_integration_test.rex literal_dialect_test.rex library_coverage_test.rex aggregate_coverage_test.rex format_coverage_test.rex declaration_coverage_test.rex union_coverage_test.rex numeric_callback_test.rex semantic_coverage_test.rex gnu_flavour_test.rex const_struct_test.rex clock_test.rex tm_test.rex v040_test.rex v041_test.rex v042_test.rex v043_test.rex v044_test.rex v045_test.rex v045_perf_test.rex; do
  log=$(mktemp)
  if ! rexx "$t" > "$log" 2>&1; then cat "$log"; rm -f "$log"; exit 1; fi
  cat "$log"
  if grep -q '^FAIL' "$log"; then rm -f "$log"; exit 1; fi
  rm -f "$log"
done
python3 api_test.py
rexx journal_bench.rex
isolated=$(mktemp -d)
trap 'rm -f "$isolated/CInterpreter.cls" "$isolated/recipe_test.rex" "$isolated/argv_test.rex" "$isolated/stdlib_test.rex" "$isolated/vfile_test.rex" "$isolated/file_history_test.rex" "$isolated/integer_headers_test.rex" "$isolated/CDialectIle.cls" "$isolated/dialect_test.rex" "$isolated/CDialectAix.cls" "$isolated/aix_dialect_test.rex" "$isolated/char_scan_test.rex" "$isolated/aix32_test.rex" "$isolated/run1" "$isolated/run2"; rmdir "$isolated"' EXIT
cp src/CInterpreter.cls recipe_test.rex argv_test.rex stdlib_test.rex vfile_test.rex file_history_test.rex integer_headers_test.rex "$isolated/"
cp src/CDialectIle.cls dialect_test.rex src/CDialectAix.cls aix_dialect_test.rex char_scan_test.rex aix32_test.rex "$isolated/"
(cd "$isolated"; export REXX_PATH="$isolated"; rexx recipe_test.rex > run1; rexx argv_test.rex >> run1; rexx stdlib_test.rex >> run1; rexx vfile_test.rex >> run1; rexx file_history_test.rex >> run1; rexx integer_headers_test.rex >> run1; rexx dialect_test.rex >> run1; rexx aix_dialect_test.rex >> run1; rexx char_scan_test.rex >> run1; rexx aix32_test.rex >> run1; rexx recipe_test.rex > run2; rexx argv_test.rex >> run2; rexx stdlib_test.rex >> run2; rexx vfile_test.rex >> run2; rexx file_history_test.rex >> run2; rexx integer_headers_test.rex >> run2; rexx dialect_test.rex >> run2; rexx aix_dialect_test.rex >> run2; rexx char_scan_test.rex >> run2; rexx aix32_test.rex >> run2)
cmp "$isolated/run1" "$isolated/run2"
echo "PASS separate ooRexx processes with the interpreter and selected flavour yield identical cold evidence"
