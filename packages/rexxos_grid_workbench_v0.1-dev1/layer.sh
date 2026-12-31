#!/bin/bash
# layer.sh SERVICE [--conf KEY=VALUE ...] -- builds a service layer as a node would, for the boot test's address.  Claude (Opus 5.6)
#   SERVICE: a name in the deployer's services folder (cornerman, bench, mail) or a .service file.   . env.sh first.
#   Result: $BENCH/layers/LAYER.cpio.  For Cornerman the test mailer (mail=OUTBOX) is always on.
set -euo pipefail
S=$1; shift; : "${BENCH:?. env.sh first}"; M=""; case "$S" in *cornerman*) M="--conf mail=OUTBOX";; esac
mkdir -p "$BENCH/work"; O=$(sh "$BUNDLE/service_layer.sh" --alchemy "$ALCHEMY_REPO_ROOT" --work "$BENCH/work" --net 1 --node newyork1 --zone US --resolver 10.209.1.1 $M "$@" build "$S" 2>"$BENCH/logs/layer.log") || { echo "$O"; tail -5 "$BENCH/logs/layer.log"; exit 1; }
L=$(echo "$O" | sed -n 's/^LAYER //p'); [ -f "$L" ] || { echo "$O" | tail -5; exit 1; }; cp "$L"* "${L%.cpio}.manifest" "$BENCH/layers/"; echo "$BENCH/layers/$(basename "$L")"
