#!/usr/bin/env bash
set -euo pipefail
work=${1:?temporary fixture directory required}
: "${REXX:=rexx}"
check() {
  local expected=$1 pattern=$2 actual
  shift 2
  set +e
  "$REXX" bin/kl10-compare.rex "$@" >"$work/cli.out" 2>&1
  actual=$?
  set -e
  if [[ $actual != "$expected" ]] || ! grep -Fq -- "$pattern" "$work/cli.out"; then
    cat "$work/cli.out" >&2
    echo "FAIL CLI expected=$expected actual=$actual pattern=$pattern" >&2
    exit 1
  fi
}
check 0 'STATUS INTEGRITY_VERIFIED_CANDIDATE' "$work/cli-left.state" "$work/cli-left.state"
check 1 'DETAIL APR.irqFlags left=0 right=8192' "$work/cli-left.state" "$work/cli-right.state"
check 2 'usage:' 
check 3 'REFUSED:' "$work/cli-left.state" "$work/cli-invalid.state"
echo 'PASS CLI candidate, divergence, usage and refusal exit codes'
