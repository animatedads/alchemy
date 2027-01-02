#!/bin/sh
# run_tests.sh - the tests of mssqlshim.  REXX_PATH must hold src of this package and of nosqlserver and what it needs.
cd "$(dirname "$0")" || exit 1
fail=0
rexx tests/test_dialect.rex || fail=1
rexx tests/test_functions.rex || fail=1
rexx tests/test_wire.rex || fail=1
exit $fail
