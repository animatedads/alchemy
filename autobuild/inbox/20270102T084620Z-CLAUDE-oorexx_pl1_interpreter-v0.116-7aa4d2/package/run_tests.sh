#!/bin/bash
# run_tests.sh - all tests of oorexx_pl1_interpreter. Architecture: Tom Dyer. Code: Claude (Fable 5.2).
# Exit 0 only if the lint, the program bench and the doors test all pass.
cd "$(dirname "$0")" || exit 2
if ! command -v rexx >/dev/null 2>&1; then
  echo "FAIL rexx is not on PATH: the tests cannot run"
  exit 2
fi
export REXX_PATH="$PWD/src${REXX_PATH:+:$REXX_PATH}"
status=0
echo "$(date +%T) lint: ooRexx pitfalls P1-P5 (Boston Crab rexx_pitfalls.rex, from ALCHEMY_REPO_ROOT)"
lint=""
if [ -n "$ALCHEMY_REPO_ROOT" ]; then
  lint=$(ls -d "$ALCHEMY_REPO_ROOT"/packages/oorexx_slam_bostoncrab_v*/tests 2>/dev/null | sort -V | tail -1)
fi
if [ -z "$lint" ] || [ ! -f "$lint/rexx_pitfalls.rex" ]; then
  echo "FAIL the pitfall lint was not found: set ALCHEMY_REPO_ROOT to a clone of animatedads/alchemy"
  status=1
else
  REXX_PATH="$lint:$REXX_PATH" rexx "$lint/rexx_pitfalls.rex" src/PlParser.cls src/PlRuntime.cls src/PlArith.cls src/PlEngine.cls src/PlStreamIO.cls src/PlBuiltins.cls src/PlAddress.cls src/PlSql.cls src/PlCics.cls src/PlDli.cls src/PlRegional.cls src/PlCheck.cls src/PlSlim.cls src/PlDialect.cls src/PlBench.cls src/PlProgress.cls src/PlMaths.cls bin/pl1.rex tests/run_tests.rex tests/test_doors.rex tests/test_host.rex tests/test_bench.rex tests/test_cli.rex tests/test_coverage.rex || status=1
fi
echo "$(date +%T) lint: the banned + 0"
if grep -nE '\+ ?0([^-9.x]|$)' src/*.cls bin/*.rex tests/*.rex | grep -v '"'; then
  echo "FAIL + 0 found"
  status=1
fi
echo "$(date +%T) bench: PL/I programs"
rexx tests/run_tests.rex || status=1
echo "$(date +%T) doors"
rexx tests/test_doors.rex || status=1
echo "$(date +%T) host hooks"
rexx tests/test_host.rex || status=1
echo "$(date +%T) stepping bench"
rexx tests/test_bench.rex || status=1
echo "$(date +%T) the doors against the run itself"
rexx tests/test_agree.rex || status=1
echo "$(date +%T) command line"
rexx tests/test_cli.rex || status=1
echo "$(date +%T) coverage (about a minute)"
rexx tests/test_coverage.rex 2>/dev/null || status=1
if [ $status -eq 0 ]; then echo "$(date +%T) PASS oorexx_pl1_interpreter"; else echo "$(date +%T) FAIL oorexx_pl1_interpreter"; fi
exit $status
