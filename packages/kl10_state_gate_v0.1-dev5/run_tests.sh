#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
: "${REXX:=rexx}"
: "${REXXC:=rexxc}"
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
"$REXXC" src/KL10StateGate.cls "$work/source.orx" >/dev/null
"$REXXC" bin/kl10-compare.rex "$work/cli.orx" >/dev/null
"$REXXC" tests/test_gate.rex "$work/tests.orx" >/dev/null
"$REXXC" tests/test_512k_profile.rex "$work/stress.orx" >/dev/null
(cd tests && "$REXX" test_gate.rex "$work" cli)
(cd tests && "$REXX" test_512k_profile.rex "$work")
bash tests/test_cli.sh "$work"
