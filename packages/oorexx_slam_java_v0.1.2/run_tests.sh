#!/bin/bash
# Finds BSF4ooRexx and runs every test. Architecture: Tom Dyer. Code: Claude (Opus 5.6).
# BSF.CLS must be on REXX_PATH or PATH, or in BSF4OOREXX_HOME.
cd "$(dirname "$0")" || exit 2
export REXX_PATH="$PWD:${BSF4OOREXX_HOME:+$BSF4OOREXX_HOME:}$REXX_PATH"
export BSF4Rexx_JavaStartupOptions="${BSF4Rexx_JavaStartupOptions:--Djava.awt.headless=true}"
# a JVM told by these prints a line of its own, which the run-time test would read
unset _JAVA_OPTIONS JAVA_TOOL_OPTIONS
bad=0
for t in check_module_version check_pitfalls test_java test_runtime; do rexx "tests/$t.rex" || bad=1; done
exit $bad
