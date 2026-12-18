#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
rexx_command="${REXX_COMMAND:-rexx}"
for test_file in tests/*.rex; do
  printf '%s\n' "$test_file"
  "$rexx_command" "$test_file"
done
