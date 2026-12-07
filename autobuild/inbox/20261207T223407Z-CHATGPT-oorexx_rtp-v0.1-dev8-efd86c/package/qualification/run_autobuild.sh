#!/usr/bin/env bash
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
: "${ALCHEMY_REPO_ROOT:?Autobuild must supply repository root}"
P="$ALCHEMY_REPO_ROOT/packages"
: "${OOREXX_ROOT:=/usr/local}"
export REXX="$OOREXX_ROOT/bin/rexx"
test -x "$REXX"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cp -a "$ROOT/native" "$ROOT/Makefile" "$work/"
make -C "$work" OOREXX_ROOT="$OOREXX_ROOT"
export LD_LIBRARY_PATH="$work/build:$OOREXX_ROOT/lib"
export REXX_PATH="$ROOT/src:$P/oorexx_socket_provider/src:$P/oorexx_instrumentation_mesh/src:$OOREXX_ROOT/bin"
"$REXX" -v
"$REXX" "$ROOT/tests/shared_rtp_probe.rex"
"$REXX" "$ROOT/tests/instrumentation_probe.rex"
python3 "$ROOT/tests/g711_vectors.py"
echo "PASS shared RTP dev8 Autobuild gate"
