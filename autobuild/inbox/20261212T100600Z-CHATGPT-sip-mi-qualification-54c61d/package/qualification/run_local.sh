#!/usr/bin/env bash
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
: "${ALCHEMY_REPO_ROOT:?Autobuild repository root required}"
: "${OOREXX_ROOT:=/usr/local}"
SIP="$ALCHEMY_REPO_ROOT/packages/oorexx_sip_v0.1-dev22"
test "$(git hash-object "$SIP/native/oorexx_sip.cpp")" = 6372ac43d7fa4be83e368146bf7d0cebad3e7e13
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cp -a "$SIP/native" "$SIP/Makefile" "$work/"
make -C "$work" OOREXX_ROOT="$OOREXX_ROOT"
export PATH="$OOREXX_ROOT/bin:$PATH"
export LD_LIBRARY_PATH="$work/build:$OOREXX_ROOT/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
export REXX_PATH="$ROOT/src:$ROOT/examples:$OOREXX_ROOT/bin"
export SIP_CRYPTO_BACKEND=native
rexx -v
rexx "$ROOT/tests/service_lifecycle_probe.rex"
rexx "$ROOT/tests/intent_fixture.rex"
rexx "$ROOT/tests/native_transaction.rex"
echo 'PASS local SIP MI qualification (28 assertions)'
