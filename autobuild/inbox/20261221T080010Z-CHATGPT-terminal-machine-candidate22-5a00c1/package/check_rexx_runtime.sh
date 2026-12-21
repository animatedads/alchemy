#!/usr/bin/env bash
set -euo pipefail
REXX_BIN="${1:-rexx}"
version="$("$REXX_BIN" -v)"
printf '%s\n' "$version"
if [[ -n "${OO_REXX_EXPECT:-}" && "$version" != *"$OO_REXX_EXPECT"* ]]; then
  echo "Selected ooRexx does not match OO_REXX_EXPECT=$OO_REXX_EXPECT" >&2
  exit 2
fi
