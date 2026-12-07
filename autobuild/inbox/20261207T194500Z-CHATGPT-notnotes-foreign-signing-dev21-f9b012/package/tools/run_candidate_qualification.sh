#!/usr/bin/env bash
# Source candidate gate. The separately named native SQL gate remains mandatory
# for Autobuild, and the missing historical management fixture remains a release gate.
set -euo pipefail
here=$(cd "$(dirname "$0")/.." && pwd)
cd "$here"
root=$(mktemp -d)
trap 'rm -rf -- "$root"' EXIT
export MININOTES_DB_BACKEND=file
export REXX_PATH="$here/src:$here/vendor/notnotes:$here/vendor/nosql:$here/vendor/cliui/rexx:$here/vendor/pdf/src:$here/vendor/spreadsheet:$here/vendor/instrumentation:$here/vendor/time/src:$here/vendor/connect:${REXX_PATH:-}"
bash tools/run_github_source_qualification.sh
for n in test_cli_projection test_cli_ui_screen test_relationship_subview_calculations test_schema_evolution test_time_service_fields test_persistence_field_spec_compat test_submit_lifecycle test_batch_persistence test_migration_row_contract test_sort_regression test_sqlite_null_empty_change_detection test_bounded_cli_corpus; do
  MININOTES_DB_ROOT="$root/$n" rexx "tests/$n.rex"
done
REXX_PATH="$here/tests/fixtures:$REXX_PATH" rexx tests/test_rexxsql_adapter_mock.rex
echo NOTNOTES_DEV19_SOURCE_GATE_PASS
