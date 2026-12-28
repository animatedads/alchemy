#!/bin/bash
# Run every test; nonzero exit if any fails or lacks PASS.
set -u
cd "$(dirname "$0")"
if command -v rexx >/dev/null 2>&1; then REXX=rexx
elif [ -x "$HOME/workspace/tools/oorexx-5.3.0/usr/local/bin/rexx" ]; then
  REXX="$HOME/workspace/tools/oorexx-5.3.0/usr/local/bin/rexx"
  export LD_LIBRARY_PATH="$HOME/workspace/tools/oorexx-5.3.0/usr/local/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
else echo "no rexx found" >&2; exit 2; fi
export REXX_PATH="$PWD${REXX_PATH:+:$REXX_PATH}"
pass=0; fail=0
for t in tests/*.rex; do
  out=$(timeout 30 "$REXX" "$t" 2>&1)
  if echo "$out" | grep -q PASS && ! echo "$out" | grep -q '^FAIL'; then
    pass=$((pass+1))
  else
    fail=$((fail+1)); echo "FAIL $t"; echo "$out" | tail -3
  fi
done
echo "fortran tests: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
